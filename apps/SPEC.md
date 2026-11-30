# PawBop: byggespesifikasjon (app 4)

Versjon 1, 30.11.2026. Kommentarer og forklaringer på norsk. All tekst i appen, App Store og nettsiden er **kun engelsk**.

---

## Del 1: Kommentarer til ideen

### Kort dom
Ideen er god og treffer en kategori som selger godt akkurat nå (AI-video av kjæledyr som danser, går viralt på TikTok og Reels). Men den bryter med prosjektets grunnregel: denne appen **kan ikke kjøre lokalt på telefonen**. HD-video og sang med vokal krever skytjenester som koster penger per video. Det betyr løpende kostnader, en liten server, og noe oppfølging. Jeg anbefaler likevel å bygge den, fordi markedet betaler godt, men med tydelige grep som holder oppfølgingen nær null (se «Slik holder vi den nesten vedlikeholdsfri»).

### Hva konkurrentene har (App Store, US, nov. 2026)

| App | Funksjoner | Pris | Vurdering |
|---|---|---|---|
| DreamPets: AI Pet Dance Video | 20+ danser, «Together» (flere dyr i ett bilde), syngende/snakkende dyr, portretter, stickers, HD-lagring, første video gratis | $5.99/uke, $9.99/mnd, $29.99/år, livstid $59.99 | 4,6 (187) |
| Pawz AI: Pet Dance Video Maker | Last opp bilde, velg stil, trendende koreografi, «Dress Up», TikTok/Reels-formater | Abonnement $7.99–29.99 + kreditter ($29.99–99.99), 3 dagers prøve | 4,4 (118) |
| WigglePet | Snakke, synge, danse fra ett bilde, to dyr i én video, 9:16 uten vannmerke | Abonnement med månedlige kreditter + kredittpakker | 4,0 (149) |
| Cat Dance AI, Dancing Dogs, PetDance! m.fl. | Mange små kloner av samme konsept | Ukesabonnement er normen | Få vurderinger |

**Det som fungerer:** ett bilde inn, ferdig video ut på under ett minutt; ferdige maler i stedet for fritekst; vertikal 9:16 uten vannmerke; «hele gjengen i én video»; ukepris.

**Det folk klager på:** prøveperioden går tom etter én video, betalingsmur som føles som lureri («scam»), og at dyret ikke ligner («ikke min hund»). Ingen av dem lager egne fengende sanger; de bruker generisk musikk eller trender.

**Vår vinkel:** (1) originale, fengende sanger med vokal laget for appen, (2) opptil 3 dyr i samme video, (3) ærlig prising der du ser nøyaktig hvor mange videoer du får, (4) rolig, ryddig design (Kjerne) i en kategori full av rotete apper.

### «Chicken Banana»-sanger
Vi kan ikke bruke eksisterende sanger, navnet eller teksten. Det er opphavsrett, og Apple avviser apper som bruker musikk uten lisens. Løsningen er **egne sanger i samme stil**: kort, enkelt refreng med 2–4 ord som gjentas, 120–130 BPM, glad og tullete. Eksempler på egne titler: «Wiggle Wiggle Woof», «Snack Snack Dance», «Paws Up!», «Dig Dig Dig», «Meow Meow Bounce». Vi lager dem selv med en lisensiert musikk-AI og eier dem.

### AI-valg (anbefalt)

**Video: Kling 3.0 (Omni) via offisielt API**, med Veo 3.1 Fast (Google Vertex) som reserve.
- Kling tar flere referansebilder i én video, som trengs for «3 dyr samtidig» og for at ditt eget dyr skal ligne.
- 1080p uten lyd koster ca. **$0,11 per sekund**, altså ca. **$0,90 for en 8-sekunders video**. Vi trenger ikke modellens egen lyd, fordi musikken legges på i appen.
- Veo 3.1 Fast 1080p: ca. $0,12/s. Brukes hvis Kling er nede eller blir dyrere.
- Sora 2 sitt API er lagt ned (sept. 2026), så det er ikke et alternativ.
- Første uke i bygget: test 20 videoer med hver modell og velg den som gir best likhet og dans. Prisene endrer seg ofte.

**Musikk: ElevenLabs Eleven Music** (trent på lisensiert musikk, tillater kommersiell bruk på betalt plan).
- Vi lager **24 sanger én gang** før lansering (ca. $0,15 per minutt, totalt under $50) og legger dem **inne i appen**. Da koster musikken null per video, kvaliteten er jevn, og ingen brukertekst går inn i sangene (null moderering av sangtekster).
- Senere (v1.1): «Make your own song» der brukeren velger dyrenes navn i refrenget. Koster ca. $0,05 per sang.

**Server:** én liten mellomtjeneste (Cloudflare Workers + R2-lagring). Den holder API-nøklene hemmelig (de skal aldri ligge i appen), sjekker at brukeren har kjøpt via StoreKit, teller kreditter, og sletter opplastede bilder og videoer automatisk etter 24 timer. Kostnad: ca. $5/mnd.

### Oppdatering 30.11: Kling 4.0
Kling sine forhåndsbetalte pakker gjelder bare **Kling 4.0 og 4.0 Flash** (ikke 3.0). Bruker kjøpte prøvepakken: $9, 64 enheter, 30 dager, $0,14 per enhet. Kling 4.0 faktureres per sekund video.
- Anslag (fra offentlige prislister, må sjekkes mot Kling sin side): 4.0 i 1080p ca. $0,24/s, 4.0 Flash i 720p ca. $0,09/s.
- Et 5-sekunders klipp blir da ca. $1,20 (4.0, 1080p) eller ca. $0,47 (Flash, 720p). Et 8-sekunders 1080p-klipp ca. $1,90, altså dobbelt så dyrt som første anslag ($0,90).
- Testing: 5-sekunders klipp (appen looper dem). Vi sammenligner 4.0 og 4.0 Flash på 5–6 videoer hver.
- **Prisene i appen vurderes på nytt etter testen.** Blir 4.0 i 1080p valgt, må enten taket ned (f.eks. 4 videoer/uke) eller prisen opp. Flash 720p + oppskalering på telefonen holder dagens priser.

### Prismodell (anbefalt)

Hver video koster oss ca. $0,90. Apple tar 15 % (Small Business Program). Derfor må hver betalt plan ha et **tak på antall videoer**, ellers taper vi på ivrige brukere.

| Plan | Pris (US) | Inkludert | Vår maks kostnad | Netto etter Apple |
|---|---|---|---|---|
| Weekly | $6.99 | 5 videos / week | $4.50 | $5.94 |
| Yearly | $49.99 | 8 videos / month | $86 (hvis alle brukes) | $42.49 |
| Video pack (engangs) | $9.99 | 8 videos, never expire | $7.20 | $8.49 |

- Årsplan taper bare hvis kunden bruker alt hver måned. Erfaring fra slike apper er at de fleste lager få videoer etter første uke. Hvis tallene viser noe annet, senker vi taket til 6.
- Prøve: **3 dager gratis med 2 videoer** (tydelig skrevet på kjøpsskjermen). Bedre enn konkurrentene som gir én.
- Gratis uten kjøp: se inspirasjonsgalleriet, lage og forhåndsvise oppsett (dyr, sang, stil), og se ett stillbilde-forhåndsvisning av dyrene. Ingen video uten plan, fordi hver video koster oss penger.
- Ingen livstidskjøp med ubegrenset bruk. Det er umulig med kostnad per video.
- Alle kjøp skjer med Apples innebygde kjøp (StoreKit 2). Kreditter må selges som IAP etter Apples regel 3.1.1.

### Apple App Review: risiko og tiltak

| Regel | Risiko | Tiltak i appen |
|---|---|---|
| 5.1.2(i): deling av persondata med tredjeparts AI (ny regel fra nov. 2025) | Avvisning hvis bilder sendes til AI uten tydelig samtykke | Eget samtykkeark før første opplasting som navngir tjenesten («Your photo is sent to Kling AI to make the video. Deleted after 24 hours.»). Lenke til personvernside. |
| 1.2: brukerinnhold | Krav om filter og rapportering hvis brukere kan lage noe støtende | Ingen fri prompt i v1: synlige ferdige prompter med korte utfyllingsfelt (maks 20 tegn, filtrert på serveren, brukes bare som tekst på skilt og i video). Bilder sjekkes **på telefonen** med Apples Vision (finner katt/hund); bilder uten katt eller hund, eller med mennesker, avvises før opplasting. «Report» på hver video. |
| 4.3: spam / kopi | Kategorien er full av kloner | Egne sanger, flere dyr, eget design og egne innebygde karakterer gjør den tydelig annerledes. |
| 5.2: opphavsrett og varemerker | Musikk, kjente figurer, fotballklubber og logoer | Kun egne sanger; ingen kjente karakterer, klubber eller merkenavn. «Game day» bruker farger brukeren velger og generisk drakt. |
| 3.1.2: abonnement | Uklare vilkår | Pris, periode, antall videoer og «Cancel anytime» står rett over kjøpsknappen; lenker til vilkår og personvern. |
| Alder | Spørsmål om AI i aldersskjemaet | Svare ærlig: AI-generert innhold, ingen chat, bare korte utfyllingsfelt. Gir 4+ eller 9+. |

### Slik holder vi den nesten vedlikeholdsfri
- Faste, innebygde sanger og synlige prompter: brukeren fyller bare inn korte felt (lag, navn), maks 20 tegn.
- Server uten brukerkontoer: identitet = Apple-kjøpet. Ingen e-post, ingen passord, ingen innlogging.
- Automatisk sletting etter 24 timer: vi lagrer ikke kundenes bilder.
- Automatisk refusjon av kreditt hvis en video feiler, så kunden aldri trenger å skrive til oss.
- Bytte av AI-leverandør skjer på serveren, uten ny appversjon.
- Det som gjenstår av oppfølging: betale API-regningen (forhåndsbetalt saldo med varsel), og følge med på at leverandøren ikke endrer pris. Regn med 15 minutter i måneden.

### Navn
**PawBop** (App Store: «PawBop: AI Pet Dance», undertittel «Dancing cats & dogs with songs»). Kort, lett å si, sier «poter» og «bop» (dans til musikk). Ikke funnet i App Store ved søk 30.11. Reserver: «Bopaw», «Wigglepaws» (sjekkes før valg).

---

## Del 2: Byggespesifikasjon (for utvikling)

### Plattform
- iOS 17+, Swift/SwiftUI, StoreKit 2. Bundle: `com.beautifulcodecompany.pawbop`.
- Designsystem **Kjerne** (kopi av `designsystem/Kjerne/Sources/Kjerne/` i appens `Kjerne/`-mappe). `.kjerneTheme()` på roten. AccentColor = blekk. AppMark i Assets.
- Skrift: kun SF Pro (grotesk). Ingen punktmatrise-, mono- eller serif-skrift. Hvite kort på lys grå bakgrunn, `KSegmented` for valg.
- Dark mode: én bryter i Settings. Lyd i UI kun ved «ferdig video»; ellers lett vibrasjon.
- App-ikon etter Kjerne-reglene: svart flate, ett hvitt symbol (pote med to notelinjer), rød prikk på fast plass.

### Faner (3)
1. **Make** (start)
2. **Inspiration**
3. **History**

Settings åpnes fra tannhjul øverst til høyre på Make.

### Flyt: Make → Result → Edit → Share

**1. Make** (én skjerm, ovenfra og ned)
- **Pick your crew (up to 3)**: rutenett med 6 innebygde + «Your pet».
  - Cats: **Biscuit** (orange tabby), **Noir** (black cat), **Mochi** (fluffy white).
  - Dogs: **Waffles** (corgi), **Pepper** (pug), **Duke** (golden retriever).
  - **Your pet**: velg bilde fra Bilder eller ta bilde. Vision sjekker at det er katt/hund. Gi navn (valgfritt). Lagres lokalt som «My pets» for gjenbruk.
  - Valgte kort får rød prikk. Det fjerde valget blokkeres med kort melding «Up to 3 at a time».
- **Pick a move** (ferdige prompter, horisontal rad):
  Hip-hop bounce, Dorky shuffle, Dig dig dig, Moonwalk strut, Robot, Victory dance, Conga line, Sprinkler.
  Hver har en fast, testet prompt på serveren (dyr på bakbena, kult og klønete, hele kroppen synlig, studiolys eller enkel scene).
- **Pick a moment** (valgfritt, ferdige anledninger som gir rekvisitter, klær og scene; dette er hovedgrunnen til at folk deler):
  - **Game day / We won!**: dyrene i fotballdrakt i **farger brukeren velger** (2 farger), heier, hopper, én holder skjerf eller pokal. Variant «We won!» med skilt. Generisk drakt uten logo.
  - **Happy birthday**: én holder skilt med «HAPPY BIRTHDAY», én blåser i en partyfløyte, én har bursdagsbriller eller holder ballong. Konfetti. Navnet legges på som tekst i Edit (mer pålitelig enn å be AI-en skrive det).
  - Flere i v1: **Congrats** (eksamen/ny jobb), **Merry Christmas**, **Happy New Year**, **Friday mood**, **Get well soon**, **Love you** (Valentine).
  - Moment velger automatisk passende sang (f.eks. egen «Birthday Bop» og «Goal Goal Goal») og scene, men alt kan byttes.
  - Når moment er valgt, skjules «Pick a scene».
- **Your prompt** (synlig prompt-kort under valgene, alltid vist):
  - Viser hele prompten i vanlig språk, satt sammen av valgene, f.eks.: «Biscuit, Duke and Pepper in **[your team]** shirts, cheering and jumping because **[your team]** just won. Holding a sign: **WE WON!**»
  - Felt i hakeparentes er **utfyllingsfelt** (grå chip med teksten «add favorite team here», «add name here»). Trykk → kort tekstfelt, maks 20 tegn. Resten av prompten er låst, men endres når man bytter valg.
  - Liten «Copy prompt»-lenke, og ferdige prompter i Inspiration viser samme kort.
  - Utfyllingsfelt per moment: Game day = team; Birthday = name + age (valgfritt); Congrats = what for; Love you = name.
- **Slik håndteres et ekte klubbnavn** (f.eks. brukeren skriver «Liverpool»):
  - Navnet brukes bare som **tekst**: på skiltet og som tekstlinje i videoen, lagt på i appen. Det sendes aldri til AI-en som «lag Liverpool-drakt».
  - Serveren har en tabell over ca. 300 kjente klubber og landslag med farger. «Liverpool» blir til «red shirts with white details, plain, no logo, no crest». Ukjent lag: brukeren får velge 2 farger.
  - Prompten forbyr alltid logoer, merker og sponsortekst på drakten.
  - Teksten filtreres på serveren (blokkliste for banning, hat og personnavn på kjente personer) og kan maks være 20 tegn. Avvist tekst gir melding «Try a different word».
  - Dette er trygt fordi appen ikke viser eller lager klubbens logo eller offisielle drakt, og App Store-tekst og skjermbilder nevner aldri ekte klubber (der står «your team»).
  - **Ingen ekte klubber, logoer eller merkenavn** (Liverpool, Real Madrid osv. er varemerker; Apple avviser slikt etter regel 5.2, og klubbene kan kreve fjerning). Brukeren velger farger, ikke lag. Prompten forbyr logoer og tekst på drakten.
- **Pick a scene**: Studio, Backyard, Beach, Disco, Kitchen, Snow.
- **Pick a song**: liste med 24 innebygde sanger, 5-sekunders forhåndslytt. Viser tittel + tempo-merke (Chill / Bouncy / Hype).
- **Format**: `KSegmented`: Story 9:16 · Post 4:5 · Square 1:1 · Wide 16:9.
- Hovedknapp: **Make video** (viser «Uses 1 video» og hvor mange som er igjen).
- «Surprise me»-knapp (sekundær) velger tilfeldig trekk, scene og sang.

**2. Generating**
- Fremdriftsskjerm med dyrenes bilder og sangen som spiller. Tid: 30–90 sek.
- Kan lukkes; varsel (lokal varsling) når videoen er klar. Jobben fortsetter på serveren.
- Feiler den: kreditten gis tilbake automatisk, melding «Something went wrong. Your video credit was returned.» (sentrert `.alert`).

**3. Result**
- Videoen spilles i loop med sangen. Lagres straks i History.
- Knapper: **Share** (hoved), **Edit**, **Make again** (samme oppsett, ny variant).
- Små lenker: «Report» og «Delete».

**4. Edit** (alt skjer på telefonen med AVFoundation, ingen ny AI-kostnad)
- **Song**: bytt sang (tilpasses lengden).
- **Trim**: start/slutt.
- **Loop**: 1×, 2×, 3× (lager 8, 16 eller 24 sek).
- **Speed**: 0.75× / 1× / 1.25×.
- **Text**: én kort tekstlinje (SF Pro, hvit med svak bakgrunn), plassering øverst/nederst.
- **Format**: bytt mellom 9:16 / 4:5 / 1:1 / 16:9 (beskjæring med uskarp bakgrunn ved behov).
- **Beat snap**: på som standard; justerer videostart til første taktslag.

**5. Share**
- Formater: Story (1080×1920), Post (1080×1350), Square (1080×1080), Wide (1920×1080), og **GIF** (uten lyd, 480 px).
- Knapper: Save to Photos, Instagram, TikTok, Messages, More (systemets delingsark).
- Lite «PawBop»-merke nederst i hjørnet, kan slås av i Settings.
- Metadata merker filen som AI-generert.

### Stilreferanser (Pinterest, 30.11, gjennomgått)
Bruker delte 15 pins. Fellestrekk vi tar med (bare stil og stemning, aldri en bestemt figur eller video):
- **Fotoekte dyr, ikke tegnefilm/3D.** Ekte raser (oransje tabby, tuxedo, siameser, tabby, hvit, corgi-blanding).
- **Står oppreist på bakbena**, hele kroppen synlig, vendt mot kamera, ofte 2–5 dyr **på rad i formasjon**.
- **Alvorlige, tørre ansikter mens de gjør noe tullete**: kult og klønete samtidig.
- **Vanlige hjem**: stue med tregulv, bad med glassdusj, sofa, kjøkken. Mykt dagslys, ser ut som en ekte mobilvideo, vertikal 9:16.
- **Små morsomme rekvisitter**: solbriller og gullkjede, hettegensere, luer, dusjhetter og tøfler, partyhatter/parykker, bursdagskake, telefon/selfie.
- **Hverdagsøyeblikk** som delbare situasjoner: bursdag, «Friday mood», selfie med gjengen.

Endret i appen og serveren etter dette:
- Ny valgrad **Pick a look**: As they are, Sunglasses & chain, Hoodies, Beanies, Shower caps, Party hats.
- Nye scener **Living room** (standard) og **Bathroom**; nye trekk **Line-up** og **Selfie**.
- Stilteksten i server-prompten sier nå: fotoekte, oppreist, tørre ansikter, ekte hjem, mobilvideo-look, ingen tekst eller logoer.
- De 6 innebygde karakterbildene lages fotoekte i samme stil.

Bevisst ikke med: logoer og merkenavn (noen pins er reklame for dusjdører med logo på klær), og koreografi kopiert fra kjente sanger/filmer.

### Inspiration
- Rutenett med 24–40 ferdige videoer (laget av oss før lansering, ligger på server/CDN, lastes ned ved første visning og caches).
- Oversikt: rutenett i 2 kolonner med **5-sekunders videoeksempler** (9:16) som spiller av av seg selv i loop, uten lyd. Ingen stillbilder. Under hver video: kort tittel (f.eks. «We won!») og lenken **See prompt**.
- Trykk på videoen: spilles i fullskjerm med lyd.
- **See prompt** åpner et ark med:
  - videoen øverst med lyd,
  - hele prompten i samme «Your prompt»-kort som i Make, med utfyllingsfelt (f.eks. «add favorite team here»),
  - valgene som chips: dyr, moment/trekk, scene, sang, format. Alt kan endres rett i arket (bytte dyr til egne, fylle inn lag, bytte sang),
  - hovedknapp **Use this prompt**: åpner Make med alt ferdig utfylt, klar til «Make video». Sekundær: «Copy prompt».
- Det brukeren endret i arket følger med til Make.
- Filter: `KSegmented` All · Cats · Dogs · Moments.
- Galleriet bygges rundt delbare øyeblikk, minst 4 videoer per moment: tre katter i rød/hvit drakt som jubler for seier, hund med «HAPPY BIRTHDAY»-skilt mens katten blåser i fløyte og den tredje holder ballong, julegenser-konga, «Friday mood» i solbriller osv.

### History
- Alle egne videoer, nyeste først, lagret **lokalt** på telefonen (SwiftData + filer i appens mappe).
- Trykk → Result. Sveip for å slette. Ingen sky-synk i v1.

### Settings
- Plan og gjenstående videoer, Restore purchases, Manage subscription.
- My pets (rediger/slett lagrede dyr).
- Dark mode (bryter), Watermark (bryter), Notifications.
- Privacy, Terms, Support (lenker til nettsiden). Ingen e-post i appen.

### Kjøpsskjerm (Kjerne-standard)
`KScreenHeader` (AppMark, ● PRO, «Make your pets dance», «Original songs. Up to 3 pets.»), `KFeatureList` (HD 1080p videos · 24 original songs · Up to 3 pets together · All formats, no watermark), `KPlanOption` for Weekly / Yearly / Video pack, `.kPrimary` «Start free trial», `.kFinePrint()` med pris, periode, antall videoer og «Cancel anytime», `.kQuiet`-lenker Restore · Terms · Privacy.

Vises: ved første «Make video» uten plan, og fra Settings. Aldri som sperre ved oppstart.

### Samtykke (før første opplasting)
Ark med: hva som sendes (bildene av dyrene + valgt oppsett), til hvem (navngitt AI-leverandør), hvor lenge (slettes etter 24 timer), at vi ikke trener på det, og knapper **Agree and continue** / **Not now**. Innebygde dyr kan brukes uten opplasting av egne bilder, men selve videoen lages fortsatt i skyen.

### Server (Cloudflare Worker)
- `POST /jobs`: tar imot signert StoreKit-transaksjon + App Attest, bilder (maks 3, komprimert til 1024 px JPEG på telefonen, EXIF fjernet), `moveId`, `sceneId`, `format`. Trekker 1 kreditt. Bygger prompt fra faste maler. Sender til Kling (reserve: Veo).
- `GET /jobs/{id}`: status og nedlastingslenke (signert, gyldig 24 t).
- Kredittregnskap per Apple `originalTransactionId` (ingen konto). App Store Server Notifications v2 for fornyelser og refusjoner.
- Automatisk sletting i R2 etter 24 t. Tak: maks 20 videoer per bruker per døgn (misbruksvern). Daglig kostnadstak med varsel.
- Videoen leveres **uten lyd**; appen legger på sang lokalt.

### Ytelse og kvalitet
- Mål: 1080p, 8 sek, 24–30 fps. Ferdig på under 90 sek i 9 av 10 tilfeller.
- Likhet: «Your pet» bruker opptil 2 bilder per dyr hvis brukeren legger inn flere (bedre likhet, motvirker «ikke min hund»-klagen).
- Promptmal (eksempel, «Dorky shuffle»): «{pets} standing upright on hind legs, dancing a goofy side-to-side shuffle with confident cool attitude, full body visible, bouncy rhythm around 124 bpm, {scene}, cinematic lighting, sharp detail, no text».

### App Store
- Navn: **PawBop: AI Pet Dance**. Undertittel: **Dancing cats & dogs with songs**.
- Kategori: Photo & Video (sekundær: Entertainment).
- Ikke tilgjengelig i Kina (AI-krav), som Local Scan.
- Skjermbilder (1206×2622), samme stil som Local Scan: merke-pille øverst («with AI»), tagg med rød prikk, stor tittel, kort tekst, skjerm i telefon. Historie: 1 Pick your crew · 2 Pick a move & song · 3 Your pets dance · 4 Edit & share any format · 5 Inspiration.
- Nettside: `/pawbop/` med `privacy.html` og `support.html` (må navngi AI-leverandørene og 24-timers sletting).

### Ikke med i v1 (bevisst, for å holde det enkelt)
Helt fri prompt (bare utfyllingsfelt), egne sangtekster, mennesker i video, lengre videoer enn 24 sek, sky-synk, Android.

### Byggerekkefølge
1. Testuke: 20 testvideoer med Kling og Veo, velg modell. Lage de 24 sangene og 6 karakterbildene.
2. Server (jobber, kreditter, sletting).
3. App: Make → Generating → Result → Share.
4. Edit, Inspiration, History, Settings.
5. Kjøp, samtykke, Vision-sjekk, Report.
6. Lage inspirasjonsvideoer, skjermbilder, nettsideside, sende til App Review.

### Det brukeren må gjøre
- Opprette konto og betale forhåndssaldo hos Kling (eller Google Cloud for Veo) og ElevenLabs. Ca. $100 til testing og første måned.
- Opprette Cloudflare-konto (gratis/$5).
- Som før: opprette app-oppføring, App Privacy og trykke Submit.

### Kilder
- [DreamPets i App Store](https://apps.apple.com/us/app/dreampets-ai-pet-dance-video/id6452589302)
- [Pawz AI i App Store](https://apps.apple.com/us/app/pawz-ai-pet-dance-video-maker/id6758650359)
- [WigglePet sammenligning](https://wigglepet.app/best-ai-pet-video-app-iphone-android)
- [AI-video API-priser 2026 (devtk)](https://devtk.ai/en/blog/ai-video-generation-pricing-2026/)
- [AI Video Costs](https://aivideocosts.fyi/)
- [Eleven Music API](https://elevenlabs.io/eleven-music-api)
- [Musikk-API sammenligning](https://aimusicapi.ai/en/blog/ai-music-generation-api-comparison)
- [Apple: oppdaterte App Review-regler (AI-data)](https://developer.apple.com/news/?id=ey6d8onl)
- [TechCrunch om regel 5.1.2(i)](https://techcrunch.com/2025/11/13/apples-new-app-review-guidelines-clamp-down-on-apps-sharing-personal-data-with-third-party-ai)
