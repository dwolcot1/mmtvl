#!/bin/sh
# verify-checksums.sh: recompute the tree SHA-256 of every xcframework in Frameworks/ and compare it with
# checksums.txt (M17 step 1.1). Exits 1 naming each mismatch, each xcframework missing on one side, and
# each symlink that is dangling or points outside its own xcframework. Plain sh + shasum, no dependencies.
#
# Tree hash of X.xcframework (the documented command; `tree_hash` below is exactly this):
#   cd X.xcframework && find . \( -type f -o -type l \) | LC_ALL=C sort | while IFS= read -r p; do
#     if [ -L "$p" ]; then printf 'L %s -> %s\n' "$p" "$(readlink "$p")"
#     else printf 'F %s %s\n' "$p" "$(shasum -a 256 < "$p" | cut -d' ' -f1)"; fi
#   done | shasum -a 256
# Every regular file contributes its path and content hash; every symlink its path and readlink target.
#
# Usage: ./verify-checksums.sh            verify
#        ./verify-checksums.sh --print    print "<tree-sha256>  <name>.xcframework" for each (to write checksums.txt)

set -u
LC_ALL=C
export LC_ALL
here=$(cd "$(dirname "$0")" && pwd -P)
fw="$here/Frameworks"
sums="$here/checksums.txt"

tree_hash() {
    (cd "$1" && find . \( -type f -o -type l \) | LC_ALL=C sort | while IFS= read -r p; do
        if [ -L "$p" ]; then printf 'L %s -> %s\n' "$p" "$(readlink "$p")"
        else printf 'F %s %s\n' "$p" "$(shasum -a 256 < "$p" | cut -d' ' -f1)"; fi
    done | shasum -a 256 | cut -d' ' -f1)
}

# Prints a line for each symlink in $1 that is dangling or resolves outside $1.
bad_links() {
    root=$(cd "$1" && pwd -P)
    find "$1" -type l | while IFS= read -r l; do
        t=$(readlink "$l")
        case "$t" in /*) dest="$t" ;; *) dest="$(dirname "$l")/$t" ;; esac
        if [ -d "$dest" ]; then real=$(cd "$dest" 2>/dev/null && pwd -P)
        elif [ -e "$dest" ]; then real="$(cd "$(dirname "$dest")" 2>/dev/null && pwd -P)/$(basename "$dest")"
        else echo "dangling symlink: ${l#"$fw"/} -> $t"; continue; fi
        case "$real/" in "$root"/*) ;; *) echo "symlink outside its xcframework: ${l#"$fw"/} -> $t" ;; esac
    done
}

[ -d "$fw" ] || { echo "verify-checksums: no Frameworks/ folder at $fw"; exit 1; }

if [ "${1:-}" = "--print" ]; then
    for x in $(cd "$fw" && ls -d *.xcframework | LC_ALL=C sort); do
        printf '%s  %s\n' "$(tree_hash "$fw/$x")" "$x"
    done
    exit 0
fi

[ -f "$sums" ] || { echo "verify-checksums: no checksums.txt"; exit 1; }
fail=0; n=0
for x in $(cd "$fw" && ls -d *.xcframework | LC_ALL=C sort); do
    n=$((n + 1))
    want=$(awk -v x="$x" '!/^#/ && $NF == x { print $1 }' "$sums")
    if [ -z "$want" ]; then echo "not in checksums.txt: $x"; fail=1; continue; fi
    got=$(tree_hash "$fw/$x")
    if [ "$got" != "$want" ]; then echo "MISMATCH $x: expected $want, got $got"; fail=1; fi
    links=$(bad_links "$fw/$x")
    if [ -n "$links" ]; then echo "$links"; fail=1; fi
done
for x in $(awk '!/^#/ && NF { print $NF }' "$sums"); do
    [ -d "$fw/$x" ] || { echo "missing from Frameworks/: $x"; fail=1; }
done
if [ "$fail" -ne 0 ]; then echo "verify-checksums: FAILED"; exit 1; fi
echo "verify-checksums: OK, $n xcframeworks match checksums.txt, no symlink leaves its xcframework"
