#!/usr/bin/perl
# Place la course Clypse section 1 sur l'axe de la Nordschleife (axe.pl). Appele par construire.sh,
# depuis la racine du depot :
#   perl -Itools out/mods/nurburgring/placer.pl TRACE.TXT CIRCUIT_SRC CIRCUIT_DST PRINCIPAL_SRC PRINCIPAL_DST LISTE [LISTE...]
# LISTE : modeles a poser (tools/obj2p3d.pl), lignes "NOM X Y Z" ; ressource DATA:/GRAPH/ROADS/TARMAC_LARGE/NOM.PSI ;
#   LISTE:DIST : distance d'affichage DIST (2 500 m sinon) ; FICHIER.murs : boites de barrieres (barrieres.pl).
#
# Repris de out/mods/autoroute/placer.pl, avec ces differences :
#   - depart quelconque : la grille, la file et le stand sont places dans le repere de l'axe en s = J
#     (position et cap), plus sur une droite y = cte ; il suffit que l'axe y soit droit ; v7 : la grille
#     et la file sont inclinees selon la pente et le devers de la route en J ;
#   - trace de course pose par morceaux : la voie vers la grille (Main_Clypse_6) tient sur 400 m
#     avant la ligne de depart, la course de J a l'arrivee (portique, fin du tour), le bout apres
#     l'arrivee sur 300 m (le tour recommence) ;
#   - une seule chaussee : course sur l'axe, trajectoires de l'IA a 3,5 m au plus de l'axe ;
#   - modeles (decor BeamNG, v7) portes par les 3 vehicules de decor du circuit et par des copies de
#     l'ambulance #182978f6 (plm.pl add, Mesh seul : ses ressources sont dans le PACLOG du circuit) ;
#     les 10 marquages de la grille restent des marquages ;
#   - sol en boites a pas variable (plus court dans les virages serres), avec le devers ; v8 : boites le
#     long des barrieres BeamNG (barrieres.pl), au-dela le relief porte la moto ;
#   - ni lumieres ni trafic ; le stand (declencheurs de ravitaillement) part a 3 km du circuit.
use strict; use warnings; use TT3; use Digest::MD5 qw(md5);
my ($tr, $tsrc, $tdst, $psrc, $pdst, @LISTES) = @ARGV;
die "arguments manquants\n" unless @LISTES;
my $PI = 3.14159265358979; my $deg = 180 / $PI;
my $J = 1660;                     # ligne de depart (abscisse de l'axe), sur la ligne droite de la T13
my ($LPRE, $KPOST) = (400, 0.4);  # voie vers la grille : 400 m ; apres l'arrivee : 0,4 m d'axe par m de trace

# --- axe
my (@T, $LT); open(my $tf, '<', $tr) or die "$tr: $!\n";
while (<$tf>) { if (/^# axe.pl .*tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $T[$v[0]] = [@v[1 .. 7]] } close $tf;
die "$tr: longueur du tour absente de l'en-tete\n" unless $LT; die "$tr: axe trop court\n" if $#T < $LT + 400;
sub at { my $s = shift; $s = 0 if $s < 0; $s = $#T if $s > $#T; my $i = int($s); $i = $#T - 1 if $i >= $#T; my $f = $s - $i; my ($a, $b) = @T[$i, $i + 1];
    (map({ $a->[$_] + $f * ($b->[$_] - $a->[$_]) } 0 .. 2), $a->[3] + $f * ((($b->[3] - $a->[3] + 540) % 360) - 180), map { $a->[$_] + $f * ($b->[$_] - $a->[$_]) } 4, 5, 6) }   # x y z cap pente devers courbure
sub W { my ($s, $r, $h) = @_; my ($x, $y, $z, $c, $p, $e) = at($s); my $cr = $c / $deg;            # r : a droite
    if ($s < 0 || $s > $#T) { my $o = $s < 0 ? $s : $s - $#T; $x += $o * cos($cr); $y += $o * sin($cr); $z += $o * $p }
    ($x + $r * sin($cr), $y - $r * cos($cr), $z + $h + $r * $e, $c) }
for my $s ($J - 200 .. $J + 30) { my @a = at($s); die sprintf("axe non droit pres de la grille (s = %d)\n", $s) if abs($a[6]) > 3e-4 }   # R >= 3 300 m : 0,25 m d ecart sur la grille
# repere de depart : origine sur l'axe en J, u le long de la route, v a gauche
my ($OX, $OY, $OZ, $OC) = at($J); my ($oc, $os) = (cos($OC / $deg), sin($OC / $deg));
sub D { my ($u, $v) = @_; ($OX + $u * $oc - $v * $os, $OY + $u * $os + $v * $oc) }

# --- trace d'origine
my $plm = TT3::read_plm($psrc); my %kids; push @{ $kids{ $_->{parent} } }, $_ for @{ $plm->{nodes} };
sub wpos { my $n = shift; my @p = (0, 0, 0);
    while ($n) { die "rotation inattendue sur $n->{name}\n" if $n->{parent} && $kids{ $n->{id} } && grep { abs($_) > 1e-4 } @{ $n->{t} }[3 .. 5];
        $p[$_] += $n->{t}[$_] for 0 .. 2; $n = $n->{parent} ? $plm->{byid}{ $n->{parent} } : undef } @p }
my @MAIN = (773406226, 1269448611, 289312596, 279219971, 3459060469);
my @AI   = (1636805801, 2036865718, 766400355, 1468570116, 1317643137);
my (@path, %seg);
for my $i (0 .. $#MAIN) { my @k = @{ $kids{ $MAIN[$i] } or die "courbe $MAIN[$i] introuvable\n" }; my $first = @path;
    for my $c (@k) { my @p = wpos($c); my $s = @path ? $path[-1][3] + sqrt(($p[0]-$path[-1][0])**2 + ($p[1]-$path[-1][1])**2 + ($p[2]-$path[-1][2])**2) : 0; push @path, [@p, $s] }
    $seg{ $MAIN[$i] } = [$first, $#path]; $seg{ $AI[$i] } = [$first, $#path] }
my $S1 = $path[ $seg{1269448611}[0] ][3];                               # ligne de depart sur le trace d'origine
my $S2 = $path[ $seg{3459060469}[0] + 51 ][3];                          # arrivee de la section
my ($K1, $K2) = ($LPRE / $S1, ($LT - $J) / ($S2 - $S1));
# Course : les points du trace d'origine vont sur l'axe selon leur RANG, avec une densite qui suit la courbure
# (pas vise sqrt(16 R), de 12 a 400 m) : 259 points pour 19 km. Repartis a pas constant (v4), la courbe passant
# par ces points s'ecartait de 11,7 m de la route dans les epingles : respawn "hors piste", dans le vide (teste).
# v13 : la courbure verticale (bosses, creux) compte aussi ; avant, la courbe passait jusqu'a 4,7 m au-dessus de
# la route sur les bosses (400 m apres le depart) : course relancee sans controle peu apres le depart (teste v12).
my ($I1, $I2) = ($seg{1269448611}[0], $seg{3459060469}[0] + 51);
sub kvert { my $s = shift; abs((at($s + 10))[2] - 2 * (at($s))[2] + (at($s - 10))[2]) / 100 }
my @CW = (0); for my $q ($J + 1 .. $LT) { my $k = 0; for my $d (-8 .. 8) { my $c = abs((at($q + $d))[6]); $k = $c if $c > $k } for my $d (-20, -10, 0, 10, 20) { my $c = kvert($q + $d); $k = $c if $c > $k }
    my $p = $k > 0 ? sqrt(16 / $k) : 400; $p = 12 if $p < 12; $p = 400 if $p > 400; push @CW, $CW[-1] + 1 / $p }
sub rang { my $s = shift; my ($a, $b) = (0, $#path); while ($b - $a > 1) { my $m = int(($a + $b) / 2); if ($path[$m][3] <= $s) { $a = $m } else { $b = $m } }   # abscisse -> rang (fractionnaire)
    my $l = $path[$b][3] - $path[$a][3]; $a + ($l > 0 ? ($s - $path[$a][3]) / $l : 0) }
sub rs { my $s = shift; return $J - ($S1 - $s) * $K1 if $s <= $S1; return $LT + ($s - $S2) * $KPOST if $s >= $S2;   # trace d'origine -> axe
    my $t = (rang($s) - $I1) / ($I2 - $I1) * $CW[-1]; my ($a, $b) = (0, $#CW); while ($b - $a > 1) { my $m = int(($a + $b) / 2); if ($CW[$m] <= $t) { $a = $m } else { $b = $m } }
    $J + $a + ($CW[$b] > $CW[$a] ? ($t - $CW[$a]) / ($CW[$b] - $CW[$a]) : 0) }
sub head { my ($a, $b) = @_; atan2(-($b->[0] - $a->[0]), $b->[1] - $a->[1]) * $deg }
sub proj { my ($p, $i0, $i1) = @_; my @best = (9e30);
    for my $i ($i0 .. $i1 - 1) { my ($a, $b) = @path[$i, $i + 1]; my @d = map { $b->[$_] - $a->[$_] } 0, 1; my $l2 = $d[0]**2 + $d[1]**2 or next;
        my $t = (($p->[0] - $a->[0]) * $d[0] + ($p->[1] - $a->[1]) * $d[1]) / $l2; $t = 0 if $t < 0; $t = 1 if $t > 1;
        my @q = map { $a->[$_] + $t * ($b->[$_] - $a->[$_]) } 0 .. 2; my $e = ($p->[0] - $q[0])**2 + ($p->[1] - $q[1])**2; next unless $e < $best[0];
        my $l = sqrt $l2; my $left = (-$d[1] * ($p->[0] - $a->[0]) + $d[0] * ($p->[1] - $a->[1])) / $l;
        @best = ($e, $a->[3] + $t * ($b->[3] - $a->[3]), $left, $p->[2] - $q[2], head($a, $b)) } @best[1 .. 4] }
my $LAT = 3.5;
sub place { my ($p, $rz, $i0, $i1) = @_; my ($s, $left, $dz, $h) = proj($p, $i0, $i1);
    $left = $LAT if $left > $LAT; $left = -$LAT if $left < -$LAT; my ($x, $y, $z, $c) = W(rs($s), -$left, $dz);
    return ($x, $y, $z, defined $rz ? $rz + ($c - 90 - $h) : undef) }
my @pset;
for my $sp (@MAIN, @AI) { my ($i0, $i1) = @{ $seg{$sp} }; my $main = grep { $_ == $sp } @MAIN;
    for my $c (@{ $kids{$sp} }) { my @t = @{ $c->{t} }; my @w = wpos($c);
        my ($x, $y, $z, $rz) = $main ? do { my ($s, undef, undef, $h) = proj(\@w, $i0, $i1); my @r = W(rs($s), 0, 0); (@r[0 .. 2], defined $t[5] ? $t[5] + ($r[3] - 90 - $h) : undef) } : place(\@w, $t[5], $i0, $i1);
        push @pset, sprintf('#%08x:pos=%.3f,%.3f,%.3f', $c->{id}, $x - ($w[0] - $t[0]), $y - ($w[1] - $t[1]), $z - ($w[2] - $t[2]));
        push @pset, sprintf('#%08x:rot=0,0,%.3f', $c->{id}, $rz) if grep { abs($_) > 1e-4 } @t[3 .. 5] } }
# SplineCP : seconde description des courbes (composant Spline), positions monde ; Main sur l'axe
my $dump = `perl tools/plm.pl dump '$psrc'`; my $ncp = 0;
sub wproj { my ($p) = @_; my ($s, $left, $dz) = proj($p, 0, $#path);
    if ($s <= 0 || $s >= $path[-1][3]) { my ($a, $b) = $s <= 0 ? @path[0, 1] : @path[-2, -1]; my @d = map { $b->[$_] - $a->[$_] } 0, 1; my $l = sqrt($d[0]**2 + $d[1]**2);
        my $q = $s <= 0 ? $a : $b; $s += (($p->[0] - $q->[0]) * $d[0] + ($p->[1] - $q->[1]) * $d[1]) / $l }
    ($s, $left, $dz) }
# v5 : les SplineCP de la course (entre depart et arrivee) sont repartis selon leur rang dans la suite
# Main_6, 1, 2, 3, 4 (ou AI_...), avec la densite des virages (@CW) ; les projeter sur le trace d'origine
# les laissait clairsemes la ou Clypse etait droit (150 m d'ecart dans un virage de R = 148 m).
sub cwinv { my $t = $_[0] * $CW[-1]; my ($a, $b) = (0, $#CW); while ($b - $a > 1) { my $m = int(($a + $b) / 2); if ($CW[$m] <= $t) { $a = $m } else { $b = $m } }
    $J + $a + ($CW[$b] > $CW[$a] ? ($t - $CW[$a]) / ($CW[$b] - $CW[$a]) : 0) }
for my $fam ([\@MAIN, 1], [\@AI, 0]) { my ($list, $main) = @$fam; my @all;
    for my $sp (@$list) { my $name = $plm->{byid}{$sp}{name}; my ($blk) = $dump =~ /\] \Q$name\E\n(.*?)(?=\n\s{0,6}\[#)/s or die "$name : bloc introuvable\n";
        my @cp = $blk =~ /^\s+Position = ([-\d.e]+);([-\d.e]+);([-\d.e]+)$/mg;
        for my $j (0 .. @cp / 3 - 1) { my ($s, $left, $dz) = wproj([@cp[3 * $j .. 3 * $j + 2]]); push @all, [$sp, $j, $s, $left, $dz] } }
    my @race = grep { $_->[2] > $S1 && $_->[2] < $S2 } @all; my $r = 0; $_->[5] = cwinv($r++ / (@race - 1)) for @race;   # rangs 0 .. n-1 : de J a LT
    $_->[5] //= rs($_->[2]) for @all;
    for my $c (@all) { my ($sp, $j, $s, $left, $dz, $sa) = @$c;
        if ($main) { ($left, $dz) = (0, 0) } else { $left = $LAT if $left > $LAT; $left = -$LAT if $left < -$LAT }
        my ($x, $y, $z) = W($sa, -$left, $dz); push @pset, sprintf('#%08x:Spline.SplineCP[%d].Position=%.4f;%.4f;%.4f', $sp, $j, $x, $y, $z); $ncp++ } }
printf "SplineCP : %d positions deplacees\n", $ncp;
printf "trace de course : depart en s = %d, arrivee en s = %.0f (%.0f m de course, %.2f m d'axe par m du trace d'origine en moyenne, points serres dans les virages)\n", $J, rs($S2), rs($S2) - $J, $K2;
run('set', $psrc, $pdst, @pset);

# --- circuit
my $trk = TT3::read_plm($tsrc);
# stand : ses declencheurs (ravitaillement) vont jusqu'a ~420 m de l'origine du groupe, sans tenir compte de
# l'altitude (v3 : groupe 300 m sous la grille, ecran de ravitaillement des le depart). Comme dans autoroute
# (teste) : loin a l'horizontale, a l'altitude de la route.
# v14 : les declencheurs (Rc2TrackTrigger, Spline Track Part = RC1_StartSplinePart, courbe Main_Clypse_6) sont
# situes par projection sur cette courbe (voie vers la grille, de J - 400 a J). Places a 3 km au sud-ouest de la
# boite du circuit (v5 a v13), ils se projetaient tous sur son bout, la ligne de depart (calcule) : entree de
# voie des stands des le depart, pilote automatique vers le stand, sans rendre la main (teste v8 a v13).
# Maintenant : dans le prolongement arriere du debut de la courbe (3 km au moins, et a 1,5 km au moins de tout
# l'axe : declencheurs jusqu'a ~420 m du groupe), ils tombent sur son debut, 400 m derriere la grille.
my @PS = do { my ($x, $y, undef, $c) = at($J - $LPRE); my @p;
    for (my $d = 3000; ; $d += 250) { @p = ($x - $d * cos($c / $deg), $y - $d * sin($c / $deg), $OZ); my $m = 9e99;
        for (@T[0 .. $LT]) { my $e = ($_->[0] - $p[0])**2 + ($_->[1] - $p[1])**2; $m = $e if $e < $m }
        last if $m >= 1500**2 || $d > 20000 } @p };
printf "stand : (%.0f, %.0f), %.1f km du debut de la voie vers la grille\n", @PS[0, 1], sqrt(($PS[0] - (at($J - $LPRE))[0])**2 + ($PS[1] - (at($J - $LPRE))[1])**2) / 1000;
my $tg = -40.055; my @G = (D(-17.133, -5.3), 0);                  # grille (meme decalage qu'autoroute, axe = ligne de course)
# v7 : route au profil exact (pas de palier) : groupe incline comme la route en J (pente p, devers e). Pour un
# groupe tourne de th autour de z, z(x, y) local = a x + b y ; petits angles : rot x = b, rot y = -a (Rz.Ry.Rx).
my (undef, undef, undef, undef, $OP, $OE) = at($J);
sub incline { my ($th) = @_; my $d = ($th - $OC) / $deg; my $a = $OP * cos($d) - $OE * sin($d); my $b = -$OP * sin($d) - $OE * cos($d); (atan2($b, 1) * $deg, -atan2($a, 1) * $deg) }
$G[2] = $OZ - 1.55 + $OP * -17.133 + $OE * 5.3;
my @GR = incline($tg + $OC); my @QR = incline(90 + $OC);
printf "grille : pente %.1f %%, devers %.1f %%, groupe incline de (%.2f, %.2f) degres\n", 100 * $OP, 100 * $OE, @GR;
my @set = (
    sprintf('#9d628485:pos=%.3f,%.3f,%.3f', @G), sprintf('#9d628485:rot=%.4f,%.4f,%.3f', @GR, $tg + $OC),
    sprintf('#fc9838ee:pos=%.3f,%.3f,%.3f', $OX, $OY, $OZ), sprintf('#fc9838ee:rot=%.4f,%.4f,%.3f', @QR, 90 + $OC),
    'RaceInitializer:Distance Respawn Enable =1', 'RaceInitializer:Reverse Respawn Enable =1',
    'RaceInitializer:Reverse Time Before Respawn=5', 'RaceInitializer:Spline Square Distance Respawn=100',   # v13 : 15 d'origine (3,9 m si carre)
    sprintf('#c66920d5:pos=%.3f,%.3f,%.3f', @PS));
push @set, map { ("#$_:Distance Road Normals=", "#$_:Road Normals=1,0.0000;0.0000;1.0000") } qw(89a83d48 388160e1 2ba3989e c3644007 42822ceb 5474fdc3);
my ($d0, $d1) = ($seg{773406226}[0], $seg{1269448611}[1]); my ($f0, $f1) = @{ $seg{3459060469} };
for my $e (['33d697b1', $f0, $f1], ['5f19aada', $f0, $f1], ['4f3016d0', $f0, $f1], ['08b2ed4b', $f0, $f1],
           ['64ad5bf9', $d0, $d1], ['cab4e013', $d0, $d1], ['2df3ecb5', $d0, $d1], ['e5b67aa0', $d0, $d1]) {
    my $n = $trk->{byid}{ hex $e->[0] } or die "entite $e->[0] introuvable\n"; my @t = @{ $n->{t} };
    my @o = (0, 0, 0); my $a = $n->{parent} ? $trk->{byid}{ $n->{parent} } : undef;
    while ($a) { die "parent tourne pour $e->[0]\n" if grep { abs($_) > 1e-4 } @{ $a->{t} }[3 .. 5]; $o[$_] += $a->{t}[$_] for 0 .. 2; $a = $a->{parent} ? $trk->{byid}{ $a->{parent} } : undef }
    my ($x, $y, $z, $rz) = place([map { $t[$_] + $o[$_] } 0 .. 2], $t[5], $e->[1], $e->[2]);
    my ($rx, $ry) = map { abs($_) < 10 ? 0 : $_ } @t[3, 4];
    push @set, sprintf('#%s:pos=%.3f,%.3f,%.3f', $e->[0], $x - $o[0], $y - $o[1], $z - $o[2]), sprintf('#%s:rot=%.4f,%.4f,%.3f', $e->[0], $rx, $ry, $rz) }
# modeles (obj2p3d.pl) : poses a leur origine, sans rotation ; les 3 vehicules du decor, puis des copies de l'ambulance
my (@MOD, @MURS, @LG, @LD); for my $arg (@LISTES) {
    if ($arg =~ /\.largeur$/) { open(my $h, '<', $arg) or die "$arg: $!\n"; while (<$h>) { my ($s, $g, $d) = split; $LG[$s] = $g eq '-' ? undef : $g; $LD[$s] = $d eq '-' ? undef : $d } close $h; next }
    if ($arg =~ /\.murs$/) { open(my $h, '<', $arg) or die "$arg: $!\n"; push @MURS, map { [split] } <$h>; close $h; next }
    my ($f, $dv) = $arg =~ /^(.*?)(?::(\d+))?$/; open(my $h, '<', $f) or die "$f: $!\n"; while (<$h>) { my @v = split or next; push @MOD, [@v[0 .. 3], $dv // 2500] } close $h }
my @veh = qw(182978f6 e759dda2 f2952190); my (@add, @aset);
for my $i (0 .. $#MOD) { my ($nom, $x, $y, $z, $dv) = @{ $MOD[$i] }; my $c = 90; my $psi = "DATA:/GRAPH/ROADS/TARMAC_LARGE/$nom.PSI";
    my @v = ("ResourceID=$psi", 'scale=1,1,1', "MaxVisibleDistance=$dv", 'Visible=1', 'ForceStaticBoundVolumes=0');
    if ($i < @veh) { my $a = $veh[$i]; my $n = $trk->{byid}{ hex $a } or die "entite $a introuvable\n";
        for (my $p = $n->{parent} ? $trk->{byid}{ $n->{parent} } : undef; $p; $p = $p->{parent} ? $trk->{byid}{ $p->{parent} } : undef) {
            die "parent decale ou tourne pour $a\n" if grep { abs($_) > 1e-4 } @{ $p->{t} }[0 .. 5] }
        push @set, sprintf('#%s:pos=%.3f,%.3f,%.3f', $a, $x, $y, $z), sprintf('#%s:rot=0,0,%.4f', $a, $c - 90), map { "#$a:$_" } @v }
    else { my $name = "Nurburgring_$nom"; my $id = sprintf '%08x', unpack('N', md5("nurburgring/$name"));
        push @add, sprintf('#182978f6>#bd0198da:%s:%.3f,%.3f,%.3f:0,0,%.4f:%s', $name, $x, $y, $z, $c - 90, $id); push @aset, map { "#$id:$_" } @v } }
# sol : boites sous la chaussee, de la largeur du bitume et des vibreurs BeamNG (largeur.pl, v15 ; 9,5 m centres
# sur l'axe avant), 8 m au plus de chaque cote (au-dela, le relief) ; 0,5 m d'epaisseur, dessus 5 cm au-dessus de la
# surface BeamNG (comme la route affichee),
# avec pente et devers ; pas de 6 m en ligne droite, plus court en virage, sur les bosses et quand le devers change.
# v12 : profil (altitude, devers) lisse sur ~2 m (gauss) et pente de chaque boite prise de bout en bout (corde) :
# les boites se raccordent (marches de 0,6 cm en mediane, 5 cm au plus, calcule). Avant : pente locale du profil
# brut au milieu de la boite, marches de 1,6 cm en mediane, 4,7 cm pour 10 %, jusqu'a 18 cm (route « en escalier »).
my (@ZL, @EL); { my $SG = 2; my @w = map { exp(-($_ / $SG)**2 / 2) } -6 .. 6;
    for my $s (0 .. $#T) { my ($sz, $se, $sw) = (0, 0, 0); for my $d (-6 .. 6) { my $k = $s + $d; next if $k < 0 || $k > $#T; $sz += $w[$d + 6] * $T[$k][2]; $se += $w[$d + 6] * $T[$k][5]; $sw += $w[$d + 6] }
        ($ZL[$s], $EL[$s]) = ($sz / $sw, $se / $sw) } }
sub li { my ($A, $s) = @_; $s = 0 if $s < 0; $s = $#T - 1e-6 if $s > $#T - 1e-6; my $i = int $s; $A->[$i] + ($s - $i) * ($A->[$i + 1] - $A->[$i]) }
sub pas { my ($s, $lat, $max) = @_; my $k = 0; for my $d (-3 .. 3) { my @a = at($s + $d); $k = abs($a[6]) if abs($a[6]) > $k }
    my $p = $max / (1 + $lat * $k); my $l = $k > 0 ? sqrt(8 * 0.05 / $k) : $max; $p = $l if $l < $p; $p < 1 ? 1 : $p }
sub vpas { my $s = shift; my $kv = abs(li(\@ZL, $s + 2) - 2 * li(\@ZL, $s + 1) + li(\@ZL, $s)); $kv > 0 ? sqrt(8 * 0.01 / $kv) : 99 }   # fleche de 1 cm au plus
sub epas { my $s = shift; my $ke = abs(li(\@EL, $s + 2) - li(\@EL, $s)) / 2; $ke > 0 ? 0.01 / (4.75 * $ke) : 99 }                  # 1 cm au bord (4,75 m)
my @sol; for (my $s = 0; $s < $LT; ) { my $p = pas($s, 4.8, 6); for my $q (vpas($s), epas($s)) { $p = $q if $q < $p } $p = 1 if $p < 1; push @sol, [$s, $p]; $s += $p }
my (@badd, @bset); my $LMAX = 8; my $nlarge = 0;   # LMAX : au-dela (parkings, routes qui se greffent), le relief
for my $j (0 .. $#sol) { my ($s0, $p) = @{ $sol[$j] }; my ($x, $y, undef, $c) = at($s0 + $p / 2);
    my ($z0, $z1) = (li(\@ZL, $s0), li(\@ZL, $s0 + $p)); my ($z, $pe, $e) = (($z0 + $z1) / 2, ($z1 - $z0) / $p, li(\@EL, $s0 + $p / 2));
    my ($g, $d) = (4.75, 4.75);   # v15 : largeur de la chaussee BeamNG (largeur.pl), bord le plus eloigne sur la boite et 2 m autour
    for my $q (int($s0) - 2 .. int($s0 + $p) + 2) { my $k = $q % $LT; $g = $LG[$k] if defined $LG[$k] && $LG[$k] > $g; $d = $LD[$k] if defined $LD[$k] && $LD[$k] > $d }
    ($g, $d) = map { $_ > $LMAX ? $LMAX : $_ + 0.3 } $g, $d; my $o = ($d - $g) / 2; my $cr = $c / $deg;   # o : decalage du centre a droite
    ($x, $y, $z) = ($x + $o * sin($cr), $y - $o * cos($cr), $z + $o * $e); $nlarge++ if $g + $d > 10.2;
    my $kc = abs((at($s0 + $p / 2))[6]); my $L = $p + 0.6 + $p * $kc * ($g > $d ? $g : $d);   # recouvrement au bord exterieur en virage
    my @v = (sprintf('%.3f,%.3f,%.3f', $x - $PS[0], $y - $PS[1], $z - 0.2 - $PS[2]), sprintf('%.4f,%.4f,%.4f', -atan2($e, 1) * $deg, -atan2($pe, 1) * $deg, $c));
    my $size = sprintf '%.4f;%.4f;0.5000', $L, $g + $d;
    if ($j == 0) { push @set, "#bbdf45a3:pos=$v[0]", "#bbdf45a3:rot=$v[1]", "#bbdf45a3:Size=$size"; next }
    my $name = sprintf 'Sol_%05d', $j; my $id = sprintf '%08x', unpack('N', md5("nurburgring/$name"));
    push @badd, "#bbdf45a3>#c66920d5:$name:$v[0]:$v[1]:$id"; push @bset, "#$id:Size=$size" }
push @set, '#bbdf45a3:CollisionGroup=8', '#bbdf45a3:Physics Material=DATA:/PHYSICALMATERIAL/CCAMCBLOCKTARMAC.PMC';
# barrieres (v8) : boites de barrieres.pl, comme les glissieres de la v5 (CollisionGroup 0, metal)
for my $j (0 .. $#MURS) { my ($x, $y, $z, $rx, $ry, $rz, $l, $w, $h) = @{ $MURS[$j] };
    my $name = sprintf 'Mur_%05d', $j; my $id = sprintf '%08x', unpack('N', md5("nurburgring/$name"));
    push @badd, sprintf('#bbdf45a3>#c66920d5:%s:%.3f,%.3f,%.3f:%.4f,%.4f,%.4f:%s', $name, $x - $PS[0], $y - $PS[1], $z - $PS[2], $rx, $ry, $rz, $id);
    push @bset, "#$id:Size=" . sprintf('%.4f;%.4f;%.4f', $l, $w, $h), "#$id:CollisionGroup=0", "#$id:Physics Material=DATA:/PHYSICALMATERIAL/CCAMCBLOCKMETALFENCE.PMC" }
run('set', $tsrc, "$tdst.1", @set); run('add', "$tdst.1", "$tdst.2", @add, @badd); run('set', "$tdst.2", $tdst, @aset, @bset); unlink "$tdst.1", "$tdst.2";
printf "modeles : %d (%d copies de l'ambulance) ; sol : %d boites (%d elargies a la chaussee BeamNG) ; barrieres : %d boites\n", scalar @MOD, scalar @add, scalar @sol, $nlarge, scalar @MURS;

sub run { my ($cmd, $in, $out, @m) = @_;                                  # plm.pl, modifications passees par un fichier
    my $f = "$out.args"; open(my $h, '>', $f) or die "$f: $!\n"; print $h map { "$_\n" } @m; close $h;
    system("perl tools/plm.pl $cmd '$in' '$out' '\@$f' | tail -1") == 0 or die "plm.pl $cmd a echoue\n"; unlink $f }
