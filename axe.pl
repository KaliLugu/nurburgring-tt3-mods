#!/usr/bin/perl
# Axe du mod nurburgring : la Nordschleife du mod BeamNG ks_nord (DecalRoad "aiRoad", 463 noeuds
# x y z largeur, boucle fermee de 20,8 km) posee sur l'ile, au format de tools/trace.pl.
#
#   axe.pl NOEUDS.TXT TERRAIN.OBJ SORTIE.TXT [--rot DEG] [--centre X,Y] [--marge M] [--corr P]
#   axe.pl NOEUDS.TXT TERRAIN.OBJ SORTIE.TXT --rot DEG --centre X,Y --dz DZ [--sol GRILLE]   # pose au sol (relief remodele)
#   axe.pl NOEUDS.TXT TERRAIN.OBJ --chercher [--marge M] [--corr P] [--zone R0,R1,PAS,X0,X1,Y0,Y1,PAS]
#
# 1. Catmull-Rom centripete par les noeuds (comme improvedSpline de BeamNG), un point par metre.
#    s = 0 au portique de la Doettinger Hoehe (premier noeud), sens de la course.
# 2. Rotation de DEG autour du centre du circuit, centre envoye en (X, Y).
# 3. Profil : z BeamNG + f(s), f = plus petite fonction de pente <= P (lissee sur 200 m) qui
#    garde la chaussee a M m au moins au-dessus du relief (maximum a moins de 50 m). P = 0 : profil
#    exact, simplement monte en bloc. Les pentes du circuit changent de P au plus.
#    --dz DZ : profil exact monte de DZ (le relief de l'ile sera remodele, tools/pws.pl carte:).
#    --sol GRILLE : z de la chaussee lu dans la collision BeamNG (grille de sol_bng.pl).
# 4. Palier : chaussee a plat de s = 1450 a 1700 (grille de depart en 1600), raccords de 150 m ;
#    --sans-palier : pas de palier.
# 5. Sortie : "s x y z cap pente devers courbure sol" de s = 0 a la longueur du tour + 600
#    (le tour recommence : le trace de course deborde apres l'arrivee). Devers : avec --sol, pente en
#    travers de la surface BeamNG (3 m de part et d'autre de l'axe), sinon nul. sol = relief le plus bas a moins de 50 m (pied des piles).
# Hors du terrain du jeu (aucun sommet du relief a moins de 125 m) : refuse (la moto se fige).
use strict; use warnings;
my ($fn, $fo, @a) = @ARGV; my %o = (rot => 0, centre => '0,0', marge => 20, corr => 0.02);
my $sortie = (@a && $a[0] !~ /^--/) ? shift @a : undef;
while (@a) { my $k = shift @a; $k =~ s/^--// or die "option inattendue: $k\n"; $o{$k} = $k =~ /^(chercher|sans-palier)$/ ? 1 : shift @a }
die "usage: $0 NOEUDS.TXT TERRAIN.OBJ (SORTIE.TXT [--rot D --centre X,Y] | --chercher) [--marge M] [--corr P]\n" unless $fo && ($sortie || $o{chercher});
my $PI = atan2(1, 1) * 4; my $deg = 180 / $PI;
my ($GS, $GA, $GB) = (1600, 1450, 1700); my $RAC = 150; my $EXT = 600;

# --- 1. spline
my @n; open(my $f, '<', $fn) or die "$fn: $!\n"; while (<$f>) { my @v = split or next; push @n, [@v[0 .. 2]] } close $f;
pop @n if sqrt(($n[0][0] - $n[-1][0])**2 + ($n[0][1] - $n[-1][1])**2) < 3;
my $N = @n; my @P;
sub dist { my ($a, $b) = @_; sqrt(($a->[0] - $b->[0])**2 + ($a->[1] - $b->[1])**2 + ($a->[2] - $b->[2])**2) }
for my $i (0 .. $N - 1) { my @p = map { $n[($i + $_) % $N] } -1 .. 2;
    my @t = (0); push @t, $t[-1] + (dist($p[$_ - 1], $p[$_])**0.5 || 1e-6) for 1 .. 3;
    my $m = int(dist($p[1], $p[2]) * 4) + 1;
    for my $j (0 .. $m - 1) { my $t = $t[1] + ($t[2] - $t[1]) * $j / $m; my @q;
        for my $c (0 .. 2) { my @v = map { $_->[$c] } @p;
            my @A = map { (($t[$_ + 1] - $t) * $v[$_] + ($t - $t[$_]) * $v[$_ + 1]) / ($t[$_ + 1] - $t[$_]) } 0 .. 2;
            my @B = map { (($t[$_ + 2] - $t) * $A[$_] + ($t - $t[$_]) * $A[$_ + 1]) / ($t[$_ + 2] - $t[$_]) } 0 .. 1;
            push @q, (($t[2] - $t) * $B[0] + ($t - $t[1]) * $B[1]) / ($t[2] - $t[1]) }
        push @P, \@q } }
my @sa = (0); push @sa, $sa[-1] + sqrt(($P[$_][0] - $P[$_ - 1][0])**2 + ($P[$_][1] - $P[$_ - 1][1])**2) for 1 .. $#P;
my $L = $sa[-1] + sqrt(($P[0][0] - $P[-1][0])**2 + ($P[0][1] - $P[-1][1])**2); my $LT = int($L);
my @B; my $k = 0;                                                     # un point par metre, s = 0 .. LT - 1 (boucle)
for my $q (0 .. $LT - 1) { my $s = $q * $L / $LT; $k++ while $k < $#P && $sa[$k + 1] <= $s;
    my ($p, $r, $sb) = ($P[$k], $k < $#P ? $P[$k + 1] : $P[0], $k < $#P ? $sa[$k + 1] : $L); my $u = ($s - $sa[$k]) / (($sb - $sa[$k]) || 1);
    push @B, [map { $p->[$_] + $u * ($r->[$_] - $p->[$_]) } 0 .. 2] }
my ($cx, $cy) = (0, 0); $cx += $_->[0], $cy += $_->[1] for @B; $cx /= @B; $cy /= @B;

my @DV;   # devers par point (--sol), 0 sinon
# --sol GRILLE (sol_bng.pl) : altitude de la chaussee lue dans la collision BeamNG (case de la couche
# route la plus proche, a 4 m au plus), lissee sur 9 m ; l'aiRoad flotte 1 a 2 m au-dessus du bitume.
if ($o{sol}) { open(my $g, '<:raw', $o{sol}) or die "$o{sol}: $!\n"; my $hd = <$g>; my (undef, $gx, $gy, $gp, $nx, $ny) = split ' ', $hd;
    local $/; my $raw = <$g>; close $g; my $lay = substr($raw, 4 * $nx * $ny); my (@zr, $nb);
    for my $p (@B) { my ($i0, $j0) = (int(($p->[0] - $gx) / $gp + 0.5), int(($p->[1] - $gy) / $gp + 0.5)); my ($bd, $bz) = (1e9);
        for my $j ($j0 - 2 .. $j0 + 2) { for my $i ($i0 - 2 .. $i0 + 2) { next if $i < 0 || $j < 0 || $i >= $nx || $j >= $ny; my $k = $j * $nx + $i; next unless ord(substr($lay, $k, 1)) == 1;
            my $d = ($gx + $i * $gp - $p->[0])**2 + ($gy + $j * $gp - $p->[1])**2; ($bd, $bz) = ($d, unpack('f<', substr($raw, 4 * $k, 4))) if $d < $bd } }
        push @zr, $bz; $nb++ unless defined $bz }
    for my $q (0 .. $#zr) { next if defined $zr[$q]; my ($a, $b) = ($q, $q); $a-- until defined $zr[$a % @zr]; $b++ until defined $zr[$b % @zr];   # trous : interpolation
        $zr[$q] = $zr[$a % @zr] + ($zr[$b % @zr] - $zr[$a % @zr]) * ($q - $a) / ($b - $a) if $b - $a < 200 }
    my @d; for my $q (0 .. $#B) { next unless defined $zr[$q]; push @d, $B[$q][2] - $zr[$q] } my @sd = sort { $a <=> $b } @d;
    for my $q (0 .. $#B) { my $s = 0; $s += $zr[($q + $_) % @zr] // ($B[($q + $_) % @B][2] - $sd[@sd / 2]) for -4 .. 4; $B[$q][2] = $s / 9 }
    # devers : pente en travers de la surface BeamNG entre 3 m a gauche et 3 m a droite de l'axe, lisse sur 15 m
    my $zat = sub { my ($x, $y) = @_; my ($i0, $j0) = (int(($x - $gx) / $gp + 0.5), int(($y - $gy) / $gp + 0.5)); my ($bd, $bz) = (1e9);
        for my $j ($j0 - 1 .. $j0 + 1) { for my $i ($i0 - 1 .. $i0 + 1) { next if $i < 0 || $j < 0 || $i >= $nx || $j >= $ny; my $k = $j * $nx + $i; my $l = ord(substr($lay, $k, 1)); next unless $l == 1 || $l == 2;
            my $d = ($gx + $i * $gp - $x)**2 + ($gy + $j * $gp - $y)**2; ($bd, $bz) = ($d, unpack('f<', substr($raw, 4 * $k, 4))) if $d < $bd } } $bz };
    my @e0; for my $q (0 .. $#B) { my ($a, $b) = ($B[($q - 3) % @B], $B[($q + 3) % @B]); my $c = atan2($b->[1] - $a->[1], $b->[0] - $a->[0]); my $p = $B[$q];
        my $zd = $zat->($p->[0] + 3 * sin($c), $p->[1] - 3 * cos($c)); my $zg = $zat->($p->[0] - 3 * sin($c), $p->[1] + 3 * cos($c));
        my $e = defined $zd && defined $zg ? ($zd - $zg) / 6 : 0; $e = 0.15 if $e > 0.15; $e = -0.15 if $e < -0.15; push @e0, $e }
    for my $q (0 .. $#B) { my $s = 0; $s += $e0[($q + $_) % @e0] for -7 .. 7; $DV[$q] = $s / 15 }
    my @sv = sort { $a <=> $b } map { abs } @DV; printf "devers BeamNG : median %.1f %%, 95 %% des points sous %.1f %%, max %.1f %%\n", 100 * $sv[@sv / 2], 100 * $sv[int(@sv * 0.95)], 100 * $sv[-1];
    printf "chaussee : collision BeamNG (%d points sans collision proche) ; aiRoad au-dessus du bitume de %.2f m (mediane)\n", $nb // 0, $sd[@sd / 2] }

# --- relief : maximum et minimum par case de 50 m (export OBJ du terrain, tools/p3d2obj.pl --terrain)
my $C = 50; my (%hi, %lo);
open(my $t, '<', $fo) or die "$fo: $!\n";
while (<$t>) { next unless /^v (\S+) (\S+) (\S+)/; my $kk = int(($1 + 20000) / $C) . ',' . int(($2 + 20000) / $C);
    $hi{$kk} = $3 if !defined $hi{$kk} || $3 > $hi{$kk}; $lo{$kk} = $3 if !defined $lo{$kk} || $3 < $lo{$kk} } close $t;
sub cell { (int(($_[0] + 20000) / $C), int(($_[1] + 20000) / $C)) }
sub haut { my ($i, $j) = cell(@_); my $m; for my $di (-1 .. 1) { for my $dj (-1 .. 1) { my $v = $hi{ ($i + $di) . ',' . ($j + $dj) }; $m = $v if defined $v && (!defined $m || $v > $m) } } $m }
sub bas  { my ($i, $j) = cell(@_); my $m; for my $di (-1 .. 1) { for my $dj (-1 .. 1) { my $v = $lo{ ($i + $di) . ',' . ($j + $dj) }; $m = $v if defined $v && (!defined $m || $v < $m) } } $m }
sub couvert { my ($i, $j) = cell(@_); for my $di (-2 .. 2) { for my $dj (-2 .. 2) { return 1 if defined $hi{ ($i + $di) . ',' . ($j + $dj) } } } 0 }

sub place { my ($rot, $X, $Y, $pas) = @_; my ($c, $s) = (cos($rot / $deg), sin($rot / $deg)); my @r;
    for (my $q = 0; $q < @B; $q += $pas) { my ($x, $y) = ($B[$q][0] - $cx, $B[$q][1] - $cy); push @r, [$x * $c - $y * $s + $X, $x * $s + $y * $c + $Y, $B[$q][2]] } \@r }
# f : relevement minimal de pente <= P (enveloppe sur la boucle), lisse sur W m, au-dessus du besoin
sub releve { my ($pts, $pas, $P) = @_; my $n = @$pts; my @need;
    for my $p (@$pts) { my $h = haut($p->[0], $p->[1]); return undef unless defined $h && couvert($p->[0], $p->[1]); push @need, $h + $o{marge} - $p->[2] }
    my $W = 200; my $lev = $P * $W / 4 + 0.5; my @f = map { $_ + $lev } @need;
    if ($P <= 0) { my $m = -9e9; $_ > $m and $m = $_ for @f; return [($m) x $n] }
    for (1 .. 2) { for my $i (0 .. 2 * $n - 1) { my $a = $i % $n; my $b = ($i - 1) % $n; my $v = $f[$b] - $P * $pas; $f[$a] = $v if $v > $f[$a] }   # deux tours : boucle
                   for (my $i = 2 * $n - 1; $i >= 0; $i--) { my $a = $i % $n; my $b = ($i + 1) % $n; my $v = $f[$b] - $P * $pas; $f[$a] = $v if $v > $f[$a] } }
    my $h = int($W / 2 / $pas); my @g;                                 # moyenne glissante (circulaire)
    for my $i (0 .. $n - 1) { my $s = 0; $s += $f[($i + $_) % $n] for -$h .. $h; $g[$i] = $s / (2 * $h + 1) }
    my $def = 0; for my $i (0 .. $n - 1) { my $d = $need[$i] - $g[$i]; $def = $d if $d > $def } [map { $_ + $def } @g] }

if ($o{chercher}) {
    my $pas = 50; my @R;
    my ($r0, $r1, $rp, $x0, $x1, $y0, $y1, $tp) = split /,/, ($o{zone} // "0,350,10,-14000,12000,-14000,12000,500");
    for (my $rot = $r0; $rot <= $r1; $rot += $rp) { for (my $X = $x0; $X <= $x1; $X += $tp) { for (my $Y = $y0; $Y <= $y1; $Y += $tp) {
        my $pts = place($rot, $X, $Y, $pas);
        my $ok = 1; for my $p (@$pts[map { $_ * 8 } 0 .. int($#$pts / 8)]) { $ok = 0, last unless couvert($p->[0], $p->[1]) } next unless $ok;
        my $fz = releve($pts, $pas, $o{corr}) or next; my ($hm, $hx) = (0, 0);
        for my $i (0 .. $#$pts) { my $h = $pts->[$i][2] + $fz->[$i] - haut($pts->[$i][0], $pts->[$i][1]); $hm += $h; $hx = $h if $h > $hx }
        push @R, [$hm / @$pts, $hx, $rot, $X, $Y] } } print STDERR "rot $rot\n" }
    @R = sort { $a->[0] <=> $b->[0] } @R;
    printf "hauteur moyenne %5.1f m, max %5.1f m : --rot %d --centre %d,%d\n", @$_ for @R[0 .. ($#R < 24 ? $#R : 24)];
    exit }

# --- placement, profil
my ($X, $Y) = split /,/, $o{centre}; my $pts = place($o{rot}, $X, $Y, 1);
my $fz = defined $o{dz} ? do { for (@$pts) { die "trace hors du terrain du jeu\n" unless couvert($_->[0], $_->[1]) } [($o{dz}) x @$pts] } : releve($pts, 1, $o{corr}) or die "trace hors du terrain du jeu (--rot $o{rot} --centre $o{centre})\n";
my @z = map { $pts->[$_][2] + $fz->[$_] } 0 .. $#$pts;
my $zg = 0; $zg += $z[$_] for $GA .. $GB; $zg /= $GB - $GA + 1;     # palier de la grille
my @z2 = @z; for my $q ($GA - $RAC .. $GB + $RAC) { my $w = $q < $GA ? ($q - $GA + $RAC) / $RAC : $q > $GB ? ($GB + $RAC - $q) / $RAC : 1; $w = $w * $w * (3 - 2 * $w); $z2[$q] = $z[$q] + $w * ($zg - $z[$q]) }
@z = @z2 unless $o{'sans-palier'};   # --sans-palier : profil exact aussi a la grille (placer.pl incline le groupe de la grille)
# controle : hauteur au-dessus du relief
my ($hmin, $hmax, $hmoy, $smin) = (9e9, 0, 0);
for my $q (0 .. $#z) { my $h = $z[$q] - haut($pts->[$q][0], $pts->[$q][1]); $hmoy += $h; ($hmin, $smin) = ($h, $q) if $h < $hmin; $hmax = $h if $h > $hmax } $hmoy /= @z;
my $nl = $LT + $EXT;
sub P { my $q = shift; $q % $LT }
open(my $out, '>', $sortie) or die "$sortie: $!\n";
printf $out "# axe.pl : Nordschleife (BeamNG ks_nord, aiRoad), tour de %.1f m, --rot %s --centre %s --marge %s --corr %s\n", $L, @o{qw(rot centre marge corr)};
printf $out "# hauteur au-dessus du relief : %.1f a %.1f m (moyenne %.1f), releve du profil %.1f a %.1f m ; palier de la grille %d-%d a z = %.2f\n",
    $hmin, $hmax, $hmoy, (sort { $a <=> $b } @$fz)[0, -1], $GA, $GB, $zg;
printf $out "# tour : s = 0 (portique, arrivee) a %d ; au-dela, le tour recommence (%d m de plus)\n", $LT, $EXT;
printf $out "# transformation : centre BeamNG %.4f %.4f rot %s centre %s dz %s\n", $cx, $cy, $o{rot}, $o{centre}, $o{dz} // "releve";
print $out "# s x y z cap pente devers courbure sol\n";
my @cap; for my $q (0 .. $nl) { my ($a, $b) = ($pts->[P($q - 2)], $pts->[P($q + 2)]); $cap[$q] = atan2($b->[1] - $a->[1], $b->[0] - $a->[0]) }
for my $q (0 .. $nl) { my $p = $pts->[P($q)]; my $pe = $z[P($q + 1)] - $z[P($q)];
    my $dc = $cap[$q + 1 <= $nl ? $q + 1 : $q] - $cap[$q - 1 >= 0 ? $q - 1 : $q]; $dc -= 2 * $PI while $dc > $PI; $dc += 2 * $PI while $dc < -$PI;
    printf $out "%d %.3f %.3f %.3f %.4f %.5f %.5f %.7f %.2f\n", $q, $p->[0], $p->[1], $z[P($q)], $cap[$q] * $deg, $pe, $DV[P($q)] // 0, $dc / (($q > 0 && $q < $nl) ? 2 : 1), bas($p->[0], $p->[1]) // 0 }
close $out;
printf "ecrit: %s (%d points, tour %.0f m) ; hauteur %.1f a %.1f m (moyenne %.1f, minimum en s = %d)\n", $sortie, $nl + 1, $L, $hmin, $hmax, $hmoy, $smin;
