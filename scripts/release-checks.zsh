# M15 step 5: the checks scripts/release.sh runs on the archive and the exported app, sourced by it and by
# scripts/test_release_checks.sh. Defines functions and constants only. The caller defines fail() (prints its
# arguments and exits 1) and, for check_signature and check_app_code, $team (the Developer ID team).
# M17: release.sh --dev (MMTVL Dev) runs check_no_updater_keys and check_bundle_id instead of check_updater_keys;
# everything else is shared.

# The app's own entitlements, as key=value (values too: apple-events=False fails).
app_entitlements=("com.apple.security.automation.apple-events=True")
# The only feed MMTVL reads (Config/Updater-Info.plist).
feed_url=https://github.com/dwolcot1/mmtvl/releases/latest/download/appcast.xml
# Sparkle's installer, relative to the app. It ships with com.apple.application-identifier, a restricted entitlement
# AMFI can't validate without a provisioning profile; release.sh strips it in the archive (strip_entitlements).
autoupdate=Contents/Frameworks/Sparkle.framework/Versions/B/Autoupdate

# Developer ID Application of the team, with the hardened runtime. $1: path, $2: name in messages.
check_signature() {
    local info line authority='' team_ok=0 runtime=0 flags=''
    info=$(codesign -dvv "$1" 2>&1) || fail "codesign can't read the signature of $2."
    for line in "${(@f)info}"; do
        if [[ -z $authority && $line == Authority=* ]]; then authority=${line#Authority=}; fi
        if [[ $line == "TeamIdentifier=${team}" ]]; then team_ok=1; fi
        if [[ $line == CodeDirectory* && $line =~ 'flags=0x[0-9a-f]+\(([a-z-]+,)*runtime(,[a-z-]+)*\)' ]]; then
            runtime=1
            flags=${MATCH}
        fi
    done
    [[ $authority == "Developer ID Application: "*"(${team})" ]] \
        || fail "$2 is signed by \"${authority:-nobody}\", not Developer ID Application (${team})."
    (( team_ok )) || fail "$2 isn't signed with TeamIdentifier=${team}."
    (( runtime )) || fail "$2 doesn't have the hardened runtime (flags runtime)."
    echo "  $2: Authority=${authority}, TeamIdentifier=${team}, ${flags}"
}

# The entitlements of $1 as sorted key=value lines (nothing: none). $2: name in messages.
entitlements_of() {
    local xml
    xml=$(codesign -d --entitlements - --xml "$1" 2>/dev/null) || fail "codesign can't read the entitlements of $2."
    print -rn -- "$xml" | python3 -I -c '
import plistlib, sys
data = sys.stdin.buffer.read()
for key, value in sorted((plistlib.loads(data) if data.strip() else {}).items()):
    print(f"{key}={value!r}")
' || fail "Can't parse the entitlements of $2."
}

# $1 must have exactly the entitlements $3… (key=value lines; none when none are given). $2: name in messages.
# Prints the entitlements it has, one "  <name>: key=value" line each.
check_entitlements() {
    local got want shown
    got=$(entitlements_of "$1" "$2") || exit 1
    want=''
    if (( $# > 2 )); then want=$(print -l -- "${@:3}" | sort); fi
    if [[ -n $got ]]; then print -r -- "$got" | sed "s|^|  $2: |"; fi
    if [[ $got != "$want" ]]; then
        shown=${got//$'\n'/, }
        want=${want//$'\n'/, }
        fail "$2 must have ${want:-no entitlements}; it has: ${shown:-none}"
    fi
}

# Every code item in the app except its main executable (check_signature "$app" covers that), one path per line:
# each .framework, .app and .xpc bundle, each Mach-O file and each other executable file (a script must be signed
# too), anywhere under Contents, dotfiles included. ** doesn't follow symlinks, so Versions/Current and a
# framework's top-level links aren't listed twice.
code_items() {
    local app=$1 main f
    local -a items
    main=$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Contents/Info.plist" 2>/dev/null) \
        || fail "No CFBundleExecutable in ${app:t}/Contents/Info.plist."
    items=("$app"/Contents/**/*.framework(ND/) "$app"/Contents/**/*.app(ND/) "$app"/Contents/**/*.xpc(ND/))
    for f in "$app"/Contents/**/*(ND.); do
        [[ $f == "$app/Contents/MacOS/$main" ]] && continue
        if [[ -x $f || $(file -b "$f") == *Mach-O* ]]; then items+=("$f"); fi
    done
    if (( ${#items} )); then print -rl -- "${items[@]}"; fi
}

# The exported app's code: Developer ID + runtime for the app and every item code_items lists; the app's
# entitlements exactly $app_entitlements, every other item none. $1: the app.
check_app_code() {
    local app=$1 list item
    local -a items
    list=$(code_items "$app") || exit 1
    items=(${(f)list})
    echo "Signatures:"
    check_signature "$app" "${app:t}"
    for item in "${items[@]}"; do
        check_signature "$item" "${item#$app/}"
    done
    echo "  $(( ${#items} + 1 )) code items checked"
    echo "Entitlements:"
    check_entitlements "$app" "${app:t}" "${app_entitlements[@]}"
    for item in "${items[@]}"; do
        check_entitlements "$item" "${item#$app/}"
    done
    echo "  the other ${#items} code items: none"
}

# Re-signs the Mach-O $1 ad hoc with the hardened runtime and its own identifier, and no entitlements (never --deep).
# Used on the archive's Autoupdate before the export, which then signs it Developer ID. $2: name in messages.
strip_entitlements() {
    local log
    log=$(codesign --force --sign - -o runtime --preserve-metadata=identifier "$1" 2>&1) \
        || { print -u2 -r -- "$log"; fail "codesign couldn't re-sign $2."; }
    check_entitlements "$1" "$2"
}

# Prints the public EdDSA key of the login Keychain's Sparkle key: generate_keys -p prints only the public key (it
# never creates a key). $1: Sparkle's bin folder.
sparkle_public_key() {
    local key
    key=$("$1/generate_keys" -p 2>&1) || fail "No Sparkle EdDSA key in the login Keychain (generate_keys -p:" \
        "${key//$'\n'/ }). Do step 4 of docs/plans/M15-software-updates.md first (generate_keys, backup, public key)."
    [[ $key =~ '^[A-Za-z0-9+/]{43}=$' ]] || fail "generate_keys -p didn't print a public key."
    print -r -- "$key"
}

# The updater keys in the Info.plist $1: SUPublicEDKey equal to $2 (the Keychain's public key; "-": a well-formed key,
# not compared, for the pre-bump check before Sparkle's tools exist), SURequireSignedFeed and
# SUVerifyUpdateBeforeExtraction true, SUFeedURL exactly $feed_url. Fails with every problem found.
check_updater_keys() {
    local problems
    problems=$(python3 -I -c '
import plistlib, re, sys
path, expected, feed = sys.argv[1:4]
with open(path, "rb") as f:
    info = plistlib.load(f)
edkey = r"[A-Za-z0-9+/]{43}="
if expected != "-" and not re.fullmatch(edkey, expected):
    print("the expected public key is not a 44-character base64 EdDSA key")
key = info.get("SUPublicEDKey")
if not isinstance(key, str) or not key:
    print("there is no SUPublicEDKey (until step 4 of docs/plans/M15-software-updates.md puts the public key in"
          " Config/Updater-Info.plist, every release stops here)")
elif not re.fullmatch(edkey, key):
    print("SUPublicEDKey is not a 44-character base64 EdDSA key")
elif expected != "-" and key != expected:
    print("SUPublicEDKey is not the public key of the Sparkle key in the login Keychain (generate_keys -p)")
for name in ("SURequireSignedFeed", "SUVerifyUpdateBeforeExtraction"):
    if info.get(name) is not True:
        print(f"{name} is not true")
if info.get("SUFeedURL") != feed:
    print(f"SUFeedURL is not {feed}")
' "$1" "$2" "$feed_url") || fail "Can't read the Info.plist ${1}."
    [[ -z $problems ]] || fail "The updater keys in ${1:t} are wrong: ${problems//$'\n'/; }."
}

# M17 L3: MMTVL Dev never updates itself, so its Info.plist $1 must have no updater key at all (no key starting "SU",
# Sparkle's prefix). Fails naming each one found.
check_no_updater_keys() {
    local found
    found=$(python3 -I -c '
import plistlib, sys
with open(sys.argv[1], "rb") as f:
    info = plistlib.load(f)
print(", ".join(sorted(k for k in info if k.startswith("SU"))))
' "$1") || fail "Can't read the Info.plist ${1}."
    [[ -z $found ]] || fail "${1:t} has updater keys (MMTVL Dev must have none): ${found}."
}

# M17 (security M-1): one build counter for production and Dev (Q46), so before the bump the number the bump starts
# from must be the highest anywhere a build may have been made: origin/master (fetch it first), local master and every
# other local branch (refs/heads; worktrees' branches included), each read from its committed project.pbxproj.
# Otherwise a number could be spent twice: a production release whose "Build N" commit isn't pushed yet, or a branch's
# "Build N (Dev)" not yet on master. Run from the repo. $1: the project file's path in the repo, $2: the build number
# the bump starts from (the working tree's), $3: the current branch's name (for the message). Fails naming the ref
# that is ahead; prints one line when nothing is.
check_build_counter() {
    local project=$1 current=$2 here=$3 ref n top=-1 top_ref=''
    local -a refs
    [[ $current == <-> ]] || fail "The build number ${current} isn't a number."
    git rev-parse --verify --quiet origin/master > /dev/null \
        || fail "No origin/master here (needed to check the build number); no build number was spent."
    refs=(origin/master ${(f)"$(git for-each-ref --format='%(refname:short)' refs/heads)"})
    for ref in "${refs[@]}"; do
        [[ -n $ref ]] || continue
        n=$(git show "${ref}:${project}" 2>/dev/null | grep -m1 -o 'CURRENT_PROJECT_VERSION = [0-9]*;' \
            | grep -o '[0-9]*') || continue
        [[ $n == <-> ]] || continue
        if (( n > top )); then top=$n; top_ref=$ref; fi
    done
    (( top >= 0 )) || fail "No CURRENT_PROJECT_VERSION in origin/master's or any local branch's ${project}."
    if (( current < top )); then
        fail "${top_ref} is at build ${top}, ${here} at build ${current}: that build number may already be spent." \
            "Bring ${top_ref}'s build commit to ${here} (and to master) first; no build number was spent."
    fi
    echo "Build counter: ${here} is at build ${current}; nothing on origin/master or a local branch is ahead"
}

# The Info.plist $1's CFBundleIdentifier must be exactly $2.
check_bundle_id() {
    local got
    got=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$1" 2>/dev/null) \
        || fail "No CFBundleIdentifier in ${1}."
    [[ $got == "$2" ]] || fail "${1:t} says bundle id ${got}, expected ${2}."
}

# Before the bump, so a missing or wrong key spends no build number: the source plist $1 (Config/Updater-Info.plist)
# must have SUPublicEDKey (read with PlistBuddy) and the other updater keys (check_updater_keys). SUPublicEDKey is
# compared with the login Keychain's key when Sparkle's tools are in $2; before the first resolve they aren't, and the
# comparison runs only after the export (on the exported Info.plist, which is what ships).
check_source_updater_keys() {
    local plist=$1 bin=$2 key
    /usr/libexec/PlistBuddy -c 'Print SUPublicEDKey' "$plist" > /dev/null 2>&1 \
        || fail "${plist} has no SUPublicEDKey: do step 4 of docs/plans/M15-software-updates.md first (put the" \
            "public key from generate_keys -p there). No build number was spent."
    if [[ -x $bin/generate_keys ]]; then
        key=$(sparkle_public_key "$bin") || exit 1
        check_updater_keys "$plist" "$key"
        echo "Updater keys in ${plist}: SUPublicEDKey is the login Keychain's key; signed feed, verify before" \
            "extraction, ${feed_url}"
    else
        check_updater_keys "$plist" -
        echo "Updater keys in ${plist}: signed feed, verify before extraction, ${feed_url}; SUPublicEDKey is compared" \
            "with the login Keychain's key after the archive (no ${bin}/generate_keys yet)"
    fi
}

# M24 (D70, L1, L2): What's New. MMTVL/Updates/whats-new.json is {"releases": [{"version": "1.5.0", "items": [...]}]};
# the app shows a version's items after an update, and make-appcast.sh writes them into the feed's plain-text
# description. Each item: 1 to 140 characters, all from this class (the same as ReleaseNotes.isPlain in
# MMTVL/Updates/WhatsNew.swift), so nothing in the feed needs escaping, and (stricter than the app) not blank and no
# space at either end. 1 to 6 items per version; each version listed once; the file at most 64 KB of real JSON.
whats_new_max_items=6
whats_new_max_length=140
whats_new_max_bytes=65536
whats_new_pattern='^[A-Za-z0-9 .,;:'\''"()/+%!?#-]+$'

# True when all of $1 matches whats_new_pattern, byte by byte (C locale: any non-ASCII byte is outside the class),
# with no NUL (zsh's =~ stops at one) and no space at either end (so not blank).
whats_new_plain() {
    local LC_ALL=C
    [[ $1 != *$'\0'* && $1 != ' '* && $1 != *' ' && $1 =~ $whats_new_pattern ]]
}

# Prints the items of version $2 in the whats-new.json $1, one per line, after checking them against L2. The file must
# be JSON (plutil would also read a binary or XML plist) of at most whats_new_max_bytes. Read with plutil (each value's
# type is checked, and the exact string is kept: a trailing line break can't be lost); the JSON is never evaluated.
# Fails naming the problem (never quoting an item's text).
whats_new_items() {
    local json=$1 version=$2 count found=-1 i n v item size
    local -a items
    local -A seen
    [[ $json == /* ]] || json=./$json   # never taken as an option
    [[ -f $json && -s $json ]] || fail "No What's New file at ${json}."
    size=$(stat -f %z "$json") || fail "Can't read the size of ${json:t}."
    (( size <= whats_new_max_bytes )) || fail "${json:t} has ${size} bytes; at most ${whats_new_max_bytes}."
    # Real JSON, and no key repeated in any object: plutil takes the last of a repeated key and the app's JSONDecoder
    # the first, so the feed could say something the bundled notes don't (security L-1). Exit 3: a repeated key.
    local json_rc=0
    python3 -I -c 'import json, sys
def pairs(items):
    keys = [k for k, _ in items]
    if len(keys) != len(set(keys)):
        sys.exit(3)
    return dict(items)
try:
    json.loads(open(sys.argv[1], "rb").read().decode("utf-8"), object_pairs_hook=pairs)
except ValueError:
    sys.exit(1)' "$json" 2> /dev/null || json_rc=$?
    (( json_rc != 3 )) || fail "${json:t} repeats a key in one of its objects."
    (( json_rc == 0 )) || fail "${json:t} isn't UTF-8 JSON."
    count=$(plutil -extract releases raw -expect array -o - "$json" 2> /dev/null) \
        || fail "${json:t} has no \"releases\" array."
    [[ $count == <-> ]] || fail "Can't count the releases in ${json:t}."
    for (( i = 0; i < count; i++ )); do
        # The '.' keeps a trailing line break in the value from being stripped by $(...).
        v=$(plutil -extract "releases.${i}.version" raw -expect string -n -o - "$json" 2> /dev/null && print -n .) \
            || fail "Release ${i} in ${json:t} has no \"version\" string."
        v=${v%.}
        [[ -n $v && $v != *$'\0'* ]] || fail "Release ${i} in ${json:t} has an empty version or one with a NUL."
        (( ! ${+seen[$v]} )) || fail "${json:t} lists version ${v} twice (releases ${seen[$v]} and ${i})."
        seen[$v]=$i
        if [[ $v == "$version" ]]; then found=$i; fi
    done
    (( found >= 0 )) || fail "${json:t} has no entry for version ${version}: add its notes (at most" \
        "${whats_new_max_items} plain sentences) to MMTVL/Updates/whats-new.json."
    n=$(plutil -extract "releases.${found}.items" raw -expect array -o - "$json" 2> /dev/null) \
        || fail "The ${version} entry in ${json:t} has no \"items\" array."
    [[ $n == <-> ]] || fail "Can't count the ${version} items in ${json:t}."
    (( n >= 1 )) || fail "The ${version} entry in ${json:t} has no items."
    (( n <= whats_new_max_items )) || fail "The ${version} entry in ${json:t} has ${n} items; at most" \
        "${whats_new_max_items}."
    for (( i = 0; i < n; i++ )); do
        item=$(plutil -extract "releases.${found}.items.${i}" raw -expect string -n -o - "$json" 2> /dev/null \
            && print -n .) || fail "Item $((i + 1)) of ${version} in ${json:t} isn't a string."
        item=${item%.}
        [[ -n $item ]] || fail "Item $((i + 1)) of ${version} in ${json:t} is empty."
        # The whole item must match (anchored), byte by byte.
        whats_new_plain "$item" \
            || fail "Item $((i + 1)) of ${version} in ${json:t} has a character outside" \
                "A-Z a-z 0-9, space and . , ; : ' \" ( ) / + % ! ? # - (no <, > or &, no line breaks, no symbols," \
                "no NUL), or a space at either end."
        (( ${#item} <= whats_new_max_length )) || fail "Item $((i + 1)) of ${version} in ${json:t} has ${#item}" \
            "characters; at most ${whats_new_max_length}."
        items+=("$item")
    done
    print -r -l -- "${items[@]}"
}

# Before the bump, so a missing or bad entry spends no build number: the source whats-new.json $1 must have plain
# notes for version $2 (the MARKETING_VERSION being released), as make-appcast.sh will require of the zip.
check_whats_new() {
    local notes
    notes=$(whats_new_items "$1" "$2") || exit 1
    echo "What's New in ${1}: ${#${(f)notes}} notes for ${2}"
}
