// PawBop server: one small Cloudflare Worker.
// - Holds the AI keys (never in the app).
// - Checks Apple purchases and counts videos.
// - Sends jobs to Kling, stores the finished clip for 24 hours, then deletes everything.
// No accounts, no e-mail, no tracking.

import { SignJWT } from "jose";
import { catalogPrompt, type JobInput } from "./prompt";
import { negativePrompt } from "./catalog";
import { verifyAppleTransaction, type AppleTransaction } from "./apple";

export interface Env {
  KV: KVNamespace;
  BUCKET: R2Bucket;
  KLING_ACCESS_KEY: string;
  KLING_SECRET_KEY: string;
  FILE_SIGNING_KEY: string;
  KLING_API_BASE: string;
  KLING_MODEL: string;
  KLING_MODE: string;
  CLIP_SECONDS: string;
  MAX_JOBS_PER_DAY: string;
  MAX_JOBS_PER_USER_PER_DAY: string;
  BUNDLE_ID: string;
  REFS_PUBLIC_PATH: string;
}

const PRODUCTS = {
  weekly: "com.beautifulcodecompany.pawbop.weekly",
  yearly: "com.beautifulcodecompany.pawbop.yearly",
  pack: "com.beautifulcodecompany.pawbop.pack8",
};
const ALLOWANCE = { weekly: 5, yearly: 8, trial: 2, pack: 8 };
const DAY = 24 * 60 * 60 * 1000;

type Job = {
  id: string;
  account: string;
  periodKey: string | null;
  klingTaskId: string;
  status: "running" | "done" | "failed";
  createdAt: number;
  videoKey?: string;
  error?: string;
  refunded?: boolean;
};

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);
    try {
      if (request.method === "POST" && url.pathname === "/jobs") return await createJob(request, env);
      const poll = url.pathname.match(/^\/jobs\/([a-z0-9-]+)$/);
      if (request.method === "GET" && poll) return await pollJob(poll[1], env, url);
      const file = url.pathname.match(/^\/files\/(.+)$/);
      if (request.method === "GET" && file) return await serveFile(file[1], url, env);
      if (request.method === "POST" && url.pathname === "/report") return await report(request, env);
      if (url.pathname === "/health") return json({ ok: true });
      return json({ status: "error", error: "Not found" }, 404);
    } catch (err) {
      console.error(err);
      return json({ status: "error", error: "Something went wrong." }, 500);
    }
  },

  // Every hour: delete anything older than 24 hours.
  async scheduled(_event: ScheduledEvent, env: Env): Promise<void> {
    const cutoff = Date.now() - DAY;
    for (const prefix of ["uploads/", "videos/"]) {
      let cursor: string | undefined;
      do {
        const list = await env.BUCKET.list({ prefix, cursor });
        const old = list.objects.filter((o) => o.uploaded.getTime() < cutoff).map((o) => o.key);
        if (old.length) await env.BUCKET.delete(old);
        cursor = list.truncated ? list.cursor : undefined;
      } while (cursor);
    }
  },
};

// MARK: - Jobs

async function createJob(request: Request, env: Env): Promise<Response> {
  const body = (await request.json()) as JobInput & { transactions?: string[]; appAccountToken?: string };
  const installID = String(body.appAccountToken ?? "").slice(0, 64);
  if (!installID) return json({ status: "error", error: "Missing id." }, 400);

  // 1. What has this person bought? Verified with Apple's signature.
  const txs: AppleTransaction[] = [];
  for (const jws of (body.transactions ?? []).slice(0, 10)) {
    const tx = await verifyAppleTransaction(jws, env.BUNDLE_ID).catch(() => null);
    if (tx) txs.push(tx);
  }
  const now = Date.now();
  const sub = txs.find(
    (t) => (t.productId === PRODUCTS.weekly || t.productId === PRODUCTS.yearly) && !t.revocationDate && (t.expiresDate ?? 0) > now,
  );
  const account = sub ? `sub:${sub.originalTransactionId}` : `install:${installID}`;

  // Video packs: each pack transaction adds videos once.
  for (const t of txs.filter((t) => t.productId === PRODUCTS.pack && !t.revocationDate)) {
    const seenKey = `pack-seen:${t.transactionId}`;
    if (!(await env.KV.get(seenKey))) {
      await env.KV.put(seenKey, account);
      await addPack(env, account, ALLOWANCE.pack);
    }
  }

  // 2. Limits against abuse and runaway costs.
  const today = new Date().toISOString().slice(0, 10);
  const userDayKey = `day:${today}:${account}`;
  const allDayKey = `day:${today}:all`;
  const [userToday, allToday] = await Promise.all([counter(env, userDayKey), counter(env, allDayKey)]);
  if (userToday >= Number(env.MAX_JOBS_PER_USER_PER_DAY) || allToday >= Number(env.MAX_JOBS_PER_DAY)) {
    return json({ status: "error", error: "Too many videos today. Try again tomorrow." }, 429);
  }

  // 3. Spend one video: plan first, then pack.
  const periodKey = sub ? planPeriodKey(sub) : null;
  const spent = await spendCredit(env, account, sub, periodKey);
  if (!spent) return json({ status: "no_credits", remaining: 0 });

  // 4. Build the prompt and send to Kling.
  let prompt;
  try {
    prompt = catalogPrompt(body);
  } catch (e) {
    await refundCredit(env, account, periodKey);
    return json({ status: "error", error: (e as Error).message }, 400);
  }
  const id = crypto.randomUUID();
  const images: string[] = [];
  for (const member of prompt.crew) {
    if (member.photo) {
      // Keep a copy only so a failed job can be retried by support logic; deleted within 24 h.
      const bytes = Uint8Array.from(atob(member.photo), (c) => c.charCodeAt(0));
      if (bytes.length > 3_000_000) {
        await refundCredit(env, account, periodKey);
        return json({ status: "error", error: "Photo is too large." }, 400);
      }
      await env.BUCKET.put(`uploads/${id}/${member.id}.jpg`, bytes, { httpMetadata: { contentType: "image/jpeg" } });
      images.push(member.photo);
    } else {
      const ref = await env.BUCKET.get(`${env.REFS_PUBLIC_PATH}/${member.id}.jpg`);
      if (ref) images.push(arrayBufferToBase64(await ref.arrayBuffer()));
    }
  }

  let klingTaskId: string;
  try {
    klingTaskId = await klingCreate(env, images, prompt.text, prompt.aspectRatio);
  } catch (e) {
    console.error("kling create", e);
    await refundCredit(env, account, periodKey);
    return json({ status: "error", error: "The video service is busy. Your video credit was returned.", remaining: await remaining(env, account, sub) }, 503);
  }

  const job: Job = { id, account, periodKey, klingTaskId, status: "running", createdAt: now };
  await Promise.all([
    env.KV.put(`job:${id}`, JSON.stringify(job), { expirationTtl: 2 * 24 * 3600 }),
    bump(env, userDayKey),
    bump(env, allDayKey),
  ]);
  return json({ id, status: "running", remaining: await remaining(env, account, sub) });
}

async function pollJob(id: string, env: Env, url: URL): Promise<Response> {
  const raw = await env.KV.get(`job:${id}`);
  if (!raw) return json({ status: "failed", error: "Not found." }, 404);
  const job = JSON.parse(raw) as Job;

  if (job.status === "running") {
    const result = await klingStatus(env, job.klingTaskId).catch(() => null);
    if (result?.status === "succeed" && result.videoUrl) {
      const video = await fetch(result.videoUrl);
      job.videoKey = `videos/${id}.mp4`;
      await env.BUCKET.put(job.videoKey, video.body, { httpMetadata: { contentType: "video/mp4" } });
      job.status = "done";
    } else if (result?.status === "failed" || Date.now() - job.createdAt > 15 * 60 * 1000) {
      job.status = "failed";
      job.error = "Something went wrong. Your video credit was returned.";
      if (!job.refunded) {
        await refundCredit(env, job.account, job.periodKey);
        job.refunded = true;
      }
    }
    await env.KV.put(`job:${id}`, JSON.stringify(job), { expirationTtl: 2 * 24 * 3600 });
  }

  if (job.status === "done" && job.videoKey) {
    const videoURL = await signedFileURL(env, url.origin, job.videoKey);
    return json({ id, status: "done", videoURL });
  }
  return json({ id, status: job.status, error: job.error });
}

async function report(request: Request, env: Env): Promise<Response> {
  const body = (await request.json().catch(() => ({}))) as { jobID?: string; reason?: string };
  const key = `report:${Date.now()}:${crypto.randomUUID().slice(0, 8)}`;
  await env.KV.put(key, JSON.stringify({ jobID: body.jobID, reason: String(body.reason ?? "").slice(0, 200) }), {
    expirationTtl: 90 * 24 * 3600,
  });
  return json({ ok: true });
}

// MARK: - Credits

function planPeriodKey(sub: AppleTransaction): string {
  if (sub.offerType === 1) return `trial:${sub.originalTransactionId}`;
  const d = new Date();
  if (sub.productId === PRODUCTS.weekly) {
    // One allowance per paid week: the renewal's expiry date marks the period.
    return `w:${sub.originalTransactionId}:${sub.expiresDate}`;
  }
  return `m:${sub.originalTransactionId}:${d.getUTCFullYear()}-${d.getUTCMonth() + 1}`;
}

function planAllowance(sub: AppleTransaction): number {
  if (sub.offerType === 1) return ALLOWANCE.trial;
  return sub.productId === PRODUCTS.weekly ? ALLOWANCE.weekly : ALLOWANCE.yearly;
}

async function spendCredit(env: Env, account: string, sub: AppleTransaction | undefined, periodKey: string | null): Promise<boolean> {
  if (sub && periodKey) {
    const used = await counter(env, `used:${periodKey}`);
    if (used < planAllowance(sub)) {
      await bump(env, `used:${periodKey}`, 1, 400 * 24 * 3600);
      return true;
    }
  }
  const pack = await counter(env, `pack:${account}`);
  if (pack > 0) {
    await env.KV.put(`pack:${account}`, String(pack - 1));
    return true;
  }
  return false;
}

async function refundCredit(env: Env, account: string, periodKey: string | null) {
  if (periodKey) {
    const used = await counter(env, `used:${periodKey}`);
    if (used > 0) {
      await env.KV.put(`used:${periodKey}`, String(used - 1), { expirationTtl: 400 * 24 * 3600 });
      return;
    }
  }
  await addPack(env, account, 1);
}

async function addPack(env: Env, account: string, n: number) {
  await env.KV.put(`pack:${account}`, String((await counter(env, `pack:${account}`)) + n));
}

async function remaining(env: Env, account: string, sub?: AppleTransaction): Promise<number> {
  let left = await counter(env, `pack:${account}`);
  if (sub) left += Math.max(0, planAllowance(sub) - (await counter(env, `used:${planPeriodKey(sub)}`)));
  return left;
}

async function counter(env: Env, key: string): Promise<number> {
  return Number((await env.KV.get(key)) ?? 0);
}

async function bump(env: Env, key: string, by = 1, ttl = 3 * 24 * 3600) {
  await env.KV.put(key, String((await counter(env, key)) + by), { expirationTtl: ttl });
}

// MARK: - Kling

async function klingToken(env: Env): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  return new SignJWT({ iss: env.KLING_ACCESS_KEY })
    .setProtectedHeader({ alg: "HS256", typ: "JWT" })
    .setExpirationTime(now + 1800)
    .setNotBefore(now - 5)
    .sign(new TextEncoder().encode(env.KLING_SECRET_KEY));
}

async function klingCreate(env: Env, images: string[], prompt: string, aspectRatio: string): Promise<string> {
  const token = await klingToken(env);
  const single = images.length === 1;
  const endpoint = single ? "/v1/videos/image2video" : "/v1/videos/multi-image2video";
  const payload: Record<string, unknown> = {
    model_name: env.KLING_MODEL,
    prompt,
    negative_prompt: negativePrompt,
    mode: env.KLING_MODE,
    duration: env.CLIP_SECONDS,
    aspect_ratio: aspectRatio,
  };
  if (single) payload.image = images[0];
  else payload.image_list = images.map((image) => ({ image }));

  const res = await fetch(env.KLING_API_BASE + endpoint, {
    method: "POST",
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });
  const data = (await res.json()) as { code: number; message?: string; data?: { task_id: string } };
  if (data.code !== 0 || !data.data?.task_id) throw new Error(`Kling: ${data.code} ${data.message}`);
  await env.KV.put(`kling-endpoint:${data.data.task_id}`, endpoint, { expirationTtl: 2 * 24 * 3600 });
  return data.data.task_id;
}

async function klingStatus(env: Env, taskId: string): Promise<{ status: string; videoUrl?: string }> {
  const endpoint = (await env.KV.get(`kling-endpoint:${taskId}`)) ?? "/v1/videos/multi-image2video";
  const res = await fetch(`${env.KLING_API_BASE}${endpoint}/${taskId}`, {
    headers: { Authorization: `Bearer ${await klingToken(env)}` },
  });
  const data = (await res.json()) as {
    code: number;
    data?: { task_status: string; task_result?: { videos?: { url: string }[] } };
  };
  if (data.code !== 0 || !data.data) throw new Error("Kling status error");
  return { status: data.data.task_status, videoUrl: data.data.task_result?.videos?.[0]?.url };
}

// MARK: - Files

async function signedFileURL(env: Env, origin: string, key: string): Promise<string> {
  const expires = Date.now() + DAY;
  const sig = await hmac(env.FILE_SIGNING_KEY, `${key}:${expires}`);
  return `${origin}/files/${key}?e=${expires}&s=${sig}`;
}

async function serveFile(key: string, url: URL, env: Env): Promise<Response> {
  const expires = Number(url.searchParams.get("e"));
  const sig = url.searchParams.get("s") ?? "";
  if (!expires || expires < Date.now() || sig !== (await hmac(env.FILE_SIGNING_KEY, `${key}:${expires}`))) {
    return new Response("Expired", { status: 403 });
  }
  const obj = await env.BUCKET.get(key);
  if (!obj) return new Response("Not found", { status: 404 });
  return new Response(obj.body, { headers: { "Content-Type": "video/mp4", "Cache-Control": "private, max-age=3600" } });
}

async function hmac(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(message));
  return [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function arrayBufferToBase64(buffer: ArrayBuffer): string {
  let binary = "";
  const bytes = new Uint8Array(buffer);
  for (let i = 0; i < bytes.length; i += 0x8000) binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
  return btoa(binary);
}

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), { status, headers: { "Content-Type": "application/json" } });
}
