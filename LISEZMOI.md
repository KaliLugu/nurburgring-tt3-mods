# Mod « nurburgring » — Nordschleife

La **Nordschleife du Nürburgring** sur l'île, sur la course **Clypse – section 1** : parcours
« Bridge-to-Gantry » des Touristenfahrten, **19,1 km**, du pont après l'entrée de la T13 jusqu'au
portique de sortie (Hatzenbach, Flugplatz, Adenauer Forst, Karussell, Pflanzgarten,
Schwalbenschwanz, Döttinger Höhe, Tiergarten).

> **Version 20, pas encore testée** : relief sans pointes, terre sous le bitume. En v19 (testée : arbres « parfait »),
> « la terre est des fois au niveau de la route ou fait des pointes vers le haut à des endroits pas cohérents ».
> Causes trouvées dans les fichiers (la première se voit aussi sur la vidéo du 23 décembre) :
> - sous les ponts, le bitume de la route du dessus était pris pour le sol : pointes vertes sous le pont après le
>   départ, bandes de 5 m de haut sous le pont de 6,8 km ;
> - le haut des murs du maillage de collision BeamNG faisait des pointes de 5 à 10 m à 6–11 m de l'axe ;
> - le portique d'arrivée (matériau `ED`) et des voiles translucides étaient pris pour du sol : relief jusqu'à 13 m
>   au-dessus de la route à l'arrivée ;
> - des sols oubliés (Brünnchen, parkings, pavés, Karussell) laissaient des trous, rebouchés en falaises de 10 à 15 m ;
> - le relief n'était que 5 cm sous la chaussée affichée ; le jeu pose ses propres routes 47 cm au-dessus du sien
>   (médiane).
>
> Corrigé : grille du sol refaite (surface la plus basse ; faces raides, toits et tabliers écartés ; matériaux revus ;
> trous bouchés jusqu'au bout). Relief 30 cm plus bas sous le sol en boîtes, sans marche au bord des boîtes. Béton des
> deux Karussell dessiné : il manquait, on voyait la terre du jeu à sa place.
>
> Vérifié sur les tuiles produites :
> - pics de plus de 1,5 m à moins de 100 m de la piste : 112 groupes avant, 15 maintenant, tous sous 1,9 m sauf un
>   talus naturel de 3,3 m ;
> - terre à plus de 10 cm au-dessus du bitume affiché sur la piste : 0,17 % des points avant, aucun maintenant
>   (de loin : 7 % avant, 2,3 % maintenant).
>
> À tester : le dévers du grand Karussell passe de 8 à 14 %. Son béton n'a pas de collision BeamNG et la v19 mesurait
> la pente sur autre chose.
>
> Version 19 (testée : arbres corrects) : arbres qui apparaissaient et disparaissaient. En v18 (testée), les arbres plantés et
> déplacés « apparaissent ou non selon la position du joueur » : chaque morceau de tuile porte deux boîtes (une pour
> l'herbe, une pour les arbres), que le jeu lit telles quelles et dont il se sert pour décider de dessiner ou non
> (lu dans le code du jeu ; vérifié : toute la végétation d'origine est dedans). Après déplacement et plantation, ces
> boîtes restaient à l'ancien emplacement. Elles sont recalculées pour tous les morceaux touchés (vérifié : 100 %
> des arbres et de l'herbe dans leurs boîtes, à tous les niveaux de détail).
>
> Version 18 : **forêt du Nürburgring**. Les vrais arbres de l'île (épicéas, chênes, érables…)
> sont rangés à part des herbes, dans une dernière section des tuiles (grille de cases de 32 m, lu dans les fichiers) ;
> la v17 ne les traitait pas : ils restaient à l'altitude du relief de l'île, d'où des arbres à travers le bitume.
> Maintenant : 1 215 arbres de l'île retirés de la piste (bord + 6 m), les autres remis sur le nouveau sol ; et
> **33 292 arbres plantés** aux emplacements des bois du mod BeamNG (sa forêt `ks_nord_trees.cdae`, lue pour la
> position des arbres seulement), un tous les 7 m environ, moitié épicéas, moitié chênes, érables, ormes et tilleuls
> du jeu (`foret.pl`, `arbres.pl`). Vérifié dans les fichiers : arbres posés sur le sol (écart médian 3 cm), une tuile
> loin du circuit réécrite à l'identique.
>
> Version 17 : arbres de l'île sur le relief refait. En v16 (testée), « toujours des arbres à
> travers le bitume » : chaque arbre garde son altitude (colonne de l'instance, en m × 65 536 / 2 000, lu dans les fichiers),
> restée celle du relief de l'île ; avec le relief refait (jusqu'à des centaines de mètres d'écart), ils étaient
> enterrés ou dépassaient du sol, jusque sur la route. Maintenant : chaque arbre est remis à la même hauteur au-dessus
> du nouveau sol (même écart au sol que sur l'île) ; ceux à moins de 6 m du bord de la
> chaussée sont enterrés (invisibles). Effet attendu : des dizaines de milliers d'arbres de l'île, jusqu'ici
> enterrés, réapparaissent autour du circuit. Les grillages, eux, sont ceux du mod BeamNG ; sa forêt
> (`ks_nord_trees.cdae`, ancien format) n'est toujours pas importée.
>
> Version 16 : arbres de l'île sur la piste. Les arbres et buissons de l'île sont des
> instances rangées dans les tuiles `.PWS` (position X, Y en coordonnées du monde, lu dans les fichiers) : 1 380 tombaient
> sur la chaussée ou à moins de 2 m (887 dans X16_Y16, 493 dans X17_Y18). Ils sont poussés hors de la chaussée,
> perpendiculairement à l'axe, à 3 m du bord (`arbres.pl`). Restent les objets posés de l'île (bâtiments, murs,
> panneaux : 256 à moins de 8 m de l'axe, dans les fichiers de tuile), à faire.
>
> Version 15 : chutes dans les virages. La v14 (testée) a réglé le pilote automatique ; restait
> « dans des virages le sol est anormal et me fait chuter instantanément ». Le sol invisible (boîtes sous la route)
> faisait 9,5 m de large, centré sur l'axe, alors que le bitume et les vibreurs BeamNG dépassent cette largeur sur un
> tiers du tour (6,9 km à gauche, 7,1 km à droite ; jusqu'à 6 m de l'axe pour 10 %) : en virage, on sortait des
> boîtes et on butait sur leur bord. Les boîtes prennent maintenant la largeur de la chaussée BeamNG (8 m au plus
> de chaque côté) et se recouvrent davantage à l'extérieur des virages : 95 % des points du bitume et des vibreurs
> sous une boîte, contre 77 % (calculé).
>
> Version 14 : pilote automatique ; corrigé (testé). En v13 (testée), la moto passe en pilote automatique
> « juste en roulant à peine en ligne droite », sans chute, et ne rend jamais la main. Cause trouvée par le calcul :
> les déclencheurs du stand (entrée de la voie des stands, arrêt, zones de ravitaillement) sont situés par le jeu
> en les projetant sur la courbe qui mène à la grille ; le stand, envoyé à 3 km au sud-ouest, se projetait sur le
> **bout** de cette courbe, c'est-à-dire **la ligne de départ** : entrée dans la voie des stands dès le départ, et le
> jeu conduit vers un stand à 6 km. Le stand est maintenant dans le prolongement arrière de cette courbe (5,2 km,
> à plus de 1,5 km de toute la piste) : ses déclencheurs tombent 400 m derrière la grille, où personne ne passe.
> La v13 changeait le respawn (courbe de course resserrée sur les bosses, seuil 15 → 100) : sans effet sur ce
> problème, gardé.
>
> Version 13 : respawn. En v12 (testée), « passé quelques mètres la course se
> relance sans que j'aie le contrôle, comme un autopilote » : c'est très probablement le **respawn** du jeu, qui
> replace le pilote quand il s'éloigne de la courbe de course. Cette courbe n'a que 335 points ; depuis que la
> route suit le vrai profil (v7), elle passait jusqu'à **4,7 m au-dessus de la chaussée** sur les bosses, dont une à
> 400 m du départ (mesuré). Le seuil du jeu, `Spline Square Distance Respawn = 15`, vaut 3,9 m si c'est une
> distance au carré (interprétation non vérifiée). Corrections : points de la courbe resserrés aussi sur les bosses
> (écart maximal 3,95 m au lieu de 4,76), et seuil passé à **100** (10 m si c'est un carré).
>
> Version 12 : sol de collision sans marches. La v11 (testée) donnait « comme des bosses, une
> route en escalier » : le sol invisible sous la route est fait de boîtes plates, et leur pente était prise au milieu
> de chaque boîte sur un profil un peu bruité ; leurs bouts ne se raccordaient pas (marches calculées : 1,6 cm en
> médiane, plus de 4,7 cm pour 10 % des jonctions, jusqu'18 cm). Maintenant : profil lissé sur environ 2 m, pente de
> chaque boîte prise d'un bout à l'autre, boîtes raccourcies là où le dévers change ; marches calculées de 0,6 cm en
> médiane, 5 cm au plus, environ deux fois plus de boîtes.
>
> Version 11 : bande d'herbe du bord de piste en vert. La v10 (testée : « très bon pour la
> route ») montrait la terre blanche à côté de la route : la texture BeamNG de cette bande (`grass_sat`) est presque
> blanche, BeamNG la colore avec une texture de détail que le jeu n'a pas. Elle est ramenée à la couleur moyenne de
> ce détail (vert, 72/80/41).
>
> Version 10 : relief du bord de piste corrigé. Au dernier test, la terre était bien plus
> haute que le bitume par endroits : la bande d'herbe de 2 à 4 m qui borde le bitume BeamNG manquait au relief,
> et ces trous étaient bouchés avec le relief lissé sur 70 m, qui prend le haut des talus voisins : **bosses de
> 5 à 7 m au ras de la chaussée** (mesuré dans les tuiles de la v9 : sur 10 % de la piste, plus de 5 m à 5 m de
> l'axe, côté droit). Les talus plus loin (à partir d'environ 8 m) sont ceux du mod BeamNG.
>
> Version 9 : bitume corrigé. La v8 (testée, vidéo) affichait enfin route, barrières et
> décor, mais le bitume était tacheté noir et blanc : l'alpha de la texture BeamNG (un masque) était pris pour de
> la transparence. Restent à comprendre : un « autopilote » et des chutes contre les talus.
>
> Version 8 : la version 7 n'affichait ni route ni barrières (testé) : les triangles
> des modèles importés étaient à l'envers, donc invisibles vus d'en haut (cause la plus probable, corrigée).
> La v8 ajoute la **collision des barrières**, les bas-côtés en herbe, les panneaux, bâtiments, ponts,
> parkings et les **arbres** du bord de piste BeamNG. Relief et tracé inchangés depuis la v7.

Source : mod BeamNG `ks_nord_v20260731.zip` (dans ce dossier, auteurs Kunos Simulazioni et
Kirbyguy). Repris : la courbe `aiRoad` (axe), la collision de la route (altitude et dévers de la
chaussée), le sol (relief) et les maillages de la route, des barrières, du décor et des arbres du bord de piste de
`ks_nord.cdae`, avec leurs textures de couleur. Normales et masques de matière sont ceux de matériaux du jeu.

## Étapes

| Étape | Contenu | État |
|---|---|---|
| 1 | lecteur des modèles BeamNG (`tools/cdae.pl`) | fait |
| 2 | relief BeamNG à la place de celui de l'île, piste au sol | v6 (non testée), corrigé en v7 |
| 3 | route BeamNG : bitume, lignes, vibreurs, bas-côtés, dévers | v7 invisible ; **v8, à tester** |
| 4 | barrières BeamNG (glissières, murs, clôtures) | **v8 : affichées, avec collision, à tester** |
| 5 | décor (bâtiments, panneaux, ponts), arbres | **v8 : décor et arbres du bord de piste** ; forêt lointaine et circuit GP à faire |
| 6 | masquer les objets de l'île restés dans la zone (maisons, arbres, murs, routes) | à faire |

## Y accéder

**Clypse – section 1**, seul (contre-la-montre). La grille est sur la ligne droite de la T13, 70 m
avant le pont ; l'arrivée est au portique, au bout de la même ligne droite (1,7 km derrière la
grille). La sortie de la T13 (portique → pont) est construite, mais hors course.

## Le relief

- **Où** : au centre de l'île, circuit tourné de 350°, centre en (0 ; 2 750), descendu de 79,8 m
  (chaussée entre 46 et 339 m). Parmi les placements dans les tuiles de terrain, c'est un de ceux
  qui touchent le moins les autres courses. Hors des tuiles, une course ne marche pas (v4).
- **Zone refaite** : l'intérieur de la boucle et tout ce qui est à moins de **400 m** de la piste
  prend le relief BeamNG ; de 400 à **900 m**, raccord progressif vers le relief de l'île. L'écart
  moyen entre les deux reliefs au raccord est de 65 m : attendre des pentes ajoutées dans cette bande.
- **Relief BeamNG** : grille de 2 m tirée de la collision de la route, des bas-côtés, bandes d'herbe (v10), gravier,
  parkings, sols des zones de public et des deux Karussell (v20), du sol du circuit GP et du terrain lointain du
  circuit. Ce dernier est fait de grandes facettes planes : il est lissé (environ 35 m) loin de la piste.
  Dans chaque case, la surface la plus basse (v20). Sont écartés : les faces raides (murs), les toits et tabliers
  posés plus de 2 m au-dessus d'un sol, et le bitume plus de 3 m au-dessus de la piste (route qui l'enjambe).
  Trous bouchés à partir des cases voisines, jusqu'au bout.
- **Fidélité** : sur une tuile entière, 95 % des échantillons à 1 cm du sol BeamNG visé (v7 ; la v6 avait
  un mur à chaque bord de tuile et gardait le détail fin des anciennes routes de l'île, corrigés).
- **Sous la route** : route affichée et sol en boîtes 5 cm au-dessus de la surface BeamNG ; sous les boîtes, le
  relief est 30 cm plus bas (v20), sans marche au bord des boîtes.
- **15 tuiles** `.PWS` réécrites (de X11_Y18 à X19_Y18), fichiers en vrac du jeu.

### Ce qui casse

- **Autres courses** : des portions de **NorthEast** (courbe 5) et de **NorthWest** (courbe 1)
  traversent la zone. Leurs routes, murs et bâtiments restent à l'ancienne altitude : enterrés ou
  flottants. Ces courses sont à éviter tant que le mod est installé.
- **Objets de l'île dans la zone** (maisons, arbres, murs, routes) : ils ne suivent pas le sol.
  Étape 6.
- **Relief lointain** (`HEIGHTMAP_*.P3D`) non recalculé : de loin, on voit l'ancien relief.
- **Textures du sol** : celles de l'île (prairies, couleurs de loin), pas celles de BeamNG.

## La piste et le décor (version 8)

- **Profil exact** de BeamNG (collision de la route, lissée sur 9 m), y compris à la grille (le groupe
  de la grille est incliné : pente 0,9 %, dévers 2,7 %). Pentes de −17 % à +19 %.
- **Dévers** de la surface BeamNG (3 m de part et d'autre de l'axe, lissé sur 15 m) : 3,9 % en
  médiane, jusqu'à 15 % (plafond) au Karussell.
- **Affichage** : maillages BeamNG en cases de 400 m, 5 cm au-dessus du relief : route, barrières et décor
  (1 010 000 triangles, 82 modèles, vus à 2 500 m), arbres du bord de piste (1 336 000 triangles, 135 modèles,
  vus à 1 500 m). Triangles retournés dans le sens du jeu (v7 : à l'envers, invisibles). Matériaux : copies de matériaux du jeu avec la texture de couleur
  de BeamNG (réduite à 2048 px au plus) ; normales et masques restent ceux du jeu.

| BeamNG | Rôle | Matériau du jeu copié | Texture |
|---|---|---|---|
| `asph_shad`, `asph_shad_dark` | bitume | `CONCRETEWALL01A` | `asph-new_b`, x 0,75 et x 0,55, alpha ignoré |
| `whiteline` | lignes blanches | `GRID01A` (découpe) | `whiteline` |
| `curbs` | vibreurs | `CONCRETEWALL01A` | `curb2B_srgb` |
| `grail-new` | glissières | `GUARDRAIL02A` | `grail` |
| `barriers`, `jersey` | murs, séparateurs en béton | `CONCRETEWALL01A` | `barrier1`, `jersey` |
| `fence-tile`, `fence2-tile` | grillages | `GRID01A` (découpe) | `fences1`, `fences2` |
| `grass_side_shad_3`, `_8_-_Default` | bas-côtés en herbe | `CONCRETEWALL01A` | `sbancamento_Csrgb`, `grass_sat` (teinte moyenne imposée : vert 72/80/41) |
| `signs1`, `names`, `km`, `panel_aremberg1/2`, `misc_AT` | panneaux, noms, bornes km | `CONCRETEWALL01A` (`misc_AT` : `GRID01A`) | idem |
| `park1`, `park-sidewalk`, `ED`, `marsh-house`, `bridges`, `t13` | parkings, bâtiments, ponts, entrée T13 | `CONCRETEWALL01A` | idem |
| `bushes1`, `bushes2`, `branch5`, `treesline`, `park-bushb` | feuillages | `GRID01A` (découpe ; `treesline` double face) | `bushes_new`, `bushes15`, `branch5`, `treesline_C`, `bushB` |
| `Bark` | troncs | `CONCRETEWALL01A` | `bark` |

- **Collision** : la moto roule sur un sol en boîtes invisible (largeur du bitume BeamNG depuis la v15, avec pente et dévers) qui se raccordent (v12),
  et au-delà sur le relief. **Barrières** (v8) : 4 415 boîtes invisibles (1,6 m de haut, 0,4 m d'épaisseur)
  posées contre la face côté piste des glissières, murs et grillages BeamNG relevés entre 3,5 et 25 m de
  l'axe (`barrieres.pl`) : 20,5 km à gauche, 20,6 km à droite ; face à 7,8 m de l'axe en médiane, 3,7 m au
  plus près (là où le bitume ne fait que 3,9 m de demi-largeur). Arbres et décor : sans collision.
- Triangles trop étirés en texture : coupés (64 écartés, glissières).
- **Tracé de course** : les 259 points de Clypse sont resserrés dans les virages (v5) ; la courbe reste
  à 4,2 m au plus de l'axe.

Pas encore repris : traces de gomme (`groove`), voiles translucides (ombres d'arbres, raccords), forêt lointaine
(`ks_nord_trees.cdae`, ancien format DTS non lu), circuit GP (`gp.cdae`), véhicules garés, textures BeamNG en BC7
(`adenau1` : maisons d'Adenau, `gravel-rd`, graffitis).

## À vérifier en jeu

1. **La route et les barrières se voient-elles enfin ?** (v7 : invisibles.) Si rien ne s'affiche encore, le dire :
   la cause est alors ailleurs que dans le sens des triangles.
2. **Textures** : bitume, lignes, vibreurs, glissières, herbe, panneaux, arbres : ni noirs, ni blancs, ni damier ?
   Transparence des grillages, lignes et feuillages ?
3. **Barrières** : on s'arrête contre elles ? Des murs invisibles sur la route, ou des barrières traversables ?
4. **Route au ras du sol**, conduite sur la grille inclinée et dans les virages relevés (Karussell).
5. **Fluidité** : 2,3 millions de triangles en tout (v5 : route du jeu seule). Si ça rame, dire où.
6. **Tour complet** jusqu'au portique ; relief sans mur aux bords des tuiles.
7. **Relief (v20)** : plus de pointes sous les ponts (celui juste après le départ, celui vers 6,8 km) ni au bord de
   la piste ; plus de terre sur le bitume (portique d'arrivée, zones de public) ; béton des deux Karussell visible
   (avant : la terre du jeu à sa place) ; conduite dans le grand Karussell, dont le dévers passe de 8 à 14 %.

## Installer

- **Loader** : ajouter `nurburgring-20.zip` (les fichiers de la v7 dans `GRAPH/ROADS/NURBURGRING/`, s'il en reste, ne servent plus).
- **Sans loader** : `./patch.sh` (jeu dans `/mnt/proton/TT3`) ou `./patch.sh /chemin/du/jeu` ;
  retrait : `./patch.sh --retirer` (remet aussi les 15 tuiles d'origine, sauvegardées à côté).

**Incompatible** avec `autoroute` et `ligne_droite` (mêmes fichiers de Clypse 1) : `patch.sh` refuse
de s'installer si l'un d'eux l'est.

| Fichier | Dans le jeu |
|---|---|
| `WIN32/LEVELS/IOM_SNAEFELL/IOM_SNAEFELL.PLM` | en vrac ; entrée masquée dans `CHUNK_0_PART0000.PKG` |
| `WIN32/LEVELS/IOM_SNAEFELL/TRACK_CLYPSE_1/TRACK_CLYPSE_1.PLM` | en vrac ; entrée masquée dans `CHUNK_0_PART0000.PKG` |
| `WIN32/PACLOG/Levels/IOM_SNAEFELL/TRACK_CLYPSE_1/TRACK_CLYPSE_1.PACLOG` | remplace le fichier en vrac |
| `WIN32/LEVELS/IOM_SNAEFELL/TILE_Xnn/TILE_Xnn_Ymm/IOM_SNAEFELL.PWS` (15) | remplacent les tuiles en vrac |
| `WIN32/GRAPH/ROADS/MESH/NURB_*.P3D`, `NURA_*.P3D` et `…/ROADS/TARMAC_LARGE/` mêmes noms en `.PSI` (217 modèles) | nouveaux fichiers |
| `WIN32/GRAPH/TRACKS/COMMON/PROPS/PMA/NB*.PMA` (29), `…/TILEABLES/NB*_D.PTX`, `…/PROPS/TEXTURES/NBGRAIL______D.PTX` | nouveaux matériaux et textures |

## Comment c'est fait

`bash out/mods/nurburgring/construire.sh` (depuis la racine du dépôt) :

0. sol BeamNG : `ks_nord.cdae` et `gp.cdae` lus dans le zip, exportés en OBJ (`tools/cdae.pl`),
   grille de 2 m (`sol_bng.pl`) gardée dans `cache/` ;
1. `axe.pl` : spline par les nœuds de l'`aiRoad`, placement, profil (`--dz`, `--sol`, dévers, `--sans-palier`) → `trace.txt` ;
2. décor : textures (`tools/ptx.pl creer`), matériaux (`tools/pmacopie.pl`), maillages BeamNG
   (`tools/cdae.pl obj`, puis `tools/obj2p3d.pl`, cases de 400 m), boîtes des barrières (`barrieres.pl`) ;
3. `placer.pl` : tracé de course, grille inclinée, arrivée, porteurs des modèles (3 véhicules et 70 copies
   de l'ambulance), sol en boîtes, stand envoyé derrière la grille, à 5,2 km ;
4. `terrain.pl` (cartes cibles par tuile) puis `tools/pws.pl deformer … carte:` ;
5. liste de ressources du circuit (`.PACLOG`) ; 6. archive.

`axe.pl … --chercher` et les variables `NURB_ROT`, `NURB_CENTRE`, `NURB_DZ` changent le placement.
`NURB_GARDER_RELIEF=1` reprend les tuiles de la construction précédente (même placement) : quelques minutes au lieu d'une demi-heure.

## Historique

| Version | Changement | Résultat en jeu |
|---|---|---|
| 1 | viaduc au sud, route du jeu pliée sur l'axe BeamNG | non testée |
| 2 | même chose au sud-ouest, hors des tuiles de terrain | impossible de passer la première |
| 3 | témoin au sud | écran de ravitaillement au bout d'un mètre : stand sous la grille |
| 4 | stand à 3 km ; sud-ouest et témoin sud | sud-ouest : moto bloquée (**pas de course hors des tuiles**) ; sud : roule, téléporté « hors piste » une fois, respawn dans le vide |
| 5 | points du tracé de course resserrés dans les virages | **tour complet** |
| 6 | relief refait, piste au sol, profil exact | non testée (murs aux bords des tuiles, trouvés après coup) |
| 7 | route et barrières BeamNG, dévers, grille inclinée, relief corrigé | rien ne s'affiche (triangles à l'envers) |
| 8 | triangles retournés, collision des barrières, herbe, panneaux, bâtiments, arbres du bord de piste | tout s'affiche ; bitume tacheté, « autopilote », chutes contre les talus |
| 9 | bitume : alpha ignoré, gris foncé | « la moto avance toujours toute seule », « la terre est giga haute comparée au bitume » |
| 10 | relief : bande d'herbe du bord de piste ajoutée, trous bouchés de proche en proche | route très bien ; terre blanche à côté de la route |
| 11 | bande d'herbe du bord de piste teintée en vert | « comme des bosses, route en escalier » |
| 12 | sol en boîtes raccordées (profil lissé, pente de bout en bout) | course relancée sans contrôle après quelques mètres (respawn) |
| 13 | courbe de course resserrée sur les bosses, seuil du respawn 15 → 100 | pilote automatique toujours là, même sans chute ; test sans respawn : idem |
| 14 | stand derrière la grille : ses déclencheurs ne tombent plus sur la ligne de départ | **plus de pilote automatique** ; chutes instantanées dans des virages (sol) |
| 15 | sol en boîtes à la largeur de la chaussée BeamNG | arbres de l'île sur le bitume ; reflets du soleil très forts sur le terrain |
| 16 | arbres et buissons de l'île écartés de la chaussée | toujours des arbres à travers le bitume ; grillages partout, pas d'arbres autour du circuit |
| 17 | arbres de l'île remis sur le relief refait, enterrés près de la chaussée | non testée (dépassée par la v18) |
| 18 | arbres de l'île (instances globales) remis sur le relief et retirés de la piste ; forêt plantée aux bois BeamNG | les arbres apparaissent ou non selon la position du joueur |
| 19 | boîtes de visibilité de l'herbe et des arbres recalculées | arbres corrects (« parfait ») ; terre parfois au niveau de la route, pointes vers le haut |
| 20 | grille du sol refaite (ponts, murs, portique, trous), relief 30 cm sous le sol en boîtes, béton des Karussell dessiné | à tester |
