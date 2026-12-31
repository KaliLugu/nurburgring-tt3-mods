#!/usr/bin/perl
# Largeur de la chaussee BeamNG (bitume et vibreurs) de part et d'autre de l'axe, par metre d'axe. Appele par
# construire.sh :
#   largeur.pl CHAUSSEE.obj TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.largeur
# CHAUSSEE.obj : maillages (tools/cdae.pl obj, repere du niveau BeamNG) ; transformation comme tools/obj2p3d.pl
# --transfo. Sortie : une ligne par metre, "s gauche droite" (distance a l'axe du bord le plus eloigne, en m ;
# "-" sans chaussee). Points retenus : a 20 m au plus de l'axe et a 1,5 m au plus du plan de la route.
# v15 : le sol en boites (placer.pl) en prend la largeur ; il faisait 9,5 m centres sur l'axe, et le bitume
# depassait sur un tiers du tour (bord de boite a sauter en virage, chute : teste v14).
use strict; use warnings;
my ($fobj, $ftr, $tf, $fout) = @ARGV; die "usage: $0 CHAUSSEE.obj TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.largeur\n" unless $fout;
my $deg = 45 / atan2(1, 1); my ($BX, $BY, $ROT, $CX, $CY, $DZ) = split /,/, $tf; my ($rc, $rs) = (cos($ROT / $deg), sin($ROT / $deg));
my (@A, $LT); open(my $th, '<', $ftr) or die "$ftr: $!\n";
while (<$th>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $A[$v[0]] = [@v[1 .. 6]] } close $th;
die "$ftr: tour inconnu\n" unless $LT;
my %H; for my $s (0 .. $LT - 1) { push @{ $H{ int($A[$s][0] / 20) . ',' . int($A[$s][1] / 20) } }, $s }
sub proj { my ($x, $y) = @_; my ($bs, $bd) = (-1, 9e9); my ($i, $j) = (int($x / 20), int($y / 20));
    for my $a ($i - 2 .. $i + 2) { for my $b ($j - 2 .. $j + 2) { for my $s (@{ $H{"$a,$b"} || [] }) {
        my $d = ($A[$s][0] - $x)**2 + ($A[$s][1] - $y)**2; ($bs, $bd) = ($s, $d) if $d < $bd } } }
    return if $bs < 0; my ($ax, $ay, $az, $c, $pe, $e) = @{ $A[$bs] }; my ($cc, $sc) = (cos($c / $deg), sin($c / $deg));
    my $u = ($x - $ax) * $cc + ($y - $ay) * $sc; my $r = ($x - $ax) * $sc - ($y - $ay) * $cc; ($bs + $u, $r, $az + $u * $pe + $r * $e) }
my (%G, %D, @V);
sub point { my ($x, $y, $z) = @_; my ($s, $r, $zr) = proj($x, $y) or return; return if $s < 0 || $s >= $LT || abs($r) > 20 || abs($z - $zr) > 1.5;
    my $k = int $s; if ($r < 0) { $G{$k} = -$r if !defined $G{$k} || -$r > $G{$k} } else { $D{$k} = $r if !defined $D{$k} || $r > $D{$k} } }
open(my $ob, '<', $fobj) or die "$fobj: $!\n";
while (<$ob>) {
    if (/^v (\S+) (\S+) (\S+)/) { my ($x, $y) = ($1 - $BX, $2 - $BY); push @V, [$x * $rc - $y * $rs + $CX, $x * $rs + $y * $rc + $CY, $3 + $DZ] }
    elsif (/^f (\d+)\S* (\d+)\S* (\d+)/) { my @p = @V[$1 - 1, $2 - 1, $3 - 1];
        for my $i (0 .. 2) { my ($a, $b) = @p[$i, ($i + 1) % 3]; my $n = int(sqrt(($a->[0] - $b->[0])**2 + ($a->[1] - $b->[1])**2) / 0.5) + 1;
            for my $k (0 .. $n - 1) { my $f = $k / $n; point(map { $a->[$_] + $f * ($b->[$_] - $a->[$_]) } 0 .. 2) } } } }
close $ob;
open(my $o, '>', $fout) or die "$fout: $!\n"; printf $o "%d %s %s\n", $_, $G{$_} // '-', $D{$_} // '-' for 0 .. $LT - 1; close $o;
my ($ng, $nd) = (scalar(grep { $_ > 4.75 } values %G), scalar(grep { $_ > 4.75 } values %D));
printf "largeur : chaussee a plus de 4,75 m de l'axe sur %d m a gauche, %d m a droite\n", $ng, $nd;
