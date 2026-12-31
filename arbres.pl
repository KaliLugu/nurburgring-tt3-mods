#!/usr/bin/perl
# Vegetation de l'ile (instances des tuiles .PWS) sur le relief refait, et foret plantee. Appele par construire.sh
# apres le relief, sur chaque tuile du mod :
#   arbres.pl TUILE.PWS TUILE_ORIGINE.PWS SORTIE.PWS TRACE.TXT LARGEUR [FORET.txt BANQUE.txt]
#   arbres.pl --banque BANQUE.txt TUILE_DU_JEU.PWS...   (enregistrements d'arbres du jeu des types de %POIDS)
# TUILE.PWS : tuile du mod (relief refait) ; TUILE_ORIGINE.PWS : tuile du jeu. Tout est repris de la tuile d'origine
# (relance possible sans effet cumule). LARGEUR : largeur.pl ; FORET : foret.pl (emplacements des bois BeamNG).
#
# Deux sortes d'instances (lu dans les fichiers, docs/formats/pws.md), 28 octets chacune rangees par colonnes de
# 6 (dont le type en u16), 4 (X f32, monde), 4 (Y f32), 2 (altitude u16, m x 65536 / 2000), puis 6 colonnes de 2 :
#   - herbe, fleurs, buissons (types "Small") : dans chaque morceau, apres les matieres (u32 n puis 28 n octets) ;
#   - arbres (types "Big", instances globales) : derniere section du fichier (u32 8, 4 096 u32 = nombre d'arbres par
#     case de 32 m, case = cx + 64 cy depuis le coin de la tuile, puis les cases dans l'ordre).
# Traitement : altitude decalee de (relief du mod - relief d'origine) ; a moins de (bord de chaussee + 6 m) de
# l'axe : herbe enterree (altitude 0), arbres retires ; foret plantee (copies d'arbres de la banque, angle au hasard).
# Boites de chaque morceau, lues telles quelles par TerrainChunk::Deserialize (recalculees seulement par l'editeur) :
# a 0x00 celle de l'herbe du morceau, a 0x3C celle des arbres ; le jeu ne dessine que ce dont la boite est vue.
# Boite des arbres (15 f32 a 0x3C : 3x3 dont les lignes sont les axes, centre, demi-tailles ; lue
# telle quelle par TerrainChunk::Deserialize, recalculee seulement par l'editeur, FillGlobalInstanceOBB) : elle
# englobe les arbres des cases couvertes par le morceau (verifie : 100 % sur la tuile X17_Y18 d'origine) ; recalculee
# en boite alignee (pied - 2 m a cime + 40 m, 12 m autour du tronc) pour les morceaux dont une case a change, sinon
# celle d'origine ; sans arbre : identite, centre 0, demi-tailles 0,5 (comme le jeu). Boite de l'herbe (0x00, meme
# forme, verifie : 100 % de l'herbe d'origine dedans) : recalculee (alignee, pied - 2 m a + 8 m, 4 m autour) pour les
# morceaux dont l'herbe a change, l'herbe enterree laissee dehors (jamais dessinee).
# Historique (teste en jeu) : v16, arbres pousses a 3 m du bord sans corriger l'altitude : arbres a travers le
# bitume ; v17 : seule l'herbe etait traitee ; v18 : arbres et foret, boites non recalculees : les arbres
# apparaissaient ou non selon la position du joueur (le jeu ne dessine les arbres d'un morceau que si sa boite est vue).
use strict; use warnings; use Compress::Zlib; use POSIX qw(floor);
# types d'arbres plantes (champ Index des GenericInstanceComponent de IOM_SNAEFELL.PLM) et poids : epiceas (3, 5)
# pour moitie, puis chene, erables, ormes, tilleul (foret de l'Eifel : epiceas et feuillus)
my %POIDS = (3 => 5, 5 => 5, 13 => 3, 1 => 2, 4 => 2, 21 => 1, 22 => 1, 11 => 1);
my @COL = ([0, 6], [6, 4], [10, 4], [14, 2], [16, 2], [18, 2], [20, 2], [22, 2], [24, 2], [26, 2]);   # enregistrement de 28 octets
sub enreg { my ($b, $m, $k) = @_; my $o = 0; join '', map { my $s = substr($b, $o * $m + $COL[$_][1] * $k, $COL[$_][1]); $o += $COL[$_][1]; $s } 0 .. $#COL }
if (($ARGV[0] // '') eq '--banque') { my (undef, $fb, @tu) = @ARGV; die "usage: $0 --banque BANQUE.txt TUILE.PWS...\n" unless @tu; my %n;
    open(my $ob, '>', $fb) or die "$fb: $!\n";
    for my $f (@tu) { open(my $fh, '<:raw', $f) or die "$f: $!\n"; my $dd = do { local $/; <$fh> }; close $fh; my (undef, undef, $og) = unpack('v V V', $dd);
        my @c = unpack('V4096', substr($dd, $og + 4, 16384)); my $q = $og + 16388;
        for my $m (@c) { next unless $m; my $b = substr($dd, $q, 28 * $m); $q += 28 * $m;
            for my $k (0 .. $m - 1) { my $ty = unpack('v', substr($b, 6 * $k, 2)); next unless $POIDS{$ty} && ($n{$ty} // 0) < 60;
                print $ob "$ty ", unpack('H*', enreg($b, $m, $k)), "\n"; $n{$ty}++ } } }
    close $ob; print "banque : ", join(' ', map { "type $_ : " . ($n{$_} // 0) } sort { $a <=> $b } keys %POIDS), "\n"; exit }
my ($in, $orig, $out, $ftr, $flg, $FORET, $BANQUE) = @ARGV; die "usage: $0 TUILE.PWS TUILE_ORIGINE.PWS SORTIE.PWS TRACE.TXT LARGEUR [FORET.txt BANQUE.txt]\n" unless $flg;
die "$0 : FORET sans BANQUE\n" if $FORET && !$BANQUE;
my $deg = 45 / atan2(1, 1); my $N = 1025; my $MARGE = 6; my $Z = 65536 / 2000;
my (@A, $LT); open(my $th, '<', $ftr) or die "$ftr: $!\n";
while (<$th>) { if (/tour de ([\d.]+) m/) { $LT = int $1 } next if /^#/; my @v = split; $A[$v[0]] = [@v[1 .. 4]] } close $th;
my (@G, @D); open(my $lh, '<', $flg) or die "$flg: $!\n";
while (<$lh>) { my ($s, $g, $d) = split; ($G[$s], $D[$s]) = ($g eq '-' ? 4.75 : $g, $d eq '-' ? 4.75 : $d) } close $lh;
my %H; for my $s (0 .. $LT - 1) { push @{ $H{ floor($A[$s][0] / 20) . ',' . floor($A[$s][1] / 20) } }, $s }
sub axe { my ($x, $y) = @_; my ($bs, $bd) = (-1, 9e9); my ($i, $j) = (floor($x / 20), floor($y / 20));
    for my $a ($i - 1 .. $i + 1) { for my $b ($j - 1 .. $j + 1) { for my $s (@{ $H{"$a,$b"} || [] }) {
        my $d = ($A[$s][0] - $x)**2 + ($A[$s][1] - $y)**2; ($bs, $bd) = ($s, $d) if $d < $bd } } }
    return if $bs < 0; my $c = $A[$bs][3] / $deg; ($bs, ($x - $A[$bs][0]) * sin($c) - ($y - $A[$bs][1]) * cos($c)) }
sub sur_route { my ($sa, $r) = axe(@_); defined $sa && abs($r) <= ($r < 0 ? $G[$sa] : $D[$sa]) + $MARGE }
my @SEC = qw(gis normales altitudes table morceaux occlusion);
sub lire { my $f = shift; open(my $fh, '<:raw', $f) or die "$f: $!\n"; my $d = do { local $/; <$fh> }; close $fh;
    my ($ver, $one, @o) = unpack('v V V6', $d); die "$f: version $ver\n" unless $ver == 0x12 && $one == 1; my %s; @s{@SEC} = @o;
    for (keys %s) { die "$f: la section gis n'est pas la derniere\n" if $s{$_} > $s{gis} }
    my $n = unpack('V', substr($d, $s{table}, 4)); { d => $d, s => \%s, n => $n, t => [unpack('V*', substr($d, $s{table} + 4, $n * 8))],
        H => [unpack('f*', substr($d, $s{altitudes}, $N * $N * 4))] } }
my $w = lire($in); my $w0 = lire($orig); my ($d, %s) = ($w->{d}, %{ $w->{s} }); my ($n, @t) = ($w->{n}, @{ $w->{t} });
die "$in et $orig : tables de morceaux differentes\n" unless $n == $w0->{n};
my ($tx, $ty) = $in =~ /TILE_X(\d+)_Y(\d+)/ or die "$in: tuile inconnue (chemin sans TILE_Xnn_Ymm)\n"; my ($X0, $Y0) = (($tx - 16) * 1024, ($ty - 16) * 1024);
sub hz { my ($Hh, $x, $y) = @_; my ($c, $r) = (($x - $X0) / 2, ($y - $Y0) / 2); $c = 0 if $c < 0; $r = 0 if $r < 0; $c = $N - 1.001 if $c > $N - 1.001; $r = $N - 1.001 if $r > $N - 1.001;
    my ($i, $j) = (int $c, int $r); my ($fx, $fy) = ($c - $i, $r - $j);
    ($Hh->[$j * $N + $i] * (1 - $fx) + $Hh->[$j * $N + $i + 1] * $fx) * (1 - $fy) + ($Hh->[($j + 1) * $N + $i] * (1 - $fx) + $Hh->[($j + 1) * $N + $i + 1] * $fx) * $fy }
sub decale { my ($v, $dh) = @_; my $z = int($v + $dh * $Z + 0.5); $z < 0 ? 0 : $z > 65535 ? 65535 : $z }

# --- arbres (instances globales)
sub glob_lire { my ($dd, $off) = @_; my $hd = substr($dd, $off, 4); my @c = unpack('V4096', substr($dd, $off + 4, 16384)); my $q = $off + 16388; my @cases;
    for my $i (0 .. 4095) { my $m = $c[$i]; my @r; if ($m) { my $b = substr($dd, $q, 28 * $m); $q += 28 * $m; push @r, enreg($b, $m, $_) for 0 .. $m - 1 } $cases[$i] = \@r }
    die "section gis : fin a $q, fichier de " . length($dd) . " octets\n" unless $q == length $dd; ($hd, \@cases) }
sub glob_bloc { my @r = @_; join '', map { my ($o, $l) = @$_; join '', map { substr($_, $o, $l) } @r } @COL }
my ($ghd, $gc) = glob_lire($w0->{d}, $w0->{s}{gis});
my ($gtot, $genl, $ghaut, $gplant) = (0, 0, 0, 0); my @NC = map { [] } 0 .. 4095;
for my $i (0 .. 4095) { for my $r0 (@{ $gc->[$i] }) { my $r = $r0; $gtot++; my ($x, $y) = unpack('f<2', substr($r, 6, 8));
        if (sur_route($x, $y)) { $genl++; next }
        my $dh = hz($w->{H}, $x, $y) - hz($w0->{H}, $x, $y);
        if (abs($dh) >= 0.01) { substr($r, 14, 2) = pack('v', decale(unpack('v', substr($r, 14, 2)), $dh)); $ghaut++ }
        push @{ $NC[$i] }, $r } }
if ($FORET) { my %bq; open(my $bh, '<', $BANQUE) or die "$BANQUE: $!\n"; while (<$bh>) { my ($t2, $hex) = split; push @{ $bq{$t2} }, pack('H*', $hex) } close $bh;
    my @tir = map { (($_) x $POIDS{$_}) } grep { $bq{$_} } sort { $a <=> $b } keys %POIDS; die "$BANQUE : aucun modele\n" unless @tir;
    srand($tx * 100 + $ty); open(my $fh2, '<', $FORET) or die "$FORET: $!\n";
    while (<$fh2>) { my ($x, $y) = split; next if $x < $X0 || $y < $Y0 || $x >= $X0 + 2048 || $y >= $Y0 + 2048; next if sur_route($x, $y);
        my $l = $bq{ $tir[int rand @tir] }; my $r = $l->[int rand @$l];
        substr($r, 6, 8) = pack('f<2', $x, $y); substr($r, 14, 2) = pack('v', decale(0, hz($w->{H}, $x, $y))); substr($r, 20, 2) = pack('v', int rand 65536);
        push @{ $NC[int(($x - $X0) / 32) + 64 * int(($y - $Y0) / 32)] }, $r; $gplant++ } close $fh2 }
my $gis = $ghd . pack('V4096', map { scalar @$_ } @NC) . join('', map { @$_ ? glob_bloc(@$_) : '' } @NC);
# boites : par case, etendue des arbres et changement
my (@CB, @CCH);
for my $i (0 .. 4095) { $CCH[$i] = join('', @{ $NC[$i] }) ne join('', @{ $gc->[$i] }) ? 1 : 0; next unless @{ $NC[$i] };
    my @b = (9e9, -9e9, 9e9, -9e9, 9e9, -9e9);
    for my $r (@{ $NC[$i] }) { my ($x, $y) = unpack('f<2', substr($r, 6, 8)); my $z = unpack('v', substr($r, 14, 2)) / $Z;
        $b[0] = $x if $x < $b[0]; $b[1] = $x if $x > $b[1]; $b[2] = $y if $y < $b[2]; $b[3] = $y if $y > $b[3]; $b[4] = $z if $z < $b[4]; $b[5] = $z if $z > $b[5] }
    $CB[$i] = \@b }
my @nd = ([0, 0, 0]); { my $id = 1; my $rec; $rec = sub { my ($l, $x, $y) = @_; return if $l == 6;
        my @k = map { [$id++, $l + 1, 2 * $x + ($_ & 1), 2 * $y + ($_ >> 1)] } 0 .. 3; $nd[$_->[0]] = [@$_[1 .. 3]] for @k; $rec->(@$_[1 .. 3]) for @k }; $rec->(0, 0, 0) }
sub boite { my ($l, $bi, $bj) = @_; my $k = 2**(6 - $l); my ($ch, @b) = (0, 9e9, -9e9, 9e9, -9e9, 9e9, -9e9);
    for my $cx ($bi * $k .. ($bi + 1) * $k - 1) { for my $cy ($bj * $k .. ($bj + 1) * $k - 1) { my $i = $cx + 64 * $cy; $ch ||= $CCH[$i]; my $c = $CB[$i] or next;
            for my $a (0, 2, 4) { $b[$a] = $c->[$a] if $c->[$a] < $b[$a]; $b[$a + 1] = $c->[$a + 1] if $c->[$a + 1] > $b[$a + 1] } } }
    return undef unless $ch;
    return pack('f<15', 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0.5, 0.5, 0.5) if $b[0] > $b[1];
    my @m = ($b[0] - 12, $b[1] + 12, $b[2] - 12, $b[3] + 12, $b[4] - 2, $b[5] + 40);
    pack('f<15', 1, 0, 0, 0, 1, 0, 0, 0, 1, ($m[0] + $m[1]) / 2, ($m[2] + $m[3]) / 2, ($m[4] + $m[5]) / 2, ($m[1] - $m[0]) / 2, ($m[3] - $m[2]) / 2, ($m[5] - $m[4]) / 2) }

# --- morceaux : herbe (instances locales) et boite des arbres
my (%neuf, $ninst, $nenf, $nhaut, $nboite, $nboite1);
for my $e (grep { $t[2 * $_ + 1] } 0 .. $n - 1) {
    my $u = uncompress(substr($d, $t[2 * $e], $t[2 * $e + 1])); die "$in: morceau $e illisible\n" unless defined $u;
    my $u0 = uncompress(substr($w0->{d}, $w0->{t}[2 * $e], $w0->{t}[2 * $e + 1])); die "$orig: morceau $e illisible\n" unless defined $u0;
    die "$in: morceau $e de taille differente de l'origine\n" unless length($u0) == length($u);
    my $u2 = $u; my $l = $nd[$e][0]; my $p = 0x81 + 65 * 65 * 8 + ($l >= 2 && $l <= 4 ? 32768 : 0) + 68 * 68 * 3; my $c = unpack('V', substr($u0, $p, 4));
    if ($c) { die "$in: morceau $e, instances differentes de l'origine\n" unless unpack('V', substr($u, $p, 4)) == $c && length($u) == $p + 4 + 28 * $c;
        $ninst += $c; my $blk = substr($u0, $p + 4, 28 * $c);
        my @x = unpack("f<$c", substr($blk, 6 * $c, 4 * $c)); my @y = unpack("f<$c", substr($blk, 10 * $c, 4 * $c)); my @z = unpack("v$c", substr($blk, 14 * $c, 2 * $c));
        my $chg = 0;
        for my $i (0 .. $c - 1) { if (sur_route($x[$i], $y[$i])) { $z[$i] = 0; $nenf++; $chg++; next }
            my $dh = hz($w->{H}, $x[$i], $y[$i]) - hz($w0->{H}, $x[$i], $y[$i]); next if abs($dh) < 0.01; $z[$i] = decale($z[$i], $dh); $nhaut++; $chg++ }
        substr($blk, 14 * $c, 2 * $c) = pack("v$c", @z); substr($u2, $p + 4, 28 * $c) = $blk;
        # boite 1 (0x00) : herbe du morceau (verifie : 100 % sur X17_Y18 d'origine) ; herbe enterree hors de la boite
        if ($chg) { my @b = (9e9, -9e9, 9e9, -9e9, 9e9, -9e9);
            for my $i (grep { $z[$_] } 0 .. $c - 1) { my $zz = $z[$i] / $Z; $b[0] = $x[$i] if $x[$i] < $b[0]; $b[1] = $x[$i] if $x[$i] > $b[1];
                $b[2] = $y[$i] if $y[$i] < $b[2]; $b[3] = $y[$i] if $y[$i] > $b[3]; $b[4] = $zz if $zz < $b[4]; $b[5] = $zz if $zz > $b[5] }
            substr($u2, 0, 60) = $b[0] > $b[1] ? pack('f<15', 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0.5, 0.5, 0.5)
                : pack('f<15', 1, 0, 0, 0, 1, 0, 0, 0, 1, ($b[0] + $b[1]) / 2, ($b[2] + $b[3]) / 2, ($b[4] + $b[5] + 6) / 2, ($b[1] - $b[0]) / 2 + 4, ($b[3] - $b[2]) / 2 + 4, ($b[5] - $b[4] + 10) / 2);
            $nboite1++ }
        else { substr($u2, 0, 60) = substr($u0, 0, 60) } }
    my $bo = boite(@{ $nd[$e] }); $nboite++ if defined $bo; substr($u2, 0x3C, 60) = $bo // substr($u0, 0x3C, 60);
    $neuf{$e} = compress($u2, 6) if $u2 ne $u }

# --- zone des morceaux reconstruite dans l'ordre d'origine (comme tools/pws.pl), section gis remplacee
my @ord = sort { $t[2 * $a] <=> $t[2 * $b] } grep { $t[2 * $_ + 1] } 0 .. $n - 1;
my $taille0 = 0; $taille0 += $t[2 * $_ + 1] for @ord;
die "$in: zone des morceaux non contigue\n" unless $s{morceaux} + $taille0 == $t[2 * $ord[-1]] + $t[2 * $ord[-1] + 1];
my ($zone, %nouv) = ('');
for my $e (@ord) { my $z = $neuf{$e} // substr($d, $t[2 * $e], $t[2 * $e + 1]); $nouv{ $t[2 * $e] } = $s{morceaux} + length $zone;
    @t[2 * $e, 2 * $e + 1] = ($s{morceaux} + length $zone, length $z); $zone .= $z }
for my $e (grep { !$t[2 * $_ + 1] } 0 .. $n - 1) { $t[2 * $e] = $nouv{ $t[2 * $e] } // $t[2 * $e] + length($zone) - $taille0 if $t[2 * $e] >= $s{morceaux} }
my $delta = length($zone) - $taille0; my %s2 = map { $_ => ($s{$_} > $s{morceaux} ? $s{$_} + $delta : $s{$_}) } keys %s;
my $tete = substr($d, 0, $s{morceaux}); substr($tete, 6, 24) = pack('V6', @s2{@SEC});
my $reste = substr($d, $s{morceaux} + $taille0, $s{gis} - $s{morceaux} - $taille0); substr($reste, $s{table} - $s{morceaux} - $taille0 + 4, $n * 8) = pack('V*', @t);
open(my $oh, '>:raw', $out) or die "$out: $!\n"; print $oh $tete . $zone . $reste . $gis; close $oh;
printf "arbres : %s ; herbe : %d, %d enterrees, %d remises sur le relief ; arbres de l'ile : %d, %d retires, %d remis sur le relief ; plantes : %d ; boites recalculees : %d (arbres), %d (herbe)\n",
    "X${tx}_Y$ty", $ninst // 0, $nenf // 0, $nhaut // 0, $gtot, $genl, $ghaut, $gplant, $nboite // 0, $nboite1 // 0;
