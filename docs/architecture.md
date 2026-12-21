# Architecture et plan spécifique Rocket League

## Socle 0.0.1

- Cible Windows 64 bits, DirectX 11, telle que documentée par Epic.
- FEX iOS traduit le code invité x86-64; Wine ARM64EC et son serveur dans le processus hôte fournissent les services Windows. DXMT traduit D3D11 vers Metal.
- Conserver les DLL Windows, WoW64, Madeira Dock, les bibliothèques de médias, audio, TLS et les runtimes graphiques tant que la chaîne complète n'a pas été testée. Ne pas supposer que l'exécutable du jeu est le seul processus nécessaire à Epic/EAC.
- Ne pas lancer directement un exécutable si cela court-circuite le chemin officiel Epic/EAC. Jeu importé légalement, installation normale, authentification légitime uniquement. Si EAC ne fonctionne pas sur la plateforme, arrêter et documenter la première erreur. Le support PC/Linux/Steam Deck ne démontre aucune compatibilité iOS.
- JIT, mémoire, architecture d'adressage et entitlements doivent être vérifiés sur l'appareil et avec la signature réellement utilisée.

## Lanceur dédié (après les premiers tests du runtime)

1. Écran Rocket League unique, état de préparation du moteur, import d'un dossier local choisi par le propriétaire, validation non destructive de l'arborescence et du chemin officiel de lancement.
2. Bouton Play activé uniquement après vérification des conditions de lancement. Journal des erreurs d'installation/runtime/authentification/anti-cheat séparées, données sensibles exclues des logs.
3. Paramètres graphismes low/medium/high, résolution interne et limite FPS si le moteur/jeu expose des réglages autorisés. Ne pas écrire de paramètres fictifs ni modifier les binaires du jeu. Manette Bluetooth (GameController/XInput) et commandes tactiles remappables pour Rocket League.
4. Mesure FPS et frametimes au rendu effectif, latence et événements de commandes, mémoire haute, état thermique, durée de lancement. Les métriques non disponibles sont affichées comme telles.
5. Spécialiser progressivement les écrans upstream; retirer les composants inutiles seulement après compilation et tests de non-régression. Aucun catalogue universel dans le produit final.

## Campagne de validation

- Lancer d'abord un programme de test Windows x86-64 indépendant et un test D3D11 non propriétaire.
- Installer le jeu via sa chaîne officielle; noter code d'erreur, état d'authentification et statut EAC. Pas de modification/contournement ni injection dans le jeu.
- Si le jeu fonctionne avec protections intactes : vérifier menu, entraînement et jeu réel selon autorisation officielle; mesurer profil identique sur runs à froid puis à chaud.
- Mesurer temps de démarrage, latence, p50/p95/p99 des frametimes, mémoire, pression mémoire/Jetsam, thermique et batterie en contrôlant réglages, durée, alimentation et manette. Comparer plusieurs sessions d'au moins 20 min pour évaluer throttling, puis choisir profils et FPS fondés sur mesures.
- Cache shaders : utiliser uniquement les mécanismes documentés du backend, versionner par version jeu/runtime/driver Metal et distinguer première compilation des caches chauds.
- Optimisation CPU : mesurer les points chauds FEX/Wine avant modifications; respecter la cible ARM64 générique des composants invités et la signature iOS. Pas de promesse FPS.
