#!/usr/bin/perl
# Boites de collision des barrieres BeamNG (glissieres, murs, separateurs, grillages), le long de leur face
# cote piste. Appele par construire.sh :
#   barrieres.pl BARRIERES.obj TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.murs
# BARRIERES.obj : maillages des barrieres (tools/cdae.pl obj, repere du niveau BeamNG) ; transformation comme
# tools/obj2p3d.pl --transfo. Sortie : une boite par ligne, "x y z rx ry rz longueur epaisseur hauteur"
# (centre, rotations PLM en degres : rz = cap de la boite, ry = pente).
#
# Methode : les sommets des barrieres (et des points tous les 0,5 m sur les aretes longues) sont rapportes a
# l'axe (abscisse s, ecart r a droite, hauteur h au-dessus de la chaussee prolongee par le devers). On garde
# 3,5 m < |r| < 25 m et -1 < h < 2,5 m (pas les ponts, pas les barrieres d'une autre route en contrebas) ; par
# pas de 1 m et par cote, la barriere la plus proche de l'axe. Les suites continues (trou de 3 m au plus, saut
# de 1 m au plus) deviennent des boites droites de 12 m au plus, a 8 cm au plus de la face relevee.
use strict; use warnings;
my ($fobj, $ftr, $tf, $fout) = @ARGV; die "usage: $0 BARRIERES.obj TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.murs\n" unless $fout;
my $PI = atan2(1, 1) * 4; my $deg = 180 / $PI;
my ($BX, $BY, $ROT, $CX, $CY, $DZ) = split /,/, $tf; my ($rc, $rs) = (cos($ROT / $deg), sin($ROT / $deg));
my ($RMIN, $RMAX, $HMIN, $HMAX) = (3.5, 25, -1, 2.5);
my ($EP, $HT, $LMAX, $TOL) = (0.4, 1.6, 12, 0.08);   # boite : epaisseur, hauteur (de -0,6 a +1 m), longueur max, ecart de corde

# --- axe (pas de 1 m)
my (@A, $LT); open(my $th, '<', $ftr) or die "$ftr: $!\n";
while (<$th>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $A[$v[0]] = [@v[1 .. 6]] } close $th;   # x y z cap pente devers
die "$ftr: tour inconnu\n" unless $LT;
my %H; my $CS = 20; for my $s (0 .. $LT - 1) { push @{ $H{ int($A[$s][0] / $CS) . ',' . int($A[$s][1] / $CS) } }, $s }
sub proj { my ($x, $y) = @_; my ($bs, $bd) = (-1, 9e9); my ($i, $j) = (int($x / $CS), int($y / $CS));
    for my $di (-2 .. 2) { for my $dj (-2 .. 2) { for my $s (@{ $H{ ($i + $di) . ',' . ($j + $dj) } || [] }) {
        my $d = ($A[$s][0] - $x)**2 + ($A[$s][1] - $y)**2; ($bs, $bd) = ($s, $d) if $d < $bd } } }
    return if $bs < 0; my ($ax, $ay, $az, $c, $pe, $e) = @{ $A[$bs] }; my ($cc, $sc) = (cos($c / $deg), sin($c / $deg));
    my $u = ($x - $ax) * $cc + ($y - $ay) * $sc; my $r = ($x - $ax) * $sc - ($y - $ay) * $cc;     # r : a droite
    ($bs + $u, $r, $az + $u * $pe + $r * $e) }

# --- points des barrieres
my (@V, %best); my ($np, $nk) = (0, 0);
sub point { my ($x, $y, $z) = @_; $np++; my ($s, $r, $zr) = proj($x, $y) or return; return if $s < 0 || $s >= $LT;
    my $h = $z - $zr; return if abs($r) < $RMIN || abs($r) > $RMAX || $h < $HMIN || $h > $HMAX; $nk++;
    my $k = int($s) . ($r < 0 ? 'G' : 'D'); $best{$k} = abs($r) if !defined $best{$k} || abs($r) < $best{$k} }
open(my $ob, '<', $fobj) or die "$fobj: $!\n";
while (<$ob>) {
    if (/^v (\S+) (\S+) (\S+)/) { my ($x, $y) = ($1 - $BX, $2 - $BY); push @V, [$x * $rc - $y * $rs + $CX, $x * $rs + $y * $rc + $CY, $3 + $DZ] }
    elsif (/^f (\d+)\S* (\d+)\S* (\d+)/) { my @p = @V[$1 - 1, $2 - 1, $3 - 1];
        for my $i (0 .. 2) { my ($a, $b) = @p[$i, ($i + 1) % 3]; my $l = sqrt(($a->[0] - $b->[0])**2 + ($a->[1] - $b->[1])**2); my $n = int($l / 0.5) + 1;
            for my $k (0 .. $n - 1) { my $f = $k / $n; point(map { $a->[$_] + $f * ($b->[$_] - $a->[$_]) } 0 .. 2) } } } }
close $ob;

# --- suites continues, puis boites
sub W { my ($s, $r) = @_; my $i = int($s); $i = $LT - 2 if $i > $LT - 2; my $f = $s - $i; my ($a, $b) = @A[$i, $i + 1];
    my ($x, $y, $z) = map { $a->[$_] + $f * ($b->[$_] - $a->[$_]) } 0 .. 2; my $c = $a->[3] / $deg; my $e = $a->[5];
    ($x + $r * sin($c), $y - $r * cos($c), $z + $r * $e) }
my @B; my %ns;
for my $side ('G', 'D') { my $sg = $side eq 'G' ? -1 : 1; my @run;
    my $flush = sub { if (@run >= 3) {
            my $i = 0; while ($i < $#run) { my $j = $i + 1;   # boite de run[i] a run[j], allongee tant que la corde reste a TOL
                while ($j < $#run && $run[$j + 1][0] - $run[$i][0] <= $LMAX) { my @P = map { [W($_->[0], $sg * $_->[1])] } @run[$i, $j + 1]; my $ok = 1;
                    for my $m ($i + 1 .. $j) { my @Q = W($run[$m][0], $sg * $run[$m][1]); my ($dx, $dy) = ($P[1][0] - $P[0][0], $P[1][1] - $P[0][1]); my $L = sqrt($dx * $dx + $dy * $dy) || 1;
                        if (abs((($Q[0] - $P[0][0]) * $dy - ($Q[1] - $P[0][1]) * $dx) / $L) > $TOL) { $ok = 0; last } }
                    last unless $ok; $j++ }
                my @P = W($run[$i][0], $sg * $run[$i][1]); my @Q = W($run[$j][0], $sg * $run[$j][1]);
                my ($dx, $dy, $dz) = map { $Q[$_] - $P[$_] } 0 .. 2; my $L = sqrt($dx * $dx + $dy * $dy) || 1; my $cap = atan2($dy, $dx);
                my ($ox, $oy) = (sin($cap) * $EP / 2, -cos($cap) * $EP / 2);   # vers l'exterieur : face interieure sur la barriere
                ($ox, $oy) = (-$ox, -$oy) if $ox * (($P[0] + $Q[0]) / 2 - $A[int $run[$i][0]][0]) + $oy * (($P[1] + $Q[1]) / 2 - $A[int $run[$i][0]][1]) < 0;
                push @B, [($P[0] + $Q[0]) / 2 + $ox, ($P[1] + $Q[1]) / 2 + $oy, ($P[2] + $Q[2]) / 2 + 0.2, 0, -atan2($dz, $L) * $deg, $cap * $deg, $L + 0.3, $EP, $HT];
                $ns{$side} += $L; $i = $j } }
        @run = () };
    for my $s (0 .. $LT - 1) { my $r = $best{ $s . $side };
        if (defined $r && @run && ($s - $run[-1][0] > 3 || abs($r - $run[-1][1]) > 1)) { $flush->() }
        push @run, [$s + 0.5, $r] if defined $r }
    $flush->() }
open(my $o, '>', $fout) or die "$fout: $!\n"; printf $o "%.3f %.3f %.3f %.4f %.4f %.4f %.3f %.3f %.3f\n", @$_ for @B; close $o;
printf "barrieres : %d points, %d retenus ; %d boites, %.1f km a gauche, %.1f km a droite\n", $np, $nk, scalar @B, ($ns{G} // 0) / 1000, ($ns{D} // 0) / 1000;
