#!/bin/zsh
# M15 step 5, M24 step 9: tests scripts/make-appcast.sh, unsigned (MMTVL_APPCAST_UNSIGNED=1), on dummy zips in a temp
# dir (M24: with a whats-new.json, whose notes become the plain-text description, or refusals).
#
#   zsh scripts/test_make_appcast.sh
#
# Prints "make-appcast: N checks passed", or each failed check and exits 1.
set -euo pipefail

script=${0:A:h}/make-appcast.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export MMTVL_APPCAST_UNSIGNED=1

passed=0 failed=0
check() {  # $1: description, $2: actual, $3: expected
    if [[ $2 == "$3" ]]; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
        print -u2 -- "FAIL: $1: got \"$2\", expected \"$3\""
    fi
}
xpath() { xmllint --xpath "$1" "$feed" 2>/dev/null || true; }

# A real zip, like release.sh makes (ditto), of a dummy app whose Info.plist says 1.4.0 build 45, with a whats-new.json
# (M24) that has an older entry and 1.4.0's three items (every allowed punctuation mark among them).
items=("First note, with a comma." "Quotes \"x\" and 'y' (a/b) +5% #1! Really? Yes; ok: done-" "Third note.")
whats_new() {  # $1: the version of the entry with items $2…; an older 1.3.0 entry always follows it
    local version=$1 item json='{"releases": [{"version": "'$1'", "items": ['
    shift
    for item in "$@"; do json+=$(python3 -I -c 'import json, sys; print(json.dumps(sys.argv[1]))' "$item")", "; done
    json=${json%, }'], "extra": 1}, {"version": "1.3.0", "items": ["Old note."]}]}'
    print -r -- "$json"
}
app_zip() {  # $1: the zip; $2: the whats-new.json text ("-": none in the app; "@<file>": a copy of that file)
    local src=$tmp/app-src-${1:t:r}
    mkdir -p "$src/MMTVL.app/Contents/Resources"
    plutil -create xml1 "$src/MMTVL.app/Contents/Info.plist"
    plutil -insert CFBundleVersion -string 45 "$src/MMTVL.app/Contents/Info.plist"
    plutil -insert CFBundleShortVersionString -string 1.4.0 "$src/MMTVL.app/Contents/Info.plist"
    if [[ $2 == @* ]]; then
        cp "${2#@}" "$src/MMTVL.app/Contents/Resources/whats-new.json"
    elif [[ $2 != - ]]; then
        print -r -- "$2" > "$src/MMTVL.app/Contents/Resources/whats-new.json"
    fi
    ditto -c -k --sequesterRsrc --keepParent "$src/MMTVL.app" "$1"
}
zip=$tmp/MMTVL-1.4.0-build45.zip
app_zip "$zip" "$(whats_new 1.4.0 "${items[@]}")"
size=$(stat -f %z "$zip")
feed=$tmp/appcast.xml

rc=0
zsh "$script" "$zip" v1.4.0 1.4.0 45 "$feed" > "$tmp/out.txt" 2> "$tmp/err.txt" || rc=$?
check "runs unsigned" "$rc" 0
check "well-formed" "$(xmllint --noout "$feed" > /dev/null 2>&1 && echo ok)" ok
check "one item" "$(xpath 'count(/rss/channel/item)')" 1
check "title" "$(xpath 'string(/rss/channel/item/title)')" "MMTVL 1.4.0"
check "version (build)" "$(xpath 'string(/rss/channel/item/*[local-name()="version"])')" 45
check "shortVersionString" "$(xpath 'string(/rss/channel/item/*[local-name()="shortVersionString"])')" 1.4.0
check "minimumSystemVersion" "$(xpath 'string(/rss/channel/item/*[local-name()="minimumSystemVersion"])')" 26.0.0
check "link" "$(xpath 'string(/rss/channel/item/link)')" "https://github.com/dwolcot1/mmtvl/releases/tag/v1.4.0"
check "enclosure url" "$(xpath 'string(/rss/channel/item/enclosure/@url)')" \
    "https://github.com/dwolcot1/mmtvl/releases/download/v1.4.0/MMTVL-1.4.0-build45.zip"
check "enclosure length = file size" "$(xpath 'string(/rss/channel/item/enclosure/@length)')" "$size"
check "enclosure type" "$(xpath 'string(/rss/channel/item/enclosure/@type)')" application/octet-stream
check "unsigned: no edSignature" "$(xpath 'count(//@*[local-name()="edSignature"])')" 0
check "unsigned: no feed signature" "$(grep -c 'sparkle-signatures' "$feed" || true)" 0
check "the sparkle namespace" "$(xpath 'namespace-uri(/rss/channel/item/*[local-name()="version"])')" \
    "http://www.andymatuschak.org/xml-namespaces/sparkle"
check "pubDate is RFC 822" \
    "$([[ $(xpath 'string(/rss/channel/item/pubDate)') =~ '^[A-Z][a-z]{2}, [0-9]{2} [A-Z][a-z]{2} [0-9]{4} [0-9]{2}:[0-9]{2}:[0-9]{2} \+0000$' ]] && echo ok)" ok
# M24 (D70): one plain-text description, the 1.4.0 items one per line (continuation lines at column 0).
check "one description" "$(xpath 'count(//description)')" 1
check "the description is in the item" "$(xpath 'count(/rss/channel/item/description)')" 1
check "description format" "$(xpath 'string(/rss/channel/item/description/@*[local-name()="format"])')" plain-text
check "description format is sparkle's" \
    "$(xpath 'namespace-uri(/rss/channel/item/description/@*[local-name()="format"])')" \
    "http://www.andymatuschak.org/xml-namespaces/sparkle"
check "description = the items joined by line breaks" "$(xpath 'string(/rss/channel/item/description)')" \
    "${(F)items}"
check "a continuation line starts at column 0" "$(grep -c -x -F -- "${items[2]}" "$feed" || true)" 1
check "no other version's notes" "$(grep -c 'Old note' "$feed" || true)" 0
check "no releaseNotesLink" "$(xpath 'count(//*[local-name()="releaseNotesLink" or local-name()="fullReleaseNotesLink"])')" 0
check "no installationType" "$(grep -c 'installationType' "$feed" || true)" 0
check "no deltas" "$(xpath 'count(//*[local-name()="deltas"])')" 0
check "says it's unsigned" "$(grep -c 'NOT signed' "$tmp/err.txt" || true)" 1

# Another tag (MMTVL_RELEASE_TAG in release.sh) changes only the link and the enclosure's folder.
zsh "$script" "$zip" v1.4.0-update-test 1.4.0 45 "$feed" > /dev/null 2>&1
check "test tag: link" "$(xpath 'string(/rss/channel/item/link)')" \
    "https://github.com/dwolcot1/mmtvl/releases/tag/v1.4.0-update-test"
check "test tag: enclosure url" "$(xpath 'string(/rss/channel/item/enclosure/@url)')" \
    "https://github.com/dwolcot1/mmtvl/releases/download/v1.4.0-update-test/MMTVL-1.4.0-build45.zip"

# Refusals (N5: zip only), each leaving no feed behind.
refuses() {  # $1: description, then make-appcast's arguments
    local what=$1; shift
    rm -f "$tmp/refused.xml"
    if zsh "$script" "$@" > /dev/null 2>&1; then
        check "$what: refused" accepted refused
    else
        check "$what: refused" refused refused
    fi
    check "$what: no feed written" "$([[ -e $tmp/refused.xml ]] && echo written || echo none)" none
}
mkdir -p "$tmp/bare/MMTVL.app/Contents"
print -r -- "no Info.plist" > "$tmp/bare/MMTVL.app/Contents/README"
ditto -c -k --sequesterRsrc --keepParent "$tmp/bare/MMTVL.app" "$tmp/bare.zip"
cp "$zip" "$tmp/MMTVL-1.4.0-build45.pkg"
cp "$zip" "$tmp/MMTVL-1.4.0-build45.dmg"
print -r -- "not a zip" > "$tmp/fake.zip"
refuses ".pkg" "$tmp/MMTVL-1.4.0-build45.pkg" v1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses ".dmg" "$tmp/MMTVL-1.4.0-build45.dmg" v1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses "a .zip that isn't a zip" "$tmp/fake.zip" v1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses "a missing zip" "$tmp/missing.zip" v1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses "a bad version" "$zip" v1.4.0 '1.4.0<x>' 45 "$tmp/refused.xml"
refuses "a bad build" "$zip" v1.4.0 1.4.0 45a "$tmp/refused.xml"
refuses "a bad tag" "$zip" 'v1.4.0"/>' 1.4.0 45 "$tmp/refused.xml"
refuses "a tag without v" "$zip" 1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses "a Roku tag" "$zip" roku-v0.1-build6 1.4.0 45 "$tmp/refused.xml"
refuses "the zip holds another build" "$zip" v1.4.0 1.4.0 46 "$tmp/refused.xml"
refuses "the zip holds another version" "$zip" v1.4.1 1.4.1 45 "$tmp/refused.xml"
refuses "a zip without MMTVL.app's Info.plist" "$tmp/bare.zip" v1.4.0 1.4.0 45 "$tmp/refused.xml"
refuses "too few arguments" "$zip" v1.4.0 1.4.0 45

# M24 (L1, L2): the notes come from the zip's whats-new.json; each break of the rule is refused, writing no feed.
long140=$(printf 'a%.0s' {1..139}).
notes_refused() {  # $1: description, $2: the whats-new.json text ("-": none in the app)
    local z=$tmp/notes-$((++notes_n)).zip
    app_zip "$z" "$2"
    refuses "$1" "$z" v1.4.0 1.4.0 45 "$tmp/refused.xml"
}
notes_n=0
notes_refused "no whats-new.json in the zip" -
notes_refused "an empty whats-new.json" ""
notes_refused "whats-new.json isn't JSON" "not json"
notes_refused "no entry for the version" "$(whats_new 1.4.1 "One note.")"
notes_refused "an entry without items" '{"releases": [{"version": "1.4.0"}]}'
notes_refused "no items" "$(whats_new 1.4.0)"
notes_refused "7 items" "$(whats_new 1.4.0 One. Two. Three. Four. Five. Six. Seven.)"
notes_refused "an empty item" "$(whats_new 1.4.0 "One." "")"
notes_refused "a 141-character item" "$(whats_new 1.4.0 "${long140}x")"
notes_refused "an item with <" "$(whats_new 1.4.0 "A <b>bold</b> note.")"
notes_refused "an item with >" "$(whats_new 1.4.0 "A -> B.")"
notes_refused "an item with &" "$(whats_new 1.4.0 "Fish & chips.")"
notes_refused "an item with a non-ASCII character" "$(whats_new 1.4.0 "Café.")"
notes_refused "an item with a line break" "$(whats_new 1.4.0 $'One.\nTwo.')"
notes_refused "an item ending in a line break" "$(whats_new 1.4.0 $'One.\n')"
notes_refused "an item with a tab" "$(whats_new 1.4.0 $'One.\tTwo.')"
notes_refused "an item that isn't a string" '{"releases": [{"version": "1.4.0", "items": [5]}]}'
notes_refused "a version that isn't a string" '{"releases": [{"version": 1.4, "items": ["One."]}]}'
# Review findings 1-4 (step 9): plists that aren't JSON (a binary one holding a NUL before markup), blank items and
# spaces at either end, a version listed twice, a file over the size cap.
plist_notes() {  # $1: file, $2: plistlib format (FMT_BINARY, FMT_XML), $3: the 1.4.0 item ("\0" becomes a NUL)
    python3 -I -c 'import plistlib, sys
with open(sys.argv[1], "wb") as f:
    plistlib.dump({"releases": [{"version": "1.4.0", "items": [sys.argv[3].replace("\\0", "\0")]}]}, f,
                  fmt=getattr(plistlib, sys.argv[2]))' "$1" "$2" "$3"
}
plist_notes "$tmp/binary.plist" FMT_BINARY 'Hi\0</description><evil/>'
plist_notes "$tmp/xml.plist" FMT_XML 'A good note.'
notes_refused "a binary plist holding a NUL and markup" "@$tmp/binary.plist"
notes_refused "an XML plist with good content" "@$tmp/xml.plist"
notes_refused "an item with a NUL" '{"releases": [{"version": "1.4.0", "items": ["Hi\u0000x"]}]}'
# Security L-1: a key repeated in any object (plutil reads the last, the app's JSONDecoder the first).
notes_refused "a repeated items key" \
    '{"releases": [{"version": "1.4.0", "items": ["Good one."], "items": ["Other one."]}]}'
notes_refused "a repeated version key" '{"releases": [{"version": "1.3.0", "version": "1.4.0", "items": ["Good one."]}]}'
notes_refused "a repeated releases key" \
    '{"releases": [{"version": "1.4.0", "items": ["Good one."]}], "releases": [{"version": "1.4.0", "items": ["Other one."]}]}'
notes_refused "a blank item" "$(whats_new 1.4.0 " ")"
notes_refused "an item with a leading space" "$(whats_new 1.4.0 " x")"
notes_refused "an item with a trailing space" "$(whats_new 1.4.0 "x ")"
notes_refused "a version listed twice" \
    '{"releases": [{"version": "1.4.0", "items": ["Good."]}, {"version": "1.4.0", "items": ["Bad <b>."]}]}'
python3 -I -c 'import json, sys
r = [{"version": "1.4.0", "items": ["One."]}] + [{"version": "0.%d" % i, "items": ["x."]} for i in range(3000)]
open(sys.argv[1], "w").write(json.dumps({"releases": r}))' "$tmp/big.json"
notes_refused "a whats-new.json over the size cap" "@$tmp/big.json"

# Security finding 5: relative paths that start with "-" are files, not options.
cp "$zip" "$tmp/-MMTVL-1.4.0-build45.zip"
rc=0
(cd "$tmp" && zsh "$script" -MMTVL-1.4.0-build45.zip v1.4.0 1.4.0 45 -dash.xml > /dev/null 2>&1) || rc=$?
check "a zip and a feed named -…: runs" "$rc" 0
check "a zip and a feed named -…: feed written" "$([[ -s $tmp/-dash.xml ]] && echo yes)" yes

# The limits themselves are allowed: 6 items, 140 characters.
rm -f "$tmp/limits.xml"
app_zip "$tmp/limits.zip" "$(whats_new 1.4.0 "$long140" Two. Three. Four. Five. Six.)"
rc=0
zsh "$script" "$tmp/limits.zip" v1.4.0 1.4.0 45 "$tmp/limits.xml" > /dev/null 2>&1 || rc=$?
check "6 items, one of 140 characters: accepted" "$rc" 0
limits=$(xmllint --xpath 'string(/rss/channel/item/description)' "$tmp/limits.xml" 2> /dev/null || true)
check "6 items: 6 lines" "${#${(f)limits}}" 6
check "6 items: the 140-character one is whole" "${${(f)limits}[1]}" "$long140"

# Signed mode without the tools fails before writing anything.
rm -f "$tmp/refused.xml"
if MMTVL_APPCAST_UNSIGNED= MMTVL_SPARKLE_BIN=$tmp/no-such-bin zsh "$script" "$zip" v1.4.0 1.4.0 45 "$tmp/refused.xml" \
    > /dev/null 2>&1; then
    check "signed without sign_update: refused" accepted refused
else
    check "signed without sign_update: refused" refused refused
fi
check "signed without sign_update: no feed written" "$([[ -e $tmp/refused.xml ]] && echo written || echo none)" none

if (( failed )); then
    print -u2 -- "make-appcast: ${failed} of $((passed + failed)) checks failed"
    exit 1
fi
echo "make-appcast: ${passed} checks passed"
