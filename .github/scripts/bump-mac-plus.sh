#!/usr/bin/env bash
# Met à jour Casks/mac-plus.rb (version + sha256) à partir de la version publiée.
# 1. lit la version annoncée par https://macplus.pro/version.json
# 2. télécharge le DMG immuable /download/MAC-Plus-<version>.dmg
# 3. vérifie que l'app du DMG porte bien cette version (Info.plist), puis réécrit le cask.
# Sortie : "changed=true|false" et "version=X" ajoutés à $GITHUB_OUTPUT s'il existe.
# Dépendances : curl, python3, et 7-Zip ≥ 21 (paquet « 7zip », installé par le workflow).
set -euo pipefail

CASK="${CASK:-Casks/mac-plus.rb}"
SITE="${SITE:-https://macplus.pro}"
APP_NAME="${APP_NAME:-MAC +.app}"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
out() { [ -n "${GITHUB_OUTPUT:-}" ] && echo "$1" >> "$GITHUB_OUTPUT"; echo "$1"; }

curl -fsSL --retry 3 -H 'Cache-Control: no-cache' -o "$work/version.json" "$SITE/version.json"
version="$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$work/version.json")"
if ! printf '%s' "$version" | grep -Eq '^[0-9]{1,4}(\.[0-9]{1,4}){1,2}$'; then
  echo "::error::version inattendue: $version" >&2
  exit 1
fi

current_version="$(sed -nE 's/^[[:space:]]*version "([^"]*)".*/\1/p' "$CASK")"
if [ "$version" = "$current_version" ]; then
  out "changed=false"
  exit 0
fi

curl -fsSL --retry 3 -o "$work/app.dmg" "$SITE/download/MAC-Plus-$version.dmg"
sha="$(sha256sum "$work/app.dmg" | cut -d' ' -f1)"

# Garde-fou : l'app contenue dans le DMG doit porter la version annoncée.
# Les DMG récents sont en APFS : il faut 7-Zip ≥ 21 (paquet « 7zip », commande 7zz ou 7z),
# l'ancien p7zip 16 ne les lit pas. -r : Info.plist trouvé que l'app soit à la racine du
# DMG (cas actuel) ou dans un sous-dossier (volume HFS+). Si le filtre ne donne rien,
# on extrait tout.
SEVENZIP="$(command -v 7zz || command -v 7z)"
mkdir -p "$work/x"
"$SEVENZIP" x -y -o"$work/x" "$work/app.dmg" "$APP_NAME/Contents/Info.plist" -r >/dev/null 2>&1 || true
plist="$(find "$work/x" -path "*$APP_NAME/Contents/Info.plist" 2>/dev/null | head -n1)"
if [ -z "$plist" ]; then
  "$SEVENZIP" x -y -o"$work/x" "$work/app.dmg" >/dev/null 2>&1 || true
  plist="$(find "$work/x" -path "*$APP_NAME/Contents/Info.plist" 2>/dev/null | head -n1)"
fi
if [ -z "$plist" ]; then
  echo "::error::Info.plist de $APP_NAME introuvable dans le DMG" >&2
  exit 1
fi
inner="$(python3 -I -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb"))["CFBundleShortVersionString"])' "$plist")"
if [ "$inner" != "$version" ]; then
  echo "::error::le DMG $version contient l'app $inner" >&2
  exit 1
fi

sed -i -E \
  -e "s/^([[:space:]]*version )\"[^\"]*\"/\1\"$version\"/" \
  -e "s/^([[:space:]]*sha256 )\"[0-9a-f]{64}\"/\1\"$sha\"/" \
  "$CASK"

out "changed=true"
out "version=$version"
