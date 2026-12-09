#!/bin/bash
# Bygger fagkartet til fagkart.pgelisa.no hos one.com: mappen dist/publiser/, som Elisabeth laster opp, og en zip-fil med det samme.
# Oppskriften står i docs/opplasting-one-com.md.
#
# Bruk:
#   ./pakke.sh                        bygg og lag zip-fila
#   ./pakke.sh ../fagkart-offentlig   i tillegg: kopier utgaven til det offentlige repoet og lag en commit der
#
# To sikringer:
#   1. Bygget stopper hvis du ikke står på main, eller hvis du har endringer som ikke er committet
#      (det bygde kartet i dist/ teller ikke). Da er det du laster opp, alltid noe som også ligger i git.
#      For å prøve noe uten sikringen: FAGKART_TEST=1 ./pakke.sh  (da kan du ikke oppdatere det offentlige repoet)
#   2. Med en mappe som argument kopieres utgaven til det offentlige repoet med scripts/lag_offentlig_kopi.sh,
#      og det lages en commit med versjonsnummeret. Du pusher selv etterpå.
set -euo pipefail
cd "$(dirname "$0")"

offentlig="${1:-}"
test_modus="${FAGKART_TEST:-}"

stopp() { echo; echo "STOPP: $1" >&2; exit 1; }

# ---- Sikring 1: main og ingen ulagrede endringer ----
gren=$(git rev-parse --abbrev-ref HEAD)
ulagret=$(git status --porcelain -- . ':(exclude)dist' ':(exclude)pakker')
if [ -n "$test_modus" ]; then
  [ -z "$offentlig" ] || stopp "FAGKART_TEST kan ikke brukes sammen med det offentlige repoet. Bygg fra main uten endringer."
  echo "Testbygg: sjekken av gren og ulagrede endringer er slått av. Ikke last opp denne zip-fila."
else
  [ "$gren" = "main" ] || stopp "Du står på grenen «$gren». Bytt til main med «git checkout main» og hent det siste med «git pull»."
  if [ -n "$ulagret" ]; then
    echo "$ulagret" | sed 's/^/  /' >&2
    stopp "Du har endringer som ikke er committet (se lista ovenfor). Commit dem, eller angre dem, før du bygger."
  fi
fi

# ---- Sjekk det offentlige repoet før vi bygger, så vi ikke stopper halvveis ----
if [ -n "$offentlig" ]; then
  [ -d "$offentlig/.git" ] || stopp "Fant ikke git-repoet «$offentlig». Klon det med «git clone https://github.com/PGelisa/fagkart-offentlig $offentlig»."
  offentlig=$(cd "$offentlig" && pwd)
  [ -z "$(git -C "$offentlig" status --porcelain)" ] || stopp "Det offentlige repoet ($offentlig) har endringer som ikke er committet. Rydd der først."
fi

# ---- Bygg ----
python3 scripts/lint.py GFG2
python3 scripts/bygg.py GFG2
rm -rf dist/publiser
(cd viewer && node build.mjs)
versjon=$(python3 -c "import json; print(json.load(open('dist/GFG2.json'))['versjon'])")
commit=$(git rev-parse --short HEAD)

# ---- Zip-fila ----
mkdir -p pakker
fil="pakker/fagkart-$versjon-$(date +%Y-%m-%d).zip"
rm -f "$fil"
(cd dist/publiser && zip -qr "../../$fil" . -x 'innspel/*')
echo
echo "Ferdig: versjon $versjon, bygd fra $gren $commit."
echo
echo "Last opp innholdet i mappen dist/publiser/ til rotmappen for fagkart.pgelisa.no:"
(cd dist/publiser && ls -1p | sed 's/^/  /')
echo "Zip-fila med det samme innholdet: $fil"
# On a Mac, open the folder in Finder, so the files can be dragged straight into the file manager at one.com
if [ -z "$test_modus" ] && command -v open >/dev/null 2>&1 && [ "$(uname)" = "Darwin" ]; then open dist/publiser; fi

# Det bygde kartet i dist/ ligger i git. Er det endret, må det committes også.
if [ -n "$(git status --porcelain -- dist)" ]; then
  echo
  echo "Merk: det bygde kartet i dist/ er endret. Commit det med"
  echo "  git add dist && git commit -m \"Bygget kart, versjon $versjon\" && git push"
fi

# ---- Sikring 2: den offentlige kopien ----
if [ -n "$offentlig" ]; then
  echo
  scripts/lag_offentlig_kopi.sh "$offentlig"
  git -C "$offentlig" add -A
  if [ -z "$(git -C "$offentlig" status --porcelain)" ]; then
    echo "Det offentlige repoet har allerede denne utgaven. Ingen ny commit."
  else
    git -C "$offentlig" commit -q -m "Geofag 2, versjon $versjon" -m "Bygd fra PGelisa/fagkart-geofag2, commit $commit."
    echo "Commit i det offentlige repoet: «Geofag 2, versjon $versjon»."
    echo "Se over og push selv:"
    echo "  cd \"$offentlig\" && git show --stat && git push -u origin HEAD"
  fi
fi
