# ecodan-fr-watchdog : firmware Ecodan (gekkekoe) + chien de garde dans l'ESP

Ce dépôt n'embarque **pas** le code du firmware : il le reconstruit à chaque nouvelle
release de `gekkekoe/esphome-ecodan-hp` (AtomS3 Lite = `esp32s3`, zone 1, français) en y
ajoutant `confs/ecodan-watchdog.yaml`, puis publie le binaire et un `manifest.json`.
L'entité Home Assistant « Firmware Update » de l'ESP pointe sur CE dépôt : chaque mise à
jour reçue par HA contient donc déjà le chien de garde.

```
release amont (gekkekoe)  ──►  Actions (quotidien, délai 2 j)  ──►  release ici « <tag>-wd<N> »
                                                                          │ manifest.json
                              HA : update.ecodan_heatpump_firmware_update ◄┘   (entité inchangée)
```

## Mise en place (une fois)

1. Créer un dépôt GitHub **public** (le manifeste doit être téléchargeable sans jeton ;
   il ne contient que ces fichiers, aucun secret, aucun identifiant wifi).
2. Y pousser le contenu de ce dossier (`confs/`, `scripts/`, `.github/`, `WATCHDOG_VERSION`, `README.md`).
3. Onglet *Actions* → « Build Ecodan FR + chien de garde ESP » → *Run workflow*
   (laisser `upstream_tag` vide). Durée : 10 à 20 min.
   Une erreur ici est sans conséquence : rien n'est publié, rien n'est flashé.
4. Quand la release `<tag>-wd1` existe : télécharger `esp32s3-z1-fr-<tag>-wd1.ota.bin`.
5. **Premier flash** : page d'upload de l'ESP (`http://192.168.1.89/update`, à vérifier ;
   sinon via une autre voie OTA), fichier `.ota.bin`. Ne PAS utiliser le `.factory.bin`
   (il efface le wifi et les réglages). Les valeurs mémorisées (réglages Auto-Adaptatif,
   bornes, etc.) sont conservées : les ids n'ont pas changé.
6. Dans HA, vérifier l'apparition des 9 entités « Watchdog HA: … » et que l'entité
   « Firmware Update » affiche bien la version `…-wd1`.

## Ensuite, automatique

- Tous les jours à 05:17 UTC le workflow regarde la dernière release amont. Si elle a
  ≥ 2 jours et n'a pas encore été construite, il la construit avec le watchdog.
- HA voit alors une mise à jour disponible sur l'entité « Firmware Update ».
  Recommandation : l'installer à la main (ou via une automatisation avec délai et heure
  creuse). Le redémarrage de l'ESP dure environ 1 min ; le watchdog laisse à HA un délai
  complet (45 min par défaut) pour reprendre la main après le démarrage.
- Modifier le watchdog : éditer `confs/ecodan-watchdog.yaml`, incrémenter `WATCHDOG_VERSION`,
  pousser : la construction part toute seule (déclencheur `push`).

## Retour arrière

Flasher le `.ota.bin` stock de gekkekoe (`esp32s3-z1-fr-<tag>.ota.bin`) par la même page
d'upload. Avant : remettre la PAC en « Courbe de compensation » (le watchdog disparaît
avec ce firmware).

## Garde-fous du pipeline

- `scripts/prepare_build.sh` fige tout sur le tag amont (plus de `main` flottant) et échoue
  si une substitution n'a pas pris.
- `esphome config` est exécuté avant la compilation.
- Une release amont qui change la liste de fichiers ou les ids fera échouer la construction
  (GitHub t'écrit) au lieu de produire un firmware incohérent.
- Vérifié ici : `esphome config` valide sur le tag `2026-10-20.01` avec le watchdog.
  Non vérifié ici : la compilation C++ (réseau du bac à sable bloqué) ; c'est la première
  exécution d'Actions qui la valide.
