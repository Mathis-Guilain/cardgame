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

## Étape 6 bis — Retours de Mathis après une partie complète

Fil conducteur : **plus de menus**, tout se passe sur la table, et le joueur découvre par lui-même.

- [x] A. Règles et textes : hermine sacrifiable en combat, stat améliorée sans vert, « Fils du voisin », création parmi 3 cartes au hasard, hermine moins bavarde.
- [x] B. Survol : la carte **se soulève** de la table, sans aperçu zoomé à côté.
- [x] C. Boutons Piocher, Fin du tour, etc. **intégrés à la table**.
- [x] D. Autel sans menu : cliquer une carte la retire de l'autel, bouton de validation sous la flèche, bouton « partir » sur la table.
- [x] E. Boutique sans menu, plus belle, bouton « partir » sur la table.
- [x] F. Création de carte après une défaite sans menu, intégrée au décor.
- [x] G. Choix entre 2 événements : une **vraie scène** qui montre les 2 chemins, sans explication.
- [x] H. Bonbons de la balance : petits objets avec leur propre **physique**, qui tombent quand il y en a trop et s'en vont entre deux combats.
- [x] I. **Personnages** en face de la table. Combat normal : zoom et petite phrase au début. Vieux monsieur : zoom sur ses phrases importantes (ex. révélation des cartes étranges). Une carte qui parle passe au premier plan (animée plus tard, avec le vrai design).
- [x] J. **Événements pendant les combats de boss** (voiture et suivants), ex. un obstacle tombe du ciel et prend la place d'une carte déjà posée. Fait pour la voiture ; les boss suivants auront leurs règles, à définir avec Mathis.
- [x] Reste de la zone 2 : Sergent Boulon après le combat 4, choix d'une carte sur 3.

## Étape 6 ter — Retours de Mathis après la 2e partie complète

- [x] K. **Cartes prêtes pour les dessins** : coût en têtes de mort, chiffres seuls, explication des sigils au survol. Établi et création de carte : la stat à choisir est surélevée. Prix en logos de bonbons.
- [x] L. **Deux chemins posés sur la table**, sans changer de scène.
- [x] M. Nouveaux sigils **Bagarreur** et **Susceptible** ; vieux monsieur un peu plus dur (on doit voir les cartes étranges) ; zone 2 plus difficile.
- [x] N. **Sergent Boulon parle vraiment** (faux dur au grand cœur) ; quand deux cartes discutent, elles sont toutes les deux à l'écran et celle qui parle se soulève.
- [x] O. Objets qui tombent (voiture) : on voit le **vrai objet** tomber, puis il se transforme en carte.
- [x] P. **Sons** : actions en combat et hors combat, voix marmonnées selon le personnage. Musique : plus tard, pas encore d'idée précise.

## Étape 6 quater — Retours de Mathis après la 3e partie

- [x] Bourse et objets sur la table ; flèche de tour ; plus aucun message de tour, victoire ou défaite.
- [x] Chemin seul éclairé entre les combats, sans les couloirs.
- [x] Dessins de toutes les cartes, nouveaux dos et couleurs ; dessiner soi-même ses cartes créées.
- [x] Sigils Maladroit, Invocateur, Parrain, Fêtard et trois cartes d'invocation.
- [x] Sons plus graves ; gros coups (5 dégâts et plus) ; hermine sarcastique et hautaine.
- [x] Bugs : ombre d'une carte soulevée, bonus du Chef de bande affiché en retard.
- [x] Nouveau décor (stand au crépuscule, garage) et menu.
- [x] Version Windows à envoyer aux testeurs : `build/JeuCartes.zip`.

## Étape 6 quinquies — Retours de Mathis après la 4e partie

- [x] Jour au début de la zone 1, nuit à la première carte étrange.
- [x] Une attaque de travers part vers la vraie cible ; balance vidée entre deux zones.
- [x] Marques à la craie sur la table à la place des halos jaunes et verts.
- [x] Nouvelle poubelle de la boutique ; dessins effrayants des cartes étranges.
- [x] Le Magicien invoque un lapin ; l'hermine et le Sergent Boulon parlent (sacrifice, amélioration).
- [x] Mécano furieux et voiture un peu plus durs.
- [x] Menu pause, réglages et plein écran.
- [x] Décors et personnages plus détaillés, au trait noir comme les dessins des cartes.

## Étape 6 sexies — Retours de Mathis après la 5e partie, et zone 3

- [x] Musique : longue boucle qui s'assombrit, et un instrument par carte en jeu.
- [x] Regarder son adversaire ; décors un peu plus détaillés.
- [x] Marteau de l'établi remis dans le bon sens ; animation du Rancunier quand il contre-attaque.
- [x] Sigil **Attaque double** ; Mécano furieux un peu plus dur.
- [x] **Zone 3, la serre** : terre fertile, 3 ennemis, 6 cartes de boutique, Naine de jardin, plante géante.
- [ ] Après test de Mathis : régler la difficulté de la zone 3, réécrire les dialogues, choisir le nom sur la pancarte.

## Étape 6 septies — Retours de Mathis après la 6e partie

- [x] Rancunier : ne renvoie rien s'il meurt. Nouveau sigil **Pleurnichard** et deux cartes (Petit frère collant, Champignon bavard).
- [x] Mécano furieux, voiture et zone 3 plus durs.
- [x] Fenêtre du deck, nombre de cartes peint sur les piles.
- [x] Annonces en bas de l'écran ; passages animés entre les zones.
- [x] Décors vivants, lumières de progression dans le décor, une balance par zone.
- [x] Carton des cartes planquées (mis à jour au bon moment), soins et Pleurnichard animés.
- [x] Début plus doux, une musique par zone, une musique de boss.
- [ ] Après test de Mathis : régler la difficulté et le volume des musiques.

## Étape 6 octies — Zone 4, la chambre froide

- [x] Givre annoncé, sigil **Éclosion**, 3 ennemis, 6 cartes de boutique, Esquimau trouillard (retiré après la 11e partie), bonhomme de neige.
- [x] Décor, porte givrée, balance, lumières, musique et voix de la zone.
- [ ] Après test de Mathis : régler la difficulté de la zone 4, réécrire les dialogues.

## Étape 6 nonies — 7e partie et zone 5, le grenier

- [x] Avancée dans le décor derrière l'adversaire, une version par zone. Bouton et touche D pour voir le deck.
- [x] Écho, trahison de la Naine, 3 ennemis, 6 cartes de boutique, Poupée de chiffon, grand miroir.
- [x] Décor, trappe et échelle, balance, musique et voix du grenier.
- [ ] Après test de Mathis : régler la difficulté de la zone 5, réécrire les dialogues.

## Étape 6 decies — zone 6, la salle des souvenirs

- [x] Disque tournant, platine géante, 3 ennemis, 6 cartes de boutique, Boîte à musique.
- [x] Scène du sacrifice du Sergent Boulon (combat de 4 tours contre la projection), avec sauvegarde et reprise.
- [x] Petit cinéma, souvenirs projetés entre les combats, porte derrière le miroir, balance, musique et voix.
- [ ] Après test de Mathis : régler la difficulté de la zone 6, réécrire les dialogues, valider les souvenirs.

## Étape 6 undecies — zone 7, le vide blanc, et la fin du jeu

- [x] Cartes perdues ou laissées retenues pendant toute la partie, et rejouées corrompues.
- [x] Boss final : règles tournantes, roue des règles sur la table.
- [x] Carte de l'enfant, deux fins, générique, retour au menu, sauvegarde et reprise à chaque étape.
- [x] Décor, porte blanche derrière le rideau du cinéma, balance, musique et voix.
- [ ] Après test de Mathis : régler la difficulté du boss final, réécrire les dialogues et le générique.

## Étape 6 duodecies — retours de la 8e partie

- [x] Bug bloquant de la chambre froide (plafond devant la table), avec un test qui vérifie toutes les zones.
- [x] Textes du haut et journal retirés, lumières discrètes, étoile et dorures, bourse, tables par zone, voiture.
- [x] Phrases de fin, adieux des cartes, musique de défaite, animations du Fantôme et de l'Attrapeur.
- [x] Sigil Attrapeur et Pince à peluches ; fin de la zone 3 plus dure.
- [ ] Après test de Mathis : régler la zone 3 et la Pince à peluches, réécrire les phrases.

## Étape 6 terdecies — nouveaux graphismes

- [x] Photos de matières (bois, brique, tissu, neige…), lumière de lampe, ombres, grain et brume.
- [x] Personnages sculptés : vrais visages, cheveux, plis, fourrure, feuillage, neige.
- [x] Sept décors détaillés (forêt, tuyaux, lianes, givre, toiles d'araignée, papiers, débris…).
- [x] Cartes, versions étranges, cadres, dos et souvenirs refaits en gravure ancienne.
- [x] Retours de la 9e partie : traits lissés partout (mêmes couleurs), objets vraiment tenus en main, maquette en relief pour choisir le chemin, nouvelle animation de victoire, stand de nuit et garage éclaircis.
- [ ] Après test de Mathis : régler les lumières et la fluidité (rien n'a été vu dans le jeu lancé).

## Étape 6 quaterdecies — retours de la 10e partie

- [x] Personnages dessinés, toujours en mouvement, avec leur entrée et leur départ ; arrivée animée des 7 boss ; victoire sobre.
- [x] Serre en plein jour, fonds plus denses (chat, manchot), table blanche et nouvelle roue des règles en zone 7, coffre refait.
- [x] Menus façon vieille affiche ; marques d'amélioration gravées ; noms des sigils sans chevauchement ; givre bien visible.
- [x] 4 améliorations au plus par carte ; bonhomme de neige, grenier et cinéma plus durs ; projection impossible à gagner.
- [x] Film et disque sans explication, flèches dans le tapis ; deux fins prolongées.
- [ ] Après test de Mathis : régler la lumière de la serre, le rythme des arrivées et la difficulté (rien n'a été vu dans le jeu lancé).

## Étape 6 quindecies — retours de la 11e partie

- [x] Tous les personnages ont un dos ; poulet, livre, adversaires de la zone blanche et binômes refaits.
- [x] Jungle autour de la serre ; grenier décoré, araignée et bonhomme de neige réparés ; ombre du cinéma réparée, plus de zoom sur l'écran.
- [x] Zone blanche en dessin inachevé ; les deux fins refaites.
- [x] Esquimau trouillard retiré ; phrases du Sergent Boulon en combat et 4 petites scènes.
- [ ] Après test de Mathis : réécrire les phrases du Sergent, régler la chambre froide sans allié (rien n'a été vu dans le jeu lancé).

## Étape 6 sexdecies — retours de la 12e partie

- [x] Serre : la porte est remplacée par une trappe dans le sol, avec un puits glacé et une échelle.
- [x] Plus aucun texte sur les effets du terrain ; combat de l'enfant sur une seule colonne.
- [x] Générique : plus de nom de fin, « Un jeu de Guigui ».
- [ ] Après test de Mathis : régler la descente dans la trappe (rien n'a été vu dans le jeu lancé).

## Outils de test

- [x] Menu de debug (F1) : aller à n'importe quel combat de n'importe quelle zone ; F2 gagne le combat, F3 le perd. Présent dans l'éditeur et dans la version Debug (`tools/make_debug_build.sh`), absent de la version des testeurs. Sauvegarde à part.

## Conseils

- Si Claude Code te demande de choisir, réponds avec ce que dit GAME_DESIGN.md ; en cas de doute, demande-moi à moi (ou à lui de te poser la question).
- Si quelque chose ne marche pas dans Godot, copie-colle le message d'erreur de l'onglet « Sortie » ou « Débogueur » dans Claude Code.
- Sauvegarde ton projet (git) avant chaque grosse étape.
