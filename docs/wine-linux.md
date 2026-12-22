# RLPort 0.0.1 — Wine Linux (expérimental)

La branche wine-linux prépare la compilation iOS ARM64 du moteur Linux issu de Madeira Linux, sans toucher à main. Sources et versions exactes dans wine-linux-lock.json. Référence de compilation : obelisk/SOURCES.md et obelisk/patches/2026-12-05/README-fex-amont.md dans le fork verrouillé.

Actions manuelles :
- linux-preflight, macos-26-intel, budget_verified=true, 8 minutes : contrôle SDK, compilation d'un objet iOS ARM64, préparation des sources.
- linux-engine, même runner, budget_verified=true et durée compatible avec le quota gratuit : FEX Linux, Voile LKD, fexdarwin. Validation des archives et cache par composant, SDK et verrou.

Les sources décrivent une compilation sur Mac ARM64 ; le cross-build Intel reste à vérifier. Les caches de FEX/LLVM historiques ne sont pas supprimés ni substitués à une ABI différente. Les archives Linux vérifiées ne constituent pas une application.

Pour la future IPA : examiner les licences et sources de Neptune/DXMTNative, lier ObeliskCore.framework (ABI 5), préparer les guestfiles, vérifier la distribution du runtime Voile, assembler l'application de la révision Linux et valider le bundle. Ne jamais substituer une IPA dépourvue du noyau Linux au résultat attendu. Le système de signature iOS et le JIT restent à tester sur l'iPhone.

Epic doit rester un service d'authentification officiel. Ne pas modifier ni contourner EAC, ni intégrer de fichiers du jeu ou de BCD. Le fonctionnement effectif de Rocket League et la prise en charge officielle d'iOS par Epic/EAC ne sont pas établis. Aucun code de contournement EAC n'est ajouté ici.
