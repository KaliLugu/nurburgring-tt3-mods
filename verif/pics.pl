#!/usr/bin/perl
# Pics du relief : echantillons plus hauts de SEUIL m (defaut 1,5) que la mediane de leurs 9 x 9 voisins (18 m),
# groupes par contiguite ; pour chaque groupe, abscisse s et distance a l'axe de son point le plus haut.
#   pics.pl tuiles DOSSIER_MOD TRACE.txt [SEUIL]     tuiles .PWS du mod ; seuls les echantillons changes par rapport
#                                                    a la tuile du jeu (TT3/...) comptent
#   pics.pl cartes DOSSIER_CARTES TRACE.txt [SEUIL]  cartes cibles de terrain.pl (poids 1 seulement), avant
#                                                    tools/pws.pl : 1 min au lieu de la demi-heure des tuiles
# A lancer depuis la racine du depot. Prefiltre : plus de 0,8 m au-dessus de la moyenne des 4 echantillons a 6 m.
# Sortie : groupes par classe de distance a l'axe, puis ceux a moins de 100 m :
#   s dist n pic haut/route x y tuile   (n echantillons ; pic = hauteur au-dessus de la mediane ; haut/route =
#   hauteur au-dessus de la route en s ; x y monde du jeu)
# Reperes (nurburgring) : v19, 112 groupes a moins de 100 m ; v20, 15, tous sous 1,9 m sauf un talus naturel de
# 3,3 m. Un talus ou une crete naturels sortent aussi : regarder le sol BeamNG au meme endroit (mat_pics.pl).
use strict; use warnings;
my ($mode, $src, $ftr, $SEUIL) = @ARGV; $SEUIL //= 1.5;
die "usage: $0 tuiles|cartes DOSSIER TRACE.txt [SEUIL]\n" unless $ftr && $mode =~ /^(tuiles|cartes)$/;
my $N = 1025;
my (@A); open(my $t, '<', $ftr) or die "$ftr: $!\n"; while (<$t>) { next if /^#/; my @v = split; push @A, [@v[0 .. 3]] } close $t;
my %H; for my $k (0 .. $#A) { push @{ $H{ int(($A[$k][1] + 1e5) / 20) . ',' . int(($A[$k][2] + 1e5) / 20) } }, $k }
sub proche { my ($x, $y) = @_; my ($b, $bk) = (9e18, -1); my ($a, $c) = (int(($x + 1e5) / 20), int(($y + 1e5) / 20));
    for my $r (0 .. 15) { for my $p ($a - $r .. $a + $r) { for my $q ($c - $r .. $c + $r) { next unless abs($p - $a) == $r || abs($q - $c) == $r;
        for my $k (@{ $H{"$p,$q"} || [] }) { my $e = ($A[$k][1] - $x)**2 + ($A[$k][2] - $y)**2; ($b, $bk) = ($e, $k) if $e < $b } } } last if $bk >= 0 && sqrt($b) < $r * 20 - 20 }
    ($bk, sqrt $b) }
sub alt { my $f = shift; open(my $h, '<:raw', $f) or die "$f: $!\n"; read($h, my $hd, 0x20); my ($v, $one, @o) = unpack('v V V6', $hd);
    seek($h, $o[2], 0); read($h, my $d, $N * $N * 4); close $h; [unpack('f<*', $d)] }
# sources : [nom de tuile, X, Y, altitudes, filtre(i)]
my @src;
if ($mode eq 'tuiles') {
    for my $f (sort glob("$src/WIN32/LEVELS/IOM_SNAEFELL/TILE_X*/TILE_*/IOM_SNAEFELL.PWS")) {
        my ($X, $Y) = $f =~ /TILE_X(\d+)_Y(\d+)/; (my $fo = $f) =~ s{^\Q$src\E}{TT3}; -f $fo or die "$fo: tuile du jeu absente\n";
        push @src, [$f, $X, $Y, sub { my ($Hm, $Ho) = (alt($f), alt($fo)); ($Hm, sub { $Hm->[$_[0]] != $Ho->[$_[0]] }) }] }
} else {
    for my $f (sort glob("$src/X*.carte")) {
        my ($X, $Y) = $f =~ /X(\d+)_Y(\d+)/;
        push @src, [$f, $X, $Y, sub { open(my $ch, '<:raw', $f) or die "$f: $!\n"; my $hd = <$ch>; my $raw = do { local $/; <$ch> }; close $ch;
            my @Hm = unpack('f<' . ($N * $N), $raw); my @W = unpack('f<' . ($N * $N), substr($raw, 4 * $N * $N));
            for (0 .. $#Hm) { $Hm[$_] = -9e9 if $Hm[$_] != $Hm[$_] } (\@Hm, sub { $W[$_[0]] >= 0.999 }) }] }
}
die "$src : aucune tuile\n" unless @src;
my @P;
for my $s (@src) { my ($f, $X, $Y, $lire) = @$s; my ($x0, $y0) = (($X - 16) * 1024, ($Y - 16) * 1024); my ($Hm, $garde) = $lire->(); my $n = 0;
    for my $r (4 .. $N - 5) { for my $c (4 .. $N - 5) { my $i = $r * $N + $c; next unless $garde->($i); my $h = $Hm->[$i];
        my $m4 = ($Hm->[$i - 3] + $Hm->[$i + 3] + $Hm->[$i - 3 * $N] + $Hm->[$i + 3 * $N]) / 4; next if $h - $m4 < 0.8;
        my @w; for my $dr (-4 .. 4) { push @w, @$Hm[$i + $dr * $N - 4 .. $i + $dr * $N + 4] } @w = sort { $a <=> $b } @w; my $med = $w[40];
        next if $h - $med < $SEUIL; push @P, [$x0 + 2 * $c, $y0 + 2 * $r, $h, $h - $med, "X${X}_Y$Y"]; $n++ } }
    printf STDERR "%s : %d pics\n", "X${X}_Y$Y", $n }
# groupes (8 voisins, monde)
my %idx; $idx{"$P[$_][0],$P[$_][1]"} = $_ for 0 .. $#P; my @g = (-1) x @P; my @G;
for my $s (0 .. $#P) { next if $g[$s] >= 0; my @q = ($s); $g[$s] = @G; my @m;
    while (@q) { my $k = shift @q; push @m, $k; for my $dx (-2, 0, 2) { for my $dy (-2, 0, 2) { my $j = $idx{ ($P[$k][0] + $dx) . ',' . ($P[$k][1] + $dy) }; next unless defined $j && $g[$j] < 0; $g[$j] = $g[$s]; push @q, $j } } }
    push @G, \@m }
my @out;
for my $m (@G) { my ($bk) = sort { $P[$b][3] <=> $P[$a][3] } @$m; my ($x, $y, $h, $d, $tl) = @{ $P[$bk] };
    my ($k, $dist) = proche($x, $y); my ($s, $zr) = $k >= 0 ? ($A[$k][0], $A[$k][3]) : (-1, 0);
    push @out, [$s, $dist, scalar @$m, $d, $h - $zr, $x, $y, $tl] }
printf "%d echantillons, %d groupes\n", scalar @P, scalar @G;
my %cl; for (@out) { my $c = $_->[1] < 15 ? 'a<15' : $_->[1] < 40 ? 'b<40' : $_->[1] < 100 ? 'c<100' : $_->[1] < 400 ? 'd<400' : 'e>=400'; $cl{$c}[0]++; $cl{$c}[1] += $_->[2] }
printf "  distance %s : %d groupes, %d echantillons\n", $_, @{ $cl{$_} } for sort keys %cl;
print "s dist n pic(m) haut/route x y tuile\n";
printf "%6d %6.1f %4d %6.2f %7.2f %8.1f %8.1f %s\n", @$_ for sort { $a->[1] <=> $b->[1] } grep { $_->[1] < 100 } @out;
