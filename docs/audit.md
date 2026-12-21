# Audit initial — 21 décembre 2026

## Sources consultées et preuves

- [Madeira Git tree](https://github.com/willfaust/Madeira/tree/fbad430410b4075192166172447c859714726de9), arbre du commit et .gitmodules : les quatre révisions fournies sont les gitlinks du commit, vérifiées aussi dans chacun des dépôts publics. HEAD de main annoncé identique au moment de l'audit. Ne pas mettre à jour les sous-modules indépendamment.
- [BUILDING.md](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/BUILDING.md), [workflow](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/.github/workflows/build.yml), [build-ipa.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build-ipa.sh), [package-ipa.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/package-ipa.sh) et [ci-input-key.sh](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/tools/build/ci-input-key.sh) lus à la révision exacte. Le build-ipa.sh orchestre les compilations, et n'exécute pas le build i386 lorsque GITHUB_ACTIONS=true : étape dédiée nécessaire.
- Le workflow upstream utilise Xcode 27, notamment pour des champs SDK dans la partie ntdll. [Image officielle](https://blog.github.com/changelog/2026-10-15-xcode-27-runner-image-generally-available/) : xcode-27 existe en standard ARM64, xlarge n'est pas nécessaire. La présence du label n'établit pas la capacité/quota du compte ni la cause de l'ancien échec; le préflight devra le prouver.
- [Configurations officielles GitHub](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) : runner ARM64 standard M1, 3 cœurs, 7 Go RAM, 14 Go SSD. Ce n'est pas le matériel cible, uniquement la machine de compilation.
- [Facturation Actions](https://docs.github.com/en/billing/concepts/product-billing/github-actions) et [prix runners](https://docs.github.com/en/billing/reference/actions-runner-pricing) : à la date de l'audit, GitHub Free annonce 12 USD de calcul inclus et 500 Mo de stockage artifact partagé, macOS standard 0,062 USD/min. Théoriquement 193 min macOS au maximum (si aucune autre consommation). Recontrôler au moment du build, la facturation réelle et les limites de dépense ne sont pas accessibles dans l'outil utilisé. Le premier build upstream annoncé en plusieurs heures peut dépasser ce quota. Les caches limitent les reconstructions, ne garantissent pas une construction complète dans un seul mois.
- [Rocket League exigences](https://www.epicgames.com/help/c-37599050/c-42869540/a10011593) : Windows 64 bits/DX11. [Annonce EAC](https://www.rocketleague.com/news/easy-anti-cheat-comes-to-rocket-league-on-pc-today) : EAC exigé pour le multijoueur PC depuis le 28 avril 2026. Aucune preuve d'une prise en charge iOS/FEX/Wine de cette chaîne.
- [Apple mémoire étendue](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.extended-virtual-addressing), [limite de mémoire accrue](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit). Madeira demande ces deux capacités, allow-jit et get-task-allow; les droits effectivement accordés à une signature et la mémoire réellement utilisable doivent être contrôlés sur l'iPhone. Le README upstream indique iOS 26 ou plus récent comme plateforme fiable, la compatibilité exacte de l'OS cible reste à vérifier.
- Overlay local exécuté deux fois sur le vrai .pbxproj et Info.plist épinglés. Les tests synthétiques de refus de version/bundle incorrect, de ZIP et de métadonnées ne sont pas des tests de vrais binaires. YAML analysé localement par PyYAML, pas encore par le service GitHub Actions.

## Jalons

| Jalon | État |
|---|---|
| Nouveau dépôt privé confirmé et connecté | mrporter47/RLPort-v001 (lecture, écriture et administration déclarées; aucun run existant avant le premier commit) |
| Sources préparées | Pins vérifiés; overlay local testé |
| Workflow validé par Actions | Non; YAML local seulement |
| Composants compilés | Non |
| IPA générée et artifact vérifié | Non |
| IPA signée/installée sur iPhone | Non |
| RLPort lancé | Non |
| Rocket League lancé avec protections intactes | Non |
| Rocket League jouable | Non |
| Performances mesurées/optimisées | Non |

Le prochain jalon est la confirmation du nouveau dépôt, du quota réel et du blocage des dépenses, puis le seul préflight. Aucune dépense ou tentative de compilation lourde n'est autorisée par cette documentation.
