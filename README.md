# Mobilegestalt-roby

App iOS de Roby, version **2.0** — aperçu local MobileGestalt / Dynamic Island.

> **Aperçu local — ne modifie pas iOS.** Cette app ne touche pas au vrai
> fichier MobileGestalt de l'iPhone, n'utilise aucun sandbox escape et ne
> change ni le modèle ni le CPU. Les réglages restent dans l'app.

## Fonctions

- **Accueil** : modèle et version iOS réels lus dans l'app, badge
  compatibilité « iOS 27.0–27.2.1 : ne mets pas à jour », checklist
  sauvegarde / zoom d'écran par défaut / mises à jour auto.
- **Île** : aperçu animé de la pilule Dynamic Island dans l'app
  (musique, minuteur, appel, charge), layouts iPhone Air / 14 Pro / 16 Pro,
  taille et position réglables et gardées.
- **Tweaks** : bibliothèque avec recherche, catégories, presets rapides
  (Dynamic Island, Écran, Batterie, Fun), compteur d'activés,
  export/import des réglages en JSON, tout réinitialiser.
  Les anciennes clés `tweak.*` sont conservées : installer par-dessus
  l'ancienne version garde les réglages.
- **Entrées** : éditeur JSON local (import, ajout, modification, export),
  gardé dans l'app.

Bundle ID : `dev.robz1234.mobilegestalt` (même que l'ancienne app
MobileGestalt-iOS, pour installer par-dessus avec SideStore).

## Build

L'icône 1024 est générée au build par `scripts/make_icon.py`
(pas de binaire dans le repo). Le workflow GitHub Actions
`.github/workflows/ios.yml` génère l'icône, installe XcodeGen en
binaire épinglé, compile en non signé et publie l'artefact
`MobileGestalt-IPA`. L'IPA non signé s'installe avec SideStore
(signature gratuite 7 jours).
