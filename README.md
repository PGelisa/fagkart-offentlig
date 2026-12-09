# Jordens puls – fagkart for Geofag 2

Et interaktivt fagkart over læreplanen i Geofag 2 (GFG01-03). Kartet viser kompetansemålene, begrepene og forklaringene i faget, hva eleven bør kunne fra før, og hvordan alt henger sammen. Elever kan se hva de bør repetere, og hva som er neste steg. Lærere kan bruke kartet når de planlegger.

Det er læreplanen som styrer innholdet. Kartet har de samme åtte delene som læreboken *Jordens puls*, 2. utgave, av Elisabeth Engum, og noe av teksten er hentet derfra.

Kartet er et utkast. Det er laget med hjelp av KI (Claude) og kan ha faglige feil. Finner du en feil, kan du [opprette en issue](https://github.com/PGelisa/fagkart-offentlig/issues).

## Åpne kartet

- **På nett:** <https://fagkart.pgelisa.no/geofag2/>
- **Elevvisning:** <https://fagkart.pgelisa.no/geofag2/?vising=elev> viser kartet uten lærertekstene, men med «Hva kan jeg?» og «Neste steg».
- **I itslearning:** Legg inn elevvisningen som en vanlig lenke. Den åpnes i en ny fane.
- **Nedlastet kopi:** `dist/GFG2.html` er én fil som virker uten nett. Last den ned og åpne den i nettleseren.

Begynn på **Tema**, som er oversikten over de åtte delene. Gå videre til **Kart** og **Detalj** med knappene eller ved å zoome, og klikk på en node for å se forklaring, eksempel og vanlig misforståelse.

## Forkunnskaper

Kartet viser hva eleven har møtt før Geofag 2, langs tre veier.

- **VG1** er kravet til forkunnskaper, som alle elever har. Det er naturfag vg1, geografi og matematikk 1P eller 1T, med naturfag og matematikk fra ungdomsskolen.
- **VG1 → GFG1** gjelder elever som også har hatt Geofag 1.
- **VG1 → FYS1** gjelder elever som også har hatt Fysikk 1.

Geofag 1 og Fysikk 1 er ikke krav, men gir støtte. Velg veien under «Flere valg», så viser kartet hva som er nytt og hva som er repetisjon for deg.

## Ingen elevdata

Kartet samler ikke inn noe. Det en elev markerer i «Hva kan jeg?», blir liggende i nettleseren til eleven og kan lastes ned som fil. Det sendes ikke noe sted. Dette repoet inneholder heller ingen elevdata, og det skal aldri gjøre det.

## Gjenbruk og sitering

- **Innhold** (`kart/` og dataene som bygges fra det): © Elisabeth Engum, alle rettigheter forbeholdt. Se `LICENSE-innhold`.
- **Kode** (`scripts/`, `viewer/`, `tests/`, `schema/` og `pakke.sh`): MIT-lisens (se `LICENSE`). Logoene til «PGelisa på tur» i `viewer/src/pgelisa/logo/` har ikke MIT-lisensen. De er © Elisabeth Engum, alle rettigheter forbeholdt.
- **Læreplantekst** (`kjelder/`): Teksten kommer fra Utdanningsdirektoratet. Læreplanene er fastsatt som forskrift og er ikke vernet av opphavsrett (åndsverkloven § 14), men oppgi kilden.

Slik kan du sitere kartet.

> Engum, E. (2026). *Jordens puls – fagkart for Geofag 2* (versjon 2026.1). https://fagkart.pgelisa.no/geofag2/

## Bygge selv

Du trenger Python 3 og Node.js.

```
pip install -r requirements.txt
python3 scripts/lint.py GFG2
python3 scripts/bygg.py GFG2
python3 -m unittest discover -s tests
cd viewer && npm ci && node build.mjs ../dist/GFG2.json
```

`node build.mjs` lager `dist/GFG2.html`. Dataformatet står i [`docs/FORMAT.md`](docs/FORMAT.md), og oppbygningen av visningen står i [`docs/ARKITEKTUR.md`](docs/ARKITEKTUR.md). Feltnavnene i dataformatet er nynorsk, fordi formatet kommer fra verktøyet kartet bygger på.

## Innspill og rettinger

Faglige feil, uklare forklaringer og forslag tas gjerne imot som [issues](https://github.com/PGelisa/fagkart-offentlig/issues). Skriv hvilken node det gjelder (navnet i kartet eller ID-en), hva du mener er feil, og helst hva som bør stå i stedet.

Repoet er en enveiskopi. Endringene gjøres et annet sted og kommer hit med neste utgave, med én commit per utgave. Pull requests blir lest, men ikke flettet direkte.

Skriv aldri navn, vurderinger eller andre opplysninger om elever i issues, pull requests eller filer, heller ikke som eksempler.

## Kilder

- Læreplanene fra Utdanningsdirektoratet: geofag (GFG01-03), naturfag (NAT01-04), geografi (GEO01-02), matematikk 1.–10. trinn (MAT01-05), 1P (MAT08-01) og 1T (MAT09-02), og fysikk (FYS01-02). Teksten ligger ordrett i `kjelder/`.
- Engum, E. *Jordens puls*, 2. utgave (under arbeid).

## Hvem har laget det

Elisabeth Engum, med hjelp av KI (Claude).

Formatet, skriptene og visningen bygger på Fagkart av Torodd F. Ottestad (lektorodd/fagkart, MIT-lisens). Visningen er oversatt til bokmål og tilpasset dette kartet.
