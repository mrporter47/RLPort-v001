# Rapport RLPort 0.0.2 — 22 décembre 2026

## Résultats constatés sur 0.0.1
- Rocket League lancé avec Wine Linux / Obelisk, Epic authentifié et chemin
  RocketLeague_EAC.exe. Le log confirme les premières images, pas le résultat
  d'une partie complète ni l'état des serveurs.
- Le lancement utilise le runtime Voile v26.3.0-27 (installé séparément).
- Log : 13:18:13 moteur lancé, 13:20:51 état thermique fair, 13:21:12
  premières images, 13:23:06 état thermique serious. Environ 179 s entre
  démarrage Linux et premières images ; 114 s entre les premières images
  et l'état serious. Le run suivant commence encore en serious.
- JIT : 768 Mio demandés, 624 Mio obtenus ; exécution vérifiée. Budget LKD
  4500 Mio et swap maximal configuré 8192 Mio : ce ne sont pas des mesures
  d'utilisation réelle.
- FPS menu non plafonné 80–110 selon l'utilisateur.
- Pas de plan de disposition tactile dans le log Linux. Le système tactile est
  activé globalement mais la disposition peut être vide.

## Diagnostic source confirmé
Le code de ContentView.swift (TouchControlsOverlay) charge une disposition initiale
en Wine iOS. ObeliskLinuxTouchControls dans ObeliskLinuxBCD.swift se limite à
dessiner model.controls et à configurer les identifiants déjà présents. Une liste
vide donne zéro commande. La route Linux passe par un autre cycle de vie et
n'applique pas cette initialisation. La cause exacte sur l'appareil devra être
confirmée avec un test du correctif.

La règle intégrée à 0.0.1 ciblait RocketLeague.exe et RocketLeague_EAC.exe, alors que
l'entrée Epic pouvait pointer vers Launcher.exe. Le log ancien montre précisément
l'application de la règle standard. L'identifiant Epic stable prévu par la source
est Sugar. La route Linux déjà existante lance RocketLeague_EAC.exe, avec
authentification Epic et protection d'origine.

## Modifications du patch
| Fichier | Modification |
| --- | --- |
| ObeliskLinuxBCD.swift | Route Linux automatique pour Sugar ; réglage correspondant verrouillé ; préchargement Xbox si disposition vide, enregistrement précoce, menu de secours, reconfiguration lors d'un changement de visibilité, état ou disposition ; log du plan ; état thermique dans HUD. |
| BCDLiveFrontEnd.swift | Carte de configuration non bloquante : runtime (téléchargement officiel et vérification existants), Epic (connexion existante), jeu (détection de fichiers), rappel JIT. La carte disparaît automatiquement quand tout est présent ; Plus tard la masque pour la session. |
| ContentView.swift | Titre RLPort et contrôle de présence du runtime avant demande JIT sur la route Linux. |
| Info.plist | Nom RLPort, version 0.0.2, build 1009. Pas de changement de bundle ID, URL schemes ni chemins. |
| AppIcon asset catalog | Trois icônes originales 1024x1024, standard, sombre et teintée. |

## Performances
L'état thermique est ajouté au HUD en réutilisant le sondage 0,5 seconde déjà
existant ; il ne force aucun nouveau plafond. Aucun réglage hypothétique CPU,
shader, GPU, swap, RAM ou JIT n'a été changé : la source applique déjà des
valeurs codées en dur dans le moteur Linux, et il n'existe pas de mesure de
bottleneck CPU/GPU dans ces logs. La résolution existante et les réglages
du jeu restent inchangés, pour éviter d'augmenter la charge de rendu ou de
surécrire une configuration fonctionnelle. Une limite FPS dans Rocket League
est une expérience contrôlée (60/90/illimité suivant options disponibles),
pas une promesse de performance. Aucune modification des protections.

## Vérifications effectuées
- IPA 0.0.1 de référence toujours présente et SHA256 vérifié :
  f2bca19d6e89129a3f861b09a36c851115a26b86bfe63d984365985cafd89b2e
- Sources récupérées du commit 14952bb1a83d10d1e9853070aa4fe62d3d8b24e3
  et hashées avant modification.
- git apply --check puis git apply dans une copie isolée : succès.
- Toutes les empreintes des fichiers patchés vérifiées, trois PNG valides,
  six tests statiques réussis.
- Fonction de lancement Epic, script de lancement Linux et applyGameEnvironment
  comparés au code initial : identiques.
- Aucun changement de binaire, d'IPA existante, de runtime ou des données du jeu.
- Aucun dépôt modifié, aucune dépense et aucune exécution Actions.

## Limite de compilation
L'environnement local est Linux x86-64, sans Xcode ni SDK iOS.
Le workflow exact .github/workflows/build-ipa.yml du fork MrBouza/bcd-games choisit
xcode-27 pour son propre dépôt, macos-15 pour les autres. L'ajout du moteur
Obelisk, certains composants précompilés et l'export IPA y sont conditionnés
au nom de dépôt ; les autres chemins incluent des étapes OTA privées. Le
workflow actuel du dépôt RLPort-v001/wine-linux cible Madeira fbad430..., pas
le commit BCD de l'IPA fonctionnelle. Les caches précédents ne démontrent pas
une compatibilité avec ce build. Le Swift et le catalogue d'assets compilés
ne peuvent pas être mis à jour en modifiant simplement le ZIP IPA. Il faut
un build Xcode vérifié du commit exact, avec dépendances correspondantes.
Les quotas et le type de runner doivent être vérifiés avant tout nouveau run ;
aucun run n'a été initié et le quota n'a donc pas été consommé ni confirmé.
Pas d'IPA 0.0.2 ni SHA256 d'IPA à cette étape. SHA256 fourni seulement pour
l'archive des sources/patch ; compilation, installation, manette et gains de
performances non validés sur iPhone.

## Sources
- https://github.com/MrBouza/bcd-games/tree/14952bb1a83d10d1e9853070aa4fe62d3d8b24e3
- logs fournis dans la conversation, BCD log (the run before)(2).txt et BCD log(2).txt.
- Includes work from BCD by thebcd69 (https://github.com/thebcd69/bcd-games).
