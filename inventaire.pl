#!/usr/bin/perl
# Inventaire d'un niveau BeamNG (zip de mod) : premier pas d'une conversion vers TT3 (docs/beamng-vers-tt3.md).
#   inventaire.pl ZIP [NIVEAU]
# NIVEAU : dossier levels/NIVEAU du zip (par defaut le seul, ou celui qui a un info.json).
# Lit le repertoire central du zip et seulement les fichiers utiles (pas d'extraction). Sortie :
#   - info.json (titre, taille) ;
#   - objets de main/**/items.level.json par classe ;
#   - DecalRoad et MeshRoad : nom, noeuds, longueur, materiau (une courbe de l'IA, comme aiRoad, fait un bon axe) ;
#   - TSStatic par modele : nombre, position du premier, rotation et echelle s'il y en a. Position = --decalage de
#     tools/cdae.pl. Le niveau cite le .dae ou .DAE, le zip contient sa version compilee .cdae ;
#   - TerrainBlock (relief en carte d'altitude .ter), Forest et fichiers *.forest4.json (arbres par type) ;
#   - materiaux (materials.cs et *.materials.json) tries par mapTo (nom du materiau dans les modeles) : texture de
#     couleur, son format et sa taille, texture de detail (souvent la vraie teinte), drapeaux : A = alphaTest
#     (decoupe), T = translucent (voile), 2 = doubleSided ; xF = baseColorFactor, BeamNG multiplie la couleur
#     par F (bitume : x0.29), a reporter dans le gain de la table du decor. "!" = format que tools/ptx.pl ne lit pas (BC7, BC6H,
#     BC4, BC2 en DX10) ; "?" = texture absente du zip. Un mapTo defini dans plusieurs fichiers est repete.
use strict; use warnings; use Compress::Raw::Zlib; use JSON::PP;
my ($zip, $niv) = @ARGV; die "usage: $0 ZIP [NIVEAU]\n" unless $zip;
binmode STDOUT, ':utf8';
# --- repertoire central du zip
open(my $Z, '<:raw', $zip) or die "$zip: $!\n"; my $sz = -s $zip; my $lt = $sz < 65558 ? $sz : 65558;
seek($Z, $sz - $lt, 0); read($Z, my $tail, $lt); my $p = rindex($tail, "PK\x05\x06"); die "$zip: pas un zip\n" if $p < 0;
my ($cdsize, $cdoff) = unpack('x12 V V', substr($tail, $p, 22)); die "$zip: zip64 non gere\n" if $cdoff == 0xFFFFFFFF;
seek($Z, $cdoff, 0); read($Z, my $cd, $cdsize); my (%E, %LC); my $q = 0;
while ($q + 46 <= length $cd) { my ($sig, $meth, $cs, $us, $nl, $xl, $cl, $lo) = unpack('V x6 v x8 V V v v v x8 V', substr($cd, $q, 46)); last unless $sig == 0x02014b50;
    my $n = substr($cd, $q + 46, $nl); $E{$n} = [$meth, $cs, $lo]; $LC{ lc $n } = $n; $q += 46 + $nl + $xl + $cl }
sub lire { my ($n, $max) = @_; my $e = $E{$n} or return; my ($meth, $cs, $lo) = @$e;   # $max : debut du fichier seulement
    seek($Z, $lo, 0); read($Z, my $lh, 30); my ($nl, $xl) = unpack('x26 v v', $lh); seek($Z, $lo + 30 + $nl + $xl, 0);
    read($Z, my $d, $max && $cs > 65536 ? 65536 : $cs); return $max ? substr($d, 0, $max) : $d if $meth == 0;
    die "$n: compression $meth non geree\n" unless $meth == 8;
    my ($inf) = Compress::Raw::Zlib::Inflate->new(-WindowBits => -MAX_WBITS(), -Bufsize => 1 << 20); my $o = ''; $inf->inflate($d, $o); $max ? substr($o, 0, $max) : $o }
# --- niveau
my %nivs; $nivs{$_}++ for map { m{^levels/([^/]+)/} ? $1 : () } keys %E;
unless ($niv) { my @n = sort keys %nivs; ($niv) = @n == 1 ? @n : grep { $E{"levels/$_/info.json"} } @n; die "niveaux du zip : @n ; preciser NIVEAU\n" unless $niv }
my $L = "levels/$niv"; die "$L absent du zip\n" unless $nivs{$niv};
printf "zip : %d fichiers ; niveau %s : %d fichiers\n", scalar keys %E, $niv, $nivs{$niv};
if (my $t = lire("$L/info.json")) { my $j = eval { JSON::PP->new->utf8->relaxed->decode($t) } // {};
    printf "info.json : %s ; taille %s ; auteurs %s\n", $j->{title} // '?', join('x', @{ $j->{size} // [] }), $j->{authors} // '?' }
# --- objets du niveau
my (%cls, %ts, @routes, @ter, %for); my $vec = sub { join ',', map { sprintf '%.3f', $_ } @{ $_[0] // [] } };
for my $f (sort grep { m{^\Q$L\E/main/.*items\.level\.json$} } keys %E) {
    for my $l (split /\n/, lire($f)) { my $o = eval { decode_json($l) } or next; my $c = $o->{class} // '?'; $cls{$c}++;
        if ($c eq 'TSStatic') { my $s = $o->{shapeName} // '?'; $ts{$s}[0]++; $ts{$s}[1] //= sprintf 'pos %s%s%s', $vec->($o->{position}),
            $o->{rotationMatrix} ? ' rot ' . $vec->($o->{rotationMatrix}) : '', $o->{scale} ? ' echelle ' . $vec->($o->{scale}) : '' }
        elsif ($c =~ /^(DecalRoad|MeshRoad)$/) { my @nd = @{ $o->{nodes} // [] }; my $lg = 0;
            $lg += sqrt(($nd[$_][0] - $nd[$_ - 1][0])**2 + ($nd[$_][1] - $nd[$_ - 1][1])**2 + ($nd[$_][2] - $nd[$_ - 1][2])**2) for 1 .. $#nd;
            push @routes, sprintf '%-10s %-24s %5d noeuds %8.0f m  materiau %s', $c, $o->{name} // '-', scalar @nd, $lg, $o->{material} // $o->{topMaterial} // '-' }
        elsif ($c eq 'TerrainBlock') { push @ter, sprintf 'TerrainBlock %s : fichier %s, squareSize %s, maxHeight %s, pos %s', $o->{name} // '-',
            $o->{terrainFile} // '?', $o->{squareSize} // '?', $o->{maxHeight} // '?', $vec->($o->{position}) } } }
for my $f (sort grep { m{^\Q$L\E/.*\.forest4\.json$} } keys %E) { for my $l (split /\n/, lire($f)) { my $o = eval { decode_json($l) } or next; $for{ $o->{type} // '?' }++ } }
print "\nobjets (main/**/items.level.json) :\n"; printf "  %-26s %d\n", $_, $cls{$_} for sort { $cls{$b} <=> $cls{$a} || $a cmp $b } keys %cls;
print "\ncourbes :\n", map { "  $_\n" } @routes; print "  aucune\n" unless @routes;
print "\nTSStatic par modele :\n"; for my $s (sort { $ts{$b}[0] <=> $ts{$a}[0] || $a cmp $b } keys %ts) { (my $c = lc $s) =~ s{^/}{}; $c =~ s/\.dae$/.cdae/;
    printf "  %4d %s %s%s\n", $ts{$s}[0], $s, $ts{$s}[1], $LC{$c} ? '' : ' (pas de .cdae dans le zip)' }
print "\n", map { "$_\n" } @ter; print "pas de TerrainBlock\n" unless @ter;
if (%for) { print "arbres (*.forest4.json) :\n"; printf "  %-30s %d\n", $_, $for{$_} for sort { $for{$b} <=> $for{$a} } keys %for }
else { print "pas de *.forest4.json\n" }
# --- materiaux
sub dds { my $h = shift; return ('?', '') unless defined $h && length($h) >= 128 && substr($h, 0, 4) eq 'DDS ';
    my ($hh, $ww) = unpack('x12 V V', $h); my ($pfl, $cc) = unpack('x80 V a4', $h); my ($f, $ok) = ('non compresse', 1);
    if ($pfl & 4) { $f = $cc; $ok = $cc =~ /^(DXT1|DXT3|DXT5|ATI2|BC5U|BC5S)$/ ? 1 : 0;
        if ($cc eq 'DX10' && length($h) >= 132) { my $g = unpack('V', substr($h, 128, 4));
            $f = { 70 => 'BC1', 71 => 'BC1', 72 => 'BC1 sRGB', 73 => 'BC2', 74 => 'BC2', 75 => 'BC2 sRGB', 76 => 'BC3', 77 => 'BC3', 78 => 'BC3 sRGB', 79 => 'BC4', 80 => 'BC4', 81 => 'BC4s',
                82 => 'BC5', 83 => 'BC5', 84 => 'BC5s', 94 => 'BC6H', 95 => 'BC6H', 96 => 'BC6Hs', 97 => 'BC7', 98 => 'BC7', 99 => 'BC7 sRGB', 28 => 'RGBA8', 29 => 'RGBA8 sRGB', 87 => 'BGRA8', 91 => 'BGRA8 sRGB' }->{$g} // "dxgi $g";
            $ok = ($g >= 70 && $g <= 72) || ($g >= 76 && $g <= 78) || ($g >= 82 && $g <= 84) || $g == 28 || $g == 29 || $g == 87 || $g == 91 ? 1 : 0 } }
    ($f . ($ok ? '' : ' !'), "${ww}x$hh") }
sub tex { my ($t, $dir) = @_; return ('-', '', '') unless defined $t && length $t && !ref $t; (my $b = lc $t) =~ s{^/}{}; $b =~ s/%20/ /g;   # chemin dans le zip
    for my $c ($b, "$b.dds", "$b.png", "$b.jpg", map { ("$dir/$_", "$dir/$_.dds", "$dir/$_.png") } $b) { my $n = $LC{ lc $c } or next;
        return ($n, $n =~ /\.dds$/i ? dds(lire($n, 148)) : ($n =~ /\.(\w+)$/ ? uc $1 : '?', '')) }
    ($t, '?', '') }
my %M;   # mapTo -> [fichier, couleur, detail, drapeaux]
my $vrai = sub { my $v = shift; defined $v && (ref $v ? $$v : $v =~ /^(1|true)$/i) };
my $fac = sub { my $v = shift; return '' unless defined $v; my @c = ref $v eq 'ARRAY' ? @$v : split ' ', $v;   # baseColorFactor
    return '' if @c < 3 || grep { !/^-?[\d.]+(?:[eE][-+]?\d+)?$/ } @c[0 .. 2]; my $m = ($c[0] + $c[1] + $c[2]) / 3; abs($m - 1) > 0.02 ? sprintf('x%.2f', $m) : '' };
for my $f (sort grep { m{^\Q$L\E/.*materials\.json$}i } keys %E) { (my $dir = lc $f) =~ s{/[^/]+$}{};
    my $j = eval { JSON::PP->new->utf8->relaxed->decode(lire($f)) } or do { warn "$f : illisible\n"; next };
    for my $k (sort keys %$j) { my $m = $j->{$k}; next unless ref $m eq 'HASH' && ($m->{class} // 'Material') =~ /Material/;
        my $st = ref $m->{Stages} eq 'ARRAY' ? $m->{Stages}[0] // {} : {}; my $g = sub { my $n = shift; $st->{$n} // $m->{$n} };
        push @{ $M{ $m->{mapTo} // $m->{name} // $k } }, [$f, ($g->('baseColorMap') // $g->('colorMap') // $g->('diffuseMap')), $g->('detailMap'),
            ($vrai->($m->{alphaTest}) ? 'A' : '') . ($vrai->($m->{translucent}) ? 'T' : '') . ($vrai->($m->{doubleSided}) ? '2' : ''), $dir, $m->{class} // 'Material',
            $fac->($g->('baseColorFactor'))] } }
for my $f (sort grep { m{^\Q$L\E/.*materials\.cs$}i } keys %E) { (my $dir = lc $f) =~ s{/[^/]+$}{}; my $t = lire($f);
    while ($t =~ /(?:singleton|new)\s+Material\s*\(\s*([^)\s]+)\s*\)\s*\{(.*?)\n\s*\};?/gsi) { my ($k, $b) = ($1, $2);
        my $v = sub { my $n = shift; $b =~ /\b$n(?:\[0\])?\s*=\s*"([^"]*)"/i ? $1 : undef };
        push @{ $M{ $v->('mapTo') // $k } }, [$f, ($v->('baseColorMap') // $v->('colorMap') // $v->('diffuseMap')), $v->('detailMap'),
            ($vrai->($v->('alphaTest')) ? 'A' : '') . ($vrai->($v->('translucent')) ? 'T' : '') . ($vrai->($v->('doubleSided')) ? '2' : ''), $dir, 'Material',
            $fac->($v->('baseColorFactor'))] } }
printf "\nmateriaux : %d noms (mapTo)\n", scalar keys %M;
for my $n (sort { lc $a cmp lc $b } keys %M) { for my $e (@{ $M{$n} }) { my ($f, $c, $d, $fl, $dir, $cl, $fx) = @$e; my ($tc, $fc, $tl) = tex($c, $dir); my ($td) = tex($d, $dir);
    (my $fs = $f) =~ s{^\Q$L\E/}{}; $tc =~ s{^\Q$L\E/}{}; $td =~ s{^\Q$L\E/}{};
    printf "  %-26s %-3s %-5s %-34s %-12s %-9s detail %-30s (%s%s)\n", $n, $fl, $fx, $tc, $fc, $tl, $td, $fs, $cl eq 'Material' ? '' : ", $cl" } }
my %tx; for my $n (grep { /\.dds$/i && m{^\Q$L\E/} } keys %E) { my ($f) = dds(lire($n, 148)); $tx{$f}++ }
print "\ntextures .dds du niveau par format (! = non lu par tools/ptx.pl) :\n"; printf "  %-16s %d\n", $_, $tx{$_} for sort { $tx{$b} <=> $tx{$a} } keys %tx;
