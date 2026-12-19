# Feuille de route — avec Claude Code

Pour chaque étape : copie le prompt dans Claude Code, laisse-le travailler, **teste**, puis passe à la suivante.
Une étape = une session courte. Demande à Claude Code de faire un commit à la fin de chaque étape.

## Étape 0 — Prise en main

> Lis CLAUDE.md et docs/GAME_DESIGN.md. Résume-moi en 10 lignes ce que tu as compris du jeu, puis liste les points ouverts que tu vois. Ne code rien.

## Étape 1 — Moteur de règles (sans graphismes)

1.1
> Crée la structure de dossiers décrite dans CLAUDE.md et les classes de données CardData et SigilData (Resources Godot) en GDScript typé. Ajoute les 6 cartes de base de GAME_DESIGN.md en fichiers .tres. Explique-moi ce que tu as créé.

1.2
> Crée le moteur de règles : plateau à 4 couloirs, balance, victoire à +7 d'écart vérifiée à la fin du tour, calcul de l'argent gagné. Aucune scène graphique. Écris les tests.

1.3
> Ajoute le deck de 15 cartes, la main de 5, la pioche, la défausse et le remélange. Ajoute la défausse de la main contre le sacrifice d'une carte du terrain (impossible au tour 1). Tests inclus.

1.4
> Ajoute le tour de jeu : poser des cartes (nombre illimité), la carte posée attaque à la fin du tour, puis l'ennemi joue. Ajoute les coûts en sacrifice. Tests inclus.

1.5
> Ajoute le système de sigils (un script par sigil, un registre) puis implémente Bouclier humain, Planqué, Fouineur, Crabe, Infirmier. Tests inclus.

1.6
> Implémente les autres sigils bien définis dans GAME_DESIGN.md. Pour ceux marqués « à définir », pose-moi la question un par un.

## Étape 2 — Plateau minimal (boîtes grises)

> Crée une scène de combat avec des boîtes grises pour les cartes et un affichage texte de la balance, de la main et du tour. Je dois pouvoir jouer un combat complet à la souris contre une IA simple. Guide-moi pas à pas pour ce que je dois faire dans l'éditeur.

## Étape 3 — Table 3D

> Remplace les boîtes par une vraie table 3D : caméra, éclairage, cartes physiques avec animations (poser, piocher, attaquer), balance visuelle. Reste simple, on soigne l'ambiance après.

## Étape 4 — Zone 1 complète

> Implémente la zone 1 : 3-4 combats, le vieux monsieur en mini-boss, l'hermine qui parle, les récompenses. Pose-moi la question pour les cartes récupérées en zone 1.

## Étape 5 — Systèmes

> Implémente un par un : boutique, coffre, autel de sacrifice, amélioration, défaite (renvoi au début de zone, perte des cartes de la zone, perte d'argent), sauvegarde. Commence par la boutique.

## Étape 6 — Zones suivantes

> Implémente la zone [N] de GAME_DESIGN.md : sa spécificité de gameplay, ses ennemis, son allié, son mini-boss. Une seule zone à la fois.

## Conseils

- Si Claude Code te demande de choisir, réponds avec ce que dit GAME_DESIGN.md ; en cas de doute, demande-moi à moi (ou à lui de te poser la question).
- Si quelque chose ne marche pas dans Godot, copie-colle le message d'erreur de l'onglet « Sortie » ou « Débogueur » dans Claude Code.
- Sauvegarde ton projet (git) avant chaque grosse étape.
