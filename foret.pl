#!/usr/bin/perl
# Emplacements d'arbres du jeu a la place de la foret BeamNG. Appele par construire.sh (resultat garde dans cache/) :
#   foret.pl KS_NORD_TREES.cdae TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.txt [PAS]
# KS_NORD_TREES.cdae : foret du mod BeamNG, un seul modele au format DTS de Torque version 26 (pas le format lu par
# tools/cdae.pl). Sortie : une ligne "x y" par arbre (monde du jeu), espacement PAS m environ (defaut 7).
#
# Lecture (observee sur ce fichier seulement) : en-tete u16 version (26), u16, u32 taille du tampon en mots, u32
# debut du flux 16 bits, u32 debut du flux 8 bits (en mots, depuis l'octet 16). Les sommets des maillages sont dans
# le flux 32 bits ; on ne decode pas la structure : on repere les suites d'au moins 20 triplets f32 plausibles. Les
# 313 noeuds des objets portent la meme rotation de -90 degres autour de X (modele Collada "Y en haut") : sommet
# (x, y, z) -> (x, -z, y) dans le repere du niveau, puis la position du TSStatic "Trees" (comme les autres modeles
# BeamNG, -414,45 533,453 300). Verifie : 44 % des sommets a moins de 60 m de l'axe, 0,07 % a moins de 4 m.
# Puis densite des sommets par case de 4 m ; une case est boisee a partir de SEUIL sommets ; tirage d'emplacements
# a PAS m les uns des autres (grille jitteree, graine fixe) dans les cases boisees.
use strict; use warnings; use POSIX qw(floor);
my ($fd, $ftr, $tf, $fout, $PAS) = @ARGV; die "usage: $0 KS_NORD_TREES.cdae TRACE.TXT BX,BY,ROT,CX,CY,DZ SORTIE.txt [PAS]\n" unless $fout;
$PAS //= 7; my $SEUIL = 3; my $C = 4; srand(1234);
my ($TX, $TY) = (-414.45, 533.453);
my $deg = 45 / atan2(1, 1); my ($BX, $BY, $ROT, $CX, $CY) = split /,/, $tf; my ($rc, $rs) = (cos($ROT / $deg), sin($ROT / $deg));
open(my $h, '<:raw', $fd) or die "$fd: $!\n"; my $d = do { local $/; <$h> }; close $h;
my ($ver, undef, $size, $s16) = unpack('v v V V', $d); die "$fd: DTS version $ver, 26 attendue\n" unless $ver == 26;
my @F = unpack('f<*', substr($d, 16, $s16 * 4)); undef $d; my $n = @F;
sub monde { my ($x, $y, $z) = @_; ($x, $y) = ($x + $TX - $BX, -$z + $TY - $BY); ($x * $rc - $y * $rs + $CX, $x * $rs + $y * $rc + $CY) }
sub ok { my $i = shift; my ($x, $y, $z) = @F[$i .. $i + 2]; return 0 unless defined $z && $x == $x && $y == $y && $z == $z;
    $x > -3200 && $x < 4150 && -$z > -4950 && -$z < 3100 && $y > -170 && $y < 185 && (abs($x) > 3 || abs($z) > 3) }
my %G; my ($i, $nv) = (0, 0);
while ($i < $n - 3) { if (ok($i)) { my $j = $i; $j += 3 while $j < $n - 3 && ok($j);
        if (($j - $i) / 3 >= 20) { for (my $p = $i; $p < $j; $p += 3) { my ($u, $v) = monde(@F[$p .. $p + 2]); $G{ floor($u / $C) . ',' . floor($v / $C) }++; $nv++ } }
        $i = $j; next } $i++ }
undef @F;
# axe : pas d'arbre sur la chaussee (arbres.pl retire de toute facon ce qui tombe a moins de 6 m du bord)
my (@A, $LT); open(my $th, '<', $ftr) or die "$ftr: $!\n"; while (<$th>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; push @A, [@v[1, 2]] if $v[0] % 2 == 0 } close $th;
my %H; for my $k (0 .. $#A) { push @{ $H{ int($A[$k][0] / 20) . ',' . int($A[$k][1] / 20) } }, $k }
sub dax { my ($x, $y) = @_; my $b = 9e9; my ($a, $c) = (int($x / 20), int($y / 20)); for my $p ($a - 1 .. $a + 1) { for my $q ($c - 1 .. $c + 1) { for my $k (@{ $H{"$p,$q"} || [] }) { my $e = ($A[$k][0] - $x)**2 + ($A[$k][1] - $y)**2; $b = $e if $e < $b } } } sqrt $b }
my $nc = grep { $_ >= $SEUIL } values %G;
open(my $o, '>', $fout) or die "$fout: $!\n"; my $na = 0; my %vu;
for my $k (sort keys %G) { next if $G{$k} < $SEUIL; my ($ci, $cj) = split /,/, $k; my ($x0, $y0) = ($ci * $C, $cj * $C);
    my ($gi, $gj) = (floor($x0 / $PAS), floor($y0 / $PAS));   # une case de PAS m tiree une seule fois
    for my $a ($gi .. floor(($x0 + $C) / $PAS)) { for my $b ($gj .. floor(($y0 + $C) / $PAS)) { next if $vu{"$a,$b"}++;
        my ($x, $y) = (($a + 0.15 + 0.7 * rand) * $PAS, ($b + 0.15 + 0.7 * rand) * $PAS);
        next unless ($G{ floor($x / $C) . ',' . floor($y / $C) } // 0) >= $SEUIL; next if dax($x, $y) < 8;
        printf $o "%.2f %.2f\n", $x, $y; $na++ } } }
close $o;
printf "foret : %d sommets d'arbres BeamNG, %d cases boisees de %d m (%.1f km2), %d emplacements a %d m\n", $nv, $nc, $C, $nc * $C * $C / 1e6, $na, $PAS;
