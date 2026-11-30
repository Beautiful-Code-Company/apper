// Verifies StoreKit 2 signed transactions (JWS) without calling Apple:
// the signature must chain up to Apple Root CA - G3.

import { compactVerify, decodeProtectedHeader, importX509 } from "jose";
import { X509Certificate } from "@peculiar/x509";

// SHA-256 fingerprint of Apple Root CA - G3 (https://www.apple.com/certificateauthority/).
const APPLE_ROOT_G3_SHA256 = "63343abfb89a6a03ebb57e9b3f5fa7be7c4f5c756f3017b3a8c488c3653e9179";

export type AppleTransaction = {
  transactionId: string;
  originalTransactionId: string;
  productId: string;
  bundleId: string;
  expiresDate?: number;
  revocationDate?: number;
  offerType?: number;
  environment?: string;
};

export async function verifyAppleTransaction(jws: string, bundleId: string): Promise<AppleTransaction> {
  const header = decodeProtectedHeader(jws);
  const chain = (header.x5c ?? []) as string[];
  if (chain.length < 3 || header.alg !== "ES256") throw new Error("Bad chain");

  const certs = chain.map((c) => new X509Certificate(c));
  // Each certificate must be signed by the next, and be valid now.
  const now = new Date();
  for (let i = 0; i < certs.length; i++) {
    if (certs[i].notBefore > now || certs[i].notAfter < now) throw new Error("Expired certificate");
    const issuer = certs[Math.min(i + 1, certs.length - 1)];
    if (!(await certs[i].verify({ publicKey: issuer.publicKey, signatureOnly: true }))) throw new Error("Bad signature in chain");
  }
  const root = certs[certs.length - 1];
  const fingerprint = [...new Uint8Array(await root.getThumbprint("SHA-256"))]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
  if (fingerprint !== APPLE_ROOT_G3_SHA256) throw new Error("Not Apple");

  const leafPem = `-----BEGIN CERTIFICATE-----\n${chain[0]}\n-----END CERTIFICATE-----`;
  const key = await importX509(leafPem, "ES256");
  const { payload } = await compactVerify(jws, key);
  const tx = JSON.parse(new TextDecoder().decode(payload)) as AppleTransaction;
  if (tx.bundleId !== bundleId) throw new Error("Wrong app");
  return tx;
}
