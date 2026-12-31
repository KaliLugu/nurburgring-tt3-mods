#!/usr/bin/perl
# Grille d'altitude du sol BeamNG (coordonnees du niveau), a partir d'exports OBJ de tools/cdae.pl.
#
#   sol_bng.pl SORTIE.grille X0,Y0,X1,Y1 PAS ROUTE.obj TERRAIN.obj [TERRAIN2.obj...] [--ponts FICHIER]
#
# Trois couches, par ordre de priorite :
#   1. route : maillage de collision (ks_nord_colroad) ;
#   2. sol fin : bas-cotes, bitume, gravier, sable, parkings, sols des zones de public ;
#   3. terrain lointain top2.
# Dans chaque couche, la surface la plus basse. Faces raides ecartees (pente > 60 degres : murs, parois,
# bords des tabliers). Toit ou tablier pose sur le sol fin ou le terrain lointain (toits des stands du GP, 9 m) :
# quand une surface d'une couche moins prioritaire passe plus de PONT m (2) en dessous, c'est elle qui est prise ;
# pas sous la route (couche 1) : la ou la piste passe au-dessus d'un chemin, le sol reste a la piste. --ponts :
# ecrit ces cases (i j couche_prioritaire couche_prise ecart).
# Tablier d'une route qui passe au-dessus de la piste : bitume (asph_shad, asph_shad_dark) seul dans sa case, plus
# de TABLIER m (3) au-dessus de la collision de la piste a moins de 12 m : ecarte (case bouchee ensuite par
# terrain.pl). Pont de 6,8 km : bandes de bitume 5 m au-dessus des bas-cotes, sans sol dessous dans BeamNG.
# v1 (jusqu'a la v19 du mod) : surface la plus haute des couches 2 et 3, faces raides comprises ; les tabliers
# des ponts, les sommets du haut des murs de la collision et les voiles faisaient des pointes de 2 a 13 m.
# Sortie : en-tete texte "grille X0 Y0 PAS NX NY\n", puis NX*NY flottants f32 (ligne 0 = Y0, sud),
# NaN hors de toute surface, puis NX*NY octets : couche (0 = rien, 1, 2, 3).
use strict; use warnings;
my $fponts; @ARGV = grep { if (/^--ponts$/) { $fponts = ''; 0 } elsif (defined $fponts && $fponts eq '') { $fponts = $_; 0 } else { 1 } } @ARGV;
my ($out, $zone, $pas, $froute, @fterr) = @ARGV; die "usage: $0 SORTIE X0,Y0,X1,Y1 PAS ROUTE.obj TERRAIN.obj [TERRAIN2.obj...] [--ponts FICHIER]\n" unless @fterr;
my $NZMIN = 0.5; my $PONT = 2.0; my $TABLIER = 3.0; my $RT = 6;   # RT : rayon de recherche de la piste, en cases
my ($X0, $Y0, $X1, $Y1) = split /,/, $zone; my $NX = int(($X1 - $X0) / $pas) + 1; my $NY = int(($Y1 - $Y0) / $pas) + 1;
my (@Z, @set); for my $l (0 .. 3) { $Z[$l] = pack('f<', 0) x ($NX * $NY); $set[$l] = "\0" x ($NX * $NY) }
my $nraide = 0;
sub put { my ($l, $i, $z) = @_;
    if (ord substr($set[$l], $i, 1)) { return if $z >= unpack('f<', substr($Z[$l], 4 * $i, 4)) }
    substr($Z[$l], 4 * $i, 4) = pack('f<', $z); substr($set[$l], $i, 1) = "\1" }
sub tri { my ($l, @t) = @_;                                           # @t : 3 x [x y z]
    my ($ux, $uy, $uz) = map { $t[1][$_] - $t[0][$_] } 0 .. 2; my ($wx, $wy, $wz) = map { $t[2][$_] - $t[0][$_] } 0 .. 2;
    my $nz = $ux * $wy - $uy * $wx; my $nn = sqrt(($uy * $wz - $uz * $wy)**2 + ($uz * $wx - $ux * $wz)**2 + $nz**2);
    if ($nn < 1e-12 || abs($nz) < $NZMIN * $nn) { $nraide++; return }
    my ($xa, $xb, $ya, $yb) = (9e9, -9e9, 9e9, -9e9);
    for (@t) { $xa = $_->[0] if $_->[0] < $xa; $xb = $_->[0] if $_->[0] > $xb; $ya = $_->[1] if $_->[1] < $ya; $yb = $_->[1] if $_->[1] > $yb }
    my ($ia, $ib, $ja, $jb) = (int(($xa - $X0) / $pas + 0.5), int(($xb - $X0) / $pas + 0.5), int(($ya - $Y0) / $pas + 0.5), int(($yb - $Y0) / $pas + 0.5));
    return if $ib < 0 || $jb < 0 || $ia >= $NX || $ja >= $NY;
    my $den = ($t[1][1] - $t[2][1]) * ($t[0][0] - $t[2][0]) + ($t[2][0] - $t[1][0]) * ($t[0][1] - $t[2][1]); return if abs($den) < 1e-9;
    if ($ia == $ib && $ja == $jb || $ib - $ia + $jb - $ja <= 1) {      # petit triangle : ses sommets suffisent (pas de trou)
        for (@t) { my ($i, $j) = (int(($_->[0] - $X0) / $pas + 0.5), int(($_->[1] - $Y0) / $pas + 0.5)); next if $i < 0 || $j < 0 || $i >= $NX || $j >= $NY; put($l, $j * $NX + $i, $_->[2]) } return }
    $ia = 0 if $ia < 0; $ja = 0 if $ja < 0; $ib = $NX - 1 if $ib >= $NX; $jb = $NY - 1 if $jb >= $NY;
    for my $j ($ja .. $jb) { my $y = $Y0 + $j * $pas; for my $i ($ia .. $ib) { my $x = $X0 + $i * $pas;
        my $a = (($t[1][1] - $t[2][1]) * ($x - $t[2][0]) + ($t[2][0] - $t[1][0]) * ($y - $t[2][1])) / $den;
        my $b = (($t[2][1] - $t[0][1]) * ($x - $t[2][0]) + ($t[0][0] - $t[2][0]) * ($y - $t[2][1])) / $den; my $c = 1 - $a - $b;
        next if $a < -1e-6 || $b < -1e-6 || $c < -1e-6; put($l, $j * $NX + $i, $a * $t[0][2] + $b * $t[1][2] + $c * $t[2][2]) } } }
sub lire { my ($f, $choix, $bitume) = @_; my (@v, $m); my $n = 0; open(my $h, '<', $f) or die "$f: $!\n";   # bitume : aussi en couche 3 (index)
    while (<$h>) { if (/^v (\S+) (\S+) (\S+)/) { push @v, [$1, $2, $3] } elsif (/^usemtl (.*)/) { $m = $1 }
        elsif (/^f (\d+)\S* (\d+)\S* (\d+)/) { my @t = @v[$1 - 1, $2 - 1, $3 - 1]; tri($choix->($m), @t); tri(3, @t) if $bitume && $m =~ /^asph_shad(_dark)?$/; $n++ } } close $h; $n }
my $ntab = 0;
sub tablier { my ($k, $h) = @_; return 0 unless ord substr($set[3], $k, 1) && abs(unpack('f<', substr($Z[3], 4 * $k, 4)) - $h) < 0.01;
    my ($i, $j) = ($k % $NX, int($k / $NX)); my $zp;
    for my $b ($j - $RT .. $j + $RT) { next if $b < 0 || $b >= $NY; for my $a ($i - $RT .. $i + $RT) { next if $a < 0 || $a >= $NX; my $kk = $b * $NX + $a;
        next unless ord substr($set[0], $kk, 1); my $z0 = unpack('f<', substr($Z[0], 4 * $kk, 4)); $zp = $z0 if !defined $zp || $z0 < $zp } }
    return 0 unless defined $zp && $h - $zp > $TABLIER; $ntab++; 1 }
my $n1 = lire($froute, sub { 0 });
my $n2 = 0; $n2 += lire($_, sub { $_[0] eq "top2" ? 2 : 1 }, 1) for @fterr;
my ($o, $c) = ('', ''); my @cnt = (0) x 4; my $nan = pack('f<', 9**9**9 / 9**9**9); my %np; my $ph;
if (defined $fponts) { open($ph, '>', $fponts) or die "$fponts: $!\n" }
for my $k (0 .. $NX * $NY - 1) { my ($l, $z, $lb, $zb) = (-1);
    for my $q (0 .. 2) { next unless ord substr($set[$q], $k, 1); my $h = unpack('f<', substr($Z[$q], 4 * $k, 4));
        next if $q == 1 && tablier($k, $h);
        ($l, $z) = ($q, $h) if $l < 0; ($lb, $zb) = ($q, $h) if !defined $zb || $h < $zb }
    if ($l > 0 && $z - $zb > $PONT) { $np{"$l>$lb"}++; printf $ph "%d %d %d %d %.2f\n", $k % $NX, int($k / $NX), $l + 1, $lb + 1, $z - $zb if $ph; ($l, $z) = ($lb, $zb) }
    $o .= $l < 0 ? $nan : pack('f<', $z); $c .= chr($l + 1); $cnt[$l + 1]++ }
close $ph if $ph;
open(my $fh, '>:raw', $out) or die "$out: $!\n"; print $fh "grille $X0 $Y0 $pas $NX $NY\n", $o, $c; close $fh;
printf "ecrit: %s (%d x %d cases de %g m ; route %d, sol fin %d, terrain %d, vides %d ; %d + %d triangles, %d raides ecartes)\n", $out, $NX, $NY, $pas, @cnt[1, 2, 3, 0], $n1, $n2, $nraide;
printf "  tabliers au-dessus de la piste : %d cases ecartees\n", $ntab;
printf "  sous un pont (surface prise plus bas, couche prioritaire > couche prise) : %s\n", join(', ', map { my ($a, $b) = split />/; ($a + 1) . '>' . ($b + 1) . " : $np{$_}" } sort keys %np) || 'aucune';
