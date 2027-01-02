# OK, done – webbapp för familjens listor

Delade listor (en sorts lista: varje rad avgör själv om den är mat, något annat att köpa eller att göra) som funkar i mobilen som en vanlig app via "Lägg till på hemskärmen".
Ingen behöver installera något eller ha ett konto: man går med via en inbjudningslänk.

## Så här sätter du upp den (en gång, cirka 15 minuter)

### 1. Databasen (Supabase, gratis)
1. Gå till https://supabase.com och välj **Start your project**. Logga in med ditt GitHub-konto.
2. **New project**: namn `okdone`, region **North EU (Stockholm)**. Låt den skapa ett databaslösenord och spara det någonstans (det behövs sällan). Rutan "Grant API access to new tables automatically" spelar ingen roll: schema.sql ger rättigheterna själv, så det går bra både ibockad och urbockad.
3. När projektet är klart: **SQL Editor** › **New query**. Klistra in hela innehållet i `supabase/schema.sql` och tryck **Run**. Det ska stå "Success".
4. **Authentication** › **Sign In / Providers**: slå på **Allow anonymous sign-ins** och spara. (Det är så familjen slipper skapa konton.)
5. Tryck på **Connect** högst upp (eller **Project Settings › API Keys**) och kopiera **Project URL** och den publika nyckeln (**publishable** eller **anon**). Skicka båda till Claude i tråden. De är gjorda för att synas i appen, så de är okej att dela. Den hemliga nyckeln (secret/service_role) ska du däremot aldrig skicka.

### 2. AI-sortering av okända saker (valfritt, kostar några kronor)
Utan detta sorteras allt med appens egen ordlista, och det som den inte känner igen hamnar under Övrigt.
1. Gå till https://platform.claude.com, skapa ett konto, lägg in 5 dollar under **Billing** och skapa en nyckel under **API keys**.
2. I Supabase: **Edge Functions** › **Secrets** › lägg till namnet `ANTHROPIC_API_KEY` med nyckeln som värde. Skicka inte nyckeln till någon, inte heller till Claude.
3. **Edge Functions** › **Deploy a new function** › **Via Editor**. Döp den till `sortera`, ersätt koden med innehållet i `supabase/functions/sortera/index.ts` och tryck **Deploy**.

En sortering kostar under en krona per tio okända saker. Det appen har lärt sig sparas, så samma sak frågas aldrig två gånger.

### 2b. Recept från länk (valfritt, använder samma nyckel)
Med detta kan du klistra in en receptlänk i menyn och få rättens varor direkt. Nyckeln från steg 2 räcker, så det behövs ingen ny.
1. I Supabase: **Edge Functions** › **Deploy a new function** › **Via Editor**.
2. Döp den till `recept` (exakt så, med små bokstäver).
3. Ta bort koden som står där, klistra in hela innehållet i `supabase/functions/recept/index.ts` och tryck **Deploy**.

Klart. Ett recept kostar ungefär en krona. Sidor som kräver inloggning går inte att läsa, och då kan du klistra in receptets text i stället.

### 2c. Kostnader och kvitton
1. **SQL Editor** › **New query**: klistra in `supabase/2027-01-01-kostnader.sql` och tryck **Run**. Svaret ska vara KLART. Fliken Kostnader syns i appen först efter det.
2. **Edge Functions** › **Deploy a new function** › **Via Editor**. Döp den till `kvitto`, ersätt koden med innehållet i `supabase/functions/kvitto/index.ts` och tryck **Deploy**. Utan den går det att lägga in kostnader och läsa av PDF-kvitton, men inte foton. Nyckeln från steg 2 räcker. Stäng av **Verify JWT** för funktionen, som för `recept`. Funktionen kontrollerar själv att den som frågar är inloggad och med i ett hushåll.

### 2d. Dela med kompisar utanför familjen
**SQL Editor** › **New query**: klistra in `supabase/2027-01-01-dela-utanfor-familjen.sql` och tryck **Run**. Svaret ska vara KLART. Knappen "Bjud in någon utanför familjen" syns i appen först efter det. Personen får en egen familj och ser bara de listor, kostnadsgrupper och tillfällen i Meny som delas.

### 2e. Gå med i en annan familj
**SQL Editor** › **New query**: klistra in `supabase/2027-01-02-byt-familj.sql` och tryck **Run**. Svaret ska vara KLART. Den som redan har egna listor kan då öppna en familjs länk och välja Gå med. De egna listorna följer med.

Valutakurser hämtas från api.frankfurter.dev (Europeiska centralbanken, utan nyckel).

### 3. Publicering
Appen ligger på GitHub Pages. Varje ändring som Claude skickar till GitHub är ute i appen inom en minut eller två.

## Använda appen
- Första gången: skriv ditt namn. Då skapas era gemensamma listor.
- **Mer › Personer** visar familjen, som man kan ge ett eget namn, och Andra som man delar enstaka listor med. Båda har en egen knapp för att bjuda in.
- Den som öppnar länken skriver sitt namn och är med. På iPhone: öppna länken i Safari, tryck på Dela och välj **Lägg till på hemskärmen**.
- **Meny**: lägg in rätter och varor per rätt (eller tryck ✨ Föreslå varor) och skicka allt till en inköpslista. Samma vara från flera rätter läggs ihop.
- **Butiker** på startsidan visar allt som ska köpas i en butik från alla listor, med listornas namn som rubriker.

## Filer
- `index.html` – hela appen utom Kostnader
- `kostnader.js` – fliken Kostnader
- `vendor/pdf/` – pdf.js, läser kvitton som är PDF (hämtas först när det behövs)
- `config.js` – adress och publik nyckel till databasen
- `supabase/schema.sql` – tabeller och behörigheter
- `supabase/functions/sortera/index.ts` – AI-sorteringen (körs på servern)
- `supabase/functions/recept/index.ts` – läser recept från länkar (körs på servern)
- `supabase/functions/kvitto/index.ts` – läser av kvitton (körs på servern)
- `manifest.webmanifest`, `sw.js`, `icons/` – det som gör den till en hemskärmsapp
