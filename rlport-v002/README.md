# RLPort 0.0.2 — correctif source (non compilé)
22 décembre 2026 / iPhone 16 Pro Max / A18 Pro.

Includes work from BCD by thebcd69 (https://github.com/thebcd69/bcd-games).
Basé sur Madeira / BCD, fork MrBouza/bcd-games, révision exacte
14952bb1a83d10d1e9853070aa4fe62d3d8b24e3. Les fichiers BCD modifiés restent
soumis à leurs licences d'origine, y compris LICENSE-BCD.md (GPLv3 section 7).
Le présent patch ne contient pas de runtime, de fichiers de jeu ni de binaires BCD.
Les icônes RLPort sont originales. Conserver les mentions des auteurs.

## Application sur un checkout source neuf
Ce n'est PAS un patch à appliquer à l'IPA. L'exécutable iOS doit être recompilé.
Le script refuse tout fichier source différent de la révision auditée.

    python3 apply_rlport.py /chemin/vers/checkout --check
    python3 apply_rlport.py /chemin/vers/checkout
    python3 test_source.py /chemin/vers/checkout

Appliquer après récupération exacte des sources et avant compilation de l'app.
Ne pas lancer le workflow de BCD tel quel dans un autre dépôt : il possède des
étapes spécifiques au fork MrBouza, des téléchargements de composants et des
étapes de publication OTA de l'auteur. Les désactiver/adapter explicitement.
Garder la version 0.0.2 et le build interne 1009 (le workflow amont tamponne
Info.plist avant archive et doit être adapté). Garder l'identifiant réel installé
de l'IPA précédente, les extensions, entitlements de signature et schémas.
Conserver Voile v26.3.0-27 sans embarquer le grand runtime.

Une fois une IPA candidate réellement compilée et empaquetée :
    
    python3 verify_ipa.py RLPort-0.0.1.ipa RLPort-0.0.2.ipa

Le vérificateur refuse notamment l'ancien exécutable, un identifiant modifié,
un noyau Obelisk/DXMT différent ou l'ancien catalogue d'icônes. Il produit ensuite
un SHA256 si les vérifications statiques passent. Aucun test sur iPhone n'est
remplacé par cette vérification.

## Validation réelle nécessaire
- Mise à jour par-dessus 0.0.1 avec la même équipe/identité de signature ; ne pas
  désinstaller l'app, réinitialiser le préfixe ou effacer les données. Faire une
  sauvegarde si possible.
- Détecter le runtime déjà installé, le compte Epic et les fichiers de Rocket League.
- Lancement avec EAC intact, sans action manuelle Wine Linux supplémentaire.
- Entraînement libre : afficher/masquer la manette ; tester les sticks, RT/LT,
  A/B/X/Y, LB/RB et les boutons simultanés. Vérifier l'arrêt des entrées au masquage.
- Vérifier le comportement de la manette Bluetooth avec et sans commandes tactiles.
- Tester le bouton de chargement de la manette Xbox si une disposition précédemment
  sauvegardée n'est pas utilisable. Il remplace la disposition de travail, pas
  les dispositions personnalisées enregistrées.
- Comparer deux sessions de même résolution et qualité, même durée, même mode
  (entraînement puis match), téléphone refroidi entre les sessions.
- Surveiller FPS (HUD), temps de frame, mémoire et état thermique. Éviter de
  confondre menu, entraînement et match.
