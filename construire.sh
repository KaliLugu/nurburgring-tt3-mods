#!/usr/bin/env bash
# Construit le mod "nurburgring" : la Nordschleife du mod BeamNG ks_nord (trace, relief, route, vibreurs,
# barrieres) au centre de l'ile, sur un relief refait, sur la course Clypse section 1 (depart avant le pont
# de la T13, arrivee au portique : 19,1 km).
# A lancer depuis la racine du depot : bash out/mods/nurburgring/construire.sh
#
#   0. sol BeamNG : modeles .cdae du zip -> OBJ (tools/cdae.pl) -> grille de 2 m (sol_bng.pl), gardee
#      dans cache/ (une dizaine de minutes la premiere fois) ;
#   1. axe : DecalRoad "aiRoad" du zip -> axe.pl (placement, profil exact et devers de la collision BeamNG) ;
#   2. decor BeamNG : textures (tools/ptx.pl creer), materiaux (tools/pmacopie.pl, modeles du jeu), maillages
#      de la route, des barrieres, du decor et des arbres (tools/cdae.pl obj -> tools/obj2p3d.pl), par cases de
#      400 m ; boites de collision des barrieres (barrieres.pl), largeur de la chaussee (largeur.pl) ;
#   3. placer.pl : trace de course, depart, arrivee, porteurs des modeles, sol en boites, barrieres ;
#   4. relief : terrain.pl (cartes cibles par tuile) puis tools/pws.pl carte:, 15 tuiles .PWS (2 min chacune), puis
#      arbres.pl (arbres et buissons de l'ile sur le relief refait, enleves pres de la chaussee) ;
#   5. liste de ressources du circuit (PACLOG) ; 6. archive.
# Variables : NURB_ROT, NURB_CENTRE, NURB_DZ (placement, voir LISEZMOI.md), NURB_JOBS (tuiles en parallele),
# NURB_GARDER_RELIEF=1 (garde les tuiles .PWS de la construction precedente : meme placement seulement).
set -euo pipefail
M=out/mods/nurburgring
ZIP=$M/ks_nord_v20260731.zip
L=WIN32/LEVELS/IOM_SNAEFELL
T=$L/TRACK_CLYPSE_1/TRACK_CLYPSE_1.PLM
P=$L/IOM_SNAEFELL.PLM
PL=WIN32/PACLOG/Levels/IOM_SNAEFELL/TRACK_CLYPSE_1/TRACK_CLYPSE_1.PACLOG
PK=TT3/WIN32/PKG/CHUNK_0
G=WIN32/GRAPH
D=-414.45,533.453,300                  # position du TSStatic des modeles BeamNG dans le niveau
base() { if [ -f "out/mods/plm_norespawn/$1" ]; then echo "out/mods/plm_norespawn/$1"; else echo "out/$1"; fi; }

need() {  # chemin-sous-out PKG
    [ -f "out/$1" ] || perl tools/pkgextract.pl "$PK/$2" out "$(perl -e '(my $p = shift) =~ tr{/}{\\}; print "^", quotemeta($p), "\$"' "$1")" >/dev/null
    [ -f "out/$1" ] || { echo "introuvable : $1" >&2; exit 1; }
}
for f in ROADS/MESH/TARMAC_LARGE_04.P3D ROADS/TARMAC_LARGE/TARMAC_LARGE_01_A.PSI \
         TRACKS/COMMON/PROPS/PMA/CONCRETEWALL01A.PMA TRACKS/COMMON/PROPS/PMA/GRID01A.PMA TRACKS/COMMON/PROPS/PMA/GUARDRAIL02A.PMA; do
    need "$G/$f" CHUNK_0_PART0001.PKG; done
need "$G/TRACKS/COMMON/TILEABLES/T_CONCRETEWALL01A_D.PTX" CHUNK_0_PART0000.PKG
need "$T" CHUNK_0_PART0000.PKG; need "$P" CHUNK_0_PART0000.PKG
[ -f "$ZIP" ] || { echo "zip BeamNG absent : $ZIP" >&2; exit 1; }
[ -f out/terrain_ile.obj ] || { echo "relief absent : perl tools/p3d2obj.pl --terrain out/WIN32/GRAPH/PROPS/TERRAIN/MESH out/terrain_ile.obj" >&2; exit 1; }

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
if [ "${NURB_GARDER_RELIEF:-0}" = 1 ]; then [ -d "$M/$L/TILE_X15" ] || { echo "NURB_GARDER_RELIEF : pas de tuiles a garder" >&2; exit 1; }
    mkdir -p "$TMP/relief"; mv "$M/$L"/TILE_X* "$TMP/relief/"; fi
rm -rf "$M/WIN32" "$M/COMMON"; mkdir -p "$M/$L/TRACK_CLYPSE_1"
unz() {  # extrait des fichiers du zip BeamNG dans TMP (chemins dans le zip ; %20 = espace, garde dans le nom extrait)
    perl -MIO::Uncompress::Unzip=\$UnzipError -e '
        my $zip = shift; for my $n (@ARGV) { (my $nz = $n) =~ s/%20/ /g; my $z = IO::Uncompress::Unzip->new($zip, Name => $nz) or die "$nz: $UnzipError\n";
            (my $o = $n) =~ s{.*/}{'"$TMP"'/}; open(my $h, ">:raw", $o) or die "$o: $!\n"; my $b; while ($z->read($b) > 0) { print $h $b } close $h }' "$ZIP" "$@"; }

# --- 0. sol BeamNG (cache) : collision de la route, sol fin et terrain lointain du circuit, sol du GP.
# v20 (grille sol3) : sols des zones de public, des parkings et des deux Karussell ajoutes (brunnchen : trou de
# 150 x 200 m) ; ED (portique d'arrivee, structures 1 a 7 m au-dessus du sol), connection (voile) et park1 (en
# partie sureleve) retires. Regles de sol_bng.pl revues (surface la plus basse, faces raides, toits, tabliers).
mkdir -p "$M/cache"
if [ ! -f "$M/cache/sol3.grille" ]; then
    unz levels/ks_nord/ks_nord.cdae levels/ks_nord/gp/gp.cdae
    perl tools/cdae.pl obj "$TMP/ks_nord.cdae" "$TMP/sol_route.obj" --detail 1 --decalage "$D"
    perl tools/cdae.pl obj "$TMP/ks_nord.cdae" "$TMP/sol_terrain.obj" --decalage "$D" \
        --mat '^(top2|grass_side_shad_3|_8_-_Default|curbs|asph_shad|asph_shad_dark|gravel-rd|sand|sand_brd|gravel_brd|brunnchen|pavement-brick|park-dirt|park-sidewalk|tiles_detail_4|tile_detail_5|tile_detail_6|park_detail_8|concgrid|brickfloor|brickfloor2|karussell|Kleinekarussell)$'
    perl tools/cdae.pl obj "$TMP/gp.cdae" "$TMP/sol_gp.obj" --decalage "$D" \
        --mat '^(grass|asphalt-|sbanc_c|grs_brd|bbgrass-b|asph_ext|asph_ext_2|SAND_new|asph_green|carpet|travr|external|pitlane-multimap|pitlane-multimap2|curb-new)$'
    rm -f "$TMP"/*.cdae
    perl "$M/sol_bng.pl" "$M/cache/sol3.grille" -3800,-2800,3900,3900 2 "$TMP/sol_route.obj" "$TMP/sol_terrain.obj" "$TMP/sol_gp.obj"
    rm -f "$TMP"/sol_*.obj
fi

# --- 1. axe : noeuds de l'aiRoad (x y z largeur), lus dans le zip sans l'extraire
perl -MIO::Uncompress::Unzip=\$UnzipError -MJSON::PP -e '
    my $z = IO::Uncompress::Unzip->new($ARGV[0], Name => "levels/ks_nord/main/MissionGroup/items.level.json") or die "$UnzipError\n";
    my $n = 0; while (my $l = $z->getline) { my $o = eval { decode_json($l) } or next; next unless ($o->{name} // "") eq "aiRoad";
        print join(" ", @$_), "\n" for @{ $o->{nodes} }; $n = @{ $o->{nodes} } }
    die "aiRoad introuvable\n" unless $n; print STDERR "aiRoad : $n noeuds\n"' "$ZIP" > "$TMP/noeuds.txt"
# placement (relief refait) : rotation 350, centre (0, 2750), dz -79,8 : raccord moyen de 65 m avec l'ile en
# bordure ; touche seulement les courbes NorthEast_5 et NorthWest_1 des autres courses. Profil exact (pas de
# palier a la grille : la route BeamNG n'en a pas), devers de la surface BeamNG.
perl "$M/axe.pl" "$TMP/noeuds.txt" out/terrain_ile.obj "$M/trace.txt" --rot "${NURB_ROT:-350}" --centre "${NURB_CENTRE:-0,2750}" \
    --dz "${NURB_DZ:--79.8}" --sol "$M/cache/sol3.grille" --sans-palier
TF=$(sed -n 's/^# transformation : centre BeamNG \(\S*\) \(\S*\) rot \(\S*\) centre \(\S*\) dz \(\S*\)$/\1,\2,\3,\4,\5/p' "$M/trace.txt")

# --- 2. decor BeamNG. Une ligne par materiau BeamNG : texture de couleur du zip (sous levels/ks_nord/), gain de
# luminosite, materiau du jeu copie (seule sa texture de couleur change ; normales et masques du jeu), code
# (nom du nouveau materiau et de la texture, de meme longueur que ceux du modele : voir tools/pmacopie.pl),
# groupe : R = route, barrieres et decor (vus a 2 500 m), A = arbres (1 500 m).
# Bitume : asph-new_b (x 0,29 dans BeamNG), gain 0,75 : gris moyen 72/255. Materiaux pleins (pas GRID01A) : alpha
# des textures BeamNG ignore (--opaque ; v8 : masque pris pour de la transparence, bitume tachete noir et blanc).
# Gain =RRGGBB : couleur moyenne imposee (ptx.pl --moyenne). grass_sat (bande d'herbe du bord de piste) est presque
# blanche dans BeamNG, qui la colore par sa texture de detail (grass9 : moyenne 48502A) ; v10 : terre blanche (teste).
# GRID01A : materiau decoupe (transparence de la texture, seuil 50 %). Textures BC7 de BeamNG non lues : ecartees
# (adenau1, gravel-rd, graffiti2). groove, connection, crk_long, tree_shadow : voiles translucides, ecartes.
TX=TRACKS/COMMON/TILEABLES; PM=TRACKS/COMMON/PROPS/PMA; MD=$G/ROADS/MESH; SD=$G/ROADS/TARMAC_LARGE
cat > "$TMP/decor.txt" <<'TAB'
asph_shad          asph-new_b.dds          0.75 CONCRETEWALL01A  ASPH   R
asph_shad_dark     asph-new_b.dds          0.55 CONCRETEWALL01A  ASPHD  R
curbs              curb2B_srgb.dds         1.0  CONCRETEWALL01A  CURB   R
whiteline          whiteline.dds           1.0  GRID01A          WLINE  R
grail-new          grail.dds               1.0  GUARDRAIL02A     GRAIL  R
barriers           barrier1.dds            1.0  CONCRETEWALL01A  BARR   R
jersey             jersey.dds              1.0  CONCRETEWALL01A  JERS   R
fence-tile         fences1.dds             1.0  GRID01A          FENC1  R
fence2-tile        fences2.dds             1.0  GRID01A          FENC2  R
grass_side_shad_3  sbancamento_Csrgb.dds   1.0  CONCRETEWALL01A  GRASS  R
_8_-_Default       grass_sat.dds           =48502A CONCRETEWALL01A  GRSAT  R
signs1             sings1.dds              1.0  CONCRETEWALL01A  SIGN   R
names              names.dds               1.0  CONCRETEWALL01A  NAMES  R
km                 km.dds                  1.0  CONCRETEWALL01A  KM     R
park1              park1.dds               1.0  CONCRETEWALL01A  PARK   R
park-sidewalk      park-sidewalk.dds       1.0  CONCRETEWALL01A  PSIDE  R
ED                 ED.dds                  1.0  CONCRETEWALL01A  ED     R
marsh-house        marsh-house.dds         1.0  CONCRETEWALL01A  MARSH  R
bridges            bridges.dds             1.0  CONCRETEWALL01A  BRIDG  R
t13                t13.dds                 1.0  CONCRETEWALL01A  T13    R
panel_aremberg1    panel_aremberg1.dds     1.0  CONCRETEWALL01A  PAN1   R
panel_aremberg2    panel_aremberg2.dds     1.0  CONCRETEWALL01A  PAN2   R
karussell          karussell_dSRGB.dds     1.0  CONCRETEWALL01A  KARU   R
Kleinekarussell    kleine%20karussell.dds  1.0  CONCRETEWALL01A  KKARU  R
misc_AT            misc_AT.dds             1.0  GRID01A          MISC   R
bushes1            bushes_new.dds          1.0  GRID01A          BUSH1  A
bushes2            bushes15.dds            1.0  GRID01A          BUSH2  A
branch5            branch5.dds             1.0  GRID01A          BRAN   A
Bark               bark.dds                1.0  CONCRETEWALL01A  BARK   A
treesline          treesline_C.dds         1.0  GRID01A          TREEL  A
park-bushb         tourist/bushB.dds       1.0  GRID01A          PBUSH  A
TAB
unz $(awk '{print "levels/ks_nord/" $2}' "$TMP/decor.txt" | sort -u) levels/ks_nord/ks_nord.cdae
mkdir -p "$M/$G/$TX" "$M/$G/$PM" "$M/$G/TRACKS/COMMON/PROPS/TEXTURES" "$M/$MD" "$M/$SD"
: > "$TMP/mat_R.txt"; : > "$TMP/mat_A.txt"
while read -r bm dds gain tpl code grp; do
    pma="out/$G/$PM/$tpl.PMA"
    alb=$(perl -ne 'BEGIN { $/ = undef } print $1 if /(DATA:\/[\x21-\x7e]+?_D\.PTX)/' "$pma")   # texture de couleur du modele
    dir=${alb%/*}; fn=${alb##*/}
    nfn=$(perl -e 'my ($c, $n) = @ARGV; my $s = "NB$c" . ("_" x 99); print substr($s, 0, $n - 6), "_D.PTX"' "$code" "${#fn}")
    nmat=$(perl -e 'my ($c, $n) = @ARGV; die "code $c trop long pour $n\n" if length("NB$c") > $n; print substr("NB$c" . ("_" x 99), 0, $n)' "$code" "${#tpl}")
    perl tools/ptx.pl creer "out/$G/$TX/T_CONCRETEWALL01A_D.PTX" "$TMP/${dds##*/}" "$M/WIN32/${dir#DATA:/}/$nfn" $(case $gain in =*) echo --moyenne "${gain#=}" ;; *) echo --gain "$gain" ;; esac) $([ "$tpl" = GRID01A ] || echo --opaque 1) 2>/dev/null | sed 's/^/  /'
    perl tools/pmacopie.pl "$pma" "$M/$G/$PM/$nmat.PMA" "$tpl=$nmat" "$alb=$dir/$nfn" >/dev/null
    echo "$bm DATA:/GRAPH/$PM/$nmat.PMA" >> "$TMP/mat_$grp.txt"
done < "$TMP/decor.txt"
[ "$(sort -u "$TMP"/mat_*.txt | awk '{print $2}' | sort | uniq -d)" = "" ] || { echo "deux materiaux du decor portent le meme nom" >&2; exit 1; }
BARR='barriers|grail-new|jersey|fence-tile|fence2-tile'
perl tools/cdae.pl obj "$TMP/ks_nord.cdae" "$TMP/decor.obj" --decalage "$D" --mat "^($(awk '{print $1}' "$TMP/decor.txt" | paste -sd'|'))\$"
perl tools/cdae.pl obj "$TMP/ks_nord.cdae" "$TMP/barrieres.obj" --decalage "$D" --mat "^($BARR)\$"
perl tools/cdae.pl obj "$TMP/ks_nord.cdae" "$TMP/chaussee.obj" --decalage "$D" --mat '^(asph_shad|asph_shad_dark|curbs)$'
rm -f "$TMP/ks_nord.cdae"
# pose 5 cm au-dessus de la surface BeamNG (le relief est a cette surface) ; P3D dans ROADS/MESH, PSI dans
# ROADS/TARMAC_LARGE, comme le bitume de la v5 (affiche en jeu)
for g in R A; do pre=$([ $g = R ] && echo NURB || echo NURA); dbl=$([ $g = A ] && echo '--double ^treesline$' || true)
    perl tools/obj2p3d.pl "out/$G/ROADS/MESH/TARMAC_LARGE_04.P3D" "out/$G/ROADS/TARMAC_LARGE/TARMAC_LARGE_01_A.PSI" "$TMP/decor.obj" \
        "$M/$MD" $pre --materiaux "$TMP/mat_$g.txt" --chemin DATA:/GRAPH/ROADS/MESH/ --transfo "$TF" --case 400 --z 0.05 $dbl
    mv "$M/$MD/$pre"_*.PSI "$M/$SD/"; mv "$M/$MD/$pre.liste" "$TMP/$pre.liste"
done
rm -f "$TMP/decor.obj"
perl "$M/barrieres.pl" "$TMP/barrieres.obj" "$M/trace.txt" "$TF" "$TMP/nurb.murs"; rm -f "$TMP/barrieres.obj"
perl "$M/largeur.pl" "$TMP/chaussee.obj" "$M/trace.txt" "$TF" "$TMP/nurb.largeur"; rm -f "$TMP/chaussee.obj"; cp "$TMP/nurb.largeur" "$M/cache/largeur.txt"

# --- 3. course, sol en boites, boites des barrieres
perl -Itools "$M/placer.pl" "$M/trace.txt" "$(base $T)" "$M/$T" "$(base $P)" "$M/$P" "$TMP/NURB.liste" "$TMP/NURA.liste:1500" "$TMP/nurb.murs" "$TMP/nurb.largeur"
cat "$TMP/NURB.liste" "$TMP/NURA.liste" > "$M/modeles.liste"

# --- 4. relief : sol BeamNG pose comme l'axe, raccorde a l'ile de 400 a 900 m de la piste. La route affichee et le
# sol en boites sont 5 cm au-dessus de la surface BeamNG ; sous les boites, le relief est 30 cm plus bas (v20).
if [ "${NURB_GARDER_RELIEF:-0}" = 1 ]; then mv "$TMP/relief"/TILE_X* "$M/$L/"; echo "relief : tuiles de la construction precedente gardees"; else
perl "$M/terrain.pl" "$M/cache/sol3.grille" "$M/trace.txt" "$TMP/cartes" 400 900 --largeur "$TMP/nurb.largeur" > "$TMP/tuiles.txt"
while read -r t n; do X=${t:1:2}; f="$L/TILE_X$X/TILE_$t/IOM_SNAEFELL.PWS"
    [ -f "TT3/$f" ] || { echo "tuile absente du jeu : $f" >&2; exit 1; }; mkdir -p "$M/$(dirname "$f")"
    echo "$t TT3/$f $M/$f"; done < "$TMP/tuiles.txt" > "$TMP/travail.txt"
xargs -P "${NURB_JOBS:-4}" -L 1 sh -c 'perl tools/pws.pl deformer "$1" "$2" "carte:'"$TMP"'/cartes/$0.carte" | tail -1' < "$TMP/travail.txt"
echo "relief : $(wc -l < "$TMP/travail.txt") tuiles"
fi
# arbres et buissons de l'ile (instances des tuiles) : remis sur le relief refait, enterres pres de la chaussee (v17) ;
# repris de la tuile du jeu a chaque fois (sans effet cumule)
# v18 : arbres de l'ile aussi (instances globales), et foret plantee aux emplacements des bois BeamNG (foret.pl, cache)
# avec des arbres du jeu recopies (banque, cache)
if [ ! -f "$M/cache/foret.txt" ]; then unz levels/ks_nord/ks_nord_trees.cdae
    perl "$M/foret.pl" "$TMP/ks_nord_trees.cdae" "$M/trace.txt" "$TF" "$M/cache/foret.txt"; rm -f "$TMP/ks_nord_trees.cdae"; fi
[ -f "$M/cache/banque_arbres.txt" ] || perl "$M/arbres.pl" --banque "$M/cache/banque_arbres.txt" TT3/$L/TILE_X*/TILE_*/IOM_SNAEFELL.PWS
for f in "$M/$L"/TILE_X*/TILE_*/IOM_SNAEFELL.PWS; do perl "$M/arbres.pl" "$f" "TT3/${f#$M/}" "$TMP/arbres.pws" "$M/trace.txt" "$TMP/nurb.largeur" "$M/cache/foret.txt" "$M/cache/banque_arbres.txt" && mv "$TMP/arbres.pws" "$f"; done

# --- 5. liste de ressources du circuit (fichier en vrac du jeu) : dependances de la dalle de bitume (modele
# des P3D, recopiees du PACLOG de la tuile X17_Y06), materiaux des modeles et leurs textures, modeles.
TILE=TT3/WIN32/PACLOG/Levels/IOM_SNAEFELL/TILE_X17/TILE_X17_Y06/IOM_SNAEFELL_TILE_X17_Y06.PACLOG
mkdir -p "$(dirname "$M/$PL")"
perl - "TT3/$PL" "$TILE" "$M/$PL" out "$M/$SD" "$PK" "$M" <<'PERL'
use strict; use warnings;
my ($src, $tile, $dst, $out, $md, $pk, $mod) = @ARGV; local $/ = "\r\n";
open(my $a, "<:raw", $src) or die "$src: $!\n"; chomp(my @l = <$a>); close $a;
open(my $b, "<:raw", $tile) or die "$tile: $!\n"; chomp(my @t = grep { m{^DATA:/GRAPH/ROADS/(MESH/TARMAC_LARGE_04\.P3D|TARMAC_LARGE/)} } <$b>); close $b;
die "$tile: ressources du bitume introuvables\n" unless @t == 10;
die "$src: derniere ligne inattendue\n" unless $l[-1] =~ /TRACK_CLYPSE_1\.PLM$/;
my %have = map { $_ => 1 } @l; my @add = grep { !$have{$_}++ } @t;
sub slurp { my $f = shift; open(my $h, "<:raw", $f) or return ''; local $/; my $d = <$h>; $d }
my @psi = map { m{([^/]+)\.PSI$} } sort glob("$md/*.PSI"); die "$md: aucun modele\n" unless @psi;
my %pma; for my $n (@psi) { $pma{$_}++ for slurp("$md/$n.PSI") =~ m{(DATA:/[\x21-\x7e]+?\.PMA)}g }
for my $pma (sort keys %pma) { (my $f = $pma) =~ s{^DATA:/}{$mod/WIN32/};                 # materiaux du mod
    my $d = slurp($f) or die "$f: materiau introuvable\n";
    push @add, grep { !$have{$_}++ } ((grep { /\.PTX$/ } $d =~ m{(DATA:/[\x21-\x7e]+)}g), $pma) }
push @add, map { ("DATA:/GRAPH/ROADS/MESH/$_.P3D", "DATA:/GRAPH/ROADS/TARMAC_LARGE/$_.PSI") } @psi;
splice(@l, -1, 0, @add);
open(my $o, ">:raw", $dst) or die "$dst: $!\n"; print $o map { "$_\r\n" } @l; close $o;
printf "ecrit: %s (%d ressources ajoutees, %d materiaux, %d modeles)\n", $dst, scalar @add, scalar keys %pma, scalar @psi;
PERL
du -sh "$M/WIN32" | sed 's/^/taille des fichiers du mod : /'

# --- 6. archive (format 1) : mod.toml, LISEZMOI.md, fichiers/WIN32/...
V=$(sed -n 's/^version = "\(.*\)"/\1/p' "$M/mod.toml")
rm -rf "$TMP/arch" "$M"/nurburgring-*.zip; mkdir -p "$TMP/arch/fichiers"; cp "$M/mod.toml" "$M/LISEZMOI.md" "$TMP/arch/"; cp -r "$M/WIN32" "$TMP/arch/fichiers/"
(cd "$TMP/arch" && perl -MIO::Compress::Zip=zip,\$ZipError -e 'zip [@ARGV[1 .. $#ARGV]] => $ARGV[0] or die $ZipError' "$OLDPWD/$M/nurburgring-$V.zip" $(find . -type f | sed 's|^\./||' | sort))
ls -la "$M/nurburgring-$V.zip" | awk '{print "archive : " $NF " (" int($5 / 1048576) " Mo)"}'
