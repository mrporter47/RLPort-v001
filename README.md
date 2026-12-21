# RLPort 0.0.1

Projet expérimental, destiné uniquement à Rocket League PC (Epic Games) sur iPhone 16 Pro Max (A18 Pro, ARM64). Exécution locale, aucun streaming PC. **Ce dépôt prépare une base de compatibilité ; il ne prouve ni l'installation, ni le lancement ni la jouabilité du jeu.**

## État initial

- Les cinq révisions dans `upstream-lock.json` existent et les quatre sous-modules correspondent aux gitlinks de Madeira.
- Le test local de l'overlay (identité de bundle, nom d'affichage, versions) utilise les vrais fichiers de projet de Madeira épinglés.
- Le premier préflight GitHub a validé la garde budgétaire, mais son job macOS n'a pas obtenu de runner. Aucun composant n'a été compilé.
- Aucun fichier Rocket League, Epic Games Launcher ou EAC n'est fourni. Aucun contournement d'EAC/authentification.

## Architecture

Madeira constitue le socle technique avec ses forks Wine ARM64EC, FEX x86-64 → ARM64, DXMT D3D11 → Metal et Madeira Dock. L'overlay ne renomme pas les schémas, produits, exécutables ou chemins internes. Le lanceur généraliste upstream n'est pas encore remplacé : la spécialisation de l'interface sera la prochaine étape après preuve de fonctionnement du socle.

## CI économique

Le pipeline ne s'exécute **jamais automatiquement sur push**. Ouvrir Actions → RLPort — validation et compilation → Run workflow. Vérifier au préalable le quota de calcul et de stockage réel du compte, ainsi que le blocage des dépenses. `budget_verified` est une attestation manuelle, **pas une consultation automatique de la facturation**.

1. Stage `preflight` (8 minutes par défaut, maximum 10) : choisir `macos_runner: macos-26` (défaut, Xcode 26.6 / SDK iOS 26.5) ou `xcode-27` (Xcode/SDK 27). `macos-15` (Xcode 26.3 / SDK iOS 26.2) est disponible uniquement pour un préflight expérimental tant que cette combinaison n'est pas validée. Vérifie ARM64, versions exactes attendues, espace disque, outils, arbre Git, tests upstream + RLPort, dont le test de portabilité rusage, et overlay. Aucun changement automatique de runner ni relance. Le runner standard `macos-26-intel` (Xcode 26.6 / SDK iOS 26.5) est un chemin de compilation croisée expérimental vers iOS ARM64, avec test Mach-O réel, limité au préflight, FEX et LLVM. L'architecture de l'hôte Intel n'est pas celle du produit ; Wine/DXMT et l'assemblage restent bloqués sur Intel tant que leurs scripts sensibles à l'hôte n'ont pas été validés. Les preuves upstream sur Xcode 26.6 sont partielles ; l'ensemble des composants et l'IPA ne sont pas encore validés avec ce runner. Voir [audit](docs/audit.md).
2. Si et seulement si réussi et quota suffisant : exécuter séparément `llvm`, `fex`, `i386`.
3. Exécuter `dock`, `windows` (dépend de LLVM), `moltenvk`, `zink`, `mesa-d3d12`, `vulkan-pe`, `kosmickrisp` selon le même principe. Ces composants correspondent à la matrice du workflow upstream à la révision verrouillée.
4. `ipa` restaure tous les caches requis (sinon arrêt), applique l'overlay, délègue à `tools/build-ipa.sh` upstream (Wine, DXMT, dépendances, assembleur de ressources, Xcode), vérifie l'intégrité et publie uniquement l'IPA et sa somme SHA-256.

Chaque étape lourde a un timeout explicite de 1 à 180 minutes; ne pas relancer une étape expirée sans diagnostic et budget restant. Les caches exacts sont isolés par runner, pins, workflow et empreintes SDK/compilateur/Rust/graphique. Utiliser le même runner pour toutes les étapes d'une construction. Ils sont susceptibles d'être évincés; aucune réutilisation de préfixe générique. Seules les étapes terminées sont enregistrées. Une première construction peut durer plusieurs heures et ne pas tenir dans le quota mensuel gratuit ni sur le SSD standard. Les scripts upstream contrôlent certains caches, mais les durées et tailles de cache RLPort restent à mesurer. Les versions Homebrew, runner et tags Actions peuvent évoluer; la reproductibilité binaire exacte n'est pas encore démontrée.

Les artefacts attendus sont `RLPort-0.0.1.ipa` et `RLPort-0.0.1.sha256`, sous l'artifact `RLPort-0.0.1-ipa` (rétention initiale 1 jour pour limiter le stockage). Ne pas les annoncer tant que GitHub n'a pas confirmé leur présence.

## Signature

Le packager upstream désactive la signature Xcode avec certificat mais ajoute une signature ad hoc préservant les entitlements demandés. Cette première IPA candidate n'est donc pas signée avec une identité de développement, mais techniquement **ad hoc**, pas totalement dépourvue de signature. Ne pas retirer arbitrairement cette signature : valider la méthode de signature compatible avec l'iPhone, les entitlements et JIT au moment de l'installation.

Voir [architecture](docs/architecture.md), [audit et jalons](docs/audit.md), [licences](docs/licensing.md).
