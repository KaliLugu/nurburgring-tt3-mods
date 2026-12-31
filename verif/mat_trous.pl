#!/usr/bin/perl
# Materiaux BeamNG au-dessus des cases vides de la grille du sol : sert a completer la liste des sols de
# construire.sh (etape 0). Tout se fait dans le repere du niveau BeamNG.
#   mat_trous.pl GRILLE TROUS.txt TOUT.obj DMAX
# TROUS.txt : sortie de trous.pl ("i j distance s") ; seules les cases a moins de DMAX m de l'axe comptent.
# TOUT.obj : tous les maillages du modele, comme construire.sh mais sans --mat :
#   perl tools/cdae.pl obj ks_nord.cdae tout.obj --decalage -414.45,533.453,300
# Sortie, par materiau : cases couvertes, nombre d'impacts (surfaces empilees), z min et max, |nz| median (proche de
# 1 = sol a plat ; faible = mur ; un materiau qui couvre beaucoup de cases a plat est un sol oublie).
# Pour ecarter un faux sol (structure, voile, toit), comparer son z a celui des cases voisines.
use strict; use warnings;
my ($fg, $ft, $fo, $DMAX) = @ARGV; die "usage: $0 GRILLE TROUS.txt TOUT.obj DMAX\n" unless defined $DMAX;
open(my $g, '<:raw', $fg) or die "$fg: $!\n"; my $hd = <$g>; close $g; my (undef, $gx, $gy, $gp, $nx, $ny) = split ' ', $hd;
my %T; open(my $t, '<', $ft) or die "$ft: $!\n"; while (<$t>) { my ($i, $j, $d, $s) = split; $T{"$i,$j"} = $s if $d < $DMAX } close $t;
printf "%d cases vides a moins de %d m\n", scalar keys %T, $DMAX;
my (@v, $m, %cnt, %z, %nz, %vu); open(my $h, '<', $fo) or die "$fo: $!\n";
while (<$h>) { if (/^v (\S+) (\S+) (\S+)/) { push @v, [$1, $2, $3]; next } if (/^usemtl (.*)/) { $m = $1; next }
    next unless /^f (\d+)\S* (\d+)\S* (\d+)/; my @p = @v[$1 - 1, $2 - 1, $3 - 1];
    my ($xa, $xb, $ya, $yb) = (9e9, -9e9, 9e9, -9e9); for (@p) { $xa = $_->[0] if $_->[0] < $xa; $xb = $_->[0] if $_->[0] > $xb; $ya = $_->[1] if $_->[1] < $ya; $yb = $_->[1] if $_->[1] > $yb }
    my ($ia, $ib, $ja, $jb) = (int(($xa - $gx) / $gp + 0.5), int(($xb - $gx) / $gp + 0.5), int(($ya - $gy) / $gp + 0.5), int(($yb - $gy) / $gp + 0.5));
    next if $ib - $ia > 400 || $jb - $ja > 400;
    my @c; for my $i ($ia .. $ib) { for my $j ($ja .. $jb) { push @c, [$i, $j] if exists $T{"$i,$j"} } } next unless @c;
    my ($ux, $uy, $uz) = map { $p[1][$_] - $p[0][$_] } 0 .. 2; my ($wx, $wy, $wz) = map { $p[2][$_] - $p[0][$_] } 0 .. 2;
    my ($nx_, $ny_, $nz_) = ($uy * $wz - $uz * $wy, $uz * $wx - $ux * $wz, $ux * $wy - $uy * $wx); my $ln = sqrt($nx_**2 + $ny_**2 + $nz_**2) || 1; my $n = $nz_ / $ln;
    my $den = ($p[1][1] - $p[2][1]) * ($p[0][0] - $p[2][0]) + ($p[2][0] - $p[1][0]) * ($p[0][1] - $p[2][1]);
    for my $cc (@c) { my ($x, $y) = ($gx + $cc->[0] * $gp, $gy + $cc->[1] * $gp); my $zz;
        if (abs($den) < 1e-9) { next } my $a = (($p[1][1] - $p[2][1]) * ($x - $p[2][0]) + ($p[2][0] - $p[1][0]) * ($y - $p[2][1])) / $den;
        my $b = (($p[2][1] - $p[0][1]) * ($x - $p[2][0]) + ($p[0][0] - $p[2][0]) * ($y - $p[2][1])) / $den; my $c3 = 1 - $a - $b;
        next if $a < -1e-6 || $b < -1e-6 || $c3 < -1e-6; $zz = $a * $p[0][2] + $b * $p[1][2] + $c3 * $p[2][2];
        my $k = "$cc->[0],$cc->[1]"; $cnt{$m}++ unless $vu{"$m;$k"}++; push @{ $z{$m} }, $zz; push @{ $nz{$m} }, $n } }
close $h;
for my $mm (sort { $cnt{$b} <=> $cnt{$a} } keys %cnt) { my @zs = sort { $a <=> $b } @{ $z{$mm} }; my @ns = sort { $a <=> $b } map { abs } @{ $nz{$mm} };
    printf "%-28s %6d cases, %7d impacts, z %.1f .. %.1f, |nz| median %.2f\n", $mm, $cnt{$mm}, scalar @zs, $zs[0], $zs[-1], $ns[@ns / 2] }
