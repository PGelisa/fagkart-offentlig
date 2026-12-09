# Arkitektur: kjerne og lag

Formatet og verktøyene bygger på Fagkart av Torodd F. Ottestad (lektorodd/fagkart, MIT-lisens). Feltnavnene i dataformatet
(`klynge`, `nodar`, `namn`, `byggjer_paa` osv.) og navnene i koden er nynorsk fordi de kommer derfra, og de endres ikke.
Repoet for Geofag 2-kartet er https://github.com/PGelisa/fagkart-offentlig.

Mål: nye funksjoner (egenvurdering, stier, årsplan, Faglogg, notater) skal kunne legges til
**uten å endre kjernen eller kartfilene**. Alt nytt er et *lag* som leser kartet og et *overlegg*.

```
kart/*.yaml ──bygg──▶ dist/<KART>.json ──┐
                                         ├──▶ visningskjerne ──▶ lag A, lag B, …
overlegg (fil / localStorage / Faglogg) ─┘         (zoomflate)
```

## Tre slags data, strengt atskilt
| Hva | Hvem eier | Hvor | Elevdata? |
|---|---|---|---|
| **Kart** (noder, piler, tema, nivå, løyper) | fagforfatteren | `kart/` → `dist/` | aldri |
| **Overlegg** (markeringer, notater, planer) | brukeren | fil (`fagkart-overlegg/1`), localStorage, Faglogg | ja, bare lokalt |
| **Visningstilstand** (zoom, valg, åpne seksjoner) | nettleseren | localStorage | nei |

Ingen lag skriver til kartet. Elevdata forlater aldri enheten uten at brukeren selv laster ned en fil.

## Visningskjernen (stabil)
Kjernen eier zoomflaten (Tema · Kart · Detalj), temavisningen (ett tema om gangen), layouten, valg av node, rammen for nodekortet, søk, toppfeltet og «Flere valg».
Kjernen tegner pilene etter `edgeStyle` fra lagene og har ingen egne avkrysningsbokser: `dekkjer` tegnes aldri (et valgt kompetansemål
uthever nodene sine), og pilene mellom temaboksene (`byggjer_paa`) står alltid. Tegnforklaringen («?») viser pilene som er tegnet nå:
«Bygger på» alltid, de fire andre når «Vis andre koblinger» er på.
Toppfeltet har bare navnet, zoomknappene, søk, «Lærer | Elev» og «Flere valg». Resten ligger bak «Flere valg» (se nedenfor).
Kjernen tilbyr et lite **lag-API** (`window.fagkart.registerLayer`, se § Lag-API nedenfor).

Regler: Et lag kan ikke fjerne eller flytte noder, bare farge, merke, utheve, dimme og legge til
kortseksjoner. Flere lag kan være aktive. Kjernen bestemmer prioriteten (valg > sti > markering > temafarge).
Grafalgoritmene (forutsetningskjede, topologisk rekkefølge, korteste vei, «klar til å lære») ligger i én modul
(`viewer/src/graph.js`) som alle lagene bruker.

## Lag-API
Filer i `viewer/`:

| Fil | Hva |
|---|---|
| `src/graph.js` | Grafalgoritmer, rene funksjoner uten DOM: `makeGraph`, `reach`, `topoOrder`, `prerequisiteChain`, `shortestPath`, `readyToLearn`. Tester i `test/graph.test.mjs`. |
| `src/layers.js` | Lagregisteret: tar imot lag og slår sammen svarene deres etter prioritet. Tester i `test/layers.test.mjs`. |
| `src/tema.js` | Rene hjelpere for temaene: fargeplassen til et tema (`temaSlot`), fargene kartet gir temaene selv (`temaFargar`) og tallene på temaboksen (`countText`). Tester i `test/tema.test.mjs`. |
| `src/route.js` | Ruteren for piler: rette stykker (vannrett og loddrett) som går utenom alle bokser, fra kant til kant (`routeEdges`), og omregning til Cytoscape (`toSegments`). Brukt både av byggingen (`layout.mjs`, pilene i kartet) og av siden (pilene mellom temaboksene). Tester i `test/route.test.mjs`. |
| `src/kartkantar.js` | Hvilke piler flaten tegner (`kartEdges`, `arrowEnds`) og ID-ene deres (`o<i>`, `e<i>`), og hvilke noder og piler temavisningen har for ett tema (`temaMembers`). Byggingen og siden bruker de samme listene, så rutene passer. |
| `temalayout.mjs` | Layouten til temavisningen, regnet ut ved bygging: en ramme med nodene i temaet, grå nabonoder på sidene og rutene til pilene. Kalt fra `layout.mjs` og ligger i det samme mellomlageret. Tester i `test/temavising.test.mjs` og `test/temavising.browser.test.mjs`. |
| `src/app.js` | Kjernen: zoomflaten og temavisningen. Spør lagene ved hver oppdatering og tegner svaret. |
| `src/lag/*.js` | De innebygde lagene (se nedenfor). Hver fil er et vanlig skript som bare kaller `fagkart.registerLayer`. |

`build.mjs` legger modulene (`texlabel.js`, `graph.js`, `tema.js`, `route.js`, `kartkantar.js`, `layers.js`) inn før kjernen og lagene etter. Et lag utenfor kjernen tas med med
`node build.mjs --lag=sti/til/lag.js`. Ingen kjernefil trenger å endres.

### Eksempel
Hele testlaget (`viewer/test/lag/testlag.js`, 15 linjer) farger alle prosedyrer og legger til en kortseksjon
med det du må kunne først, i læringsrekkefølge.

```js
fagkart.registerLayer({
  id: 'testlag',
  label: 'Testlag',
  priority: 'markering',
  nodeStyle: (n) => (n.type === 'prosedyre' ? { fill: '#ffe08a', ring: '#c98a00' } : null),
  nodeCard(n, ctx) {
    const chain = ctx.alg.prerequisiteChain(ctx.graph(), n.id).map((id) => ctx.byId.get(id));
    return ctx.h('section', { class: 'testlag' },
      ctx.h('h3', null, 'Lær først (testlag)'),
      chain.length ? ctx.h('ol', null, chain.map((m) => ctx.h('li', null, ctx.rich(m.namn)))) : ctx.h('p', { class: 'empty' }, 'Ingenting.'));
  },
  toolbar: (ctx) => ctx.h('p', { class: 'note' }, 'Prosedyrene er gule.'),
});
```

### Felt og kroker
Alle kroker er valgfrie. `node` er noden fra kartet (`dist/<KART>.json`), aldri et Cytoscape-element.

| Felt / krok | Hva |
|---|---|
| `id`, `label` | Unik ID. Navnet vises over kontrollene til laget. |
| `modes` | Når laget er tilgjengelig: `elev`, `laerar`, `faglogg` (standard: alle). Elevvisning = `elev`. |
| `priority` | `tema` < `markering` (standard) < `sti` < `val`, eller et tall. Høyest vinner. Valget av node tegner kjernen alltid øverst. |
| `overlay` | Hvilken overleggstype laget eier (`fagkart-overlegg/1`). Foreløpig bare dokumentasjon. |
| `init(ctx)` | Én gang før første tegning. |
| `styles(c, { mix })` | Ekstra Cytoscape-regler for klassene til laget. `c` er fargetokenene (`c.red`, `c.surface` …). |
| `prepare(ctx)` | Én gang per oppdatering, før `nodeStyle`. For utregninger som gjelder flere noder. |
| `nodeStyle(node, ctx, el)` | Svar `{ fill, ring, classes, badge: { tone, text, size }, fade, hide, keep }` eller `null`. `keep` holder noden synlig når en valgt node dimmer alt utenom naboene sine (stegene på en sti). `el` = `{ grey, kart, lvl }` (`grey` er `true` for en grå nabonode i temavisningen, ellers `false`; `kart` er alltid `true`; `lvl` er nivået, 1 eller 2). En grå nabonode skal stå i ro: lag setter ikke farge, merke eller hull på den, men `hide` og `fade` tas med. |
| `nodeLabel(node, ctx)` | En ekstra linje under navnet. Zoomflaten har faste bokser og spør ikke etter den foreløpig. Kroken tas imot, men gjør ingenting. |
| `edgeStyle(kant, ctx)` | `{ hide }` for en pil. `kant` = `{ type, fra, til, implisitt }`. |
| `clusterStyle(cid, ctx)` | `{ badge }` på temaboksen (synlig på Tema-nivået; temavisningen har ingen temaboks). `cid` er ID-en til temaet (`klynge` i kartet). |
| `nodeCard(node, ctx)` | Seksjon(er) i nodekortet. `cardSlot: 'top'` (under tittelen) eller `'bottom'` (standard, etter de lukkede seksjonene). Bruk `ctx.fold` for en seksjon som er lukket til brukeren åpner den. |
| `kmCard(km, ctx)` | Seksjon i kortet for et kompetansemål. |
| `toolbar(ctx)` | Kontroller. Returner et element (kjernen lager en egen seksjon **i «Flere valg»**, en skuff under toppfeltet og en bunnskuff på mobil), eller koble til kontroller som allerede finnes på siden, og returner `null`. Skuffen er lukket ved åpning, så ikke legg noe du trenger hele tiden, her. |
| `render(ctx)`, `status(ctx)` | Etter hver oppdatering: synkroniser egne kontroller, og gi en kort tekst til «Visning»-overskriften i «Flere valg». |
| `reveal(node, ctx)` | Noden er etterspurt (søk, lenke), men laget skjuler den: slipp den fram. |
| `onSelect(node, ctx)` | Brukeren har valgt en node. |
| `viewport(ctx)` | Én gang per bilde etter panorering, zoom, nivåskifte og `update()`: plasser HTML som skal følge nodene (i `ctx.stageLayer`, med `ctx.nodeBox`). Ikke før siden er startet. |

Slik slås svarene sammen: `classes` legges sammen, `hide`, `fade` og `keep` gjelder hvis ett lag sier det,
og alle andre felt (`fill`, `ring`, `badge` …) kommer fra laget med høyest prioritet som setter dem.
`hide` tar noden ut av kartet. Plassene i zoomflaten er faste, så filtre bruker `fade`. Et tema der alle begrepene er dimmet, dimmes som boks på Tema-nivået.
Merker (`badge.tone`): `new` (blå), `rep`/`ok` (mint), `part` (gul), `hole` (rød).

`ctx` gir kartet og noen hjelpere: `data`, `kode` (kartkoden), `nodes`, `byId`, `isFk`, `isKm`, `groupOf`, `clusters()`,
`clusterNodes`, `graph()` (med implisitte piler når de vises), `alg` (algoritmene i `graph.js`),
`h`, `rich` (tekst med LaTeX), `dotFor`, `nodeLink`, `section`, `fold(key, tittel, innhald, tal?)` (lukket seksjon i kortet, `<details>`; hva brukeren åpner, huskes per `key` i localStorage; gir `null` uten innhold), `level` (`tema`, `kart` eller `detalj`; følger zoomen og er alltid `detalj` i temavisningen, der nivå 1 og 2 begge er med), `tema` (ID-en til temaet som er åpnet i temavisningen, eller `null` på zoomflaten), `view` (alltid `'kart'`, bare for eldre lag), `mode`, `state` (bare lesing,
bortsett fra felt laget selv eier), `layer(id)` (et annet lag, eller `null`; for det et lag tilbyr utenom krokene, for eksempel `layer('eigenvurdering').mark(id)`), og handlingene `update()`, `rebuild()`, `select(id)`, `shownIds()`, `frame(ids)` og `leaveRoom()` (ut av rommet, se § Integrasjoner). For HTML som skal følge nodene: `stageLayer` (`<div id="stageLayer">` ved siden av `#cy` i `.stage`, holdt over kartet av kjernen; ikke inni `#cy`, fordi Cytoscape tar alle berøringshendelser på sitt eget element, og et trykk på en knapp der ville aldri kommet fram; laget tar ikke pekerhendelser selv, det gjør barna) og `nodeBox(id)` → `{ x, y, w, h, op, dim, sel }` i piksler fra øvre venstre hjørne av kartflaten (midten og størrelsen til boksen, opacity, dimmet, valgt), eller `null` når noden ikke er tegnet (skjult, utenfor ved denne zoomen, grå nabo i temavisningen, ikke på kartet).

### Innebygde lag
| Lag | Fil | Hva |
|---|---|---|
| Forkunnskap 1P/1T | `lag/forkunnskap.js` | Fagvalget: hull i forkunnskapen, merket «nytt for 1P», merker på temaboksene og fagmerkene i kortet |
| Implisitte piler | `lag/implisitte.js` | «Vis implisitte piler»: skjuler implisitte piler til bryteren er på |
| Andre koblinger | `lag/koplingar.js` | «Vis andre koblinger» (Visning, under «Vis implisitte piler», i alle visninger): skjuler `brukar`, `doeme_paa`, `representerast_som` og `forvekslast_med` til bryteren er på. Valget huskes (`fagkart.koplingar`). I vertsmodus er det av og lagres ikke. Koblingene står alltid i kortet |
| Filter | `lag/filter.js` | Tema · Type · Kjerneelement: dimmer det som ikke passer (`fade`) |
| Neste steg | `lag/nestesteg.js` | Bare elevvisning. Leser markeringene fra «Hva kan jeg?» (`ctx.layer('eigenvurdering').marks()`). Seksjonen «Neste steg» i «Flere valg»: **klar til å lære** (node i faget som ikke er *heilt*, med alle forutsetninger i faget *heilt* og ingen forkunnskapsforutsetning markert *ikkje*/*delvis*; umarkert forkunnskap regnes som kunnet; uten markeringer er dette startpunktene) og **svake punkter** (*ikkje*/*delvis*, sortert etter hvor mange noder i faget som bygger på dem, med tallet), inntil 8 per liste og «Vis flere», og antallet som ikke er vurdert. Bryteren «Vis på kartet» gir merkene «klar» (`new`) og «svakt» (`hole`), resten tones ut, og `status` gir «5 klare». Nodekortet (`cardSlot: 'bottom'`) har én linje: «Du har det du trenger for å lære dette» eller «Mangler: 2 forutsetninger» (åpner lenker). Reglene leser forutsetningene i den reduserte grafen (en forutsetning som en annen forutsetning allerede bygger på, er utelatt), så svaret er det samme med og uten «Vis implisitte piler». Reglene ligger i `plan(ctx)` (også `layer.plan`), testet i `test/nestesteg.test.mjs` og `test/nestesteg.browser.test.mjs`. |
| Egenvurdering «Hva kan jeg?» | `lag/eigenvurdering.js` | Bare elevvisning. Knappen «Hva kan jeg?» i toppfeltet (`state.ev`, `setEv`) slår visningen av og på. Valget huskes per kart (`fagkart.<KODE>.evvising`, `pa` / `av`), og første gang er den av. **På:** Kjernen tegner kartet som strek (`state.strek`, som i vertsmodus), nodekortet har «Jeg kan dette …» med tre knapper (*Ikke ennå · Delvis · Godt*; et trykk på den valgte fjerner merket; lagret som `ikkje` / `delvis` / `heilt`), nodene får fyll- og kantfarge (`ev-ikkje` / `ev-delvis` / `ev-heilt`, de samme tonene som `hole` / `part` / `ok`), og temaboksen og kompetansemålkortet viser «3 av 12 kan jeg godt». **Av:** det vanlige kartet uten noe fra laget i kartet eller kortet. Markeringene står urørt. Seksjonen i «Flere valg» med tall, «Lagre kopi (fil)», «Hent fra fil» og «Tøm alle» står i begge tilstandene. Lagringen er forklart tre steder: øverst i seksjonen, som en dempet linje i kortet mens eleven har 1–9 markeringer, og i gjennomgangen. Fra 10 markeringer kommer en påminnelse med «Lagre kopi» i seksjonen og i kortet når eleven aldri har lagret en kopi, har lagt til 10 siden sist eller sist lagret for over 7 dager siden. Sist lagrede kopi ligger i `fagkart.<KODE>.evkopi` (`{ naar, tal }`), aldri i filen. Er laget på og ingenting markert, står hintlinjen `#evHint` over kartet til kortet åpnes. Står etter forkunnskapslaget i `BUILTIN_LAYERS`, så fyllfargen til eleven vinner over hullfargene, og hullrammen fra forkunnskapslaget vinner over kanten. «Neste steg» og «Stier» leser markeringene uansett om knappen er på eller av. Tilbyr `mark(id)` (`ikkje` / `delvis` / `heilt` / `null`) og `marks()` til andre lag via `ctx.layer('eigenvurdering')`. |
| Markering | `lag/markering.js` | Bare lærervisning (`modes: ['laerar']`, `overlay: 'dekning'`). Av til en fil er åpnet eller «Ny markering» er valgt (navn og skala: *Årsplan* planlagt / undervist / vurdert, *Eksamen* del 1 / del 2 / ikke egnet / uavklart, eller *Egen* med 2–6 verdier). **Kartet:** fyll og kant per verdi (`mk-<farge>`, fargen følger plassen i skalaen), umerkede noder blir hvitt papir med grå kant (`mk-av`), slik at de merkede skiller seg ut fra typefargene, og nodene i det aktive settet får en stiplet ramme (`mk-sett`, `outline`). Merke på temaboksen: «5 av 12 planlagt» når én verdi er i bruk, «3 del 1 · 4 del 2» når flere er det (slått sammen med merket fra forkunnskapslaget). **Nodekortet** (`cardSlot: 'top'`): skalaen som knapper med tastenummer, «I sett: A, B» med «Legg i / Ta ut av» det aktive settet, og notatfeltet (lagres mens du skriver, uten at kortet tegnes på nytt). **Kompetansemålkortet:** de samme tallene som i tabellen. **Hurtigtaster** (lytter på `document` fra `init`, ingen endring i kjernen) med en node valgt: `1`–`6` setter verdi nr. n, `0` fjerner, `n` åpner notatet, `s` legger noden i det aktive settet eller tar den ut. Ikke når fokus er i et tekstfelt (`input`, `textarea`, `select`, `contenteditable`) eller med Ctrl/Alt/Cmd. **«Flere valg»:** navn, fil og status for ulagrede endringer, skala med tall, «Lagre» / «Lagre som» / «Åpne fil» / «Ny» / «Lukk» (spør før ulagrede endringer forkastes), «Vis stort» (rotskrift 20 px i stedet for 16, tekststørrelsen «Stor» på kartet, merker 16 i stedet for 13), og tre underseksjoner: *Sett* (lag, gi nytt navn på stedet, gjør aktivt, slett), *Dekning* (tabell per kompetansemål: noder, tall per verdi, «ingen» i rødt; for eksamen i tillegg *bruke* merket del 2 og noder i mer enn ett sett; «Kopier som tekst» med tabulatorer) og *Hurtigtaster*. **Fil:** Med File System Access API (Chrome, Edge) skriver «Lagre» rett til filen som ble åpnet eller valgt med «Lagre som». Ellers blir «Lagre» en nedlasting og «Åpne fil» et vanlig filvalg. localStorage holder `{ overlegg, aktivt, ulagra, fil }` under `fagkart.<KODE>.markering`. «Lukk» fjerner kopien. Filhåndtaket lagres ikke, så etter omlasting laster «Lagre» ned til «Lagre som» er brukt. Ingen nettverkskall, ingenting i URL-en. Tilbyr `overlegg()` (overlegget slik det lagres) og `dekningTekst()`. Tester i `test/markering.browser.test.mjs`. |
| Stier | `lag/stiar.js` | Én aktiv sti om gangen, fra to kilder. (a) Nodekortet har den lukkede seksjonen «Hva må jeg kunne før dette?» (`prerequisiteChain` i læringsrekkefølge, forkunnskapsnoder med grå merkelapp, i elevvisningen en prikk med markeringen fra «Hva kan jeg?»), og «Vis på kartet» gjør kjeden til en sti. (b) «Løyper» i «Flere valg»: navn, beskrivelse, målgruppe og antall steg fra `loeyper` i kartet. En valgt løype er en sti, med stegliste og «Forrige» / «Neste» (velger noden og sentrerer den). På stien får nodene nummer 1…n som merke (`badge`, tone `new`; kjeden gir målnoden n+1), og resten tones ut (`fade`). Grå nabonoder i temavisningen får ikke nummer. Stien står til «Fjern sti» (i kortet og i «Flere valg») eller til eleven velger en annen sti, og den overlever valg av andre noder. Den lagres ikke. Prioritet `sti`, så merkene vinner over merkene fra egenvurderingen, mens fyllfargen derfra står. Et lite lag til, `stiar-linje` (`cardSlot: 'top'`), setter linjen «Løype: …» med «Forrige / Neste / Fjern sti» øverst i kortet, så stegene er innen rekkevidde på mobil. Leser bare markeringen (`ctx.layer('eigenvurdering').mark(id)`, bare i elevvisningen). Stegene svarer `keep: true`, så en valgt node dimmer dem ikke. Begrensning: nivå 2-noder har nummer bare fra Detalj-zoom. Tester i `test/stiar.browser.test.mjs`. |

«Vis forkunnskaper» (to faste layouter), listen over kompetansemål, listen over alle begreper og metoder, «Lærer | Elev», valg og søk hører til kjernen.
Laget «Kompetansemål» (kompetansemålene som egne noder) er fjernet. Det fantes bare i «Alle noder» og klyngevisningen, som zoomflaten og temavisningen har erstattet.

## Zoomflaten (Tema · Kart · Detalj)
Én flate, ikke tre visninger. Posisjonene er faste og kommer fra `layout.mjs` ved bygging. Nettleseren bare tegner dem.
Zoomen alene avgjør nivået (`renderLevels` i `app.js`). Knappene **Tema · Kart · Detalj** er snarveier som flyr til et nivå.

| Nivå | Zoom | Hva som er tegnet |
|---|---|---|
| **Tema** | hele kartet i flaten (`Z.t`) | én boks per tema med navn, tall («4 begreper · 2 metoder») og kompetansemål, med piler og tall mellom temaene |
| **Kart** | `Z.k` ≈ 1,5 × Tema, minst 0,9 | boksene har åpnet seg til områdene sine og viser nivå 1 (begreper og regler) |
| **Detalj** | `Z.d` = 1,5 × Kart | nivå 2 kommer fram rundt begrepene |

- Temaboksen er det samme området som på Kart, bare mindre og midtstilt i området. Den vokser til området når en zoomer inn,
  så plassen og fargen er de samme hele veien. Et klikk på en temaboks, eller på temanavnet når boksen har åpnet seg, åpner temavisningen (se nedenfor).
- **Fargen** til et tema er `farge` fra temafilen når kartet har den (`temaFargar` i `src/tema.js`, i mørk modus blandet 75 % med
  tekstfargen, `--tema-farge-vekt`). Ellers er den bestemt deterministisk per tema-ID (`temaSlot`, én av åtte temafarger). Den er
  den samme på temaboksen, området, temavisningen, merket for temaet i nodekortet og plakaten. Forkunnskap er alltid grå (`--tema-fk`, ellers `--lo-muted`).
- **Stil:** `stil` i kartet (`meta.yaml`) setter `data-stil` på `<html>`. `style.css` har et sett med farger og fonter for hver stil
  (`html[data-stil="jordens-puls"]`, lys og mørk modus), som overstyrer `--lo-*`-variablene. Kart uten `stil` ser ut som før.
  `build.mjs` legger fontene bare en stil trenger (Source Serif 4 for `jordens-puls`), inn i sidene med den stilen.
- Pilene mellom temaboksene og pilene i kartet går i rette stykker rundt boksene (`route.js`). Ingen pil går gjennom en boks. Tallene på temapilene er `byggjer_paa`-piler mellom temaene, og hvert tall er en egen liten boks (`mlab`) som er plassert der den ikke dekker en boks eller et annet tall.
- **Rutene** til pilene i kartet regnes ut ved byggingen (`layout.mjs`, `routes[<pil-id>]`, fra `fra`-noden til `til`-noden). Siden tegner dem med `round-segments`. En pil som ikke fant en vei, meldes som `problems` i layouten (og testen feiler).
- **Mobil:** Layouten har et eget par for en telefon som står på høykant (`smal`, pakket for en høy flate, `PORTRAIT_ASPECT`). Siden velger det når skjermen er høyere enn den er bred (`max-aspect-ratio: 19/20`). Da får hele temanivået plass på skjermen.
- På Detalj med en node valgt blir bare pilene til noden og pilene mellom naboene dens stående. De andre tones ut.
- Rutenettet er fjernet fra kartflaten, og områdene er dekkende.
- Et kart uten `nivaa` og `oversiktskantar` legges ut «flatt»: alle noder er nivå 1, og pilene deres tegner kartet (`layout.mjs`).
- **Grensesnittet:** toppfeltet (navn, Tema · Kart · Detalj, søk, Lærer | Elev, Flere valg) og kartet. Ingenting annet er synlig ved åpning. «Flere valg» (`#side`) samler fagvalget 1P/1T, vis forkunnskaper, implisitte piler, andre koblinger, filter, kompetansemål, listen over alt og «Skriv ut plakat», pluss kontrollene til lagene. Tegnforklaringen er en «?»-knapp nede til venstre i kartet. Nodekortet viser navn, type, forklaring, eksempel og «Lett å blande med» (`forvekslast_med`, lenker, bare når noden har det), og ellers lukkede seksjoner (misoppfatning, kompetansemål, kjerneelement, bygger på, er grunnlag for, andre koblinger: bruker, eksempel på, representeres som). Hva som er åpnet, huskes (`fagkart.opneSeksjonar`).
- Plakaten er Kart-nivået (`preparePoster`). Feilsøkingskroken `window.__fk` har blant annet `Z` (ankerzoomene), `KART.level` og `goLevel`.

## Temavisningen (ett tema om gangen)
Zoomflaten viser alle temaene på én gang. Temavisningen viser **ett**: begrepene og metodene i temaet store og lesbare, bare pilene som hører til,
og de få nodene fra andre tema som temaet henger sammen med, svakt grå. Dette er den gamle klyngevisningen, men med de samme fargene og lagene som resten.

- **Åpning.** Klikk på en temaboks (Tema-nivå), på temanavnet (Kart-nivå og Detalj), på temaet i nodekortet eller på et av temaene i kompetansemålkortet.
  `openTema(cid, { sel })` zoomer inn på temaet i flaten og toner over i temavisningen (ca. 0,4 s). Et klikk på en grå nabonode åpner temaet dens med noden valgt.
  Valg av en node fra et annet tema (lenke i kortet, «Alle begreper og metoder») gjør det samme. **Søk** etter en node utenfor temaet går tilbake til zoomflaten og flyr til noden.
- **Tilbake.** «‹ Alle tema» øverst, Escape når ingenting er valgt (første Escape fjerner valget), og knappene Tema · Kart · Detalj. `leaveTema({ level })` bygger flaten på nytt,
  står på temaet vi kom fra på Kart-zoom og glir ut til nivået. Med `prefers-reduced-motion` skjer alt dette uten gliding og toning.
- **Innhold** (`temaMembers` i `src/kartkantar.js`, felles for byggingen og siden): alle nodene i temaet (nivå 1 og 2 sammen), og noder fra andre tema som temaet har en
  **eksplisitt** `byggjer_paa`-pil til eller fra (grå; en node på begge sider havner der den har flest piler). Pilene er alle piler mellom nodene i temaet (også implisitte, som
  «Vis implisitte piler» styrer) og `byggjer_paa` til og fra de grå. Ingen piler til kompetansemål og ingen mellom to grå. Pil-ID-ene er `e<i>`, de samme som på flaten.
- **Layout** (`temalayout.mjs`, ved bygging, aldri i nettleseren): elkjs-lag fra venstre mot høyre i en ramme i temafargen (`temaSlot`), grå forutsetninger til venstre og grå
  «bygger på»-noder til høyre, hver kjørebane sortert etter nodene den henger på. De grå har navnet på temaet sitt under seg. Pilene rutes rundt alle bokser med `route.js`.
  Skjerm på høykant (`PORTRAIT_ASPECT`): samme visning med retning nedover (forutsetninger øverst, grå over og under rammen). Layouten ligger som `tema[<tema-id>]` i hver layout
  (full, `utanForkunnskap`, `smal` og `smal.utanForkunnskap`): `{ frame, nodes: { id: { x, y, w, h, lines, l, role, cap? } }, bounds, routes }`.
- **Lagene virker.** Samme `nodeStyle`, `edgeStyle`, `nodeCard` osv. som på flaten: forkunnskap 1P/1T (hull og «nytt for»-merke på nodene i temaet), filter (`fade`), implisitte piler,
  valg av node og kompetansemål (pilene og naboene lyser, resten dimmes; kompetansemålene til temaet ligger som knapper øverst), søk og elevvisning. `ctx.tema` er ID-en til temaet.
  Et kompetansemål temaet ikke dekker, går til flaten, der temaene som dekker det, lyser.
- **Plakaten** er alltid flaten (`preparePoster` går ut av temavisningen og åpner den igjen etter utskriften). Med forkunnskap av er forkunnskapstemaet og de grå forkunnskapsnodene borte.
- Feilsøkingskroken `window.__fk` har `openTema`, `leaveTema`, `temaLayout` og `TV`. `state.tema` er temaet som er åpnet.

## Lagene, og noen som er planlagt
| Lag | Hva | Data |
|---|---|---|
| **Egenvurdering** (innebygd, se ovenfor) | Eleven markerer *ikkje / delvis / heilt*, og kartet farges etter det | overlegg `type: eigenvurdering`, skala `ikkje`/`delvis`/`heilt` |
| **Stier** (innebygd, se ovenfor) | (a) «Hva må jeg kunne før X?»: forutsetningskjeden til en node, i læringsrekkefølge; (b) *løyper* laget av læreren, for eksempel «Repetisjon til eksamen» eller «Integrasjon på 3 uker»; (c) *snarveier*: korteste kjede mellom to noder (ikke laget) | (a)(c) regnet ut fra pilene; (b) `loeyper.yaml` i kartet |
| **Neste steg** | Med egenvurdering: «klar til å lære» = alle forutsetninger *heilt*, men ikke noden selv; «svake punkter» = *ikkje/delvis* som mye bygger på | regnet ut |
| **Markering** (innebygd fra 15d, se ovenfor) | utbyttbar skala: årsplan (planlagt / undervist / vurdert) eller egen skala (eksamensskalaen del 1 / del 2 / ikke egnet / uavklart tilbys ikke lenger, men filer med den kan åpnes), sett (`omraade`), notater, dekning per kompetansemål; bare fil | overlegg `type: dekning` med `skala` og `skala_namn` |
| **Notat** | lapper, egne piler, områder | overlegg |

## Format som må være klare før lagene
- `fagkart-overlegg/1` (FORMAT.md § Overleggsformat): `type` (`eigenvurdering` | `dekning` | `notat`; et lag leser bare overlegg av sin type) og `oppdatert` (tidsstempel, for sammenslåing) er med, begge valgfrie. Fremdrift i en løype får ingen egen type: den følger av egenvurderingen.
- `loeyper.yaml` i kartmappen (FORMAT.md § Løyper): `id`, `namn`, `skildring`, `nodar` (ordnet liste) og valgfri `maalgruppe`. Lint sjekker at nodene finnes. Bygget har `loeyper` med node-ID-er med prefiks.
- Stabile node-ID-er og `kartversjon` i hvert overlegg (finnes). Ved ny kartversjon vises markeringer på ID-er som ikke finnes i kartet (nye versjoner, utgåtte noder), som «foreldreløse» og skrives tilbake ved nedlasting. De slettes aldri.
- **Egenvurdering som overlegg:** `namn` er alltid «Min egenvurdering» (ingen navnefelt), `skala` er `["ikkje", "delvis", "heilt"]`, og `merke` har én verdi per bygd node-ID. Umarkert er *ukjent*, ikke `ikkje`. Lagringsnøkkel per kart: `fagkart.<KODE>.eigenvurdering` i localStorage holder hele overleggsobjektet, så «Last ned» (`eigenvurdering-<KODE>-<ÅÅÅÅ-MM-DD>.json`) skriver det samme objektet. Eldre lagring lå under læreplankoden (`fagkart.MAT04-02.eigenvurdering`). Når kartkoden er ulik læreplankoden og nøkkelen for kartkoden mangler, kopierer laget ved oppstart merkene til noder med prefikset `<KODE>/` til den nye nøkkelen (én gang; den gamle blir stående, og vertsmodus rører ingenting). Test: `test/migrering.browser.test.mjs`.

## Integrasjoner
- **Frittstående HTML** (elev/lærer): én fil, fungerer uten nett og innebygd i itslearning (iframe). Overlegg i localStorage + «Last ned / Åpne fil».
- **Elevlenke:** `?vising=elev` i URL-en åpner siden i elevvisningen, `?vising=laerar` i lærervisningen. Elevene får lenken med `?vising=elev`, også som `src` i en iframe i itslearning. I elevvisningen står seksjonene «Hva kan jeg?», «Neste steg» og «Løyper» øverst i «Flere valg» (åpne), «Visning» er lukket og «Vis implisitte piler» skjult (`arrangeSide`). Versjonen står under overskriften og i hjelpeboksen, også på mobil. Med `?vising=elev` er «Lærer | Elev» og linjen «Elevvisning er på» i kortet skjult: elevene trenger ikke lærervisningen. Det er rydding, ikke en lås (lærerteksten er fagstoff), og uten parameteren står byttet der. Valget i «Lærer | Elev» huskes (`fagkart.vising` i localStorage). URL-parameteren vinner, og en lenke lagrer ingenting. Lenken inneholder aldri elevdata. Elevenes egenvurdering ligger bare i nettleseren deres og kan lastes ned som fil. Lærervisningen leser ikke elevfiler. Er lagring blokkert (iframe, privat vindu), sier laget fra og viser til «Last ned».
- **Gjennomgang for elever** (`viewer/src/gjennomgang.js`, en egen fil som legges inn av `build.mjs`): Første gang siden er åpen i elevvisningen, lyser et «spotlight» opp ett område om gangen (temaknappene, kartflaten, «Hva kan jeg?», «Flere valg», søk) med en snakkeboble og «Forrige / Neste / Hopp over». Steg med skjulte elementer hoppes over. Aldri i lærervisningen eller vertsmodus. «Ferdig» og «Hopp over» lagrer `fagkart.gjennomgang` = `ferdig` (per side, ikke per kart). Er lagring blokkert, kommer gjennomgangen ikke igjen i samme økt. «Vis gjennomgangen» i hjelpeboksen («?») starter den på nytt. Escape hopper over, piltastene bytter steg. Nettlesertester som åpner elevvisningen, setter `ferdig` på forhånd (`TOUR_DONE` i `test/browser.mjs`). Test: `test/gjennomgang.browser.test.mjs`.
- **Oppdatering og service worker** (`viewer/src/oppdatering.js` og `viewer/src/sw.js`, begge fra `build.mjs`): Adressen til utleggingen står i `publisering.json` i rotmappen (valgfri fil; uten den er adressen tom, og den kan også gis med `--adresse=`). I siden bygges adressen til kartets mappe inn (`<adresse><kode med små bokstaver>/`, for eksempel `…/gfg2/`). `build.mjs` skriver `dist/<KODE>.versjon.json` (`{ kart, versjon, fil }`), `dist/sw.js` og `dist/index.html` (flatt, for lokal bruk), og `dist/publiser/` slik mappen ligger på nettet (`index.html`, `sw.js`, `<sti>/index.html`, `<sti>/<KODE>.versjon.json`, `<sti>/sw.js`; ikke i git). På en side som ligger på en server (http/https), registrerer `oppdatering.js` `./sw.js`. Den svarer fra cachen `fagkart` og henter siden på nytt i bakgrunnen (stale-while-revalidate; cache-nøkkelen er uten spørrestreng, så `?vising=elev` og `?vising=laerar` deler kopi), unntatt `*.versjon.json`, som alltid går til nettet. Første besøk lagres ved at siden sender `{ type: 'fagkart:oppdater', url }`. Samme melding fra «Last på nytt» gir en fersk kopi og svaret `{ type: 'fagkart:oppdatert' }`, og så laster siden på nytt (senest etter 3 s). Siden leser `./<KODE>.versjon.json` (`cache: 'no-store'`) når kartet er klart, høyst én gang i timen (`fagkart.<KODE>.versjonsjekk`). Er versjonen nyere (tall for tall, «2026.10» > «2026.2»; ikke lesbar og ulik = nyere), kommer stripen `#oppdatering` (`role="status"`) med «Last på nytt» og «Senere» (skjult resten av økten). En nedlastet kopi (`file://`) sjekker bare når adressen er satt, og stripen har da lenken «Åpne ny versjon» til kartets mappe på nettet. Alle feil er stille, uten nett sendes det ingen forespørsel, og i vertsmodus (`?vising=faglogg`) skjer ingenting. Test: `test/oppdatering.browser.test.mjs`.
- **Hva er nytt** (`viewer/src/endringar.js`, `renderNytt` i `app.js`, `dist/<KODE>.endringar.json` fra `scripts/endringar.py`; FORMAT.md § Endringer og § Endringslogg): `build.mjs` legger filen inn som `<script id="fagkart-endringar">` (`null` når kartet ikke har logg) og kopierer den til `publiser/<sti>/`. Hjelpeboksen («?») har `#nytt` etter versjonslinjen: «Hva er nytt i <versjon>», dato og sammendrag, og så listene «Nytt», «Endret» og «Slettet» (over ti rader viser de åtte første og «Vis n til») med nodenavn som knapper (`linkbtn`) som velger noden (`select`; hjelpeboksen lukker seg, og en skjult forkunnskapsnode får «Vis forkunnskaper» på) og «n nye piler · m fjernet». Slettede noder er vanlig tekst. Eldre versjoner ligger i `<details>` «Tidligere versjoner», og en versjon uten utregnede lister (`utrekna: false`) viser bare sammendraget. I lærervisningen står feltnavnene etter navnet i «Endret». Elevvisningen har de samme listene uten feltnavn. Boksen tegnes på nytt når «Lærer | Elev» byttes. `endringarView(data, { elev })` i `endringar.js` er en ren funksjon (testet uten nettleser), og DOM-en ligger i `app.js`. Stripen «Ny versjon» (forrige punkt) har knappen «Hva er nytt». Den gjør det samme som «Last på nytt» og setter `sessionStorage['fagkart.nytt'] = '1'`. Ved start fjerner siden nøkkelen og åpner hjelpeboksen med «Hva er nytt» synlig. Knappen finnes bare på en side som ligger på en server (ikke i en nedlastet kopi). Tester: `test/endringar.test.mjs`, `test/endringar.browser.test.mjs`, `test/oppdatering.browser.test.mjs`.
