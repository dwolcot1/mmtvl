#!/bin/zsh
# M15 step 5: tests scripts/release-checks.zsh (the checks scripts/release.sh runs on the archive and the export),
# with fixture plists, a fixture app bundle signed ad hoc in a temp dir, and stand-in generate_keys scripts.
#
#   zsh scripts/test_release_checks.sh
#
# Prints "release-checks: N checks passed", or each failed check and exits 1. Signs only files in its temp dir, ad hoc;
# never uses a signing identity or the Keychain.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { print -u2 -- "release.sh: $*"; exit 1; }
team=H846CY8RB4
source "${0:A:h}/release-checks.zsh"

passed=0 failed=0
check() {  # $1: description, $2: actual, $3: expected
    if [[ $2 == "$3" ]]; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
        print -u2 -- "FAIL: $1: got \"$2\", expected \"$3\""
    fi
}
# Runs "$@" in a subshell (fail exits it); sets $rc and $err (its stderr) and $output (its stdout).
run() {
    rc=0
    output=$( ( "$@" ) 2> "$tmp/err" ) || rc=$?
    err=$(< "$tmp/err")
}

# --- check_updater_keys: fixture Info.plists -------------------------------------------------------------------
key=$(printf 'A%.0s' {1..43})=   # a made-up 44-character base64 key
other=$(printf 'B%.0s' {1..43})=
plist() {  # $1: file, then key type value triples (type: string, bool)
    local file=$1; shift
    plutil -create xml1 "$file"
    while (( $# >= 3 )); do plutil -insert "$1" "-$2" "$3" "$file"; shift 3; done
}
good=(SUPublicEDKey string "$key" SURequireSignedFeed bool YES SUVerifyUpdateBeforeExtraction bool YES
      SUFeedURL string "$feed_url")
plist "$tmp/good.plist" "${good[@]}"
run check_updater_keys "$tmp/good.plist" "$key"
check "good plist passes" "$rc" 0

plist "$tmp/other-key.plist" SUPublicEDKey string "$other" "${good[@]:3}"
run check_updater_keys "$tmp/other-key.plist" "$key"
check "another key fails" "$rc" 1
check "another key: says so" "$([[ $err == *"SUPublicEDKey is not the public key"* ]] && echo yes)" yes

plist "$tmp/no-key.plist" "${good[@]:3}"
run check_updater_keys "$tmp/no-key.plist" "$key"
check "no SUPublicEDKey fails" "$rc" 1
check "no SUPublicEDKey: points to step 4" "$([[ $err == *"no SUPublicEDKey"*"step 4"* ]] && echo yes)" yes

plist "$tmp/empty-key.plist" SUPublicEDKey string '' "${good[@]:3}"
run check_updater_keys "$tmp/empty-key.plist" "$key"
check "empty SUPublicEDKey fails" "$rc" 1

plist "$tmp/unsigned-feed.plist" SUPublicEDKey string "$key" SURequireSignedFeed bool NO \
    SUVerifyUpdateBeforeExtraction bool YES SUFeedURL string "$feed_url"
run check_updater_keys "$tmp/unsigned-feed.plist" "$key"
check "SURequireSignedFeed false fails" "$rc" 1
check "SURequireSignedFeed false: says so" "$([[ $err == *"SURequireSignedFeed is not true"* ]] && echo yes)" yes

plist "$tmp/string-true.plist" SUPublicEDKey string "$key" SURequireSignedFeed string true \
    SUVerifyUpdateBeforeExtraction bool YES SUFeedURL string "$feed_url"
run check_updater_keys "$tmp/string-true.plist" "$key"
check "SURequireSignedFeed as a string fails" "$rc" 1

plist "$tmp/no-verify.plist" SUPublicEDKey string "$key" SURequireSignedFeed bool YES SUFeedURL string "$feed_url"
run check_updater_keys "$tmp/no-verify.plist" "$key"
check "no SUVerifyUpdateBeforeExtraction fails" "$rc" 1
check "no SUVerifyUpdateBeforeExtraction: says so" \
    "$([[ $err == *"SUVerifyUpdateBeforeExtraction is not true"* ]] && echo yes)" yes

plist "$tmp/test-feed.plist" "${good[@]:0:9}" SUFeedURL string \
    https://github.com/dwolcot1/mmtvl/releases/download/v1.4.0-update-test/appcast.xml
run check_updater_keys "$tmp/test-feed.plist" "$key"
check "another feed URL fails" "$rc" 1
check "another feed URL: says so" "$([[ $err == *"SUFeedURL is not $feed_url"* ]] && echo yes)" yes

run check_updater_keys "$tmp/good.plist" not-a-key
check "a malformed expected key fails" "$rc" 1

run check_updater_keys "$tmp/missing.plist" "$key"
check "a missing plist fails" "$rc" 1

# --- sparkle_public_key: stand-in generate_keys ---------------------------------------------------------------
fake_keys() {  # $1: folder, $2: what generate_keys -p prints, $3: its exit status
    mkdir -p "$1"
    print -r -- "#!/bin/zsh
[[ \$1 == -p && \$# == 1 ]] || { echo 'called without -p'; exit 2; }
print -r -- '$2'
exit $3" > "$1/generate_keys"
    chmod +x "$1/generate_keys"
}
fake_keys "$tmp/keys-ok" "$key" 0
run sparkle_public_key "$tmp/keys-ok"
check "public key: printed" "$rc $output" "0 $key"
fake_keys "$tmp/keys-none" "ERROR: No existing signing key found!" 1
run sparkle_public_key "$tmp/keys-none"
check "no key in the Keychain fails" "$rc" 1
check "no key: points to step 4" "$([[ $err == *"No existing signing key found"*"step 4"* ]] && echo yes)" yes
fake_keys "$tmp/keys-junk" "something else" 0
run sparkle_public_key "$tmp/keys-junk"
check "not a key fails" "$rc" 1

# --- check_source_updater_keys: the pre-bump check on Config/Updater-Info.plist ---------------------------------
run check_updater_keys "$tmp/good.plist" -
check "'-' (not compared) on a good plist passes" "$rc" 0
run check_updater_keys "$tmp/good.plist" ''
check "an empty expected key fails" "$rc" 1
plist "$tmp/short-key.plist" SUPublicEDKey string short "${good[@]:3}"
run check_updater_keys "$tmp/short-key.plist" -
check "'-' still refuses a malformed SUPublicEDKey" "$rc" 1

# The real source plist without its key (as it is until step 4), so this keeps working once the key is in.
source_plist=${0:A:h:h}/Config/Updater-Info.plist
cp "$source_plist" "$tmp/source-no-key.plist"
/usr/libexec/PlistBuddy -c 'Delete SUPublicEDKey' "$tmp/source-no-key.plist" 2> /dev/null || true
run check_source_updater_keys "$tmp/source-no-key.plist" "$tmp/no-tools"
check "source plist without a key, no tools: fails" "$rc" 1
check "source plist without a key: step 4, no build number spent" \
    "$([[ $err == *"no SUPublicEDKey"*"step 4"*"No build number was spent"* ]] && echo yes)" yes
run check_source_updater_keys "$tmp/source-no-key.plist" "$tmp/keys-ok"
check "source plist without a key, with the Keychain's key: fails" "$rc" 1
cp "$source_plist" "$tmp/source-with-key.plist"
/usr/libexec/PlistBuddy -c 'Delete SUPublicEDKey' "$tmp/source-with-key.plist" 2> /dev/null || true
/usr/libexec/PlistBuddy -c "Add SUPublicEDKey string $key" "$tmp/source-with-key.plist"
run check_source_updater_keys "$tmp/source-with-key.plist" "$tmp/no-tools"
check "the real source plist with a key, no tools: passes" "$rc" 0
check "no tools: says the comparison comes after the archive" \
    "$([[ $output == *"compared with the login Keychain's key after the archive"* ]] && echo yes)" yes
run check_source_updater_keys "$tmp/source-with-key.plist" "$tmp/keys-ok"
check "the real source plist with the Keychain's key: passes" "$rc" 0
run check_source_updater_keys "$tmp/other-key.plist" "$tmp/keys-ok"
check "another key than the Keychain's: fails" "$rc" 1
run check_source_updater_keys "$tmp/source-with-key.plist" "$tmp/keys-none"
check "no key in the Keychain: fails" "$rc" 1
run check_source_updater_keys "$tmp/unsigned-feed.plist" "$tmp/no-tools"
check "SURequireSignedFeed false, no tools: fails" "$rc" 1
# In release.sh the pre-bump check runs before the build number is bumped and before the archive.
release=${0:A:h}/release.sh
line_of() { grep -n -m1 -F -- "$1" "$release" | cut -d: -f1; }
pre=$(line_of 'check_source_updater_keys Config/Updater-Info.plist')
bump=$(line_of "sed -i '' \"s/CURRENT_PROJECT_VERSION")
archive_line=$(line_of '-archivePath "$archive"')
check "release.sh: the pre-bump check comes before the bump and the archive" \
    "$([[ -n $pre && -n $bump && -n $archive_line ]] && (( pre < bump && bump < archive_line )) && echo yes)" yes
# M17 L8: release.sh --dev compares the build number with origin/master's before the bump (no number spent).
dev_check=$(line_of '[[ $branch_build == "$master_build" ]]')
check "release.sh --dev: the build-number check comes before the bump" \
    "$([[ -n $dev_check && -n $bump ]] && (( dev_check < bump )) && echo yes)" yes
# Security M-1: both variants run check_build_counter, after the fetch and before the bump.
fetch_line=$(line_of 'git fetch --quiet origin master')
counter_line=$(line_of 'check_build_counter "$project" "$branch_build" "$branch"')
check "release.sh: fetch, then check_build_counter, then the bump" \
    "$([[ -n $fetch_line && -n $counter_line && -n $bump ]] && (( fetch_line < counter_line && counter_line < bump )) && echo yes)" yes
check "release.sh: check_build_counter isn't inside a variant branch" \
    "$(sed -n "${counter_line}p" "$release" | grep -c '^check_build_counter')" 1
# Security L-f: a Dev build empties only build/release/dev/, never the whole of build/release/.
check "release.sh: Dev works in build/release/dev" "$(grep -c '^if \[\[ \$variant == dev \]\]; then work=\$out/dev; fi$' "$release")" 1
check "release.sh: rm -rf \"\$out\" only in production's branch" \
    "$(awk '/^if \[\[ \$variant == dev \]\]; then$/ { d = 1 } /^else$/ { d = 0 } /rm -rf "\$out"/ && d { print "in dev" }' "$release")" ""

# --- check_whats_new (M24 D70, L2): the pre-bump check on MMTVL/Updates/whats-new.json -------------------------
# The real file has plain notes for the project's MARKETING_VERSION (a version bump without its notes fails here, as
# WhatsNewCatalogTests.bundledNotesCoverTheInstalledVersion does).
repo=${0:A:h:h}
project_version=$(grep -o -m1 'MARKETING_VERSION = [^;]*;' "$repo/MMTVL.xcodeproj/project.pbxproj" \
    | sed 's/^MARKETING_VERSION = //; s/;$//')
run check_whats_new "$repo/MMTVL/Updates/whats-new.json" "$project_version"
check "the real whats-new.json has notes for ${project_version}" "$rc" 0
check "check_whats_new: one line with the count" \
    "$([[ $output == "What's New in "*": "<1-6>" notes for ${project_version}" ]] && echo yes)" yes
wn() {  # $1: file, $2: JSON text
    print -r -- "$2" > "$1"
}
wn "$tmp/wn-good.json" '{"releases": [{"version": "2.0.0", "items": ["New: a thing (A/B) +5% #1!", "Fixed it; ok? Yes: done-"]}, {"version": "1.9.0", "items": ["Old."]}]}'
run check_whats_new "$tmp/wn-good.json" 2.0.0
check "check_whats_new: a good entry passes" "$rc" 0
run whats_new_items "$tmp/wn-good.json" 1.9.0
check "whats_new_items: an older entry is found" "$output" "Old."
run whats_new_items "$tmp/wn-good.json" 2.0.0
check "whats_new_items: the items, one per line" "$output" $'New: a thing (A/B) +5% #1!\nFixed it; ok? Yes: done-'
run check_whats_new "$tmp/wn-good.json" 2.0.1
check "check_whats_new: no entry for the version fails" "$rc" 1
check "no entry: says what to add" "$([[ $err == *"no entry for version 2.0.1"*"MMTVL/Updates/whats-new.json"* ]] && echo yes)" yes
run check_whats_new "$tmp/wn-missing.json" 2.0.0
check "check_whats_new: a missing file fails" "$rc" 1
wn_refused() {  # $1: description, $2: JSON text
    wn "$tmp/wn-bad.json" "$2"
    run check_whats_new "$tmp/wn-bad.json" 2.0.0
    check "check_whats_new: $1 fails" "$rc" 1
    check "check_whats_new: $1 prints no count" "$output" ""
}
wn_refused "not JSON" 'releases'
wn_refused "no items" '{"releases": [{"version": "2.0.0", "items": []}]}'
wn_refused "7 items" '{"releases": [{"version": "2.0.0", "items": ["1.", "2.", "3.", "4.", "5.", "6.", "7."]}]}'
wn_refused "an empty item" '{"releases": [{"version": "2.0.0", "items": ["One.", ""]}]}'
wn_refused "a 141-character item" '{"releases": [{"version": "2.0.0", "items": ["'$(printf 'a%.0s' {1..141})'"]}]}'
wn_refused "an item with <" '{"releases": [{"version": "2.0.0", "items": ["a <b> c"]}]}'
wn_refused "an item with &" '{"releases": [{"version": "2.0.0", "items": ["a & c"]}]}'
wn_refused "an item with an arrow" '{"releases": [{"version": "2.0.0", "items": ["a → c"]}]}'
wn_refused "an item with a line break" '{"releases": [{"version": "2.0.0", "items": ["a\nc"]}]}'
wn_refused "an item that is a number" '{"releases": [{"version": "2.0.0", "items": [2]}]}'
wn_refused "a bidi override" '{"releases": [{"version": "2.0.0", "items": ["a‮c"]}]}'
# Security review finding 1: NUL bytes (zsh's =~ stops at one), and plists that aren't JSON (plutil reads them too).
wn_refused "an item with a NUL" '{"releases": [{"version": "2.0.0", "items": ["Hi\u0000x"]}]}'
wn_refused "an item with a NUL before <" '{"releases": [{"version": "2.0.0", "items": ["Hi\u0000</description><evil/>"]}]}'
wn_refused "a version with a NUL" '{"releases": [{"version": "2.0.0\u0000x", "items": ["One."]}, {"version": "2.0.0", "items": ["One."]}]}'
plist_notes() {  # $1: file, $2: plistlib format (FMT_BINARY, FMT_XML), $3: the 2.0.0 item
    python3 -I -c 'import plistlib, sys
with open(sys.argv[1], "wb") as f:
    plistlib.dump({"releases": [{"version": "2.0.0", "items": [sys.argv[3].replace("\\0", "\0")]}]}, f,
                  fmt=getattr(plistlib, sys.argv[2]))' "$1" "$2" "$3"
}
plist_notes "$tmp/wn-binary.json" FMT_BINARY 'Hi\0<b>'
run check_whats_new "$tmp/wn-binary.json" 2.0.0
check "check_whats_new: a binary plist holding \"Hi\\0<b>\" fails" "$rc" 1
check "a binary plist: says it isn't JSON" "$([[ $err == *"isn't UTF-8 JSON"* ]] && echo yes)" yes
check "a binary plist: prints nothing" "$output" ""
plist_notes "$tmp/wn-xml.json" FMT_XML 'A good note.'
run check_whats_new "$tmp/wn-xml.json" 2.0.0
check "check_whats_new: an XML plist with good content fails" "$rc" 1
check "an XML plist: says it isn't JSON" "$([[ $err == *"isn't UTF-8 JSON"* ]] && echo yes)" yes
# Security L-1: a key repeated in any object (plutil reads the last, the app's JSONDecoder the first).
wn_dup() {  # $1: description, $2: JSON text
    wn_refused "$1" "$2"
    check "check_whats_new: $1 says a key is repeated" "$([[ $err == *"wn-bad.json repeats a key"* ]] && echo yes)" yes
    check "check_whats_new: $1 names no value" "$([[ $err == *"Good one"* || $err == *"Other one"* ]] && echo named || echo none)" none
}
wn_dup "a repeated items key" '{"releases": [{"version": "2.0.0", "items": ["Good one."], "items": ["Other one."]}]}'
wn_dup "a repeated version key" '{"releases": [{"version": "1.0.0", "version": "2.0.0", "items": ["Good one."]}]}'
wn_dup "a repeated releases key" '{"releases": [{"version": "2.0.0", "items": ["Good one."]}], "releases": [{"version": "2.0.0", "items": ["Other one."]}]}'
wn_dup "a repeated key in a nested object" '{"releases": [{"version": "2.0.0", "items": ["Good one."], "x": {"a": 1, "a": 2}}]}'
run check_whats_new "$repo/MMTVL/Updates/whats-new.json" "$project_version"
check "the real whats-new.json still passes the repeated-key check" "$rc" 0
# QA finding 2: blank items and spaces at either end (stricter than ReleaseNotes.isPlain).
wn_refused "a blank item" '{"releases": [{"version": "2.0.0", "items": [" "]}]}'
wn_refused "an item with a leading space" '{"releases": [{"version": "2.0.0", "items": [" x"]}]}'
wn_refused "an item with a trailing space" '{"releases": [{"version": "2.0.0", "items": ["x "]}]}'
# QA finding 3: a version listed twice, even when the first entry is good.
wn_refused "a version listed twice" '{"releases": [{"version": "2.0.0", "items": ["Good."]}, {"version": "2.0.0", "items": ["a <b>"]}]}'
wn_refused "another version listed twice" '{"releases": [{"version": "2.0.0", "items": ["Good."]}, {"version": "1.0.0", "items": ["x"]}, {"version": "1.0.0", "items": ["x"]}]}'
run whats_new_items "$tmp/wn-bad.json" 2.0.0
check "a version listed twice: says so" "$([[ $err == *"lists version 1.0.0 twice"* ]] && echo yes)" yes
# QA finding 4: a size cap, checked before any parsing.
python3 -I -c 'import json, sys
r = [{"version": "0.%d" % i, "items": ["x."]} for i in range(3000)]
r.insert(0, {"version": "2.0.0", "items": ["One."]})
open(sys.argv[1], "w").write(json.dumps({"releases": r}))' "$tmp/wn-big.json"
start=$SECONDS
run check_whats_new "$tmp/wn-big.json" 2.0.0
check "check_whats_new: a file over ${whats_new_max_bytes} bytes fails" "$rc" 1
check "an oversized file: says so" "$([[ $err == *"bytes; at most ${whats_new_max_bytes}"* ]] && echo yes)" yes
check "an oversized file: refused within 2 s" "$(( SECONDS - start < 2 ))" 1
# Security finding 5: a relative path that starts with "-" is a file, not an option.
cp "$tmp/wn-good.json" "$tmp/-wn.json"
run eval 'cd "$tmp" && check_whats_new -wn.json 2.0.0'
check "check_whats_new: a file named -wn.json passes" "$rc" 0
# The limits are allowed: 6 items, 140 characters.
wn "$tmp/wn-limits.json" '{"releases": [{"version": "2.0.0", "items": ["'$(printf 'a%.0s' {1..140})'", "2.", "3.", "4.", "5.", "6."]}]}'
run check_whats_new "$tmp/wn-limits.json" 2.0.0
check "check_whats_new: 6 items, one of 140 characters, pass" "$rc" 0
# In release.sh it runs for production, next to the updater keys, before the bump.
whats_new_line=$(line_of 'check_whats_new MMTVL/Updates/whats-new.json "$marketing"')
check "release.sh: check_whats_new comes right after the pre-bump updater-key check" \
    "$([[ -n $whats_new_line && -n $pre ]] && (( pre < whats_new_line && whats_new_line < pre + 5 )) && echo yes)" yes
check "release.sh: check_whats_new comes before the bump" \
    "$([[ -n $whats_new_line && -n $bump ]] && (( whats_new_line < bump )) && echo yes)" yes
check "release.sh: check_whats_new only in production's branch" \
    "$(sed -n "$((pre - 1))p" "$release")" 'if [[ $variant == prod ]]; then'

# --- check_build_counter: temporary git repos (security M-1) ---------------------------------------------------
# One counter for production and Dev: the number the bump starts from must be the highest on origin/master, local
# master and every local branch.
gitq() { git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false -c init.defaultBranch=master "$@" > /dev/null 2>&1; }
pbx=MMTVL.xcodeproj/project.pbxproj
set_build() {  # $1: repo, $2: build; commits it on the current branch
    mkdir -p "$1/MMTVL.xcodeproj"
    print -r -- "		CURRENT_PROJECT_VERSION = $2;
		CURRENT_PROJECT_VERSION = $2;" > "$1/$pbx"
    gitq -C "$1" add "$pbx"
    gitq -C "$1" commit -m "Build $2"
}
counter_in() {  # $1: repo, then check_build_counter's arguments after the project
    local repo=$1; shift
    cd "$repo" && check_build_counter "$pbx" "$@"
}
origin=$tmp/origin.git
repo=$tmp/repo
gitq init --bare "$origin"
gitq init "$repo"
gitq -C "$repo" remote add origin "$origin"
set_build "$repo" 50
gitq -C "$repo" push -q origin master
gitq -C "$repo" fetch -q origin master
gitq -C "$repo" branch feature
gitq -C "$repo" branch old-branch HEAD

run counter_in "$repo" 50 master
check "counter: equal everywhere passes" "$rc" 0
check "counter: says so" "$([[ $output == *"nothing on origin/master or a local branch is ahead"* ]] && echo yes)" yes
run counter_in "$repo" 51 feature
check "counter: the tree ahead of everything passes" "$rc" 0

# (a) local master one build ahead, not pushed (a production release mid-notarization): a Dev build on a branch at
# origin/master's number is refused, naming master.
set_build "$repo" 51
run counter_in "$repo" 50 feature
check "counter: local master ahead of origin/master refuses the Dev build" "$rc" 1
check "counter: names master" "$([[ $err == *"master is at build 51, feature at build 50"* ]] && echo yes)" yes
check "counter: says no number was spent" "$([[ $err == *"no build number was spent"* ]] && echo yes)" yes
gitq -C "$repo" push -q origin master
gitq -C "$repo" fetch -q origin master
gitq -C "$repo" checkout -q feature
gitq -C "$repo" merge -q --ff-only master

# (b) a branch carries "Build 52 (Dev)" not yet on master: a production release on master (51) is refused.
set_build "$repo" 52
gitq -C "$repo" checkout -q master
run counter_in "$repo" 51 master
check "counter: a local branch ahead refuses the production release" "$rc 1" "1 $(print -r -- "$err" | grep -c 'feature is at build 52, master at build 51')"

# origin/master ahead (another Mac released): refused, naming origin/master.
other=$tmp/other
gitq clone -q "$origin" "$other"
set_build "$other" 53
gitq -C "$other" push -q origin master
gitq -C "$repo" fetch -q origin master
run counter_in "$repo" 52 feature
check "counter: origin/master ahead refuses" "$rc $([[ $err == *"origin/master is at build 53"* ]] && echo yes)" "1 yes"
run counter_in "$repo" 53 feature
check "counter: at the highest number passes" "$rc" 0
run counter_in "$repo" x feature
check "counter: a non-number refuses" "$rc" 1

norigin=$tmp/no-origin
gitq init "$norigin"
set_build "$norigin" 50
run counter_in "$norigin" 50 master
check "counter: no origin/master refuses" "$rc $([[ $err == *"No origin/master"* ]] && echo yes)" "1 yes"

# --- check_no_updater_keys, check_bundle_id: MMTVL Dev's Info.plist (M17 L3, L8) --------------------------------
plist "$tmp/dev.plist" CFBundleIdentifier string dev.mmtvl.launcher.dev CFBundleName string "MMTVL Dev" \
    MMTVLBuildBranch string m17-dev-variant
run check_no_updater_keys "$tmp/dev.plist"
check "no SU* key passes" "$rc" 0
plist "$tmp/dev-feed.plist" CFBundleIdentifier string dev.mmtvl.launcher.dev SUFeedURL string "$feed_url"
run check_no_updater_keys "$tmp/dev-feed.plist"
check "SUFeedURL in Dev fails" "$rc" 1
check "SUFeedURL in Dev: names it" "$([[ $err == *"has updater keys"*"SUFeedURL"* ]] && echo yes)" yes
plist "$tmp/dev-other-su.plist" CFBundleIdentifier string dev.mmtvl.launcher.dev SUEnableAutomaticChecks bool NO \
    SUPublicEDKey string "$key"
run check_no_updater_keys "$tmp/dev-other-su.plist"
check "any SU* key in Dev fails, each named" "$rc $([[ $err == *"SUEnableAutomaticChecks, SUPublicEDKey"* ]] && echo yes)" \
    "1 yes"
run check_no_updater_keys "$tmp/good.plist"
check "production's updater keys fail the Dev check" "$rc" 1
run check_no_updater_keys "$tmp/missing.plist"
check "no-updater-keys: a missing plist fails" "$rc" 1

run check_bundle_id "$tmp/dev.plist" dev.mmtvl.launcher.dev
check "Dev's bundle id passes" "$rc" 0
run check_bundle_id "$tmp/dev.plist" dev.mmtvl.launcher
check "Dev's plist as production fails" "$rc" 1
check "bundle id: says which" "$([[ $err == *"bundle id dev.mmtvl.launcher.dev, expected dev.mmtvl.launcher."* ]] && echo yes)" yes
run check_bundle_id "$tmp/good.plist" dev.mmtvl.launcher.dev
check "no CFBundleIdentifier fails" "$rc" 1

# --- code_items: a fixture app ---------------------------------------------------------------------------------
app=$tmp/Fixture.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$app/Contents/Frameworks/Lib.framework/Versions/A"
plist "$app/Contents/Info.plist" CFBundleExecutable string Fixture CFBundleIdentifier string test.fixture
cp /usr/bin/true "$app/Contents/MacOS/Fixture"
cp /usr/bin/true "$app/Contents/Resources/tool"
cp /usr/bin/true "$app/Contents/.hidden"
cp /usr/bin/true "$app/Contents/Frameworks/Lib.framework/Versions/A/Lib"
ln -s Versions/A/Lib "$app/Contents/Frameworks/Lib.framework/Lib"
ln -s A "$app/Contents/Frameworks/Lib.framework/Versions/Current"
print -r -- '#!/bin/sh' > "$app/Contents/Resources/run.sh"
chmod +x "$app/Contents/Resources/run.sh"
print -r -- "data" > "$app/Contents/Resources/data.txt"
run code_items "$app"
listed=$(print -r -- "$output" | sed "s|^$app/||" | sort)
expected=$(print -l Contents/.hidden Contents/Frameworks/Lib.framework Contents/Frameworks/Lib.framework/Versions/A/Lib \
    Contents/Resources/run.sh Contents/Resources/tool | sort)
check "code_items: rc" "$rc" 0
check "code_items: a dotfile Mach-O, a Resources Mach-O, the framework, a script; not the main executable, data or links" \
    "$listed" "$expected"

# --- check_entitlements, strip_entitlements, check_signature: ad hoc signatures in the temp dir ----------------
entitlements() {  # $1: file, $2: true or false
    print -r -- "<?xml version=\"1.0\" encoding=\"UTF-8\"?>
<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">
<plist version=\"1.0\"><dict><key>com.apple.security.automation.apple-events</key><$2/></dict></plist>" > "$1"
}
entitlements "$tmp/false.plist" false
entitlements "$tmp/true.plist" true
bin=$tmp/bin
mkdir -p "$bin"
cp /usr/bin/true "$bin/events-false"
cp /usr/bin/true "$bin/events-true"
cp /usr/bin/true "$bin/none"
codesign --force --sign - -o runtime --entitlements "$tmp/false.plist" "$bin/events-false" 2> /dev/null
codesign --force --sign - -o runtime --entitlements "$tmp/true.plist" "$bin/events-true" 2> /dev/null
codesign --force --sign - -o runtime "$bin/none" 2> /dev/null

run check_entitlements "$bin/events-true" app "${app_entitlements[@]}"
check "apple-events=True passes" "$rc" 0
run check_entitlements "$bin/events-false" app "${app_entitlements[@]}"
check "apple-events=False fails" "$rc" 1
run check_entitlements "$bin/none" app "${app_entitlements[@]}"
check "the app without entitlements fails" "$rc" 1
run check_entitlements "$bin/none" item
check "an item without entitlements passes" "$rc" 0
run check_entitlements "$bin/events-true" item
check "an item with an entitlement fails" "$rc" 1

cp /usr/bin/true "$bin/autoupdate"
codesign --force --sign - -o runtime -i test.fixture.Autoupdate --entitlements "$tmp/true.plist" "$bin/autoupdate" \
    2> /dev/null
run strip_entitlements "$bin/autoupdate" Autoupdate
check "strip_entitlements: rc" "$rc" 0
check "strip_entitlements: no entitlements left" "$(entitlements_of "$bin/autoupdate" Autoupdate)" ""
info=$(codesign -dvv "$bin/autoupdate" 2>&1)
check "strip_entitlements: identifier kept" "$([[ $info == *$'\n'Identifier=test.fixture.Autoupdate$'\n'* ]] && echo yes)" yes
check "strip_entitlements: hardened runtime" "$([[ $info == *'flags=0x10002(adhoc,runtime)'* ]] && echo yes)" yes

run check_signature "$bin/none" none
check "check_signature: ad hoc fails" "$rc" 1
check "check_signature: says not Developer ID" "$([[ $err == *"not Developer ID Application (${team})"* ]] && echo yes)" yes
run check_app_code "$app"
check "check_app_code: an unsigned app fails" "$rc" 1

if (( failed )); then
    print -u2 -- "release-checks: ${failed} of $((passed + failed)) checks failed"
    exit 1
fi
echo "release-checks: ${passed} checks passed"
