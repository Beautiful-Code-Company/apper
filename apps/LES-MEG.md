# PawBop: byggeplan og status

Sist oppdatert 30.11.2026.

## Hva som ligger her

| Mappe | Innhold |
|---|---|
| `SPEC.md` | Spesifikasjonen (marked, pris, Apple-regler, skjermer) |
| `PawBop/` | iOS-appen (Swift/SwiftUI, Kjerne, iOS 17+). Åpne `PawBop.xcodeproj` |
| `server/` | Cloudflare Worker (TypeScript): kjøp, videotelling, Kling, sletting etter 24 t |

## Status

**Ferdig i første versjon (testmodus):**
- Make: velg opptil 3 dyr (6 innebygde + egne fra bilde/kamera), moment, trekk, scene, sang (med forhåndslytt), format, synlig prompt med utfyllingsfelt og lagfarger, «Surprise me».
- Katt/hund-sjekk på telefonen (Apple Vision): avviser bilder uten katt/hund eller med mennesker.
- Samtykke-ark før første video (Apple 5.1.2(i)).
- Generating → Result (spill, Share, Edit, Make again, Report, Delete).
- Edit på telefonen: sang, start på takten, trim, loop 1–3×, fart, tekstlinje, format, PawBop-merke.
- Share: Story, Post, Square, Wide, GIF; lagre i Bilder eller del.
- Inspiration: 16 eksempler som 5-sekunders videoer i loop uten lyd, See prompt → endre → Use this prompt.
- History (kun på telefonen), Settings (plan, mine dyr, mørk modus, merke, personvern).
- Kjøp: Weekly ($6.99, 5/uke, 3 dager gratis med 2 videoer), Yearly ($49.99, 8/mnd), Video pack ($9.99, 8 videoer).
- App-ikon (pote, Kjerne-stil).

**Testmodus:** Så lenge `AppConfig.serverURL` er tom, lager appen enkle plassholder-videoer på telefonen (dyrene som runde bilder som hopper i takt), og du har 50 gratis testvideoer. Sangene er midlertidige instrumentale løkker med samme navn som de ekte.

**Gjenstår:**
1. Kontoer (bruker): Cloudflare, Kling AI (API), ElevenLabs.
2. Server ut på Cloudflare (Claude, via Macen).
3. 6 karakterbilder + 24 sanger med vokal (Claude, via API).
4. Testuke: 20 videoer, velge modell (Kling / Veo).
5. Ekte inspirasjonsvideoer, App Store-tekst, skjermbilder, nettside `/pawbop/`.

## Oppsett av kontoene (det eneste du må gjøre selv)

1. **Cloudflare**: lag gratis konto på cloudflare.com. Velg Workers Paid ($5/mnd) når vi går live.
2. **Kling AI**: lag konto på klingai.com → API → kjøp en startpakke med kreditt. Lag en API-nøkkel (Access Key + Secret Key).
3. **ElevenLabs**: lag konto, velg en plan som tillater kommersiell bruk av musikk (Creator eller høyere), lag API-nøkkel.

Si fra når de finnes. Nøklene skal **aldri** limes inn i chatten. Jeg åpner Terminal på Macen, og du limer dem inn der når den spør.

## Slik legges serveren ut (Claude gjør dette via Macen)

```
cd server
npm install
npx wrangler login                       # åpner nettleser, du logger inn i Cloudflare
npx wrangler kv namespace create KV      # id settes inn i wrangler.toml
npx wrangler r2 bucket create pawbop-media
npx wrangler secret put KLING_ACCESS_KEY # du limer inn nøkkelen
npx wrangler secret put KLING_SECRET_KEY
npx wrangler secret put FILE_SIGNING_KEY # tilfeldig lang tekst
npx wrangler deploy
```

Deretter: last opp karakterbildene til `refs/<id>.jpg` i R2, sett `serverURL` i `AppConfig.swift` til Worker-adressen, og bygg appen på nytt.

Før lansering: sjekk at `APPLE_ROOT_G3_SHA256` i `server/src/apple.ts` stemmer med Apples rotsertifikat (`shasum -a 256 AppleRootCA-G3.cer`).

## Viktige valg i koden

- API-nøkler finnes bare på serveren.
- Ekte klubbnavn sendes aldri til AI-en. Serveren gjør navnet om til farger (`server/src/catalog.ts`, `knownTeams`), og appen skriver navnet som tekst på videoen.
- Bilder og videoer slettes fra serveren etter 24 timer (cron hver time).
- Feilet video gir kreditten tilbake automatisk.
- Tak: 20 videoer per bruker per døgn og 300 totalt per døgn (kostnadsvern).
- Kjerne-kopien i appen bruker bare SF Pro (mono er byttet ut, etter din regel).
