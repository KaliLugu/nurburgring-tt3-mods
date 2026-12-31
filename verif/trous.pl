#!/usr/bin/perl
# Cases vides de la grille du sol BeamNG (sol_bng.pl) selon la distance a l'axe ; ecrit celles a moins de DMAX m.
#   trous.pl GRILLE TRACE.txt DMAX SORTIE.txt
# Placement lu dans l'en-tete de TRACE.txt. SORTIE : une ligne par case vide, "i j distance s" (i, j : case de la
# grille ; s : point de l'axe le plus proche, pas de 4 m). Suite : mat_trous.pl dit quels materiaux BeamNG couvrent
# ces cases (sols oublies dans la liste de construire.sh). Repere (nurburgring v19) : 11 444 cases vides, dont 233 a
# moins de 15 m de l'axe ; trou de Brunnchen 150 x 200 m.
use strict; use warnings;
my ($fg, $ftr, $DMAX, $fout) = @ARGV; die "usage: $0 GRILLE TRACE.txt DMAX SORTIE.txt\n" unless $fout;
sub transfo { my $f = shift; open(my $h, '<', $f) or die "$f: $!\n";
    while (<$h>) { return ($1, $2, $3, split(/,/, $4), $5) if /^# transformation : centre BeamNG (\S+) (\S+) rot (\S+) centre (\S+) dz (\S+)/; last unless /^#/ }
    die "$f: transformation absente de l'en-tete\n" }
my ($bcx, $bcy, $rot, $cx, $cy) = transfo($ftr); my $PI = atan2(1, 1) * 4; my ($c, $s) = (cos($rot * $PI / 180), sin($rot * $PI / 180));
sub vers_bng { my ($x, $y) = @_; my ($u, $v) = ($x - $cx, $y - $cy); ($u * $c + $v * $s + $bcx, -$u * $s + $v * $c + $bcy) }
open(my $g, '<:raw', $fg) or die "$fg: $!\n"; my $hd = <$g>; my (undef, $gx, $gy, $gp, $nx, $ny) = split ' ', $hd; my $G; { local $/; $G = <$g> } close $g;
my $L = substr($G, 4 * $nx * $ny);
my @A; open(my $t, '<', $ftr) or die "$ftr: $!\n"; while (<$t>) { next if /^#/; my @v = split; next if $v[0] % 4; my ($bx, $by) = vers_bng(@v[1, 2]); push @A, [$bx, $by, $v[0]] } close $t;
my $B = 40; my %H; for my $k (0 .. $#A) { push @{ $H{ int(($A[$k][0] - $gx) / $B) . ',' . int(($A[$k][1] - $gy) / $B) } }, $k }
my $nb = int($DMAX / $B) + 1; my %cl; my $tot = 0; open(my $o, '>', $fout) or die "$fout: $!\n";
for my $j (0 .. $ny - 1) { my $row = substr($L, $j * $nx, $nx); next unless $row =~ /\0/; my $by = $gy + $j * $gp; my $bj = int(($by - $gy) / $B);
    while ($row =~ /\0/g) { my $i = pos($row) - 1; my $bx = $gx + $i * $gp; my $bi = int(($bx - $gx) / $B); $tot++;
        my ($d, $ks) = (9e18, -1); for my $p ($bi - $nb .. $bi + $nb) { for my $q ($bj - $nb .. $bj + $nb) { for my $k (@{ $H{"$p,$q"} || [] }) { my $e = ($A[$k][0] - $bx)**2 + ($A[$k][1] - $by)**2; ($d, $ks) = ($e, $k) if $e < $d } } }
        $d = sqrt $d; next if $d > $DMAX; my $cls = $d < 15 ? 'a <15' : $d < 40 ? 'b <40' : $d < 100 ? 'c <100' : $d < 200 ? 'd <200' : $d < 400 ? 'e <400' : 'f <900'; $cl{$cls}++;
        printf $o "%d %d %.1f %d\n", $i, $j, $d, $A[$ks][2] } }
close $o;
printf "cases vides : %d sur %d\n", $tot, $nx * $ny; printf "  %-7s %8d cases (%.3f km2)\n", $_, $cl{$_}, $cl{$_} * $gp * $gp / 1e6 for sort keys %cl;
