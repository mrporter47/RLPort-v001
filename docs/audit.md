# Audit initial — 21 décembre 2026

## Sources consultées et preuves

- [Madeira Git tree](https://github.com/willfaust/Madeira/tree/fbad430410b4075192166172447c859714726de9), arbre du commit et .gitmodules : les quatre révisions fournies sont les gitlinks du commit, vérifiées aussi dans chacun des dépôts publics. HEAD de main annoncé identique au moment de l'audit. Ne pas mettre à jour les sous-modules indépendamment.
- [BUILDING.md](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/docs/BUILDING.md), [workflow](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/.github/workflows/build.yml), [build-ipa.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build-ipa.sh), [package-ipa.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/package-ipa.sh) et [ci-input-key.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/ci-input-key.sh) lus à la révision exacte. Le build-ipa.sh orchestre les compilations, et n'exécute pas le build i386 lorsque GITHUB_ACTIONS=true : étape dédiée nécessaire.
- Le workflow upstream utilise Xcode 27, notamment pour des champs SDK dans la partie ntdll. [Image officielle](https://blog.github.com/changelog/2026-10-15-xcode-27-runner-image-generally-available/) : xcode-27 existe en standard ARM64, xlarge n'est pas nécessaire. La présence du label n'établit pas la capacité/quota du compte ni la cause de l'ancien échec; le préflight devra le prouver.
- [Configurations officielles GitHub](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) : runner ARM64 standard M1, 3 cœurs, 7 Go RAM, 14 Go SSD. Ce n'est pas le matériel cible, uniquement la machine de compilation.
- [Facturation Actions](https://docs.github.com/en/billing/concepts/product-billing/github-actions) et [prix runners](https://docs.github.com/en/billing/reference/actions-runner-pricing) : à la date de l'audit, GitHub Free annonce 12 USD de calcul inclus et 500 Mo de stockage artifact partagé, macOS standard 0,062 USD/min. Théoriquement 193 min macOS au maximum (si aucune autre consommation). Recontrôler au moment du build, la facturation réelle et les limites de dépense ne sont pas accessibles dans l'outil utilisé. Le premier build upstream annoncé en plusieurs heures peut dépasser ce quota. Les caches limitent les reconstructions, ne garantissent pas une construction complète dans un seul mois.
- [Rocket League exigences](https://www.epicgames.com/help/c-37599050/c-42869540/a10011593) : Windows 64 bits/DX11. [Annonce EAC](https://www.rocketleague.com/news/easy-anti-cheat-comes-to-rocket-league-on-pc-today) : EAC exigé pour le multijoueur PC depuis le 28 avril 2026. Aucune preuve d'une prise en charge iOS/FEX/Wine de cette chaîne.
- [Apple mémoire étendue](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.extended-virtual-addressing), [limite de mémoire accrue](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit). Madeira demande ces deux capacités, allow-jit et get-task-allow; les droits effectivement accordés à une signature et la mémoire réellement utilisable doivent être contrôlés sur l'iPhone. Le README upstream indique iOS 26 ou plus récent comme plateforme fiable, la compatibilité exacte de l'OS cible reste à vérifier.
- Overlay local exécuté deux fois sur le vrai .pbxproj et Info.plist épinglés. Les tests synthétiques de refus de version/bundle incorrect, de ZIP et de métadonnées ne sont pas des tests de vrais binaires. YAML analysé localement par PyYAML, pas encore par le service GitHub Actions.

## Diagnostic runner — 21 décembre 2026

- [Préflight n°1](https://github.com/mrporter47/RLPort-v001/actions/runs/50886149213) : la garde Ubuntu a réussi, le job macOS a été annulé avant attribution d'un runner. Le message d'erreur indique une non-acquisition du runner hébergé et une erreur interne. Cela ne démontre ni une incompatibilité de Madeira, ni un épuisement de quota, ni une cause interne précise chez GitHub.
- [Runners standard](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) : `macos-26`, `macos-15`, `macos-latest`, `xcode-27` sont des options ARM64 standard (dans la limite du quota privé). La disponibilité annoncée n'est pas une garantie de capacité immédiate. Pas de runner large ni de facturation modifiée.
- [Image macos-26 ARM64](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md) : Xcode 26.6 et SDK iOS 26.5 sont documentés. Xcode 27 n'est pas listé sur cette image ; `xcode-27` reste l'option dédiée pour le SDK 27.
- [Documentation de build épinglée](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/docs/BUILDING.md) : LLVM iOS a été compilé avec Xcode 26.6 et le target Debug de l'application a été lié avec Xcode 26.6 / SDK iOS 26.5. [ntdll-unix](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/build/ntdll-unix/build.sh) détecte le champ rusage optionnel ; [test rusage](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tests/host/check-rusage-sdk.py) teste les deux dispositions. Le script [générateur de shaders](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/build-shader-headers.sh) adapte conditionnellement la signature Metal modifiée avec Xcode 27. Le SDK 27 n'est donc pas strictement requis pour toutes les étapes. Ce n'est pas une validation d'une construction complète de Madeira sur le runner GitHub, ni de l'exécution sous iOS.
- Le workflow propose désormais uniquement `macos-26` (défaut) et `xcode-27` (choix manuel). Il sélectionne explicitement Xcode 26.6 sur macos-26, vérifie les versions de SDK et l'architecture puis journalise l'image. Les caches sont séparés. Aucun changement automatique de runner, aucun nouveau déclenchement, aucune compilation.

## Alternative de secours — 21 décembre 2026

- Le [préflight n°2](https://github.com/mrporter47/RLPort-v001/actions/runs/50910146156) a passé la garde Ubuntu mais reste en attente du runner macos-26 au moment du diagnostic. Budget Actions vérifié dans le compte : 0 USD supplémentaire bloqué, 12 USD de calcul inclus, 0,5 Go de stockage inclus.
- [Image macos-15 ARM64](https://github.com/actions/runner-images/blob/main/images/macos/macos-15-arm64-Readme.md) : Xcode 26.3 / SDK iOS 26.2 disponibles, Xcode 16.4 est le défaut de l'image. La sélection explicite évite d'utiliser ce dernier. La garde limite ce troisième runner au préflight expérimental ; aucun composant ne sera compilé dessus sans validation préalable. Aucune relance automatique ni run concurrent demandé.
- La [release officielle Madeira v0.2.0](https://github.com/willfaust/Madeira/releases/tag/v0.2.0) est une véritable IPA upstream, mais le tag pointe sur `5fda6a0e9543e5de1df010aff35748ab913fd0d9` (40 commits avant le verrou RLPort). Aucun artefact exact du commit verrouillé n'a été trouvé dans la liste des artefacts upstream consultée. L'IPA publique n'est ni RLPort, ni une preuve de fonctionnement de Rocket League ; ne pas la renommer pour simuler une compilation de RLPort.

## Compilation croisée Intel — 21 décembre 2026

- Les trois exécutions ARM64 ont passé la garde Ubuntu mais n'ont pas exécuté leurs étapes macOS. La n°2 a été annulée après 13 minutes d'attente ; GitHub a indiqué des contraintes de capacité. [N°3](https://github.com/mrporter47/RLPort-v001/actions/runs/50912811940) a également échoué avant le démarrage du job macOS.
- [Image standard Intel macos-26](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-Readme.md) : Xcode 26.6 / SDK iOS 26.5 disponibles. Le compilateur Apple peut produire du Mach-O iOS ARM64 depuis un hôte x86_64. Le workflow le vérifie en compilant un objet de test et en vérifiant architecture et plateforme.
- [FEX upstream](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/build-fex-ios.sh) configure CMake pour iOS, processeur arm64, architecture arm64 et sans tests ni thunks hôte. [LLVM upstream](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/build-llvm-ios.sh) sépare llvm-tblgen natif et bibliothèques iOS ARM64. Ce sont des candidats crédibles pour compilation croisée, pas encore validés sur Intel. Les sept archives FEX doivent être ARM64 avant sauvegarde.
- Wine utilise une configuration et des outils hôte, dont la compatibilité Intel doit être auditée avant de poursuivre vers le runtime et l'IPA. Les étapes autres que preflight, fex et llvm sont refusées sur Intel. Aucun changement des pins, aucune suppression de composant, aucun usage de binaire BCD ou de runner large payant.

## Jalons

| Jalon | État |
|---|---|
| Nouveau dépôt privé confirmé et connecté | mrporter47/RLPort-v001 (lecture, écriture et administration déclarées; aucun run existant avant le premier commit) |
| Sources préparées | Pins vérifiés; overlay local testé |
| Workflow validé par Actions | Garde Ubuntu réussie sur le premier run ; job macOS non attribué. Correction non exécutée. |
| Composants compilés | Non |
| IPA générée et artifact vérifié | Non |
| IPA signée/installée sur iPhone | Non |
| RLPort lancé | Non |
| Rocket League lancé avec protections intactes | Non |
| Rocket League jouable | Non |
| Performances mesurées/optimisées | Non |

Le prochain jalon est de valider la compilation croisée Intel et ses archives FEX, puis poursuivre les autres composants uniquement sur des environnements validés. Ne pas relancer les trois tentatives ARM64 identiques en boucle. Aucune dépense ou tentative de compilation lourde n'est autorisée par cette documentation.
