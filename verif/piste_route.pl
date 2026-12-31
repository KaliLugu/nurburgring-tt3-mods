#!/usr/bin/perl
# Relief des tuiles du mod au-dessus de la chaussee affichee, sur la piste seulement : points dans la largeur du sol
# en boites (largeur.pl, regle de placer.pl) et a 1,5 m au plus du profil de la route (exclut les routes du dessous).
#   piste_route.pl DOSSIER_MOD CHAUSSEE.obj TRACE.txt LARGEUR.txt
# CHAUSSEE.obj : bitume et vibreurs BeamNG, repere du niveau, comme a l'etape 2 de construire.sh :
#   perl tools/cdae.pl obj ks_nord.cdae chaussee.obj --decalage -414.45,533.453,300 --mat '^(asph_shad|asph_shad_dark|curbs)$'
# Placement lu dans l'en-tete de TRACE.txt ; chaussee affichee 5 cm au-dessus de la surface BeamNG (--z 0.05).
# Relief evalue a trois pas : P1 = carte de 2 m, P2 et P4 = morceaux de 4 et 8 m (vus de loin, echantillons de la
# carte). Sortie : part des points ou le relief depasse la chaussee (et de plus de 10 cm), centiles de l'ecart,
# troncons de 100 m les plus touches.
# Reperes (nurburgring) : v19, P1 0,17 % a plus de 10 cm, P4 7 % ; v20, P1 aucun, P4 2,3 % ; ecart median -0,38 m.
use strict; use warnings; use POSIX qw(floor);
my ($mod, $fo, $ftr, $fl) = @ARGV; die "usage: $0 DOSSIER_MOD CHAUSSEE.obj TRACE.txt LARGEUR.txt\n" unless $fl; my $N = 1025;
sub transfo { my $f = shift; open(my $h, '<', $f) or die "$f: $!\n";
    while (<$h>) { return ($1, $2, $3, split(/,/, $4), $5) if /^# transformation : centre BeamNG (\S+) (\S+) rot (\S+) centre (\S+) dz (\S+)/; last unless /^#/ }
    die "$f: transformation absente de l'en-tete\n" }
my ($bcx, $bcy, $rot, $cx, $cy, $dz) = transfo($ftr); my $PI = atan2(1, 1) * 4; my ($c, $s) = (cos($rot * $PI / 180), sin($rot * $PI / 180));
sub vers_jeu { my ($x, $y) = @_; my ($u, $v) = ($x - $bcx, $y - $bcy); ($u * $c - $v * $s + $cx, $u * $s + $v * $c + $cy) }
my %T; for my $f (glob("$mod/WIN32/LEVELS/IOM_SNAEFELL/TILE_X*/TILE_*/IOM_SNAEFELL.PWS")) { my ($X, $Y) = $f =~ /TILE_X(\d+)_Y(\d+)/;
    open(my $h, '<:raw', $f) or die "$f: $!\n"; read($h, my $hd, 0x20); my (undef, undef, @o) = unpack('v V V6', $hd); seek($h, $o[2], 0); read($h, my $d, $N * $N * 4); close $h;
    $T{"$X,$Y"} = [($X - 16) * 1024, ($Y - 16) * 1024, [unpack('f<*', $d)]] }
die "$mod : aucune tuile\n" unless %T;
sub alt { my ($x, $y, $P) = @_; for my $t (values %T) { next unless $x >= $t->[0] && $x < $t->[0] + 2048 && $y >= $t->[1] && $y < $t->[1] + 2048;
    my ($u, $v) = (($x - $t->[0]) / 2 / $P, ($y - $t->[1]) / 2 / $P); my ($i, $j) = (floor($u), floor($v)); my $M = ($N - 1) / $P; return if $i < 0 || $j < 0 || $i >= $M || $j >= $M;
    my ($fx, $fy) = ($u - $i, $v - $j); my $H = $t->[2]; my @z = map { $H->[($j + $_->[1]) * $P * $N + ($i + $_->[0]) * $P] } [0, 0], [1, 0], [0, 1], [1, 1];
    # deux decoupages possibles du carre en triangles : on garde le plus haut (pire cas)
    my $d1 = $fx + $fy <= 1 ? $z[0] + $fx * ($z[1] - $z[0]) + $fy * ($z[2] - $z[0]) : $z[3] + (1 - $fx) * ($z[2] - $z[3]) + (1 - $fy) * ($z[1] - $z[3]);
    my $d2 = $fx >= $fy ? $z[0] + $fx * ($z[1] - $z[0]) + $fy * ($z[3] - $z[1]) : $z[0] + $fy * ($z[2] - $z[0]) + $fx * ($z[3] - $z[2]);
    return $d1 > $d2 ? $d1 : $d2 } undef }
my (@A, $LT); open(my $t, '<', $ftr) or die "$ftr: $!\n"; while (<$t>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $A[$v[0]] = [@v[1 .. 6]] } close $t;
die "$ftr: longueur du tour absente\n" unless $LT;
my (@LG, @LD); open(my $l, '<', $fl) or die "$fl: $!\n"; while (<$l>) { my ($s, $g, $d) = split; $LG[$s] = $g eq '-' ? 0 : $g; $LD[$s] = $d eq '-' ? 0 : $d } close $l;
my %H; for my $k (0 .. $LT - 1) { push @{ $H{ int(($A[$k][0] + 1e5) / 20) . ',' . int(($A[$k][1] + 1e5) / 20) } }, $k }
my (@v, $m, %st, %pire, @ecart); open(my $h, '<', $fo) or die "$fo: $!\n";
while (<$h>) { if (/^v (\S+) (\S+) (\S+)/) { push @v, [$1, $2, $3]; next } if (/^usemtl (.*)/) { $m = $1; next } next unless /^f (\d+)\S* (\d+)\S* (\d+)/;
    my @q = @v[$1 - 1, $2 - 1, $3 - 1]; for my $p (@q, [map { ($q[0][$_] + $q[1][$_] + $q[2][$_]) / 3 } 0 .. 2]) {
        my ($x, $y) = vers_jeu($p->[0], $p->[1]); my $zr = $p->[2] + $dz + 0.05;
        my ($b, $bk) = (9e18, -1); my ($a, $cc) = (int(($x + 1e5) / 20), int(($y + 1e5) / 20));
        for my $i ($a - 1 .. $a + 1) { for my $j ($cc - 1 .. $cc + 1) { for my $k (@{ $H{"$i,$j"} || [] }) { my $e = ($A[$k][0] - $x)**2 + ($A[$k][1] - $y)**2; ($b, $bk) = ($e, $k) if $e < $b } } }
        next if $bk < 0; my ($ax, $ay, $az, $cap, $pe, $de) = @{ $A[$bk] }; my $cr = $cap * $PI / 180;
        my $u = ($x - $ax) * cos($cr) + ($y - $ay) * sin($cr); my $r = ($x - $ax) * sin($cr) - ($y - $ay) * cos($cr);
        my ($g, $d) = (4.75, 4.75); for my $q2 ($bk - 2 .. $bk + 2) { my $w = $q2 % $LT; $g = $LG[$w] if $LG[$w] > $g; $d = $LD[$w] if $LD[$w] > $d } ($g, $d) = map { $_ > 8 ? 8 : $_ + 0.3 } $g, $d;
        next if $r < -$g || $r > $d || abs($p->[2] + $dz - ($az + $u * $pe + $r * $de)) > 1.5;
        for my $P (1, 2, 4) { my $za = alt($x, $y, $P); next unless defined $za; my $e = $za - $zr; my $S = $st{"P$P"} //= {}; $S->{n}++; $S->{au}++ if $e > 0; $S->{au10}++ if $e > 0.1;
            if ($P == 1) { push @ecart, $e; if ($e > 0.1) { my $kk = int($bk / 100) * 100; $pire{$kk}[0]++; $pire{$kk}[1] = $e if !defined $pire{$kk}[1] || $e > $pire{$kk}[1] } } } } }
close $h;
print "piste (largeur des boites, profil de la route a 1,5 m) : relief au-dessus de la chaussee affichee\n";
printf "  %s : %d points, %.2f %% au-dessus, %.3f %% a plus de 10 cm\n", $_, $st{$_}{n}, 100 * ($st{$_}{au} // 0) / $st{$_}{n}, 100 * ($st{$_}{au10} // 0) / $st{$_}{n} for sort keys %st;
@ecart = sort { $a <=> $b } @ecart; my $n = @ecart; printf "  P1 relief - chaussee : centiles 1 %.2f, 10 %.2f, 50 %.2f, 90 %.2f, 99 %.2f m\n", map { $ecart[int($_ * ($n - 1))] } 0.01, 0.1, 0.5, 0.9, 0.99;
printf "  troncon %5d : %3d points > 10 cm, pire %.2f m\n", $_, @{ $pire{$_} } for sort { $pire{$b}[0] <=> $pire{$a}[0] } keys %pire;
