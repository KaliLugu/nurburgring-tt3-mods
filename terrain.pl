#!/usr/bin/perl
# Cartes d'altitude cibles des tuiles .PWS : le sol BeamNG (grille de sol_bng.pl) pose comme l'axe
# (transformation lue dans l'en-tete de trace.txt), raccorde au relief de l'ile.
#
#   terrain.pl GRILLE TRACE.TXT DOSSIER [D1 D2] [--largeur FICHIER]
#
# Poids 1 dans la boucle du circuit et jusqu'a D1 m de l'axe (defaut 400), puis raccord lisse
# jusqu'a 0 a D2 m (defaut 900). Ecrit une carte par tuile touchee, DOSSIER/Xnn_Ymm.carte, au
# format de tools/pws.pl (operation carte:), alignee sur les echantillons de la tuile (2 m), et la
# liste des tuiles sur la sortie standard.
# --largeur : largeur de la chaussee (largeur.pl) ; le relief est baisse de BAISSE m sous le sol en boites
# (voir plus bas).
use strict; use warnings;
my $flarg; @ARGV = grep { if (/^--largeur$/) { $flarg = ''; 0 } elsif (defined $flarg && $flarg eq '') { $flarg = $_; 0 } else { 1 } } @ARGV;
my ($fg, $ft, $dir, $D1, $D2) = @ARGV; $D1 //= 400; $D2 //= 900;
die "usage: $0 GRILLE TRACE.TXT DOSSIER [D1 D2] [--largeur FICHIER]\n" unless $dir; mkdir $dir unless -d $dir;
my $PI = atan2(1, 1) * 4;

# --- axe et transformation
my (@A, $tf); open(my $t, '<', $ft) or die "$ft: $!\n";
while (<$t>) { if (/^# transformation : centre BeamNG (\S+) (\S+) rot (\S+) centre (\S+),(\S+) dz (\S+)/) { $tf = [$1, $2, $3, $4, $5, $6] }
    next if /^#/; my @v = split; push @A, [@v[1, 2]] if $v[0] % 10 == 0 } close $t;
die "$ft: transformation absente de l'en-tete (axe.pl --dz)\n" unless $tf && $tf->[5] =~ /^-?[\d.]+$/;
my ($bcx, $bcy, $rot, $cx, $cy, $dz) = @$tf; my ($c, $s) = (cos($rot * $PI / 180), sin($rot * $PI / 180));
sub vers_bng { my ($x, $y) = @_; my ($u, $v) = ($x - $cx, $y - $cy); ($u * $c + $v * $s + $bcx, -$u * $s + $v * $c + $bcy) }   # rotation inverse

# --- grille BeamNG (lue a la demande)
open(my $g, '<:raw', $fg) or die "$fg: $!\n"; my $hd = <$g>; my (undef, $gx, $gy, $gp, $nx, $ny) = split ' ', $hd;
my $G; { local $/; $G = <$g> } close $g;
# Trous de la grille (cases sans surface) bouches de proche en proche par la moyenne des voisines remplies,
# jusqu'au bout. v9 : bouches par le relief lisse sur 70 m, ils prenaient le haut des talus voisins (bosses de
# 5 a 7 m au ras de la chaussee). v10 a v19 : 10 passes (20 m) au plus ; au-dela, le relief lisse, tire vers
# l'altitude moyenne de la carte dans les grands trous (sol de Brunnchen, 150 x 200 m) : falaises de 10 a 15 m
# au bord du trou.
{ my @t = grep { my $h = unpack('f<', substr($G, 4 * $_, 4)); $h != $h } 0 .. $nx * $ny - 1; my $n0 = @t;
    for my $pass (1 .. 2000) { last unless @t; my (@reste, @fait);
        for my $k (@t) { my ($i, $j) = ($k % $nx, int($k / $nx)); my ($s, $n) = (0, 0);
            for my $d ([-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]) { my ($a, $b) = ($i + $d->[0], $j + $d->[1]);
                next if $a < 0 || $b < 0 || $a >= $nx || $b >= $ny; my $h = unpack('f<', substr($G, 4 * ($b * $nx + $a), 4)); next if $h != $h; $s += $h; $n++ }
            if ($n) { push @fait, [$k, $s / $n] } else { push @reste, $k } }
        substr($G, 4 * $_->[0], 4) = pack('f<', $_->[1]) for @fait; @t = @reste }
    printf STDERR "terrain.pl : %d cases sans surface, %d restees vides\n", $n0, scalar @t }
# Lissage : le terrain lointain BeamNG (top2, couche 3) est fait de facettes planes de plusieurs centaines
# de metres. Grille de 10 m (moyenne des cases), floutee (3 passes de moyenne sur 70 m, ecart-type ~35 m) ; dans les
# cases top2, loin des bas-cotes et de la route, l'altitude lissee remplace la brute. Elle bouche aussi
# les trous (cases sans surface). Bas-cotes et route restent exacts.
my $K = 5; my ($mx, $my) = (int($nx / $K), int($ny / $K)); my (@Z, @M);
{ my $lay = substr($G, 4 * $nx * $ny); my (@s, @n, @t);
    for my $j (0 .. $my * $K - 1) { my @row = unpack('f<' . $nx, substr($G, 4 * $j * $nx, 4 * $nx)); my @ly = unpack('C' . $nx, substr($lay, $j * $nx, $nx)); my $b = int($j / $K) * $mx;
        for my $i (0 .. $mx * $K - 1) { my $k = $b + int($i / $K); $t[$k]++; next if $row[$i] != $row[$i]; $s[$k] += $row[$i]; $n[$k]++; $M[$k]++ if $ly[$i] == 3 } }
    my $moy = 0; my $nm = 0; for (0 .. $mx * $my - 1) { if ($n[$_]) { $Z[$_] = $s[$_] / $n[$_]; $moy += $Z[$_]; $nm++ } } $moy /= $nm || 1;
    for (0 .. $mx * $my - 1) { $Z[$_] //= $moy; $M[$_] = ($M[$_] // 0) / $t[$_] }
    for my $pass (1 .. 3) { boite(\@Z); boite(\@M) } }
sub boite { my $A = shift; my $R = 3;                                   # moyenne glissante sur 2R+1 cases, en x puis en y
    for my $j (0 .. $my - 1) { my @r = @$A[$j * $mx .. $j * $mx + $mx - 1]; for my $i (0 .. $mx - 1) { my ($s, $n) = (0, 0);
        for my $d (-$R .. $R) { my $k = $i + $d; next if $k < 0 || $k >= $mx; $s += $r[$k]; $n++ } $A->[$j * $mx + $i] = $s / $n } }
    for my $i (0 .. $mx - 1) { my @c = map { $A->[$_ * $mx + $i] } 0 .. $my - 1; for my $j (0 .. $my - 1) { my ($s, $n) = (0, 0);
        for my $d (-$R .. $R) { my $k = $j + $d; next if $k < 0 || $k >= $my; $s += $c[$k]; $n++ } $A->[$j * $mx + $i] = $s / $n } } }
sub lisse10 { my ($x, $y, $A) = @_; my ($u, $v) = (($x - $gx) / ($gp * $K) - 0.5, ($y - $gy) / ($gp * $K) - 0.5); $u = 0 if $u < 0; $v = 0 if $v < 0; $u = $mx - 1.001 if $u > $mx - 1.001; $v = $my - 1.001 if $v > $my - 1.001;
    my ($i, $j) = (int($u), int($v)); my ($fx, $fy) = ($u - $i, $v - $j);
    ($A->[$j * $mx + $i] * (1 - $fx) + $A->[$j * $mx + $i + 1] * $fx) * (1 - $fy) + ($A->[($j + 1) * $mx + $i] * (1 - $fx) + $A->[($j + 1) * $mx + $i + 1] * $fx) * $fy }
sub zb { my ($x, $y) = @_; my $zs = lisse10($x, $y, \@Z); my $m = lisse10($x, $y, \@M); $m = ($m - 0.5) * 2; $m = 0 if $m < 0; $m = 1 if $m > 1;   # 1 en plein top2
    my $zr = zbrut($x, $y); defined $zr ? $zr + $m * ($zs - $zr) : $zs }
sub zbrut { my ($x, $y) = @_; my ($u, $v) = (($x - $gx) / $gp, ($y - $gy) / $gp); my ($i, $j) = (int($u), int($v));
    return undef if $u < 0 || $v < 0 || $i >= $nx - 1 || $j >= $ny - 1; my ($fx, $fy) = ($u - $i, $v - $j); my $z = 0;
    for my $q ([0, 0, (1 - $fx) * (1 - $fy)], [1, 0, $fx * (1 - $fy)], [0, 1, (1 - $fx) * $fy], [1, 1, $fx * $fy]) {
        my $h = unpack('f<', substr($G, 4 * (($j + $q->[1]) * $nx + $i + $q->[0]), 4)); return undef if $h != $h; $z += $h * $q->[2] } $z }

# --- poids sur une grille de 20 m : 1 dans la boucle ou a moins de D1 de l'axe, 0 au-dela de D2
my ($xa, $xb, $ya, $yb) = (9e9, -9e9, 9e9, -9e9); for (@A) { $xa = $_->[0] if $_->[0] < $xa; $xb = $_->[0] if $_->[0] > $xb; $ya = $_->[1] if $_->[1] < $ya; $yb = $_->[1] if $_->[1] > $yb }
($xa, $xb, $ya, $yb) = ($xa - $D2 - 40, $xb + $D2 + 40, $ya - $D2 - 40, $yb + $D2 + 40); my $P = 20;
my ($wn, $hn) = (int(($xb - $xa) / $P) + 2, int(($yb - $ya) / $P) + 2); my @W;
my %ax; for my $i (0 .. $#A) { push @{ $ax{ int(($A[$i][0] - $xa) / 200) . ',' . int(($A[$i][1] - $ya) / 200) } }, $i }
sub dedans { my ($x, $y) = @_; my $in = 0; for my $i (0 .. $#A) { my ($p, $q) = ($A[$i], $A[$i - 1]); $in = !$in if ($p->[1] > $y) != ($q->[1] > $y) && $x < ($q->[0] - $p->[0]) * ($y - $p->[1]) / ($q->[1] - $p->[1]) + $p->[0] } $in }
sub lisse { my $v = shift; $v <= 0 ? 0 : $v >= 1 ? 1 : $v * $v * (3 - 2 * $v) }
my $nr = int($D2 / 200) + 2;
for my $j (0 .. $hn - 1) { for my $i (0 .. $wn - 1) { my ($x, $y) = ($xa + $i * $P, $ya + $j * $P); my $d = 9e9;
    my ($ci, $cj) = (int(($x - $xa) / 200), int(($y - $ya) / 200));
    for my $a ($ci - $nr .. $ci + $nr) { for my $b ($cj - $nr .. $cj + $nr) { for my $k (@{ $ax{"$a,$b"} // [] }) { my $e = ($A[$k][0] - $x)**2 + ($A[$k][1] - $y)**2; $d = $e if $e < $d } } }
    $d = sqrt $d; $d = 0 if $d > $D1 && $d < 9e4 && dedans($x, $y);
    $W[$j * $wn + $i] = 1 - lisse(($d - $D1) / ($D2 - $D1)) } }
sub poids { my ($x, $y) = @_; my ($u, $v) = (($x - $xa) / $P, ($y - $ya) / $P); my ($i, $j) = (int($u), int($v)); return 0 if $u < 0 || $v < 0 || $i >= $wn - 1 || $j >= $hn - 1;
    my ($fx, $fy) = ($u - $i, $v - $j); ($W[$j * $wn + $i] * (1 - $fx) + $W[$j * $wn + $i + 1] * $fx) * (1 - $fy) + ($W[($j + 1) * $wn + $i] * (1 - $fx) + $W[($j + 1) * $wn + $i + 1] * $fx) * $fy }

# --- chaussee : relief BAISSE m plus bas la ou la moto roule sur le sol en boites (placer.pl : chaque bord a la
# largeur de la chaussee BeamNG, 4,75 m au moins, bord le plus eloigne sur 2 m autour, + 0,3 m, 8 m au plus).
# Plein a 0,8 m du bord des boites, nul au bord : en sortant des boites, la moto retrouve le sol BeamNG sans
# marche. La chaussee affichee est 5 cm au-dessus du sol BeamNG ; le relief a ce niveau la recouvrait par endroits
# (et le jeu pose ses propres routes 0,47 m en moyenne au-dessus de son relief : mesure sur 5 tuiles, sommets des
# .PRM). Echantillon de tuile -> point d'axe le plus proche, a 0,5 m pres (points tous les 0,5 m).
my $BAISSE = 0.3; my %BS;   # "x,y" (echantillon de tuile, m) -> [distance^2, baisse]
if (defined $flarg) {
    my (@T, $LT); open(my $th, '<', $ft) or die "$ft: $!\n";
    while (<$th>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $T[$v[0]] = [@v[1, 2, 4]] } close $th;
    my (@LG, @LD); open(my $lh, '<', $flarg) or die "$flarg: $!\n";
    while (<$lh>) { my ($s, $g, $d) = split; $LG[$s] = $g eq '-' ? 0 : $g; $LD[$s] = $d eq '-' ? 0 : $d } close $lh;
    for (my $s = 0; $s < $LT; $s += 0.5) { my $k = int $s; my $f = $s - $k; my ($p, $q) = ($T[$k], $T[$k + 1] // $T[$k]);
        my ($ax, $ay) = map { $p->[$_] + $f * ($q->[$_] - $p->[$_]) } 0, 1; my $cr = $p->[2] * $PI / 180;
        my ($g, $d) = (4.75, 4.75); for my $m ($k - 2 .. $k + 2) { my $u = $m % $LT; $g = $LG[$u] if ($LG[$u] // 0) > $g; $d = $LD[$u] if ($LD[$u] // 0) > $d }
        ($g, $d) = map { $_ > 8 ? 8 : $_ + 0.3 } $g, $d;
        for (my $r = -$g; $r <= $d + 1e-9; $r += 0.5) { my $e = $BAISSE * lisse(($r < 0 ? $g + $r : $d - $r) / 0.8); next if $e <= 0;
            my ($x, $y) = ($ax + $r * sin($cr), $ay - $r * cos($cr)); my ($ex, $ey) = (2 * int($x / 2 + ($x < 0 ? -0.5 : 0.5)), 2 * int($y / 2 + ($y < 0 ? -0.5 : 0.5)));
            my $d2 = ($x - $ex)**2 + ($y - $ey)**2; my $b = $BS{"$ex,$ey"}; $BS{"$ex,$ey"} = [$d2, $e] if !$b || $d2 < $b->[0] } }
    printf STDERR "terrain.pl : relief baisse de %.2f m sous le sol en boites (%d echantillons)\n", $BAISSE, scalar keys %BS }

# --- une carte par tuile touchee (tuiles en briques : X pair -> Y = 4k, X impair -> Y = 4k + 2)
my $nan = pack('f<', 9**9**9 / 9**9**9); my $nt = 0;
for my $X (2 .. 28) { for my $Y (2 .. 24) { next unless ($X % 2 == 0 && $Y % 4 == 0) || ($X % 2 == 1 && $Y % 4 == 2);
    my ($x0, $y0) = (($X - 16) * 1024, ($Y - 16) * 1024); next if $x0 > $xb || $x0 + 2048 < $xa || $y0 > $yb || $y0 + 2048 < $ya;
    my ($tz, $tw, $n) = ('', '', 0);
    for my $r (0 .. 1024) { for my $q (0 .. 1024) { my ($x, $y) = ($x0 + 2 * $q, $y0 + 2 * $r); my $w = poids($x, $y);
        if ($w <= 0) { $tz .= $nan; $tw .= pack('f<', 0); next }
        my $z = zb(vers_bng($x, $y)); if (!defined $z) { $tz .= $nan; $tw .= pack('f<', 0); next }
        my $b = $BS{"$x,$y"}; $tz .= pack('f<', $z + $dz - ($b ? $b->[1] : 0)); $tw .= pack('f<', $w); $n++ } }
    next unless $n; my $nm = sprintf 'X%02d_Y%02d', $X, $Y;
    open(my $o, '>:raw', "$dir/$nm.carte") or die "$dir/$nm.carte: $!\n"; print $o "carte $x0 $y0 2 1025 1025\n", $tz, $tw; close $o;
    printf "%s %d\n", $nm, $n; $nt++ } }
print STDERR "terrain.pl : $nt tuiles touchees\n";
