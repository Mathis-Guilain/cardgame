# CLAUDE.md — Jeu de cartes 3D façon Inscryption (ton goofy)

Ce fichier est lu à chaque session. Il donne le contexte et les règles de travail.
La spécification complète du jeu est dans `docs/GAME_DESIGN.md`. Le plan de travail est dans `docs/ROADMAP.md`.

## Le projet

Jeu de cartes solo en 3D, inspiré d'Inscryption mais avec un ton goofy qui devient peu à peu plus sombre.
Le joueur explore un garage hanté par un vieux monsieur qui enferme des êtres dans des cartes.
Moteur : **Godot 4 (version standard, GDScript, pas .NET)**.

## Le développeur

Mathis, étudiant en informatique (Polytech Grenoble). **Débutant sur Godot.**
- Réponds toujours **en français**.
- Avance **par petites étapes**, une à la fois, avec des explications simples.
- Après chaque étape, dis précisément ce qu'il doit faire dans l'éditeur Godot (s'il y a quelque chose à faire à la main) et comment vérifier que ça marche.
- Ne lui donne pas une longue liste d'actions manuelles d'un coup : une action à la fois.
- Quand tu crées des scènes (.tscn), préfère les écrire en code ou en fichiers texte si c'est fiable ; sinon, guide-le dans l'éditeur.

## Règles de travail

1. **Ne jamais inventer de règle de jeu.** Tout vient de `docs/GAME_DESIGN.md`. Si un point est marqué « à définir » ou absent, pose la question à Mathis avant de coder.
2. **Petites étapes vérifiables.** Un changement = un résultat testable. Ne fais pas plusieurs grosses fonctionnalités d'un coup.
3. **Le moteur de règles est indépendant de l'affichage 3D.** Il doit pouvoir tourner et être testé sans aucune scène graphique.
4. **Les cartes et les sigils sont des données** (Resources Godot `.tres`), pas du code en dur. Ajouter une carte ne doit pas demander de modifier le moteur.
5. **Chaque sigil est un module indépendant** (un script par sigil), enregistré dans un registre. On doit pouvoir en ajouter un sans toucher aux autres.
6. **Tests d'abord pour les règles.** Écris des tests sur le moteur (équilibre de la balance, attaque, sacrifice, pioche, sigils). Utilise GUT si Mathis est d'accord, sinon de simples scripts de test lancés en ligne de commande avec `godot --headless`.
7. **Ne casse pas ce qui marche.** Avant de finir, lance les tests et dis ce qui passe ou non.
8. **Pas de dépendance externe** sans demander (addons, plugins).
9. Fais des **commits git** petits et clairs (si le projet est un dépôt git), après chaque étape validée par Mathis.

## Conventions de code

- Code, noms de variables, de fonctions et de fichiers : **en anglais** (`snake_case` pour GDScript, `PascalCase` pour les classes).
- Commentaires et textes affichés au joueur : **en français**.
- Typage statique GDScript partout (`var hp: int = 3`, `func attack() -> void:`).
- Signaux pour la communication entre le moteur et l'affichage (le moteur émet, l'affichage écoute).
- Pas de logique de règles dans les scènes 3D.

## Arborescence cible

```
res://
├── CLAUDE.md
├── docs/                 GAME_DESIGN.md, ROADMAP.md
├── data/
│   ├── cards/            une Resource .tres par carte
│   └── sigils/           une Resource .tres par sigil
├── scripts/
│   ├── engine/           moteur de règles (sans graphismes)
│   ├── sigils/           un script par sigil
│   ├── resources/        classes CardData, SigilData…
│   └── ui/
├── scenes/               tables, cartes 3D, menus
├── tests/                tests du moteur
├── audio/
└── art/
```

## Vocabulaire

- **Balance** : jauge d'avantage entre joueur et ennemi. Victoire à +7 d'écart.
- **Couloir (lane)** : une des 4 colonnes face à face sur le plateau.
- **Sigil** : capacité passive d'une carte.
- **Zone** : un des 7 niveaux du jeu (stand, entrée du garage, serre, chambre froide, grenier, salle des souvenirs, vide blanc).
- **Hermine** : carte alliée parlante, jamais perdue ni sacrifiable.
- **Corrompue** : carte ennemie issue d'une zone précédente, plus forte.

## Quand tu as un doute

Demande à Mathis. Il préfère répondre à une question plutôt que de refaire un travail.
