# Document de conception — jeu de cartes 3D façon Inscryption (ton goofy)

Toutes les règles ci-dessous ont été validées par Mathis. Les points listés en section 10 sont **encore ouverts** : ne pas les inventer, poser la question.

## 1. Vision

Jeu de cartes solo en 3D. Ton goofy au début (cartes de petits personnages de TCG, blagues), ambiance de plus en plus pesante au fil des zones, comme dans Inscryption. Le décor est un garage et ses pièces, de plus en plus étranges.

Histoire : un vieux monsieur a perdu un enfant et a essayé de le mettre dans une carte. Il enferme des êtres dans des cartes. Le joueur est un passant inconnu. L'hermine est l'animal de l'enfant, elle le cherche.

## 2. Règles de base

### Plateau
- 4 couloirs (lanes) face à face : joueur d'un côté, ennemi de l'autre.
- Une carte attaque la carte en face dans son couloir ; sans carte en face, ses dégâts vont dans la balance.
- Si une attaque tue la carte en face, les **dégâts en trop vont dans la balance**.
- On **ne peut pas poser** une carte sur un couloir déjà occupé.

### Balance et victoire
- La balance mesure l'avantage. **Victoire à +7 d'écart**, vérifiée **à la fin du tour**.
- **Défaite symétrique** : l'ennemi gagne à −7.
- Argent gagné = écart final − 7 (ex. écart 13 → 6 bonbons). Cible de conception : 2 à 5 par combat.

### Deck et main
- Deux piles : le **deck** du joueur et une **pile d'Ordures** (cartes faites pour être sacrifiées, l'équivalent des écureuils d'Inscryption). La pile d'Ordures est **illimitée**.
- Deck de départ : **15 cartes**, il grossit quand on récupère des cartes.
- Main de départ : **5 cartes du deck**. Ensuite la main **n'a pas de limite**.
- Pioche : à chaque tour, **1 carte du deck ET 1 Ordure** (décision de Mathis après le premier test : le choix « deck ou Ordure » rendait le jeu trop dur). Si le deck et la défausse sont vides, seulement l'Ordure. Certains sigils peuvent faire piocher des cartes en plus.
  - On pioche **aussi au tour 1**, en plus de la main de départ.
- ~~Défausser sa main en sacrifiant une carte~~ : **retiré** (Mathis, après test : il n'aimait pas cette option).
- Si la pioche est vide, la défausse est mélangée et devient la pioche. Les cartes y retrouvent tous leurs PV.
- Pendant un combat, les cartes **mortes ou sacrifiées vont dans la défausse**. Après le combat, le deck revient **intact**.

### Tour
- Déroulé d'un tour :
  1. Le joueur pose ses cartes (l'ennemi peut déjà avoir des cartes posées si son fonctionnement impose un setup spécial).
  2. Les cartes du joueur attaquent, **de gauche à droite**.
  3. Vérification de la balance.
  4. L'ennemi pose ses cartes.
  5. Les cartes de l'ennemi attaquent, **de gauche à droite**.
  6. Vérification de la balance. Puis on recommence.
- Avant la phase 1, le joueur pioche ses cartes du tour (1 du deck + 1 Ordure).
- L'ennemi n'a pas de deck : il joue une **suite de cartes écrite à l'avance** : pour chaque tour, quelles cartes il pose et dans quels couloirs. Ses cartes **attaquent dès le tour où elles sont posées**.
  - Le « tour 0 » de la suite sert au setup spécial : ces cartes sont posées avant le premier tour du joueur.
  - Choix provisoire de Claude (à confirmer) : si le couloir prévu est occupé, la carte **attend** et sera posée au premier tour où le couloir est libre.
- Si le joueur atteint +7 après ses attaques, le combat s'arrête tout de suite : l'ennemi ne joue pas.
- **Nombre de cartes posées par tour illimité**, tant qu'on peut payer le coût.
- Une carte posée **attaque à la fin du tour où elle est posée**.
- Certaines cartes coûtent des **sacrifices** de cartes du terrain, y compris des cartes de base. Pas toutes.
  - Les cartes sacrifiées vont dans la défausse (une Ordure disparaît). On peut poser la nouvelle carte **dans un couloir libéré par un sacrifice**.

### Autel de sacrifice (hors combat)
- On retire une carte du deck pour **greffer son sigil** sur une autre carte.

### Monnaie
Bonbons → dents (zones 3-4) → doigts (zone 5) → yeux (zone 6). La monnaie devient plus sombre.
Quand la monnaie change de nom en passant à la zone suivante, **on garde le montant** (Mathis) : 5 bonbons deviennent 5 dents.

## 3. Cartes

### Cartes de base (goofy, petits personnages de TCG)
| Carte | Attaque/PV | Coût (sacrifices) | Sigil |
|---|---|---|---|
| Chevalier à la casserole | 1/3 | 0 | Bouclier humain |
| Petit mage | 2/1 | 1 | — |
| Archer maladroit | 2/1 | 1 | Crabe |
| Voleur | 1/2 | 1 | Planqué |
| Soigneur stagiaire | 0/3 | 0 | Infirmier |
| Gobelin | 1/1 | 0 | — |

(Les stats et les coûts sont indicatifs, à équilibrer par les tests. Coûts choisis par Claude à la demande de Mathis : les cartes à 2 d'attaque ou avec un sigil défensif fort coûtent 1, les autres 0.)

### Deck de départ (15 cartes)
| Carte | Exemplaires | Coût |
|---|---|---|
| Gobelin | 3 | 0 |
| Chevalier à la casserole | 3 | 0 |
| Soigneur stagiaire | 2 | 0 |
| Petit mage | 3 | 1 |
| Archer maladroit | 2 | 1 |
| Voleur | 2 | 1 |

Composition choisie par Claude à la demande de Mathis : 8 cartes gratuites pour pouvoir jouer dès le tour 1 et servir de sacrifices, 7 cartes à 1 sacrifice qui apportent les dégâts (2 d'attaque). Le Petit mage, sans sigil, est l'attaquant principal ; les cartes à sigil sont en 2 ou 3 exemplaires pour que chaque mécanique apparaisse souvent sans dominer. À ajuster après les premiers combats.

### Carte de sacrifice
| Carte | Attaque/PV | Coût | Sigil |
|---|---|---|---|
| Ordure | 0/1 | 0 | — |

Se pioche dans la pile d'Ordures (illimitée), ne fait pas partie du deck. Une Ordure morte, sacrifiée ou défaussée **disparaît** (elle ne va pas dans la défausse, sinon elle finirait dans le deck).

### Cartes récupérées
- Plus puissantes au fil des zones, pour forcer le remplacement des cartes de base.
- Certaines ont un coût en sacrifices.
- Deux familles : agressives, et **alliées** (gentilles, minoritaires).

## 4. Sigils

| Sigil | Effet |
|---|---|
| Fils à papa | À sa mort, invoque dans le même couloir une version plus faible de la carte : moitié de l'attaque et des PV (arrondi vers le bas, au moins 1 PV), mêmes sigils sauf Fils à papa. La version faible est une **autre carte** avec son propre nom (ex. Voisin → « Fils du voisin », Mathis) ; à défaut, « … junior » (brouillon). Elle a un **design différent** |
| Maladroit | Après son attaque, se déplace d'un couloir vers la droite en **poussant** les cartes sur son passage. Ne bouge pas si le bord est atteint ou si la file à pousser est bloquée (Mathis, 3e partie) |
| Invocateur | Quand elle est posée, invoque à sa gauche, si le couloir est libre, une mini-copie d'elle-même : moitié des stats (au moins 1 PV), sans sigil (Mathis, 3e partie). Exception : le **Magicien d'anniversaire** invoque un **Lapin** (1/1, sans sigil), Mathis, 4e partie |
| Parrain | +1 d'attaque à toutes les cartes **invoquées** de son camp tant qu'il est en vie (Mathis, 3e partie) |
| Fêtard | Gagne +1 d'attaque jusqu'à la fin du combat chaque fois qu'une carte est **invoquée** dans son camp (Mathis, 3e partie) |
| Crabe | Après son attaque, se déplace d'un couloir vers la droite. Reste sur place si elle est déjà tout à droite ou si le couloir de droite est occupé |
| Planqué | Pendant le tour où elle est posée : ne tape pas et ne prend pas de dégâts. Une attaque contre elle va directement dans la balance (sauf Bouclier humain, voir ci-dessous) |
| Rancunier | Quand une attaque le touche **et qu'il survit**, renvoie tous les dégâts de cette attaque à l'attaquant. S'il meurt du coup, il ne renvoie rien (règle changée par Mathis, 6e partie) |
| Chef de bande | +1 d'attaque à ses deux voisines directes tant qu'il est en vie (des variantes avec un meilleur bonus pourront être créées) |
| Infirmier | Quand c'est son tour d'agir (ordre gauche → droite), soigne 1 PV à ses deux voisines directes, sans dépasser leurs PV de départ |
| Bouclier humain | Contre Planqué : une attaque qui vise une carte Planqué est redirigée vers le Bouclier humain le plus proche, où qu'il soit sur le plateau. N'attire **que** ces attaques-là |
| Fantôme | Ses attaques traversent la carte en face et vont directement dans la balance |
| Radin | Si la carte est sur le terrain du joueur à la fin d'un combat gagné, +1 de monnaie. Plusieurs Radins se cumulent. Sans effet chez l'ennemi |
| Fouineur | Ignore Planqué et Bouclier humain : touche toujours la carte en face, même Planqué. Le Fouineur est lui-même toujours attaquable |
| Lent | Posée au tour N, attaque pour la première fois au tour N+1 |
| Givrant | Quand c'est son tour d'agir, gèle la carte ennemie en face, puis attaque normalement. Une carte gelée n'agit pas (ni attaque ni sigil) pendant la prochaine phase de son camp. Ne gèle que des ennemies |
| Attrapeur | À partir de son **2e** tour d'attaque : si une carte est en face, elle disparaît et cette carte passe dans son camp, dans le même couloir, avec ses PV du moment, jusqu'à la fin du combat. Personne en face : elle attend. N'attrape pas les obstacles, une carte planquée ni la carte de l'enfant. La carte qui attrape revient dans le deck au combat suivant (Mathis, 8e partie) |
| Rapiécée | À sa mort, la carte se recoud : elle revient dans son couloir au début du tour suivant avec 1 PV, si le couloir est libre. Une seule fois par combat |
| Tourbillon | Tornade : attaque normalement le couloir visé, puis frappe aussi les cartes des deux couloirs voisins avec la même force. Les frappes sur les voisins ne touchent que des cartes : couloir vide ou carte Planqué = rien, et pas de dégâts en trop dans la balance (choix provisoire de Claude) |
| Berceuse | Apaise : tant qu'elle est en vie, les cartes ennemies en face d'elle et de ses deux voisines ont −1 d'attaque (jamais sous 0). Plusieurs Berceuses se cumulent |
| Incontrôlable | Attaque le couloir en face ou un couloir voisin, au hasard (chances égales ; au bord, 2 choix seulement). Réservé aux cartes agressives les plus fortes (première : Mécano furieux) |
| Bagarreur | Chaque fois que son attaque touche une **carte**, il gagne +1 d'attaque jusqu'à la fin du combat (pas quand il tape dans la balance), Mathis. |
| Attaque double | N'attaque **pas** en face : frappe les **deux couloirs en diagonale**, avec toute sa force à chaque fois. Diagonale vide : les dégâts vont dans la balance. Au bord du plateau, une seule attaque (Mathis, 5e partie) |
| Susceptible | Chaque fois qu'elle est touchée par une attaque et qu'elle survit, la carte gagne +1 d'attaque jusqu'à la fin du combat, Mathis. |
| Pleurnichard | Chaque fois qu'une attaque la touche, même si elle en meurt, un **Gobelin 1/1 gratuit** arrive dans la main. Il disparaît à la fin du combat et ne rejoint jamais le deck. Côté ennemi : le Gobelin est posé dans une case libre à sa prochaine phase de pose ; sans case libre, il attend (Mathis, 6e partie) |
| Éclosion | Si la carte survit à **2 attaques du camp d'en face** (2 tours), elle devient un **Poussin 3/2** au début du tour suivant. Le Poussin est une carte neuve : tous ses PV, et il compte comme invoqué (Parrain, Fêtard). Un Œuf du deck redevient un Œuf au combat suivant (Mathis, zone 4) |

Précisions de mise en œuvre :
- **Carte invoquée** (Mathis) : toute carte créée pendant le combat (Invocateur, Fils à papa), seulement dans son propre camp. Les cartes posées depuis la main et les Ordures ne comptent pas.
- **Planqué**, côté ennemi : une carte ennemie posée pendant la phase de l'ennemi reste planquée jusqu'au début de la phase d'attaque suivante de l'ennemi, pour qu'elle soit protégée pendant une attaque du joueur (sinon le sigil ne servirait à rien chez l'ennemi). Côté joueur, cela revient bien au « tour où elle est posée ».
- **Bouclier humain le plus proche** : à égalité de distance, celui de gauche. Un Bouclier lui-même planqué ne protège pas.
- **Crabe** : il se déplace seulement s'il a vraiment attaqué (pas s'il est planqué ou à 0 d'attaque), et il n'attaque pas une deuxième fois dans son nouveau couloir.

Variantes d'Infirmier proposées par Mathis (noms provisoires) :
- **Infirmier à mi-temps** : un tour sur deux, soigne 1 PV à la voisine la plus blessée ;
- **Infirmier en chef** : soigne 1 PV à toutes les cartes alliées.

**La mécanique « Cage » a été refusée. Ne pas l'implémenter.** (L'Attrapeur est une autre mécanique, décidée par Mathis à la 8e partie.)
Tous les sigils sont définis. Pour un **nouveau** sigil, demande sa définition à Mathis avant de le coder.

## 5. Structure d'une zone (zones 1 à 6)

La zone 1 a la même structure (Mathis, après test : l'ancienne « zone de test » devient la zone 1). Ses particularités sont dans « Zone 1 : détails ».

- **5 combats puis un mini-boss** (Mathis, après test : 7 combats, c'était trop long).
- Entre deux combats : **choix entre 2 événements** (coffre, boutique, autel, amélioration). Au moins **un autel et une amélioration garantis avant le boss**.
- Ce choix se fait **sur la table, sans texte ni menu** et sans bouger la caméra (Mathis, 2e partie) : la **maquette en relief** d'un petit terrain aux couleurs de la zone sort de la table (Mathis, 9e partie) ; un sentier pavé s'y sépare en deux, avec au bout l'objet de chaque événement en miniature (stand, coffre, autel, établi). Les lanternes du chemin survolé s'allument. L'objet choisi grandit et prend sa place.
- Indicateur de progression : **une lumière par combat, soit 5** (pas de plan de la zone). Elles sont **au mur derrière l'adversaire, une version différente par zone** (Mathis, 7e partie ; avant : sur la table) : lampions pendus sous le toit au stand, phares de voiture au garage, fleurs qui s'ouvrent sur une liane dans la serre, thermomètre qui remonte dans la chambre froide, maison de poupées dont les fenêtres s'allument au grenier, pellicule dont les images se développent dans la salle des souvenirs. Après une victoire, la caméra lève les yeux et la lumière s'allume ; après une défaite, elles s'éteignent une par une.
- **Voir son deck** (Mathis, 7e partie : on ne pouvait pas l'ouvrir, le clic piochait) : bouton « Voir mon deck » ou touche **D**, à tout moment du combat ; clic droit sur le deck aussi. Un clic gauche pioche si c'est le moment, sinon ouvre le deck.
- **Un allié par zone**, libéré après le combat 4, unique. Sauf dans la chambre froide : l'Esquimau trouillard a été retiré, il y avait trop d'alliés (Mathis, 11e partie).
- **Une seule spécificité de gameplay par zone**, jamais cumulée.
- Adversaires normaux : cartes de la zone + cartes **corrompues** des zones précédentes.
- Dosage des corrompues : ~60 % zone précédente, ~25 % deux zones avant, ≤10 % plus anciennes. Zone 7 : égal entre toutes les zones.
- **Mini-boss** = élément du décor qui pousse la règle de la zone à l'extrême (pas une carte, sauf le vieux monsieur en zone 1).
- Après chaque mini-boss : le joueur choisit **1 carte ennemie sur 3**. Les 2 autres reviennent corrompues dans la zone suivante.

### Boutique (propositions de Claude validées par Mathis, étape 5)
- Événement de toutes les zones. Tenue par un **personnage différent dans chaque zone** (phrase d'accueil en brouillon). En zone 1, c'est **l'enfant marchand** (Mathis).
- Vend **3 cartes de la zone en cours** tirées au hasard, au prix indiqué sur chaque carte. Chaque carte proposée ne s'achète qu'une fois ; on achète autant que l'argent le permet.
- Deux **services** à prix fixe :
  - **retirer une carte** de son deck (jamais l'hermine) ;
  - acheter une **Ordure dorée** : une Ordure (0/1, coût 0, sans sigil) qui fait **partie du deck** : elle se pioche avec les autres cartes et, quand elle meurt, va dans la défausse comme une carte normale.
- Provisoire (choix de Claude) : chaque service **une fois par visite**, au prix de **2**.
- **Pas de revente**.

### Objets (Mathis, 3e partie)
- Objets à **usage unique**, posés sur la table : **3 au maximum**. Un clic pendant son tour les utilise.
- On les achète à la **boutique** (un objet proposé par visite) ; le **coffre** en propose parfois un à la place d'une des 3 cartes.
- **Ciseaux** (prix 3) : détruit une carte ennemie au choix. **Sac poubelle** (2) : 2 Ordures dans la main. **Gros bonbon** (2) : +2 points sur la balance.
- Provisoire (choix de Claude) : prix ; chance de 40 % dans un coffre ; les ciseaux ne coupent pas les obstacles (boîte à outils) ; les objets utilisés reviennent si le combat est perdu en zone 1 ou interrompu ; les objets non utilisés sont gardés après une défaite en zone 2.

### Coffre (propositions de Claude validées par Mathis, étape 5)
- Événement de toutes les zones (zone 1 comprise).
- Il propose **3 cartes de la zone** tirées au hasard (les mêmes cartes que la boutique) ; le joueur en **garde 1, gratuitement**.
- **Aucun risque** : un coffre est toujours une récompense (pas de piège, jamais vide).
- Affichage : un coffre en 3D apparaît sur la table et s'ouvre, les 3 cartes en sortent, le joueur clique celle qu'il garde, les deux autres retournent dans le coffre.

### Autel de sacrifice : détails (propositions de Claude validées par Mathis, étape 5)
- On sacrifie **une carte du deck** (elle est retirée définitivement) pour **greffer un de ses sigils** sur une autre carte du deck.
- Si la carte sacrifiée a plusieurs sigils, le joueur **choisit** lequel est greffé.
- Une carte **sans sigil** ne peut pas être sacrifiée à l'autel.
- Une carte porte **au maximum 3 sigils**.
- Une carte ne peut pas recevoir un sigil **qu'elle a déjà**.
- L'**hermine** ne peut jamais être sacrifiée à l'autel, mais elle **peut recevoir** un sigil (c'est une façon de l'améliorer).
- **Une seule greffe par visite**, **gratuite**. Le joueur peut aussi partir sans rien greffer.
- Seule la carte choisie reçoit le sigil (pas les autres exemplaires de la même carte).
- Une **version étrange** d'une carte greffée garde les sigils greffés.
- Affichage : un autel en pierre sur la table, avec deux emplacements (à gauche la carte sacrifiée, à droite celle qui reçoit). La carte sacrifiée brûle et le sigil passe sur l'autre carte avec une lueur. **Pas de menu** (Mathis) : cliquer une carte de l'autel la retire, un bouton « Greffer » sous la flèche valide, un bouton « Partir » est posé sur la table.

### Amélioration : détails (propositions de Claude validées par Mathis, étape 5)
- Le joueur choisit **une carte** de son deck et lui donne **+1 ATK ou +1 PV** (au choix).
- **Gratuit**, **une seule amélioration par visite**. Le joueur peut aussi partir sans rien améliorer.
- **4 améliorations au plus par carte** (Mathis, 10e partie), ATK et PV comptés ensemble. Les greffes de l'autel ne comptent pas. Une carte au maximum ne peut plus être posée sur l'établi.
- **Toutes les cartes** peuvent être améliorées, hermine comprise. L'amélioration ne vaut que pour **l'exemplaire choisi** (pas pour les autres exemplaires de la même carte, Mathis).
- Une **version étrange** d'une carte améliorée garde l'amélioration.
- Affichage : un **établi de garage** sur la table ; la carte s'y pose, un marteau la frappe, le chiffre amélioré grossit.
- Une carte améliorée ou greffée se reconnaît partout (Mathis, après test) : un **encadrement gravé à l'encre** autour du dessin, avec **une encoche par amélioration** (4 au plus), et le **sigil greffé écrit à l'encre rouge et recousu** (Mathis, 10e partie : les étoiles et dorures étaient trop kitsch). Les noms des sigils ont **une ligne chacun** et ne se chevauchent jamais ; l'infobulle indique « Améliorée : +1 ATK » et « (greffé) ».
- Une stat améliorée à l'établi **reste normale** : le vert est réservé aux bonus reçus **pendant un combat** (Mathis, après partie complète).
- Sur le plateau, une **attaque augmentée par une carte voisine** (ex. Chef de bande) s'affiche **en vert**, une attaque baissée par une carte adverse (ex. Berceuse) **en rouge** (affichage seulement, Mathis).
- **Boutique sur la table** (Mathis, après test) : les cartes à vendre et l'Ordure dorée sont posées sur un comptoir, chacune avec une étiquette de prix ; un clic achète. Le deck est étalé devant le stand : on choisit une carte, un clic sur la **poubelle** la jette. **Pas de menu** (ni ici ni à l'établi) : un bouton « Partir » est posé sur la table.
- **Carte** (Mathis, 2e partie) : le nom, la place du **dessin**, les sigils, puis l'**attaque** à gauche et les **PV** à droite (chiffres seuls). Entre les deux, une **tête de mort par sacrifice**. L'explication des sigils n'apparaît qu'au survol. Le dessin se met dans le champ `art` de la carte (format 3:2).
- **Prix** : autant de **logos de bonbons** que le prix ; l'argent du joueur est écrit devant la bourse, sur la table.
- **Établi et création de carte** : la stat (ou les sigils) à choisir est **surélevée** sur la carte.
- **Survol d'une carte** (Mathis, après partie complète) : la carte **se soulève de la table** vers la caméra, sans deuxième carte à côté. Chaque sigil y est écrit avec son explication. Pendant une animation, les cartes restent posées.
- **Plus de boutons en combat** (Mathis, après partie complète) : on **pioche** en cliquant le deck, on **finit son tour** en sonnant une **cloche de comptoir** (elle sert aussi à passer à la suite après le combat), on **annule** avec un clic droit, Échap ou en recliquant la carte. Une lueur montre ce qui est cliquable.
- **Pas de texte en combat** (Mathis, 8e partie) : plus de titre ni de conseils en haut à gauche, plus de journal. Une seule ligne en bas, quand une action est refusée, pendant un sacrifice ou un choix, ou quand une règle de zone arrive.
- **Deck et défausse** : un clic droit sur le deck (ou un clic sur la défausse) étale ses cartes sur un tapis (regroupées, ordre de pioche caché).

### Garantie « un autel et une amélioration avant le boss »
- L'autel et l'amélioration sont chacun **proposés** au moins une fois avant le mini-boss (proposés, pas forcément choisis).
- S'il ne reste pas assez de choix d'événements pour les proposer au hasard, ils sont imposés dans la paire proposée.

## 6. Défaite (intégrée au jeu, jamais une fin)

- **Zone 1** : aucune pénalité, même combat relancé avec une réplique.
- **À partir de la zone 2** :
  - le joueur est renvoyé au début de la zone ;
  - les cartes gagnées dans cette zone (achetées, trouvées dans un coffre, Ordures dorées) retournent dans l'ombre, avec les sigils greffés dessus. **Tout le reste est gardé** (Mathis) : cartes jetées à la poubelle, greffes et améliorations faites sur les cartes d'avant la zone ;
  - à la place de l'ancienne « carte améliorée au choix », un **événement spécial de création de carte** (Mathis) : on choisit la carte qui donne l'**attaque** parmi **3 cartes du deck tirées au hasard**, puis celle des **PV** parmi 3, puis celle des **sigils** parmi 3 (choix de Claude : jamais deux fois la même carte dans un choix, et des cartes qui ont un sigil pour le 3e) ; la nouvelle carte prend ces caractéristiques (stats actuelles, améliorations comprises ; l'hermine peut servir de source). Les 3 cartes sources **restent** dans le deck. Son coût est **le plus élevé des 3**. Le joueur lui **donne un nom à la création** (obligatoire, 20 caractères au plus), sans pouvoir la renommer ensuite. La carte créée est **toujours gardée**, même après une autre défaite. La création est **obligatoire** (Mathis). **Pas de menu** : une carte vierge au centre de la table se remplit à chaque choix, le nom se tape directement dessus, un clic droit revient au choix précédent. Le joueur peut aussi **dessiner l'image de sa carte** sur une feuille posée sur la table (facultatif, Mathis, 3e partie) ;
  - perte de **50 % de l'argent**, arrondi en bas (Mathis) : 7 bonbons → on en perd 3 ;
  - si le deck a **moins de 10 cartes**, on le complète jusqu'à 10 avec des cartes **tirées au hasard dans le deck de départ** (Mathis) ;
  - **animation explicative** (Mathis) : les cartes gagnées dans la zone deviennent noires et s'enfoncent dans l'ombre, les bonbons tombent de la balance et roulent hors de la table pendant que l'argent diminue, les lumières de progression s'éteignent une à une. L'**hermine explique** ce qui se passe à la **première** défaite de ce type (dialogue ; brouillon de Claude) ;
  - à la **3e défaite** dans la même zone (et à chaque défaite suivante), l'hermine propose un **raccourci** ; le joueur **choisit** d'accepter ou non, et elle le repropose à la défaite suivante s'il refuse. Raccourci : on saute tous les combats normaux, on passe par **un coffre puis un autel**, puis on affronte le **mini-boss** directement (Mathis).
- **Zone 7** : défaite pendant le boss = retour directement avant le boss. Pareil pour les 2 combats d'avant : rien n'est perdu.

## 6 bis. Sauvegarde (Mathis)

- **Une seule partie** en cours. **Sauvegarde automatique entre les combats** : après une victoire, à chaque étape d'un événement, après une défaite. Pas de bouton « Sauvegarder ».
- Quitter en plein combat : au retour, **le combat recommence** depuis le début (le combat lui-même n'est pas sauvegardé).
- Au lancement : un **petit menu** « Continuer » (seulement si une sauvegarde existe), « Nouvelle partie » (efface la sauvegarde, avec confirmation), « Quitter ». Tous les menus (titre, pause, réglages, questions) ont l'air d'une **vieille affiche imprimée** : papier jauni, encre, texte sobre (Mathis, 10e partie).

- **Menu pause** (Mathis, 4e partie) : Échap (s'il n'y a rien à annuler) ou le bouton « Pause ». Reprendre, volume, plein écran (aussi avec F11), menu principal, quitter. Le jeu est arrêté pendant la pause.

## 7. Zones

1. **Stand** devant le garage. Gameplay normal. 3-4 combats puis mini-boss : le vieux monsieur (on découvre les cartes étranges, on récupère l'hermine). Pas de pénalité de défaite.
   Précisions de Mathis (étape 4) :
   - **5 combats** puis le vieux monsieur, avec **un choix de 2 événements** entre deux combats (boutique, coffre, autel, amélioration), comme les autres zones (Mathis, après test). Visiteurs : « Un enfant curieux », « Une maman pressée », « Un collectionneur », puis à nouveau la maman et le collectionneur (brouillon : à remplacer par de nouveaux visiteurs).
   - Adversaires : des **enfants et des adultes qui visitent le stand**. Ils jouent **les mêmes cartes que le joueur** (cartes de base).
   - Récompense d'un combat gagné : **seulement des bonbons**.
   - Les bonbons servent à la **boutique**, tenue par un enfant marchand (voir « Zone 1 : détails »).
   - Le **vieux monsieur** n'est pas une carte : c'est l'adversaire. Il joue des cartes normales, puis **ajoute des versions étranges des cartes que le joueur possède**, et le ton du combat change (plus sombre).
   - L'**hermine** est récupérée **après** la victoire contre le vieux monsieur. Elle n'est pas très forte, on pourra l'améliorer plus tard. Elle ne quitte jamais le deck (elle ne part que par l'histoire).
   - L'hermine **ne révèle pas l'histoire dès le début** et **explique peu** : le joueur découvre par lui-même (Mathis).
   - Dialogues (hermine, répliques après défaite) : brouillons écrits par Claude, à réécrire plus tard.
2. **Entrée du garage.** Établi encombré : un obstacle avec des PV occupe une case. Allié : **Sergent Boulon** (peluche). Boss : **la voiture** ; tous les 2 tours, un obstacle tombe du ciel (ombre un tour avant) et écrase la carte qui est là, avec 2 obstacles au maximum ; elle utilise les cartes des adversaires précédents (chat voisin, mécano, transformés en cartes).
3. **Serre.** Terre fertile : +1 PV par tour aux cartes, plafond à +3, sur plus de cases. Allié : **nain/naine de jardin** qui **trahit** plus tard. Boss : **plante géante** (décor, pas une carte). Ennemis : hérisson, oiseau, taupe. Indice : un nom visible au pied de la plante, jamais commenté.
4. **Chambre froide.** Givre : une carte gelée par tour. Pas d'allié (Mathis, 11e partie). Boss : **bonhomme de neige** imposant, 2 cartes gelées par tour. Ennemis : poulet, homard, œuf (aliments).
5. **Grenier.** Écho. Au début de la zone, **trahison de la naine de jardin** (un petit combat bonus + moment émotionnel ; vu une seule fois même en cas de défaite à ce moment). Allié : **poupée de chiffon** avec Rapiécée. Boss : **grand miroir**, double écho. Ennemis : soldat de plomb, toupie, portrait (+ objets de famille). Indices : photo du garage, reflet dans le miroir.
6. **Salle des souvenirs.** Disque tournant toutes les 3 tours. Allié : **boîte à musique** avec Berceuse. Boss : **platine géante**, toutes les 2 tours. Ennemis : cheval à bascule, livre d'images, lanterne magique. Après le boss : **scène du sacrifice du Sergent**, à moment fixe : après 4 tours, la projection du vieux monsieur retire les cartes du joueur, le Sergent se sacrifie et les libère. (Seulement si le Sergent est encore dans le deck.)
7. **Vide blanc** (hors de la maison). Point sur l'histoire. 2 combats contre toutes les cartes laissées derrière. Boss : le **vieux monsieur**, qui fait tourner les règles des zones toutes les 3 tours. Puis il sort une dernière carte : **l'enfant**.

### Zone 2 : détails (Mathis, étape 6)

**Structure** : **5 combats** avec le choix de 2 événements entre chacun (comme la zone 1), puis la voiture. Le **Sergent Boulon** est libéré **après le combat 4** (règle générale des alliés), pour qu'il puisse parler pendant le combat contre la voiture si besoin (Mathis).
- Après une **défaite**, il repart comme les autres cartes gagnées dans la zone. Il **revient** après le combat 4, avec une autre scène où il **se souvient du joueur** (Mathis).
- Avec le **raccourci**, sa scène se joue après l'autel, juste avant la voiture : on ne peut pas le rater (Mathis).
- Il parle avec de **vraies phrases** (Mathis, 2e partie) : **faux dur au grand cœur**. Il parle comme un vieux soldat, donne des ordres absurdes, a peur du noir sans l'avouer et s'attache vite. L'hermine le taquine. Dialogues : brouillons dans `data/dialogues/sergeant_meeting.tres` et `sergeant_return.tres`.
- **Après la voiture** : le chat, le voisin et le mécano sont posés sur la table, le joueur en garde **un**. Les deux autres sont retenus pour revenir corrompus dans la zone 3.

**Cartes de la zone 2** (brouillon de Claude validé par Mathis) :
| Carte | Attaque/PV | Coût | Sigil |
|---|---|---|---|
| Sergent Boulon (allié) | 1/3 | 1 | Chef de bande |
| Chat du voisin | 2/2 | 1 | Fouineur |
| Voisin | 2/3 | 1 | Fils à papa |
| Mécano | 3/2 | 2 | Bagarreur |
| Mécano furieux | 4/3 | 2 | Incontrôlable |

Le chat, le voisin et le mécano sont les **ennemis** de la zone : ils ne sont **pas** vendus à la boutique ni dans les coffres (sinon le choix « 1 carte sur 3 » après la voiture perdrait son intérêt). La boutique et les coffres de la zone 2 ont **d'autres cartes** (brouillon de Claude validé par Mathis) : des objets du garage qui prennent vie.

| Carte | Attaque/PV | Coût | Sigil | Prix (bonbons) |
|---|---|---|---|---|
| Clé à molette | 2/2 | 0 | Bagarreur | 3 |
| Rouleau de scotch | 0/5 | 0 | Bouclier humain | 3 |
| Lampe torche | 1/2 | 0 | Fouineur | 3 |
| Bocal de vis | 1/3 | 1 | Radin | 4 |
| Pneu increvable | 1/5 | 1 | Rancunier | 4 |
| Tondeuse rouillée | 4/2 | 2 | Lent | 5 |

**Boutique de la zone 2** : tenue par **une souris qui vit dans un vieux bidon d'huile** (accueil en brouillon : « Psst ! Des trucs tombés de l'établi, pas chers ! »).

**Adversaires des combats** : ils jouent le chat, le voisin, le mécano, et des **versions corrompues des cartes de la zone 1** (+1 ATK, +1 PV, comme les cartes étranges), Mathis.
Brouillon de Claude, à équilibrer après test : « Le chat du voisin », « Le voisin », « Le mécano », « Le voisin et son chat », « Le mécano furieux », puis « La voiture ». Les cartes corrompues arrivent **déjà transformées** (elles ne mutent pas sous les yeux du joueur, contrairement aux copies du vieux monsieur).

**Passages d'une zone à l'autre** (Mathis, 6e partie) : animés. La caméra quitte la table, la porte du garage bascule et on entre ; du garage à la serre, on passe par une porte vitrée cachée sous une bâche ; de la serre à la chambre froide, par une trappe givrée dans le sol, avec une échelle (Mathis, 12e partie) ; de la chambre froide au grenier, par une trappe au plafond et son échelle ; du grenier à la salle des souvenirs, par une porte de cinéma cachée derrière le miroir. Un clic accélère.

**Difficulté** (Mathis, 2e partie : « un peu trop facile ») : chaque adversaire de la zone commence avec 2 ou 3 cartes, et ses renforts arrivent un tour plus tôt qu'avant.

**Difficulté, suite** (Mathis, 4e partie) : le Mécano furieux et la voiture sont « un peu plus durs » (renforts plus nombreux ou plus tôt ; à régler encore après test). 5e partie : Mécano furieux **encore un peu plus dur** (ses renforts arrivent plus tôt). 6e partie : Mécano furieux et voiture **plus durs** (renforts plus tôt, et davantage), car le Sergent Boulon rendait ces combats trop simples.

**Obstacle « Boîte à outils »** : au début de chaque combat de la zone 2, une Boîte à outils est posée dans un couloir libre **côté ennemi**, au hasard. Elle se comporte comme une carte à **0 ATK, 3 PV** : elle n'attaque pas, prend les coups dans son couloir à la place de la balance et disparaît à 0 PV. Elle ne peut être ni sacrifiée ni déplacée.

**La voiture (boss)** (règle changée par Mathis après test) : une Boîte à outils **tombe du ciel tous les 2 tours** (tours 2, 4, 6…), au début du tour du joueur. Une **ombre** montre la case **un tour avant**. On voit tomber le **vrai objet** en 3D, puis il s'aplatit et devient une carte (Mathis).
- La case est tirée au hasard parmi les 8, des deux côtés, **même occupée** : la carte écrasée **meurt** et va à la défausse (l'hermine aussi ; elles reviennent au combat suivant).
- Rapiécée et Fils à papa : la case est déjà prise par l'obstacle quand la carte meurt. Le « junior » n'apparaît donc pas, et une Rapiécée ne revient que si la case s'est libérée.
- Si la case a déjà un obstacle, rien ne tombe. Aucune nouvelle chute n'est annoncée tant qu'il y a **2 obstacles** sur le plateau (celui du début compte).

### Zone 3 : détails (Mathis, 5e partie)

**Structure** : comme la zone 2 : **5 combats** avec le choix de 2 événements entre chacun, la **Naine de jardin** libérée après le combat 4, puis la plante géante. Après elle, le joueur garde **une carte sur 3** (hérisson, oiseau, taupe).

**Terre fertile** : à chaque combat, **2 cases par camp**, tirées au hasard, sont de la terre avec des pousses. Une carte posée dessus gagne **+1 PV par tour**, jusqu'à **+3**. Les PV gagnés disparaissent quand la carte quitte le plateau.

**La plante géante (boss)** : **toutes les cases** sont fertiles, et ses propres cartes gagnent **+2 PV par tour**, jusqu'à **+6**. Elle est du décor, pas une carte.

| Carte | Attaque/PV | Coût | Sigil | Où |
|---|---|---|---|---|
| Naine de jardin | 2/3 | 1 | Attaque double | alliée (trahit en zone 5) |
| Hérisson | 1/4 | 1 | Rancunier | ennemi |
| Oiseau | 2/2 | 1 | Fantôme | ennemi |
| Taupe | 3/2 | 2 | Planqué | ennemie |
| Arrosoir percé | 0/4 | 0 | Infirmier | boutique, 3 dents |
| Escargot pressé | 3/3 | 1 | Lent | boutique, 3 dents |
| Épouvantail | 0/6 | 1 | Bouclier humain | boutique, 4 dents |
| Citrouille grognon | 1/5 | 1 | Susceptible | boutique, 4 dents |
| Sécateur | 2/2 | 1 | Attaque double | boutique, 5 dents |
| Plante carnivore | 2/3 | 1 | Bagarreur | boutique, 5 dents |
| Champignon bavard | 0/5 | 1 | Pleurnichard | boutique, 4 dents |

**Boutique** : tenue par **une grenouille dans un arrosoir** (« Crôa. Tout est frais, sauf moi. »). La monnaie devient des **dents** (section 2, « Monnaie »), sur la balance aussi.

**Adversaires** (brouillon de Claude, à équilibrer après test) : « Le hérisson », « L'oiseau », « La taupe », « Le hérisson et l'oiseau », « La taupe, encore ». Ils jouent aussi des cartes corrompues : d'abord **les deux cartes que le joueur n'a pas gardées** après la voiture, plus quelques cartes de la zone 1.

**Difficulté** (Mathis, 8e partie) : la **fin** de la zone 3 est un peu plus compliquée (« Le hérisson et l'oiseau », « La taupe, encore » et la plante géante, dont les cartes poussent plus vite, jusqu'à +6). À régler encore après test.

**Indice** : une petite pancarte plantée au sol porte un nom **gratté, illisible** (le nom de l'enfant n'est pas encore choisi). Personne n'en parle.

**Dialogues** de la Naine (brouillons de Claude) : `gnome_meeting.tres` et `gnome_return.tres`. Trop gentille, trop souriante ; l'hermine se méfie d'elle.

### Zone 4 : détails (Mathis)

**Structure** : comme les zones 2 et 3 : **5 combats** avec le choix de 2 événements entre chacun, sans allié (Mathis, 11e partie), puis le bonhomme de neige. Après lui, le joueur garde **une carte sur 3** (poulet congelé, homard, œuf).

**Givre** : au début du tour du joueur, du givre apparaît sur **une case tirée au hasard parmi les 8**. La carte qui s'y trouve **à la fin du tour du joueur** gèle : elle n'agit pas à la prochaine attaque de son camp. Case vide : rien ne se passe.

**Le bonhomme de neige (boss)** : même règle, mais **une case par camp** à chaque tour. Il est du décor, pas une carte.

| Carte | Attaque/PV | Coût | Sigil | Où |
|---|---|---|---|---|
| Poulet congelé | 3/4 | 2 | Lent | ennemi |
| Homard | 2/4 | 1 | Crabe | ennemi |
| Œuf | 0/3 | 0 | Éclosion | ennemi |
| Poussin | 3/2 | 0 | — | sort de l'Œuf, jamais dans le deck ni en boutique |
| Petits pois surgelés | 1/2 | 0 | Parrain | boutique, 3 dents |
| Moufle perdue | 0/5 | 0 | Bouclier humain | boutique, 3 dents |
| Yaourt périmé | 2/3 | 1 | Rancunier | boutique, 4 dents |
| Boîte de sardines | 1/3 | 1 | Fêtard | boutique, 4 dents |
| Glaçon | 1/4 | 1 | Givrant | boutique, 5 dents |
| Pince à peluches | 0/2 | 1 | Attrapeur | boutique, 5 dents (Mathis, 8e partie) |
| Gigot | 5/4 | 2 | Lent | boutique, 6 dents |

**Boutique** : tenue par **un manchot en tablier et bonnet** (« Fermez la porte, vous faites entrer le chaud ! »). La monnaie reste les dents.

**Adversaires** (brouillon de Claude, à équilibrer après test) : « L'œuf », « Le homard », « Le poulet congelé », « Le poulet et l'œuf », « Le homard, encore ». Ils jouent aussi, corrompues, **les deux cartes que le joueur n'a pas gardées** après la plante géante, et quelques cartes des zones 1 et 2.

### Le Sergent Boulon parle davantage (Mathis, 11e partie)

But : que le joueur s'attache à lui avant la zone 6. Textes : brouillons de Claude.

- **En combat**, de temps en temps et une fois par tour au plus : quand on le pose, quand il est touché, quand il meurt, quand il revient, et la première fois qu'on le pose face à un boss. Les phrases sont dans `sergeant_bolt.tres`.
- **Une petite scène à l'entrée des zones 3, 4, 5 et 6**, seulement s'il est dans le deck : `sergeant_greenhouse`, `sergeant_cold_room`, `sergeant_attic` (après la trahison de la Naine et ses adieux), `sergeant_memories`. Son mot de passe, « lapin », revient dans `sergeant_mourning`.

### Zone 5 : détails (Mathis)

**Structure** : comme les zones 2 à 4 : **5 combats** avec le choix de 2 événements entre chacun, la **Poupée de chiffon** libérée après le combat 4, puis le grand miroir. Après lui, le joueur garde **une carte sur 3** (soldat de plomb, toupie, portrait encadré).

**Écho** : au début du tour du joueur, **un couloir tiré au hasard résonne** (annoncé). Les cartes de ce couloir, **des deux camps**, attaquent **2 fois** ce tour-ci. Avec Attaque double, tout est répété. Une carte gelée ou lente qui n'attaque pas n'a pas d'écho.

**Le grand miroir (boss)** : écho doublé, **2 couloirs** par tour. Il est du décor, pas une carte.

**Trahison de la Naine de jardin** : à l'entrée du grenier, seulement si elle est dans le deck. Elle quitte le deck et devient l'adversaire d'un **combat court** avec sa carte corrompue (« Naine fanée », 4/6, Attaque double). **Gagné ou perdu, elle est libérée** et la zone commence : ni argent ni carte perdus. Vue une seule fois, jamais récupérée. Précisions de Claude, à confirmer : pas d'argent gagné, pas d'écho pendant ce combat, et les objets utilisés sont rendus.

| Carte | Attaque/PV | Coût | Sigil | Où |
|---|---|---|---|---|
| Poupée de chiffon | 2/3 | 1 | Rapiécée | alliée |
| Soldat de plomb | 4/4 | 2 | Lent | ennemi |
| Toupie | 2/3 | 1 | Tourbillon | ennemi |
| Portrait encadré | 1/5 | 1 | Infirmier | ennemi |
| Chaussette orpheline | 1/2 | 0 | Fils à papa | boutique, 3 doigts |
| Mite affamée | 2/1 | 0 | Fantôme | boutique, 4 doigts |
| Vieille malle | 0/7 | 1 | Bouclier humain | boutique, 4 doigts |
| Coucou détraqué | 3/2 | 1 | Fouineur | boutique, 5 doigts |
| Boîte de dominos | 2/3 | 1 | Chef de bande | boutique, 5 doigts |
| Nounours borgne | 2/4 | 1 | Rapiécée | boutique, 6 doigts |

**Boutique** : tenue par **une araignée tricoteuse** (« Des doigts ? Parfait, je manque de mains pour tricoter. »). La monnaie devient les **doigts**, le montant est gardé.

**Adversaires** (brouillon de Claude, à équilibrer après test) : « Le soldat de plomb », « La toupie », « Le portrait », « Le soldat et la toupie », « Le portrait, encore ».

**Easter eggs** (montrés, jamais commentés ; forme choisie par Claude) : au mur, une **photo** du garage avec quelqu'un en chapeau et quelqu'un de plus petit qui lui tient la main ; dans le grand miroir, le **reflet** à la place du joueur est celui de quelqu'un de tout petit.

**Dialogues** (brouillons de Claude) : `doll_meeting`, `doll_return`, `gnome_betrayal`, `gnome_farewell_won`, `gnome_farewell_lost`. La Poupée est rêveuse et oublieuse ; l'hermine est presque gentille avec elle.

### Zone 6 : détails (Mathis)

**Structure** : comme les zones 2 à 5 : **5 combats** avec le choix de 2 événements entre chacun, la **Boîte à musique** après le combat 4, puis la platine géante. Après elle, le joueur garde **une carte sur 3** (cheval à bascule, livre d'images, lanterne magique).

**Disque tournant** : tous les **3 tours** (tours 3, 6, 9…), au début du tour du joueur, chaque carte des **deux camps** glisse d'**un couloir vers la droite** ; celle tout à droite revient à gauche. Personne ne change de camp. **Annoncé un tour avant**. Précisions de Claude : même une carte qu'on ne peut pas pousser suit le disque, et les cases vides tournent aussi.

**La platine géante (boss)** : le disque tourne tous les **2 tours**. Elle est du décor, pas une carte.

**Sacrifice du Sergent Boulon** : après le choix de la carte, seulement s'il est dans le deck. La projection du vieux monsieur sort de l'écran et on se bat contre elle **4 tours au plus**. **On perd toujours** (Mathis, 10e partie) : ses cartes sont trop fortes pour nous (copies étranges du deck, +5 ATK et +5 PV), et si on tient jusqu'au bout, la balance tombe de son côté. Puis elle prend toutes les cartes, le Sergent se sacrifie et les libère. Il quitte le deck **pour toujours**, même amélioré. **Sans lui, pas de scène** : la zone se termine après le choix de la carte. Précisions de Claude, à confirmer : notre côté de la balance s'arrête à 6, le disque ne tourne pas pendant ce combat, ni argent ni vraie défaite, et les objets utilisés sont rendus.

| Carte | Attaque/PV | Coût | Sigil | Où |
|---|---|---|---|---|
| Boîte à musique | 1/4 | 1 | Berceuse | alliée |
| Cheval à bascule | 4/4 | 2 | Crabe | ennemi |
| Livre d'images | 2/5 | 1 | Planqué | ennemi |
| Lanterne magique | 3/3 | 1 | Fouineur | ennemi |
| Bougie d'anniversaire | 2/2 | 0 | Fêtard | boutique, 4 yeux |
| Doudou usé | 1/5 | 0 | Susceptible | boutique, 4 yeux |
| Appareil photo | 2/3 | 1 | Givrant | boutique, 5 yeux |
| Marionnette | 3/3 | 1 | Invocateur | boutique, 5 yeux |
| Cerf-volant | 3/2 | 1 | Fantôme | boutique, 6 yeux |
| Tourne-disque | 1/6 | 1 | Berceuse | boutique, 6 yeux |

**Boutique** : tenue par **un projectionniste sans tête** (« Des yeux ? Enfin ! On va pouvoir regarder le film. »). La monnaie devient les **yeux**, le montant est gardé.

**Adversaires** (brouillon de Claude, à équilibrer après test) : « Le cheval à bascule », « Le livre d'images », « La lanterne magique », « Le cheval et le livre », « La lanterne, encore ».

**Souvenirs** (images sans explication ; contenu choisi par Claude, à valider) : après chaque combat gagné, un souvenir passe à l'écran et l'hermine le commente, de moins en moins sûre d'elle. 1 : l'enfant et l'homme au chapeau pêchent des canards devant le garage. 2 : l'enfant tient l'hermine, près d'une veilleuse en forme de lapin. 3 : des mains cousent le Sergent. 4 : un lit vide, l'hermine attend dessus. 5 : l'homme tend une carte vers la lumière.

**Le film et le disque ne sont jamais expliqués** (Mathis, 10e partie), et la caméra ne va plus sur l'écran quand l'image change : au joueur de le voir (Mathis, 11e partie) : personne ne commente les images, aucun texte ne décrit le disque. Le sens de rotation est **dans le décor** : un ruban de film incrusté dans le tapis, entre les deux rangées, dont les flèches s'allument un tour avant et défilent quand le disque tourne.

**Dialogues** (brouillons de Claude) : `music_box_meeting`, `music_box_return`, `projection_arrival`, `sergeant_sacrifice`, `sergeant_mourning`. La Boîte à musique est une diva fatiguée qui réclame des applaudissements et s'endort au milieu de ses phrases.

**Difficulté** (Mathis, 6e partie : trop simple, surtout après la Naine) : les adversaires de la zone jouent leurs cartes plus tôt, et souvent davantage de cartes.

**Entre deux zones**, les objets du joueur sont gardés (c'était un bug).

**Effets du terrain** (Mathis, 12e partie) : **aucun texte ne les explique**, le joueur les découvre lui-même (terre fertile, givre, écho, disque, objets qui tombent, règles du boss final). On voit seulement ce qui se passe sur la table.

### Zone 7 : détails (Mathis)

**Structure** : l'hermine fait le point sur l'histoire en arrivant → **2 combats**, avec un choix **autel ou amélioration** après chacun → le **vieux monsieur** → il sort une dernière carte, **l'enfant** → une des deux fins → générique → menu. Ni boutique, ni coffre, ni argent, ni nouvel allié : il n'y a plus personne.

**Les 2 combats** : le jeu retient tout ce que le joueur a laissé derrière lui (cartes refusées après les boss, sacrifiées à l'autel, jetées, perdues en défaite) et les adversaires jouent **ces cartes-là, corrompues**. S'il en manque, des corrompues de toutes les zones complètent. Précisions de Claude : elles sont partagées entre les 2 combats, les plus récentes d'abord, et chacune ne revient qu'une fois ; l'allié perdu en défaite (il revient de toute façon) et l'Ordure dorée ne comptent pas.

**Le vieux monsieur (boss final)** : les règles des zones se suivent, **3 tours chacune, une seule à la fois, annoncée un tour avant** : obstacles, terre fertile, givre, écho, disque, puis on recommence. Son deck : des corrompues de la zone liée à la règle en cours, et quelques copies étranges des cartes du joueur. Précisions de Claude : 2 cases fertiles par camp, 1 case givrée, 1 couloir en écho, au plus 2 boîtes à outils à la fois ; pendant le disque, les cartes glissent à chaque tour ; quand la règle change, la précédente s'arrête.

**L'enfant** : carte 0/10, n'attaque pas, ne peut être ni poussée ni coupée aux ciseaux. **Impossible de perdre.** Il n'y a qu'**une seule colonne**, celle de l'enfant, au milieu de la table : on ne peut pas attaquer le vieux monsieur à côté (Mathis, 12e partie). Toutes les attaques vont donc sur l'enfant, et rien ne touche la balance (un Fantôme passe à travers, pour rien : précision de Claude). Le terrain est vide au début : le joueur choisit de poser une carte en face ou non. Détruire la carte = l'enfant est libéré. **3 tours de suite sans qu'elle perde de PV** = elle est épargnée ; un seul coup et on recompte. L'hermine réagit à chaque tour.

**Défaite** : on recommence le même combat, sans rien perdre (les 2 combats et le boss).

**Après la fin** : une scène par fin, un court générique, le menu. **Enfant libéré** : retour en arrière très rapide, comme un film qu'on rembobine, par toutes les salles vides, puis on ressort du garage au soleil. Des cartes de chaque salle s'envolent avec la caméra et sortent du garage (choix de Claude). **Enfant épargné** : les 3 cartes et le chapeau sur la table, puis seuls dans le blanc, puis seulement les 3 cartes en évidence, puis tout redevient blanc (Mathis, 11e partie). La partie est terminée, « Continuer » n'est plus proposé.

**Adversaires** (brouillon de Claude, à équilibrer après test) : « Ceux que tu as laissés », « Ceux que tu as jetés ».

**Dialogues** (brouillons de Claude) : `void_arrival`, `last_card`, `ending_freed`, `ending_spared`. Le générique est dans `scripts/ui/credits.gd` : il ne nomme pas la fin obtenue, et le jeu est signé « Un jeu de Guigui » (Mathis, 12e partie).

### Zone 1 : détails (propositions de Claude validées par Mathis, étape 4)

**Cartes de la zone 1** (vendues à la boutique, trouvées dans les coffres) :
| Carte | Attaque/PV | Coût | Sigil | Prix (bonbons) |
|---|---|---|---|---|
| Marchande de glaces | 1/2 | 0 | Radin | 2 |
| Mascotte du stand | 0/4 | 0 | Bouclier humain | 2 |
| Caïd de la cour de récré | 1/2 | 1 | Chef de bande | 3 |
| Papy rouspéteur | 1/3 | 1 | Rancunier | 3 |
| Petit frère collant | 0/3 | 0 | Pleurnichard | 3 |
| Ballon perdu | 1/1 | 1 | Fantôme | 3 |
| Grand frère costaud | 3/2 | 2 | Susceptible | 4 |

**Bonbons** (Mathis, après test) : **aucun bonbon fixe** par victoire. On ne gagne que l'écart au-delà de 7 et les bonbons des Radin. Vaut pour toutes les zones.

**Boutique de la zone 1** : tenue par **l'enfant marchand** (Mathis). Elle fonctionne comme la boutique des autres zones (voir « Boutique »). Il n'y a plus de marchand séparé ni d'échange.

**Vieux monsieur (mini-boss)** : plus coriace (Mathis) : il commence avec **3 cartes** : deux Chevaliers à la casserole qui bloquent et un Petit mage. Dès la fin du **tour 1** (changement de Mathis : plus tôt, pour qu'on ne les rate pas), il pose des **copies étranges** de cartes du deck du joueur, choisies au hasard (jamais l'hermine) : **+1 ATK et +1 PV**, mêmes sigils, un nom plus inquiétant (ex. « Chevalier sans visage ») et une couleur sombre. Chaque carte étrange **arrive d'abord sous l'apparence de la carte normale**, puis **mute** sous les yeux du joueur (Mathis). La **première** mute plus lentement et de façon plus marquée, la lumière baisse et une réplique sombre s'affiche ; les suivantes mutent plus vite (choix de Claude, à confirmer).

**Jour et nuit** (Mathis, 4e partie) : il fait **jour** au début de la zone 1. À la **première carte étrange**, la nuit tombe d'un coup ; elle reste jusqu'à la fin de la zone (choix de Claude).

**Dessins des cartes étranges** (Mathis, 4e partie) : chaque carte a une version qui fait peur (yeux creux, sourire trop large, mains qui sortent du bord), qui luit un peu dans le noir.

**Balance** (Mathis) : elle ne bouge pas à chaque coup ; elle est mise à jour à la fin de l'attaque du joueur et à la fin du tour de l'adversaire, avec une animation marquée (le fléau oscille, le chiffre grossit, l'écart du tour s'affiche). Les règles ne changent pas : la vérification de victoire se fait toujours à ces deux moments. Après test (Mathis) : la caméra **zoome sur la balance** pendant qu'elle bouge, puis revient ; chaque camp a son plateau (ennemi au fond, joueur devant, sans étiquette) et y reçoit **un bonbon par point marqué** ; on ne retire jamais de bonbon quand l'autre camp marque, et le fléau penche selon l'écart. Les bonbons ont une **vraie physique** (Mathis) : ils tombent, s'entassent, et ceux qui débordent **roulent sur la table** (affichage seulement). Après chaque combat, les plateaux **basculent et se vident**. Le chiffre est remplacé par un **cadran à aiguille** au sommet de la balance : l'aiguille part du centre et s'approche d'une **zone rouge** à chaque bout (±7). **Une balance par zone** (Mathis, 6e partie) : manège au stand, compteur de voiture et roue au garage, fleur et branches dans la serre, glace et couvercles de conserve dans la chambre froide, livres, bobines et soucoupes au grenier, boîtes de film et pellicule dans la salle des souvenirs.

**Rythme** (Mathis) : jeu ralenti pour mettre en valeur les animations et aider à comprendre ; **aucun message** de tour, de victoire ou de défaite (Mathis, 3e partie) : une **flèche** sur la table se tourne vers celui qui joue (dorée : le joueur, rouge : l'adversaire), les cartes qui attaquent s'illuminent, une victoire reste **sobre** : la balance descend doucement du côté du joueur et l'adversaire ferme les yeux et baisse la tête (Mathis, 10e partie), une défaite éteint à moitié la lampe, qui devient rouge.

**Table et décor** (Mathis, 3e partie ; style de Claude) : zone 1 dehors au crépuscule devant le garage, zone 2 dans le garage, zone 3 dans une **serre en plein jour**, très lumineuse, d'où l'on voit le soleil (Mathis, 10e partie), zone 4 dans une chambre froide, zone 5 dans un grenier, zone 6 dans un petit cinéma. L'argent est dans une **bourse** sur la table. Entre deux combats, les couloirs disparaissent et la pièce s'assombrit : seul le chemin est éclairé. Un coup d'**au moins 5 dégâts** fait trembler la table, avec une onde de choc et un son lourd. Une carte soulevée n'a plus d'ombre. Les bonus d'attaque d'une voisine s'affichent dès qu'ils changent.

**8e partie** (Mathis ; styles et textes : brouillons de Claude) :
- La **table** change avec la zone : comptoir rayé, établi, planches moussues, inox givré, malle et dentelle, laque et velours, bois délavé qui s'effrite.
- Les **lumières d'avancée** s'allument discrètement : pas de mouvement de caméra, pas de son.
- Chaque adversaire dit une **phrase de fin** quand on le bat, et une autre quand il gagne (zones 2 à 6). Un clic la passe.
- **Défaite** : une musique à part, et les cartes qui ont du caractère (Sergent Boulon, Naine de jardin, Poupée de chiffon, Boîte à musique) disent **adieu** avant de partir. L'hermine, qui ne part jamais, commente.
- **Fantôme** : le double de la carte traverse celle d'en face. **Attrapeur** : une pince de fête foraine descend et déplace la carte.
- **La voiture** a l'air d'une vraie voiture ; elle « parle » avec ses phares.

**Style visuel** (Mathis, après la 8e partie) : décor et personnages **sombres façon Inscryption** (une lampe au-dessus de la table, beaucoup d'ombre, couleurs éteintes, grain), dès la zone 1 ; cartes en **vieille illustration** (encre sur papier vieilli, une ou deux couleurs passées). Puis, après la 9e partie : **mêmes couleurs, mais des traits lisses, un peu dessin animé** : visages adoucis aux grands yeux, matières comme peintes, trait net et presque plus de hachures sur les cartes. Le vide blanc de la zone 7 reste blanc, **table comprise** (Mathis, 10e partie). Depuis la 10e partie, les **personnages sont dessinés** : contour à l'encre et deux ou trois tons en aplat, mêmes couleurs.

**Personnages vivants** (Mathis, 10e partie) : ils bougent sans arrêt (respiration, balancement, tête qui regarde autour, main qui remue). Chacun a **sa façon d'entrer et de partir** (à pied, en sautant, du sol, du plafond…). Chaque **boss** a une **arrivée d'environ 4 secondes** avec son nom affiché ; un clic la passe, et elle n'est pas rejouée après une défaite.

**Dessins des cartes** (Claude, à la demande de Mathis) : `tools/make_art.py` fait les dessins au trait (`art/drawings/`), puis `tools/engrave/` les transforme en gravures : `art/cards/`, `art/cards/strange/`, `art/frames/`, `art/memories/`. Tout refaire : `bash tools/engrave/engrave.sh <Godot>` (une minute, rien ne s'ouvre). Chaque image peut être remplacée.

**Matières** : photos libres de droits (CC0) de Poly Haven, préparées par `tools/make_textures.gd` puis lissées une fois par `tools/Smoother.cs`, dans `art/textures/`. **Personnages** : décrits dans `scripts/ui/opponent_figure.gd`, puis sculptés d'avance par `tools/sculpt/` dans `art/figures/` ; après avoir changé un personnage, il faut les resculpter (`bash tools/sculpt/sculpt.sh <Godot>`).

**Sons** (Mathis, 2e partie) : un bruitage par action, en combat et hors combat, et des **voix marmonnées** qui suivent le texte, avec un ton par personnage (sons graves plutôt qu'aigus, Mathis, 3e partie ; hermine rapide, Sergent bourru, vieux monsieur lent et très grave…). Le narrateur n'a pas de voix. Volume réglable dans le menu. Les sons sont provisoires : fabriqués par `tools/make_sounds.py`, chaque fichier `.wav` de `audio/` peut être remplacé.

**Musique** (Mathis, 5e et 6e parties) : **une musique par décor**, et une pour les boss. Stand : valse de fête foraine toute douce ; garage : contrebasse et balais, un peu louche ; serre : marimba et nappes, humide et étrange ; chambre froide : boîte à musique lente, ronron de moteur et dents qui claquent ; grenier : boîte à musique avec écho, tic-tac et plancher qui craque ; salle des souvenirs : berceuse au piano désaccordé, cliquetis de pellicule, et la valse du stand au loin ; boss : gros tambours et cuivres graves. Une couche de malaise s'ajoute quand l'histoire s'assombrit (nuit, zones suivantes, boss). Toutes ont le même tempo et la même grille d'accords : en combat, **chaque carte du joueur en jeu ajoute son instrument** ; il s'arrête quand elle quitte le plateau. L'instrument est dans la carte (`instrument`) ; une carte créée par le joueur en reçoit un d'après son nom. Volume réglable à part. Fabriquée par `tools/make_music.py` et `tools/pack_music.gd` ; chaque piste de `audio/music/` peut être remplacée.

**Annonces** (Mathis, 6e partie) : pas de fenêtre. Tout s'affiche **en bas de l'écran, comme un dialogue** (« L'hermine rejoint ton deck. »).

**Décors de la 11e partie** (Mathis) : la serre reste claire, mais entourée d'une **jungle** qui cache les bords du décor ; le grenier est plus décoré (fauteuil, tapis, guirlande, petit train) ; le vide blanc est un **dessin inachevé** : les pièces d'avant, au crayon, s'effacent et se redessinent autour du joueur.

**Décors vivants** (Mathis, 6e partie ; détails de Claude) : de petites animations permanentes ou de passage. Stand : feuilles, papillons, chat, oiseaux… ; garage : goutte d'eau, ventilateur, souris, yeux qui clignent… ; serre : mare et grenouille, plante qui claque des dents, escargot… ; chambre froide : neige, ventilateur, congélateur qui s'entrouvre, manchot qui glisse… Ceux qui traversent sortent de derrière une haie, des caisses ou un mur : on ne les voit jamais apparaître ni disparaître (Mathis, 10e partie).

**Cartes en combat** (Mathis, 6e partie) : une carte Planqué se cache sous un **carton**, qui s'envole au moment où elle se montre ; une carte gelée est prise dans la glace. Un soin part de la carte qui soigne jusqu'à la carte soignée. Le nombre de cartes d'une pile est peint sur son dos.

**Regarder l'adversaire** (Mathis, 5e partie) : pendant son tour, le joueur peut lever les yeux de la table (Z, flèche du haut, molette ou bouton) ; la souris tourne la tête. La vue revient seule sur la table dès qu'il s'y passe quelque chose.

**Personnages en face de la table** (Mathis) : une silhouette par adversaire (formes provisoires, en attendant les dessins de Mathis). Combat normal : zoom et **une seule phrase courte** au début (un visiteur qui revient dit autre chose ; brouillons dans `data/enemies/`). Vieux monsieur : zoom aussi sur ses phrases importantes (révélation des cartes étranges). Une **carte qui parle** passe au premier plan. Quand **deux cartes discutent**, elles restent toutes les deux à l'écran et celle qui parle se soulève (Mathis).

**Fin de zone 1** (étape 4.4) : le vieux monsieur range ses cartes et rentre dans le garage ; une carte reste sur la table : l'hermine, qui se présente dans une scène de dialogue (texte qui s'écrit, clic pour avancer), puis rejoint le deck. Dialogue : brouillon de Claude dans `data/dialogues/zone1_ermine_intro.tres`, à réécrire.

**Hermine** : **1/2, coût 0, sans sigil**. Elle **peut être sacrifiée pendant un combat** (Mathis, après test), mais on ne peut pas la perdre **entre** les combats : ni autel, ni poubelle. Si elle meurt en combat, elle va à la défausse comme une autre carte et revient au combat suivant.

## 8. Personnages

- **Hermine** : carte alliée parlante, fait avancer l'histoire. **Sarcastique et hautaine** (Mathis, 3e partie) : elle se moque du joueur et se croit supérieure, mais elle l'aide toujours ; pas de gros mots. **Jamais perdue** (garde le narrateur) ; sacrifiable seulement en combat. Doute de plus en plus de la naine de jardin.
- **Sergent Boulon** (peluche, zone 2) : le plus attachant et drôle possible. Il s'appelle simplement **« Sergent Boulon »** : le joueur ne tape pas de prénom (Mathis, étape 6 : nommer une carte se fait déjà à la création de carte après une défaite). Il parle avec de vraies phrases, en faux dur au grand cœur (Mathis, 2e partie) ; sa voix sera marmonnée.
- **Nain/naine de jardin** : on la libère sans la garder dans certains cas ; peut trahir si on la garde jusqu'à un certain stade.
- **Vieux monsieur** : boss final et mini-boss de zone 1.
- **Enfant** : carte finale.

**Cartes qui parlent** (Mathis, 4e partie) : l'hermine lance une phrase drôle quand on la sacrifie en combat ; l'hermine et le Sergent Boulon commentent quand on les améliore. Phrases en brouillon, dans les fichiers des cartes (`sacrifice_lines`, `upgrade_lines`).

## 9. Fins (choisies par le gameplay)

- **Détruire la carte de l'enfant** (continuer d'attaquer) : l'enfant est libéré, l'hermine part avec lui, dialogue final avec le vieux monsieur.
- **Cesser d'attaquer ~3 tours** : le vieux monsieur devient une carte pour rejoindre l'enfant, l'hermine reste avec eux.

Les easter eggs (nom au pied de la plante, photo du garage, reflet dans le miroir) sont montrés mais jamais commentés.

## 10. Points encore ouverts (demander avant de coder)

- ~~Cartes récupérées en zone 1~~ : définies (section 7, « Zone 1 : détails »).
- Taux exact de perte d'argent et seuil de cartes.
- ~~Changement de monnaie entre zones~~ : on garde le montant (Mathis).
- Nom de l'enfant, nom du jeu, noms des personnages secondaires.
- ~~Détails des combats bonus (PV de la carte de l'enfant, deck du boss final)~~ : section 7, « Zone 7 : détails ».
- Scènes d'histoire à écrire, équilibrage, dialogues.
- ~~Définitions précises de plusieurs sigils~~ : toutes définies (étape 1.6). Restent à confirmer : les choix marqués « provisoire » en section 4.
