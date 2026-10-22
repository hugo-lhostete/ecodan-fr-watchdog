#!/usr/bin/env bash
# Prépare build.yaml, ota.yaml et secrets.yaml pour construire le firmware
# gekkekoe/esphome-ecodan-hp (esp32s3, zone 1, français) + chien de garde ESP.
#
# usage : scripts/prepare_build.sh <dossier-amont-clone-au-tag> <tag-amont> <version-wd> <owner/repo-du-depot>
# Lancé depuis la racine de CE dépôt ; produit build.yaml, ota.yaml, secrets.yaml, VERSION_STRING, MANIFEST_TEMPLATE.json
set -euo pipefail
UP="$1"; TAG="$2"; WD="$3"; OWN="$4"
UPSTREAM="gekkekoe/esphome-ecodan-hp"
BOARD="${BOARD:-esp32s3}"
LANG_CODE="${LANG_CODE:-fr}"
PREFIX="${BOARD}-z1-${LANG_CODE}-${TAG}-wd${WD}"

printf 'wifi_ssid: dummy\nwifi_password: dummydummydummy\n' > secrets.yaml
echo "$PREFIX" > VERSION_STRING

# 1) gabarit amont du même tag + mêmes substitutions que le workflow amont
sed "s/esp32s3.yaml,/${BOARD}.yaml,/g; \
     s/ecodan-labels-en.yaml,/ecodan-labels-${LANG_CODE}.yaml,/g; \
     s/confs\\/wifi.yaml/confs\\/wifi-ota.yaml/g" "$UP/ecodan-esphome.yaml" > build.yaml

# 2) tout ce qui venait de 'main' est figé sur le tag amont (reproductible)
sed -i "s#esphome-ecodan-hp@main#esphome-ecodan-hp@${TAG}#; s#^\(\s*\)ref: main#\1ref: ${TAG}#" build.yaml

# 3) notre chien de garde (fichier local de CE dépôt), inséré en tête de 'packages:'
sed -i "0,/^packages:/s##packages:\n  ecodan_watchdog: !include confs/ecodan-watchdog.yaml#" build.yaml

# 4) mise à jour OTA : source = NOTRE dépôt, version = PREFIX
sed "s#${UPSTREAM}#${OWN}#g; s/FIRMWARE_VERSION/${PREFIX}/g" "$UP/confs/ota.yaml" > ota.yaml
echo "<<: !include ota.yaml" >> build.yaml

# 5) gabarit de manifeste amont, repointé sur notre dépôt
sed "s#${UPSTREAM}#${OWN}#g" "$UP/json/manifest.json" > MANIFEST_TEMPLATE.json

# 6) garde-fous : on échoue tôt si une substitution n'a pas pris
grep -q "ref: ${TAG}" build.yaml            || { echo "ERREUR: ref amont non figé"; exit 1; }
grep -q "ecodan_watchdog:" build.yaml       || { echo "ERREUR: watchdog non inséré"; exit 1; }
grep -q "ecodan-labels-${LANG_CODE}.yaml" build.yaml || { echo "ERREUR: langue non appliquée"; exit 1; }
grep -q "${OWN}/releases/latest/download/manifest.json" ota.yaml || { echo "ERREUR: source OTA non repointée"; exit 1; }
if grep -n "esphome-ecodan-hp@main\|ref: main" build.yaml; then echo "ERREUR: reste du 'main'"; exit 1; fi
echo "OK: $PREFIX"
