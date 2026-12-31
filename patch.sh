#!/usr/bin/env bash
# Installe (ou retire) le mod "nurburgring". Aucune dependance hors outils de base.
#   ./patch.sh                    installe dans /mnt/proton/TT3
#   ./patch.sh --retirer          desinstalle (remet le jeu dans l'etat d'avant)
#   ./patch.sh /autre/dossier [--retirer]
# Pour chaque fichier du mod : copie en vrac dans le jeu, puis masque l'entree du PKG
# (1 octet : premier caractere du nom -> '#') ; un fichier absent des PKG (liste de
# ressources PACLOG) est seulement remplace. Un fichier en vrac deja present est
# sauvegarde a cote (.avant_nurburgring) et remis en place a la desinstallation.
set -euo pipefail

GAME=/mnt/proton/TT3; REMOVE=0
for a in "$@"; do if [ "$a" = --retirer ]; then REMOVE=1; else GAME=$a; fi; done
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SUF=.avant_nurburgring

die() { echo "ERREUR: $*" >&2; exit 1; }
sub() {  # element existant quelle que soit la casse, sinon le nom demande
    local hit; hit=$(find "$1" -maxdepth 1 -mindepth 1 -iname "$2" -print -quit 2>/dev/null || true)
    echo "${hit:-$1/$2}"
}
target() {  # chemin dans le jeu d'un fichier du mod, en reprenant les dossiers existants (Common, LEVELS...)
    local p=$GAME c; local IFS=/
    for c in $1; do p=$(sub "$p" "$c"); done
    echo "$p"
}

[ -d "$GAME" ] || die "dossier du jeu introuvable: $GAME"
PKGDIR=$(sub "$(sub "$(sub "$GAME" WIN32)" PKG)" CHUNK_0)
[ -d "$PKGDIR" ] || die "dossier des PKG introuvable: $PKGDIR"
STATE="$GAME/nurburgring.etat"
for o in autoroute ligne_droite; do [ ! -f "$GAME/$o.etat" ] || die "le mod $o est installe (memes fichiers de Clypse section 1) : le retirer d abord (../$o/patch.sh --retirer)"; done

mapfile -t FILES < <(cd "$HERE" && find COMMON WIN32 -type f 2>/dev/null | sort)
[ "${#FILES[@]}" -gt 0 ] || die "aucun fichier du mod a cote du script"

# --- reperage d'une entree dans les PKG, sans rien ecrire : remplit L_PKG, L_OFF, L_CUR
locate() {
    local name=${1//\//\\}; local first=${name:0:1} tail=${name:1} pkg isize h cur; L_PKG=; L_OFF=; L_CUR=
    for pkg in "$PKGDIR"/*.PKG "$PKGDIR"/*.pkg; do
        [ -f "$pkg" ] || continue
        [ "$(head -c 4 "$pkg")" = PPKG ] || continue
        isize=$(od -An -tu4 -j12 -N4 "$pkg" | tr -d ' ')
        mapfile -t hits < <(head -c $((48 + isize)) "$pkg" | grep -aboF -- "$tail" | cut -d: -f1 || true)
        for h in "${hits[@]}"; do
            cur=$(dd if="$pkg" bs=1 skip=$((h - 1)) count=1 2>/dev/null)
            if [ "$cur" = "$first" ] || [ "$cur" = '#' ]; then
                [ -z "$L_PKG" ] || die "entree en double dans les PKG: $name"
                L_PKG=$pkg; L_OFF=$((h - 1)); L_CUR=$cur
            fi
        done
    done
    [ -n "$L_PKG" ] || L_CUR=-              # absent des PKG : fichier qui n'existe qu'en vrac (PACLOG)
}
declare -a E_PKG E_OFF E_CUR
for i in "${!FILES[@]}"; do
    locate "${FILES[$i]}"; E_PKG[$i]=$L_PKG; E_OFF[$i]=$L_OFF; E_CUR[$i]=$L_CUR
    [ -n "$L_PKG" ] || [ -f "$(target "${FILES[$i]}")" ] || echo "nouveau fichier (absent du jeu) : ${FILES[$i]}"
done
undo() {  # remet un fichier installe dans l'etat note : chemin du mod, etat d'avant ('-' = hors PKG)
    local f=$1 was=$2 dst; dst=$(target "$f"); locate "$f"
    if [ -f "$dst$SUF" ]; then mv -f "$dst$SUF" "$dst"; echo "remis : $dst"
    elif [ "$was" != '#' ]; then rm -f "$dst"; echo "supprime : $dst"
    else echo "ATTENTION: entree deja masquee avant l'installation et pas de sauvegarde, fichier laisse : $dst"; return; fi
    [ -z "$L_PKG" ] || [ "$was" = - ] || setbyte "$L_PKG" "$L_OFF" "$was"
}
setbyte() { printf '%s' "$3" | dd of="$1" bs=1 seek="$2" conv=notrunc 2>/dev/null; }

if [ "$REMOVE" -eq 1 ]; then
    [ -f "$STATE" ] || die "aucune installation enregistree ($STATE absent)"
    while IFS='|' read -r f was; do [ -n "$f" ] && undo "$f" "$was"; done < "$STATE"
    rm -f "$STATE"
    echo "Mod retire."
else
    if [ -f "$STATE" ]; then                                 # fichiers d'une version precedente du mod
        keep=$(mktemp)
        while IFS='|' read -r f was; do
            [ -n "$f" ] || continue
            if [ -f "$HERE/$f" ]; then echo "$f|$was" >> "$keep"; else undo "$f" "$was"; fi
        done < "$STATE"
        mv -f "$keep" "$STATE"
    fi
    for i in "${!FILES[@]}"; do
        f=${FILES[$i]}; dst=$(target "$f")
        if ! grep -qF -- "$f|" "$STATE" 2>/dev/null; then       # premiere installation de ce fichier :
            echo "$f|${E_CUR[$i]}" >> "$STATE"                   # etat d'avant, et sauvegarde de l'original
            if [ -f "$dst" ] && [ ! -f "$dst$SUF" ] && ! cmp -s "$HERE/$f" "$dst"; then cp -p "$dst" "$dst$SUF"; fi
        fi
        mkdir -p "$(dirname "$dst")"
        cp "$HERE/$f" "$dst"                                   # le fichier d'abord
        cmp -s "$HERE/$f" "$dst" || die "copie incomplete vers $dst"
        if [ -n "${E_PKG[$i]}" ]; then
            setbyte "${E_PKG[$i]}" "${E_OFF[$i]}" '#'          # puis le masquage
            echo "installe : $dst  (${E_PKG[$i]##*/}, octet ${E_OFF[$i]}, etait '${E_CUR[$i]}')"
        elif [ -f "$dst$SUF" ]; then echo "installe : $dst  (fichier en vrac, original sauvegarde)"
        else echo "installe : $dst  (nouveau fichier)"; fi
    done
    echo "Mod installe : ${#FILES[@]} fichiers."
fi
