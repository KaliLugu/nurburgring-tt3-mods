#!/usr/bin/perl
# Surfaces BeamNG empilees sous chaque pic trouve par pics.pl : materiau, altitude, pente. Dit si le pic vient d'un
# faux sol (tablier de pont, toit, portique, voile, haut de mur) ou du relief BeamNG lui-meme (talus, crete).
#   mat_pics.pl PICS.txt TRACE.txt DMAX OBJ...
# PICS.txt : sortie de pics.pl ; seuls les pics a moins de DMAX m de l'axe comptent. OBJ : maillages BeamNG (repere
# du niveau), par exemple ceux de l'etape 0 de construire.sh, ou tous (cdae.pl obj sans --mat).
# Placement lu dans l'en-tete de TRACE.txt. Sortie : une ligne par pic, surfaces de la plus basse a la plus haute,
# "materiau z" et "(nz ...)" pour une face raide (|nz| < 0,5 : mur).
# Exemple (nurburgring v19, pont de la T13) : "_8_-_Default 405.2 ; bridges 412.7 ; asph_shad 413.0" : le bitume du
# pont etait pris pour le sol, 8 m au-dessus du vrai.
use strict; use warnings;
my ($fp, $ftr, $DMAX, @fo) = @ARGV; die "usage: $0 PICS.txt TRACE.txt DMAX OBJ...\n" unless @fo;
sub transfo { my $f = shift; open(my $h, '<', $f) or die "$f: $!\n";
    while (<$h>) { return ($1, $2, $3, split(/,/, $4), $5) if /^# transformation : centre BeamNG (\S+) (\S+) rot (\S+) centre (\S+) dz (\S+)/; last unless /^#/ }
    die "$f: transformation absente de l'en-tete\n" }
my ($bcx, $bcy, $rot, $cx, $cy) = transfo($ftr); my $PI = atan2(1, 1) * 4; my ($c, $s) = (cos($rot * $PI / 180), sin($rot * $PI / 180));
sub vers_bng { my ($x, $y) = @_; my ($u, $v) = ($x - $cx, $y - $cy); ($u * $c + $v * $s + $bcx, -$u * $s + $v * $c + $bcy) }
my @P; open(my $p, '<', $fp) or die "$fp: $!\n"; while (<$p>) { my @v = split; next unless @v == 8 && $v[0] =~ /^\d+$/ && $v[1] < $DMAX; push @P, [vers_bng($v[5], $v[6]), @v[0 .. 4]] } close $p;
my %B; for my $k (0 .. $#P) { push @{ $B{ int(($P[$k][0] + 1e4) / 50) . ',' . int(($P[$k][1] + 1e4) / 50) } }, $k }
my @hits;
for my $fo (@fo) { my (@v, $m); open(my $h, '<', $fo) or die "$fo: $!\n";
    while (<$h>) { if (/^v (\S+) (\S+) (\S+)/) { push @v, [$1, $2, $3]; next } if (/^usemtl (.*)/) { $m = $1; next }
        next unless /^f (\d+)\S* (\d+)\S* (\d+)/; my @q = @v[$1 - 1, $2 - 1, $3 - 1];
        my ($xa, $xb, $ya, $yb) = (9e9, -9e9, 9e9, -9e9); for (@q) { $xa = $_->[0] if $_->[0] < $xa; $xb = $_->[0] if $_->[0] > $xb; $ya = $_->[1] if $_->[1] < $ya; $yb = $_->[1] if $_->[1] > $yb }
        my @k; for my $a (int(($xa + 1e4) / 50) .. int(($xb + 1e4) / 50)) { for my $b (int(($ya + 1e4) / 50) .. int(($yb + 1e4) / 50)) { push @k, @{ $B{"$a,$b"} || [] } } } next unless @k;
        my $den = ($q[1][1] - $q[2][1]) * ($q[0][0] - $q[2][0]) + ($q[2][0] - $q[1][0]) * ($q[0][1] - $q[2][1]); next if abs($den) < 1e-9;
        my ($ux, $uy, $uz) = map { $q[1][$_] - $q[0][$_] } 0 .. 2; my ($wx, $wy, $wz) = map { $q[2][$_] - $q[0][$_] } 0 .. 2;
        my $nzz = ($ux * $wy - $uy * $wx) / (sqrt(($uy * $wz - $uz * $wy)**2 + ($uz * $wx - $ux * $wz)**2 + ($ux * $wy - $uy * $wx)**2) || 1);
        for my $k (@k) { my ($x, $y) = @{ $P[$k] }[0, 1]; next if $x < $xa - 1 || $x > $xb + 1 || $y < $ya - 1 || $y > $yb + 1;
            my $a = (($q[1][1] - $q[2][1]) * ($x - $q[2][0]) + ($q[2][0] - $q[1][0]) * ($y - $q[2][1])) / $den;
            my $b = (($q[2][1] - $q[0][1]) * ($x - $q[2][0]) + ($q[0][0] - $q[2][0]) * ($y - $q[2][1])) / $den; my $c3 = 1 - $a - $b;
            next if $a < -1e-6 || $b < -1e-6 || $c3 < -1e-6; push @{ $hits[$k] }, [$m, $a * $q[0][2] + $b * $q[1][2] + $c3 * $q[2][2], $nzz] } }
    close $h }
for my $k (sort { $P[$a][3] <=> $P[$b][3] } 0 .. $#P) { my ($x, $y, $s, $d, $n, $pic, $hr) = @{ $P[$k] };
    printf "s %5d dist %5.1f pic %5.2f (bng %.0f %.0f) : %s\n", $s, $d, $pic, $x, $y,
        join(' ; ', map { sprintf '%s %.1f%s', $_->[0], $_->[1], abs($_->[2]) < 0.5 ? sprintf('(nz %.2f)', $_->[2]) : '' } sort { $a->[1] <=> $b->[1] } @{ $hits[$k] || [] }) }
