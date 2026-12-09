# Fagkart-formatet, versjon 1

Formatet og verktøyene bygger på Fagkart av Torodd F. Ottestad (lektorodd/fagkart, MIT-lisens). Feltnavnene
(`klynge`, `nodar`, `namn`, `omgrep`, `doeme`, `byggjer_paa` osv.) er nynorsk fordi formatet kommer fra lektorodd/fagkart.
De er en del av dataformatet og endres ikke, selv om all tekst i kartet og dokumentasjonen er på bokmål.

Dette dokumentet er kontrakten. Skjemaene (`schema/`), byggeskriptet, lint, visningen
og Faglogg følger det. Endrer du noe her, må alt annet følge med.

## Kildeformat (det vi skriver)

Ett kart = én mappe: `kart/<KODE>/`. Mappenavnet er **kartkoden**. Den er ofte lik læreplankoden (`laereplan` i `meta.yaml`), men trenger ikke være det (S1 og S2 deler `MAT04-02`).

```
kart/S2/
  meta.yaml          læreplan, kjerneelementer, kompetansemål
  forkunnskap.yaml   noder eleven skal ha med seg inn i faget
  <klynge>.yaml      én fil per klynge av kompetansemål
  loeyper.yaml       valgfri: løyper satt av læreren (ikke en klyngefil)
  endringar.yaml     valgfri: versjonsloggen (se § Endringer)
```

### meta.yaml

```yaml
laereplan: MAT04-02
namn: Matematikk S2
versjon: "2026.3"            # kartversjon, økes når noder endres
kjelde: https://www.udir.no/lk20/MAT04-02
maalform: nb                 # valgfri: nb eller nn (uten feltet: nn); styrer ordlisten i lint
stil: jordens-puls           # valgfri: utseendet til visningen (uten feltet: standardutseendet)
forkunnskapsfag: [1P-S1, 1T-S1]   # hvilke fag (eller veier) elevene kan komme fra
kjerneelement:
  - id: utforsking
    namn: Utforsking og problemløsning
kompetansemaal:
  - id: km07                 # km01, km02 … i læreplanens rekkefølge
    tekst: "forstå begrepene forventningsverdi, varians og standardavvik, og …"   # ORDRETT fra kjelder/
    verb: [forstå, bruke, tolke]
    klynge: stokastikk
    udir_kode: null          # Udirs KM-kode når den er kjent
```

ID-ene for kjerneelementene: `utforsking`, `modellering`, `resonnering`,
`representasjon`, `abstraksjon`.

**Stil.** Det valgfrie feltet `stil` (en slug) gir kartet et eget utseende, slik at ett kart kan ligne læreboken det hører til,
mens de andre kartene i repoet beholder standardutseendet. Visningen setter `data-stil="<stil>"` på `<html>`, og
`viewer/src/style.css` har farger og fonter for hver stil, i lys og mørk modus. Stilene visningen kjenner:

| `stil` | Utseende |
|---|---|
| `jordens-puls` | Læreboken *Jordens puls*, 2. utgave: hvit bakgrunn i lys modus og midnattsblå (`#10283F`) i mørk modus, havblå overskrifter og lenker, varmt sjøskum som tekst i mørk modus, Source Serif 4 i forklaringene og Source Sans 3 ellers (begge selvhostet i siden) |

En stil visningen ikke kjenner, gir en advarsel i lint, og kartet vises med standardutseendet.

### Klyngefil og forkunnskap.yaml

```yaml
klynge: stokastikk
namn: Stokastiske variabler og fordelinger
farge: "#3E8A5E"                   # valgfri: fargen til temaet (hex, #RRGGBB, i anførselstegn)
nodar:
  - id: varians                    # slug: a–z, 0–9, bindestrek. ALDRI endre.
    type: omgrep                   # omgrep | prosedyre | forklaring | representasjon
    namn: Varians
    km: [km07]                     # kompetansemålene noden hører til
    kjerneelement: [abstraksjon]
    verbnivaa: forklare            # kjenne_til | bruke | forklare | vurdere
    tekst_laerar: "…"              # faglig presis, kan bruke fagspråk
    tekst_elev: "…"                # kort, enkel, direkte til eleven
    doeme: "…"
    misoppfatning: "…"
    berre_laerar: []               # felt som ikke skal med i elevversjonen
    byggjer_paa: [forventningsverdi]
    brukar: []
    doeme_paa: []
    forvekslast_med: [gjennomsnitt-standardavvik-data]
    representerast_som: []
    pos: {x: 420, y: 180}          # valgfri, lagret posisjon
    utgaatt: false                 # valgfri
```

**Farge.** Uten `farge` velger visningen fargen til temaet fra sin egen palett, ut fra temaets ID. Med `farge` brukes den fargen
overalt der temafargen vises: temaboksen, området i Kart og Detalj, temavisningen, merket for temaet i nodekortet og plakaten.
Fargen skrives slik den er i lys modus. I mørk modus blander visningen den med tekstfargen (75 % farge), slik at den synes mot
den mørke bakgrunnen. Teksten står aldri direkte på fargen, bare på en lys (eller mørk) blanding av den, så også farger med svak
kontrast kan brukes. Forkunnskapene er alltid grå, også om `forkunnskap.yaml` har `farge`. To temaer med samme farge gir en advarsel i lint.

En **forkunnskapsnode** har feltet `forkunnskap` og ligger normalt i
`forkunnskap.yaml`:

```yaml
  - id: derivasjon-s1
    type: omgrep
    namn: Den deriverte og derivasjonsregler for polynomer
    forkunnskap: {1P-S1: ja, 1T-S1: ja}  # ja | delvis | nei, for hvert forkunnskapsfag
    tekst_laerar: "…"
    tekst_elev: "…"
```

Verdiene gjelder det eleven har møtt *før faget starter, grunnskolen medregnet*:
`ja` = dekket, `delvis` = bare noe av det eller svakt, `nei` = hull. `nei` er lov og
viktig: det markerer for eksempel noe 1T har og 1P mangler.

**Veier i stedet for fag.** Når alle elevene har samme fag rett før (S2 bygger alltid på
S1), men kommer dit på ulike veier, er forkunnskapsfagene veier: `forkunnskapsfag: [1P-S1, 1T-S1]`.
Verdien gjelder da alt eleven har møtt på den veien. Visningen viser bindestreken som en pil
(«1T → S1»). Kildene for vurderingen er læreplanene i `kjelder/`.

Det valgfrie feltet `sist_sett` sier hvor stoffet sist var tema, for eksempel `"9. trinn"` eller
`"1T"`. Det fanger opp at noe er «ja», men lenge siden.

### Forkjennskap (noder i faget som noen elever har møtt før)

En node i faget (uten `forkunnskap`) kan ha `forkjennskap` med de samme verdiene:

```yaml
  - id: derivert
    km: [km09]
    forkjennskap: {1P: nei, 1T: ja}   # repetisjon for 1T, nytt for 1P
```

Det er her skillet mellom 1P- og 1T-elever blir synlig for stoff som faget selv
underviser. `forkunnskap` = faget forutsetter det. `forkjennskap` = faget underviser det,
men noen har det fra før.

### Matematikk i tekst: LaTeX

All matematikk i `namn`, `tekst_laerar`, `tekst_elev`, `doeme` og `misoppfatning` er LaTeX:
`$…$` i linjen og `$$…$$` som egen blokk. Visningen tegner den med KaTeX. Kvasimatte (², √, ≤, ·, x̄ …) utenfor
`$` er en lint-feil. Kjemiske formler (CO₂, CH₄) og enheter som m² og km³ er unntatt. Kode og kommandoer i regneark og
GeoGebra står i `` `…` ``.

| Skriv | Ikke |
|---|---|
| `$0{,}05$` (desimalkomma) | `$0,05$` (gir mellomrom), `0,05·x` |
| `$10\,000$` (tusenskille) | `10 000` inni en formel |
| `$a \cdot b$` | `a·b`, `a*b` |
| `$\bar{x}$`, `$\hat{p}$`, `$\mu$`, `$\sigma$` | `x̄`, `p̂`, `μ`, `σ` |
| `$x^2$`, `$a_n$`, `$\sqrt{x}$` | `x²`, `aₙ`, `√x` |
| `$\le$`, `$\ge$`, `$\approx$`, `$\neq$` | `≤`, `≥`, `≈`, `≠` |
| `$f'(x)$`, `$\int_a^b f(x)\,dx$`, `$\sum_{i=1}^{n} x_i$` | `f′(x)`, `∫`, `Σ` |
| `$N(\mu;\sigma)$`, `$P(A \mid B)$` | |
| `$5$ kr`, `$12\,\%$` i en formel, «12 %» i vanlig prosa | |

Rene tall i prosa («30 elever», «2026») trenger ikke `$`. Alt med variabler, operasjoner,
formler eller symboler skal stå i `$`.

**YAML:** Bruk blokkskalarer (`>-`) eller enkle anførselstegn for felt med LaTeX. Doble
anførselstegn tolker `\` som escape og ødelegger LaTeX.

### Nivå

Valgfritt felt `nivaa: 1 | 2`. Nivå 1 er kjernen, begreper og regler som skal synes på
oversiktskartet, typisk 40–60 noder per fag. Nivå 2 er utdyping (forklaringer,
representasjoner, delprosedyrer) og vises først når en zoomer inn. Uten feltet = 2.

Bygget lager `oversiktskantar`: `byggjer_paa` mellom nivå 1-noder, trukket sammen gjennom
skjulte nivå 2-noder og transitivt redusert, pluss `forvekslast_med` mellom nivå 1-noder.

### Kanter

Kantene står i noden de går *fra*:

| Felt | Betydning | Retning |
|---|---|---|
| `byggjer_paa` | denne noden forutsetter målnoden | fra → forutsetning |
| `brukar` | en prosedyre bruker et begrep | prosedyre → begrep |
| `doeme_paa` | denne er et eksempel på eller et spesialtilfelle av målnoden | eksempel → generelt |
| `forvekslast_med` | blandes ofte sammen, symmetrisk | skriv den én gang |
| `representerast_som` | begrep vist som representasjon | begrep → representasjon |

`dekkjer`-kanter til kompetansemål lages automatisk fra `km`.

### Løyper (loeyper.yaml)

Filen er valgfri og heter alltid `loeyper.yaml`. Den er ikke en klyngefil: lasteren leser den for seg,
og den har ikke `klynge` eller `nodar` på toppnivå. En løype er en ordnet liste med noder som læreren mener
det lønner seg å ta i denne rekkefølgen, for eksempel før eksamen.

```yaml
loeyper:
  - id: repetisjon-eksamen          # slug som node-ID-ene; unik i kartet
    namn: Repetisjon til eksamen
    skildring: Kjernen i faget i den rekkefølgen det lønner seg å ta den igjen.   # valgfri
    maalgruppe: [1P-S1, 1T-S1]      # valgfri; verdier fra forkunnskapsfag i meta.yaml
    nodar: [forventningsverdi, varians, standardavvik]   # ordnet; node-ID-er fra kartet, uten prefiks
```

En løype peker bare på noder i faget (og forkunnskapsnoder), ikke på kompetansemål.

### Endringer (endringar.yaml)

Versjonsloggen til kartet: én kort linje per versjon, skrevet for hånd, nyeste versjon først. Filen ligger i kartmappen
(`kart/<KODE>/endringar.yaml`) og er valgfri. Listen over hva som er nytt, endret og slettet, skrives ikke for hånd:
`scripts/endringar.py` regner den ut fra to bygg (se § Byggformat).

```yaml
endringar:
  - versjon: "2026.2"
    dato: 2026-10-29
    samandrag: Forkunnskapen er delt i veiene 1P → S1 og 1T → S1, og kartet er sjekket mot NDLA og læreboken.
    etter_innspel: 3        # valgfritt: antall innspill (kommentarer) som er behandlet i denne versjonen
  - versjon: "2026.1"
    dato: 2026-10-18
    samandrag: Første versjon av kartet.
```

- `versjon` (tekst), `dato` (`ÅÅÅÅ-MM-DD`, som YAML-dato eller tekst) og `samandrag` (én til to setninger, LaTeX som ellers) er påkrevd.
- `etter_innspel`: valgfritt heltall (0 eller mer).
- Den øverste versjonen skal være lik `versjon` i `meta.yaml`. Ny versjon: legg inn en ny post øverst og endre `meta.yaml` i samme commit.
- Release-commiten får git-taggen `<KODE>-<versjon>` (`S2-2026.2`). Fra taggen henter neste versjon
  det forrige bygget som den sammenlignes med.

## Byggformat (det vi leser)

`python3 scripts/bygg.py` lager `dist/<KODE>.json`:

```json
{
  "format": "fagkart/1",
  "kode": "S2",
  "laereplan": "MAT04-02",
  "stil": "jordens-puls",
  "namn": "Matematikk S2",
  "versjon": "2026.3",
  "forkunnskapsfag": ["1P-S1", "1T-S1"],
  "kjerneelement": [{"id": "utforsking", "namn": "…"}],
  "klyngjer": [{"id": "stokastikk", "namn": "Stokastiske variabler og fordelinger", "farge": "#3E8A5E"}],
  "nodar": [
    {"id": "S2/km07", "type": "kompetansemaal", "namn": "km07", "tekst": "…", "verb": ["…"], "klynge": "stokastikk"},
    {"id": "S2/varians", "type": "omgrep", "namn": "Varians", "klynge": "stokastikk", "km": ["S2/km07"], "…": "…"}
  ],
  "kantar": [
    {"fra": "S2/varians", "til": "S2/forventningsverdi", "type": "byggjer_paa"},
    {"fra": "S2/varians", "til": "S2/km07", "type": "dekkjer"}
  ]
}
```

`kode` er **kartkoden**: mappenavnet under `kart/` og filnavnet `dist/<KODE>.json`. Den kan være ulik `laereplan`, fordi
én læreplankode kan ha flere kart (S1 og S2 har begge `laereplan: MAT04-02`). Alle node-ID-er i bygget har
prefikset `<KODE>/` (kartkoden, ikke læreplankoden). Visningen, layoutfilen og overleggene identifiserer kartet med `kode`.
`kode` er valgfritt ved lesing: bygde filer fra før feltet kom, mangler det, og da er `laereplan` kartkoden. `format` er
fortsatt `fagkart/1`. Felt uten verdi utelates.

`stil` kommer fra `meta.yaml` og `farge` i `klyngjer` fra temafilen. Begge utelates når de ikke er satt.

Har kartet en `loeyper.yaml`, får bygget feltet `loeyper` (utelatt når kartet ikke har løyper). Løype-ID-en er
slugen fra kilden, uten prefiks. `nodar` har node-ID-er med prefiks, i samme rekkefølge som i kilden:

```json
  "loeyper": [
    {"id": "repetisjon-eksamen", "namn": "Repetisjon til eksamen", "skildring": "…", "maalgruppe": ["1P-S1", "1T-S1"],
     "nodar": ["S2/forventningsverdi", "S2/varians", "S2/standardavvik"]}
  ]
```

### Layout (dist/<KODE>.layout.json)

`node build.mjs` (i `viewer/`) skriver én fil til ved siden av `dist/<KODE>.html`: `dist/<KODE>.layout.json`, med de faste
posisjonene og pilrutene til kartet. Posisjonene finnes ellers bare inni HTML-filen. Denne filen er for lesere uten nettleser
(Faglogg, Typst-PDF). Den er **avledet** fra `dist/<KODE>.json` og layoutkoden: den redigeres aldri for hånd, og den skrives
på nytt ved hvert bygg.

```json
{"format": "fagkart-layout/1", "kart": "S2", "kartversjon": "2026.3", "layout": {"version": 2, "nodes": {}, "…": "…"}}
```

- `format`: alltid `fagkart-layout/1`.
- `kart`: kartkoden (som i filnavnet).
- `kartversjon`: `versjon` fra `dist/<KODE>.json` som layouten er regnet ut fra.
- `layout`: nøyaktig det samme objektet som HTML-filen legger inn i `<script id="fagkart-layout">`, uten omforming, så filen og siden kan ikke avvike fra hverandre. `null` når kartet ikke har noe å legge ut (bare kompetansemål). Feltnavnene på toppnivå:
  - `version`: versjonen av layoutformatet (tallet 2).
  - `order`: rekkefølgen på områdene (klyngene) i layouten.
  - `cols`: områdene fordelt på kolonner (lister med område-ID-er).
  - `nodes`: node-ID til `{x, y, w, h, lines, l, …}`. `x`, `y` er midten av boksen, `lines` er navnet brutt i linjer, `l` er nivået (1 eller 2). Bare noder som ikke er utgått, og som ikke er kompetansemål.
  - `areas`: område-ID til `{x, y, w, h, band}` (midten, størrelsen og høyden på navnebåndet), den samme boksen som temaboksen.
  - `bounds`: `{x1, y1, x2, y2}`, rektangelet rundt alle områdene.
  - `routes`: pil-ID til ruten, en liste `[[x, y], …]` fra `fra`-noden til `til`-noden.
  - `tema`: tema-ID til temavisningen (`frame`, `nodes`, `bounds`, `routes`): rammen, nodene (også de grå naboene, med `role`) og pilrutene i temaet.
  - `problems`: feil fra utleggingen (for eksempel en pil uten vei). Tom liste når alt gikk bra.
  - `utanForkunnskap`: samme oppbygning uten forkunnskapsklyngen («Vis forkunnskaper» av). `null` når kartet ikke har forkunnskapsnoder.
  - `smal`: samme oppbygning (med `utanForkunnskap`), pakket for en telefon som står på høykant. `null` for kart med færre enn tre områder.

### Endringslogg (dist/<KODE>.endringar.json)

Har kartet en `endringar.yaml`, skriver `python3 scripts/bygg.py` (via `scripts/endringar.py`) også `dist/<KODE>.endringar.json`.
`python3 scripts/endringar.py <KODE>` gjør bare dette steget og lister de nye nodene. Filen er **avledet** og redigeres ikke for hånd.
Versjonene står nyeste først, i samme rekkefølge som i `endringar.yaml`:

```json
{"format": "fagkart-endringar/1", "kart": "S2", "versjonar": [
  {"versjon": "2026.2", "dato": "2026-10-29", "samandrag": "…", "etter_innspel": 3, "utrekna": true,
   "nye": [{"id": "S2/eulers-metode", "namn": "Eulers metode: …", "tema": "vekstmodeller"}],
   "endra": [{"id": "S2/grenseverdi", "namn": "Grenseverdi", "felt": ["tekst_laerar", "doeme"]}],
   "sletta": [{"id": "S2/gammel-node", "namn": "…"}],
   "kantar": {"nye": [{"fra": "S2/a", "til": "S2/b", "type": "byggjer_paa"}], "fjerna": []}},
  {"versjon": "2026.1", "dato": "2026-10-18", "samandrag": "Første versjon av kartet.", "utrekna": false}
]}
```

- Den nyeste versjonen sammenlignes med `dist/<KODE>.json` slik den nettopp er bygget, en eldre med bygget i taggen `<KODE>-<versjon>`
  (`git show <KODE>-<versjon>:dist/<KODE>.json`). Det den sammenlignes med, er bygget til *neste post* i `endringar.yaml`.
- `nye`: noder (også kompetansemål) som er i det nye bygget, men ikke i det gamle. `tema` er `klynge`. `sletta`: noder som er borte
  eller har `utgaatt: true` i det nye bygget. `endra`: noder i begge, med `felt` (i denne rekkefølgen) av `namn`, `tekst_laerar`,
  `tekst_elev`, `doeme`, `misoppfatning`, `nivaa`, `verbnivaa`, `forkjennskap`, `km`, `klynge`. Et felt som mangler, teller som tomt.
  `kantar.nye` og `kantar.fjerna` er `{fra, til, type}` mellom noder som finnes i begge byggene (`forvekslast_med` er symmetrisk).
  Alt annet (`loeyper`, `implisitt`, `oversiktskantar`, noder som er utgått) teller ikke.
- `utrekna: false` (bare `versjon`, `dato`, `samandrag`, `etter_innspel`): den eldste posten, eller en post der taggen mangler. Da skriver
  skriptet én linje til stderr og fortsetter med returkode 0. Nodelistene mangler da.
- `etter_innspel` står bare når det er satt. `dato` er alltid en ISO-tekst.
- `build.mjs` legger filen inn i siden (`<script id="fagkart-endringar">`, `null` uten fil) og kopierer den til `publiser/<sti>/`.
  Hjelpeboksen viser «Hva er nytt», se `docs/ARKITEKTUR.md` § Integrasjoner.

## Overleggsformat

Overlegg peker bare på bygde node-ID-er og ligger aldri i `kart/`.

```json
{
  "format": "fagkart-overlegg/1",
  "kart": "S2",
  "kartversjon": "2026.3",
  "namn": "Årsplan 2026–27",
  "type": "dekning",
  "oppdatert": "2026-10-23T14:02:00+02:00",
  "skala": ["planlagt", "undervist", "vurdert"],
  "skala_namn": {"planlagt": "Planlagt", "undervist": "Undervist", "vurdert": "Vurdert"},
  "merke": {"S2/varians": "undervist"},
  "notat": [{"node": "S2/varians", "tekst": "…"}],
  "omraade": [{"namn": "Periode 2", "nodar": ["S2/varians"]}],
  "eigne_kantar": [{"fra": "…", "til": "…", "tekst": "…"}]
}
```

- `kart` er **kartkoden** (`kode` i det bygde kartet, for eksempel `S2`), ikke `laereplan` (`MAT04-02`). Et overlegg med
  en annen kode enn kartet avvises.
- `type` (valgfri): `eigenvurdering` | `dekning` | `notat`. Et lag leser bare overlegg av sin egen type. Uten `type` er
  filen en eldre fil, og et lag kan velge å godta den.
- `oppdatert` (valgfri): tidsstempel i ISO 8601 med tidssone (`2026-10-23T14:02:00+02:00` eller `…Z`), satt hver gang
  overlegget endres. Gamle filer uten `type` og `oppdatert` er fortsatt gyldige.
- **Egenvurdering** (`type: "eigenvurdering"`): `namn` er alltid «Min egenvurdering» (ingen navnefelt, ingen elevnavn),
  `skala` er `["ikkje", "delvis", "heilt"]`, og `merke` gir én av de tre verdiene per bygd node-ID. En node uten
  merke er *ukjent*, ikke `ikkje`. `merke` kan inneholde ID-er som ikke finnes i kartet (ny kartversjon). De
  tas vare på og skrives tilbake, og slettes aldri.
- **Markering** (`type: "dekning"`, laget «Markering» i lærervisningen): årsplan eller eksamenskonstrukt. Én fil = ett
  overlegg = én plan eller ett konstrukt.
  - `skala` har 2–6 ulike verdier. Forhåndsdefinert: årsplan `["planlagt", "undervist", "vurdert"]`. Eksamen
    `["del1", "del2", "ikkje-eigna", "uavklart"]` tilbys ikke lenger under «Ny markering», men en fil med den kan åpnes. En egen skala får verdier laget av navnene (`"Kanskje"` → `kanskje`).
  - `skala_namn` (valgfri): hva verdiene heter på skjermen, for eksempel `{"del1": "Del 1 (uten hjelpemidler)", "del2": "Del 2",
    "ikkje-eigna": "Ikke egnet", "uavklart": "Uavklart"}`. Navnene ligger i filen, så de kan endres når eksamensordningen
    endrer seg, uten ny kode. Uten navn vises verdien med stor forbokstav.
  - `merke`: én verdi fra `skala` per node. En verdi som ikke er i skalaen, forkastes ved åpning (og det sies fra).
    ID-er som ikke finnes i kartet, tas vare på.
  - `notat`: fritekst per node, for eksempel innspill fra et møte. Laget har ett notat per node (flere slås sammen).
  - `omraade`: navngitte sett, for eksempel «Sett A, våren 2027» med nodene settet berører, eller «Periode 2» i årsplanen.
    Navnene er unike. Hvilket sett som er aktivt, står ikke i filen.
  - Filen inneholder aldri elevdata.

## Regler som lint sjekker

`python3 scripts/lint.py <KODE>` skriver én linje per funn, merket `FEIL` eller `ADVARSEL`, og til slutt en oppsummering
(«GFG2: 0 feil, 2 advarsler»). Feil stopper bygget, advarsler gjør det ikke.

Feil:
1. Skjemafeil eller ugyldig ID.
2. En ID som finnes to ganger i kartet.
3. En referanse (`km`, kanter) som ikke finnes.
4. Sirkel i `byggjer_paa`, eller en kant fra en node til seg selv.
5. Et kompetansemål uten noder.
6. En node i faget (uten `forkunnskap`) som mangler `km`, `verbnivaa`, `tekst_laerar` eller `tekst_elev`.
7. En forkunnskapsnode som mangler verdi for et forkunnskapsfag.
8. En forkunnskapsnode som ingen node bygger på.
9. En kompetansemåltekst i `meta.yaml` som ikke står ordrett i `kjelder/<KODE>.md`.
10. `forkjennskap` på en forkunnskapsnode, eller uten verdi for et forkunnskapsfag.
11. Ubalansert `$` eller kvasimatte (se § Matematikk i tekst) i `namn`, `tekst_laerar`, `tekst_elev`, `doeme` eller `misoppfatning`.

Advarsler:
- En `stil` visningen ikke kjenner (se § meta.yaml).
- To temaer med samme `farge` (store og små bokstaver regnes som like).
- Et kompetansemål med færre enn 3 noder.
- En node uten `doeme` eller `misoppfatning`.
- En node i faget uten `forkjennskap`, når kartet ellers bruker `forkjennskap` (da skal alle noder ha et eksplisitt valg, også `{1P: nei, 1T: nei}`).
- `tekst_elev` over 300 tegn.
- Ord fra feil målform i `tekst_laerar`, `tekst_elev`, `doeme` og `misoppfatning`. Med `maalform: nb` er det vanlige nynorskord
  og a-former som Jordens puls skriver med -en (ikkje, kva, korleis, eit, dei, berre, frå, noko, nokre, vere, òg, mykje, sjølv,
  heile, jorda, lufta, sola, boka, isbrea). Med `maalform: nn` (eller uten feltet) er det vanlige bokmålsord og a-infinitiven
  «vera» (rekker, rekkene, ikke, hvis, hvordan, hva, hvor, mye, noen, jeg, være, dere, mens, bruker, trekker, retter, gjentatt,
  vera, tar, siden, trekning).

Løyper (`loeyper.yaml`), feil:
- Skjemafeil (ukjent felt, manglende `id`, `namn` eller `nodar`, ugyldig slug).
- En løype-ID som finnes to ganger i kartet.
- En node i `nodar` som ikke finnes i kartet (kompetansemål er ikke noder i denne sammenhengen).
- Samme node to ganger i én løype.
- En løype med færre enn 2 noder.
- `maalgruppe` med en verdi som ikke står i `forkunnskapsfag` i `meta.yaml`.

Løyper, advarsler:
- En node står *før* en node den bygger på (direkte eller gjennom en kjede av `byggjer_paa`) i samme løype.
- En løype inneholder en `utgaatt`-node.

Endringslogg (`endringar.yaml`), feil:
- Skjemafeil (ukjent felt, manglende `versjon`, `dato` eller `samandrag`, `dato` som ikke er `ÅÅÅÅ-MM-DD`, negativ `etter_innspel`).
- En `dato` som ikke finnes i kalenderen (for eksempel `2026-13-45`).
- Samme `versjon` to ganger.
- Den øverste versjonen i filen er ulik `versjon` i `meta.yaml` («øverste versjon i endringar.yaml (x) er ikke lik versjon i meta.yaml (y)»).

### Implisitte kanter
Bygget merker en `byggjer_paa`-kant med `"implisitt": true` når den allerede følger av
en lengre kjede (A → B → C gjør A → C implisitt). Kanten slettes ikke,
men visningen skjuler den som standard.
