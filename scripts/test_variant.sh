#!/bin/zsh
# M17 L8: tests scripts/variant.zsh (the names and zip globs of production and MMTVL Dev, prune_zips) and the parts
# of scripts/deploy-mm.sh that run on this Mac before anything goes to the mini (options, zip checks), with ssh and scp
# replaced by stubs that only record that they were called. Nothing reaches the mini or any other host.
#
#   zsh scripts/test_variant.sh
#
# Prints "variant: N checks passed", or each failed check and exits 1.
set -euo pipefail

here=${0:A:h}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
source "$here/variant.zsh"

passed=0 failed=0
check() {  # $1: description, $2: actual, $3: expected
    if [[ $2 == "$3" ]]; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
        print -u2 -- "FAIL: $1: got \"$2\", expected \"$3\""
    fi
}
matches() { [[ $1 == ${~2} ]] && echo yes || echo no; }  # $1: a file name, $2: a glob

# --- variant_set ----------------------------------------------------------------------------------------------------
variant_set prod
check "prod: variant" "$variant" prod
check "prod: app name" "$app_name" MMTVL
check "prod: bundle id" "$bundle_id" dev.mmtvl.launcher
check "prod: configuration" "$configuration" Release
check "prod: zip prefix" "$zip_prefix" MMTVL-
check "prod: zip glob" "$zip_glob" 'MMTVL-[0-9]*-build*.zip'
check "prod: support folder" "$support_folder" MMTVL
prod_glob=$zip_glob

variant_set dev
check "dev: variant" "$variant" dev
check "dev: app name" "$app_name" "MMTVL Dev"
check "dev: bundle id" "$bundle_id" dev.mmtvl.launcher.dev
check "dev: configuration" "$configuration" Staging
check "dev: zip prefix" "$zip_prefix" MMTVL-Dev-
check "dev: zip glob" "$zip_glob" 'MMTVL-Dev-*-build*.zip'
check "dev: support folder" "$support_folder" "MMTVL Dev"
dev_glob=$zip_glob

rc=0; variant_set staging || rc=$?
check "an unknown variant fails" "$rc" 1
check "an unknown variant changes nothing" "$variant" dev
rc=0; variant_set || rc=$?
check "no variant fails" "$rc" 1

# --- the globs: a Dev zip never matches production's glob, and the reverse --------------------------------------------
for name in MMTVL-1.4.0-build52.zip MMTVL-1.4.1-build53.zip MMTVL-10.0-build100.zip; do
    check "prod glob matches ${name}" "$(matches "$name" "$prod_glob")" yes
    check "dev glob doesn't match ${name}" "$(matches "$name" "$dev_glob")" no
done
for name in MMTVL-Dev-1.4.1-build53.zip MMTVL-Dev-1.5.0-build60.zip; do
    check "dev glob matches ${name}" "$(matches "$name" "$dev_glob")" yes
    check "prod glob doesn't match ${name}" "$(matches "$name" "$prod_glob")" no
done
for name in MMTVL-Live-TV-Roku-0.1-build12.zip MMTVL-Dev.zip MMTVL-1.4.0.zip mmtvl-1.4.0-build52.zip; do
    check "prod glob doesn't match ${name}" "$(matches "$name" "$prod_glob")" no
done
check "dev glob doesn't match the Roku zip" "$(matches MMTVL-Live-TV-Roku-0.1-build12.zip "$dev_glob")" no
check "a Dev zip name is <prefix><version>-build<N>.zip" "$(matches "MMTVL-Dev-1.4.1-build53.zip" "${zip_prefix}*-build*.zip")" yes

# --- prune_zips: keeps the newest n of one variant by build number, never touches the other's ----------------------
zips=$tmp/zips
mkdir -p "$zips"
for f in MMTVL-1.3.0-build40.zip MMTVL-1.4.0-build9.zip MMTVL-1.4.0-build50.zip MMTVL-1.4.0-build52.zip \
    MMTVL-1.4.1-build55.zip MMTVL-Dev-1.4.1-build51.zip MMTVL-Dev-1.4.1-build53.zip MMTVL-Dev-1.4.1-build54.zip \
    MMTVL-Dev-1.4.1-build56.zip MMTVL-Dev-1.4.1-build57.zip notes.txt; do
    : > "$zips/$f"
done
removed=$(prune_zips "$zips" 3 "$prod_glob")
check "prune prod: says what it removed (lowest builds; 9 < 40 by number, not text)" "$removed" \
    $'Removing MMTVL-1.4.0-build9.zip\nRemoving MMTVL-1.3.0-build40.zip'
left=$(cd "$zips" && print -l -- *(N) | sort | tr '\n' ' ')
check "prune prod: the newest 3 production zips, every Dev zip and other files stay" "$left" \
    "MMTVL-1.4.0-build50.zip MMTVL-1.4.0-build52.zip MMTVL-1.4.1-build55.zip MMTVL-Dev-1.4.1-build51.zip MMTVL-Dev-1.4.1-build53.zip MMTVL-Dev-1.4.1-build54.zip MMTVL-Dev-1.4.1-build56.zip MMTVL-Dev-1.4.1-build57.zip notes.txt "
prune_zips "$zips" 3 "$dev_glob" > /dev/null
left=$(cd "$zips" && print -l -- *(N) | sort | tr '\n' ' ')
check "prune dev: the newest 3 Dev zips, production's stay" "$left" \
    "MMTVL-1.4.0-build50.zip MMTVL-1.4.0-build52.zip MMTVL-1.4.1-build55.zip MMTVL-Dev-1.4.1-build54.zip MMTVL-Dev-1.4.1-build56.zip MMTVL-Dev-1.4.1-build57.zip notes.txt "
check "prune: nothing to do prints nothing" "$(prune_zips "$zips" 3 "$dev_glob")" ""
mkdir -p "$tmp/spaced dir"
: > "$tmp/spaced dir/MMTVL-Dev-1.4.1-build1.zip"; : > "$tmp/spaced dir/MMTVL-Dev-1.4.1-build2.zip"
prune_zips "$tmp/spaced dir" 1 "$dev_glob" > /dev/null
check "prune: a folder with a space" "$(cd "$tmp/spaced dir" && print -l -- *(N))" MMTVL-Dev-1.4.1-build2.zip
# Security L-f: a pruned zip's checksum file goes with it; the kept ones' stay, and so do other variants'.
mkdir -p "$tmp/sums"
for f in MMTVL-Dev-1.4.1-build1.zip MMTVL-Dev-1.4.1-build2.zip MMTVL-1.4.1-build3.zip; do : > "$tmp/sums/$f"; : > "$tmp/sums/$f.sha256"; done
prune_zips "$tmp/sums" 1 "$dev_glob" > /dev/null
check "prune: removes the pruned zip's .sha256 only" "$(cd "$tmp/sums" && print -l -- *(N) | sort | tr '\n' ' ')" \
    "MMTVL-1.4.1-build3.zip MMTVL-1.4.1-build3.zip.sha256 MMTVL-Dev-1.4.1-build2.zip MMTVL-Dev-1.4.1-build2.zip.sha256 "

# --- print_sync_result: only expected fields and statuses are printed (security L-e) ----------------------------------
sync_result() {  # $1: JSON text; sets $rc and $out
    print -r -- "$1" > "$tmp/sync-result.json"
    rc=0
    out=$(print_sync_result "$tmp/sync-result.json" 2>&1) || rc=$?
}
sync_result '{"ok": true, "date": "2026-12-05T10:00:00Z", "version": "1.4.1", "build": "53",
  "files": {"settings.json": "copied", "guide.sqlite-wal": "removed", "tile-art": "copied"},
  "keychain": {"plex-token": "copied", "launcher-pin": "absent", "phone-remote-phones": "kept",
               "iptv-guide-urls": "failed -25300"}}'
check "sync result: ok passes" "$rc" 0
check "sync result: prints the expected fields" "$out" "ok: true
date: 2026-12-05T10:00:00Z
version: 1.4.1
build: 53
files:
  settings.json: copied
  guide.sqlite-wal: removed
  tile-art: copied
keychain:
  plex-token: copied
  launcher-pin: absent
  phone-remote-phones: kept
  iptv-guide-urls: failed -25300"
secret='https://iptv.example/get.php?password=hunter2'   # one made-up parameter: gitleaks judges the whole .example URL
sync_result '{"ok": true, "date": "2026-12-05", "version": "1.4.1", "build": 53, "token": "'$secret'",
  "files": {"settings.json": "'$secret'"}, "keychain": {"iptv-playlist-url": "'$secret'", "'$secret'": "copied",
  "plex-token": "copied hunter2", "launcher-pin": ["1234"]}}'
check "sync result: a secret-looking value is never printed" "$([[ $out == *hunter2* || $out == *iptv.example* ]] && echo leaked || echo clean)" clean
check "sync result: unexpected values and names are marked" "$out" "ok: true
date: 2026-12-05
version: 1.4.1
build: 53
files:
  settings.json: <unexpected value>
keychain:
  iptv-playlist-url: <unexpected value>
  <unexpected name>: copied
  plex-token: <unexpected value>
  launcher-pin: <unexpected value>"
sync_result '{"ok": false, "date": "x", "version": "1.4.1; rm -rf /", "build": true, "files": [], "keychain": {}}'
check "sync result: ok false fails" "$rc" 1
check "sync result: ok false, odd fields" "$out" "ok: false
date: <unexpected value>
version: <unexpected value>
build: <unexpected value>
files: <unexpected value>
keychain:"
sync_result '{"ok": "true"}'
check "sync result: ok must be the JSON true" "$rc $(print -r -- "$out" | head -1)" "1 ok: <unexpected value>"
sync_result '{"ok": true, "files": {"settings.json": "copied"'
check "sync result: a file that doesn't parse is a failed sync" "$rc $out" "1 sync-result.json does not parse"
sync_result '["ok", true]'
check "sync result: not an object is a failed sync" "$rc $out" "1 sync-result.json is not an object"
rc=0; out=$(print_sync_result "$tmp/no-such-file.json" 2>&1) || rc=$?
check "sync result: a missing file is a failed sync" "$rc" 1

# --- deploy-mm.sh on this Mac: ssh and scp are stubs; nothing reaches a host -----------------------------------------
stubs=$tmp/stubs
mkdir -p "$stubs"
for tool in ssh scp; do
    print -r -- "#!/bin/zsh
print -r -- \"$tool \$*\" >> '$tmp/called'
exit 1" > "$stubs/$tool"
    chmod +x "$stubs/$tool"
done
deploy() {  # runs deploy-mm.sh "$@"; sets $rc, $out (stdout and stderr) and $called (the stubs' log)
    rm -f "$tmp/called"
    rc=0
    out=$(PATH="$stubs:$PATH" MM_HOST=deploy-test.invalid SSH_AUTH_SOCK=/nonexistent zsh "$here/deploy-mm.sh" "$@" 2>&1) \
        || rc=$?
    called=$( [[ -f $tmp/called ]] && cat "$tmp/called" || true )
}

deploy --help
check "--help: exit 0" "$rc" 0
check "--help: no ssh" "$called" ""
for opt in --dev --no-sync --sync-only '--switch prod|dev' --rollback; do
    check "--help documents ${opt}" "$([[ $out == *"$opt"* ]] && echo yes)" yes
done

for args in "--no-sync" "--sync-only" "--dev --no-sync --sync-only" "--dev --sync-only --rollback" \
    "--dev --sync-only x.zip" "--switch" "--switch staging" "--switch dev --dev" "--switch prod x.zip" \
    "--rollback x.zip" "--bogus" "a.zip b.zip"; do
    deploy ${=args}
    check "refused: ${args}" "$rc" 2
    check "refused before ssh: ${args}" "$called" ""
done

# Zips: a fixture "MMTVL Dev.app" (Dev's bundle id) and a production-looking one, zipped like release.sh does.
mk_zip() {  # $1: zip path, $2: app name, $3: bundle id
    local src=$tmp/src-${1:t:r}
    mkdir -p "$src/$2.app/Contents"
    plutil -create xml1 "$src/$2.app/Contents/Info.plist"
    plutil -insert CFBundleIdentifier -string "$3" "$src/$2.app/Contents/Info.plist"
    plutil -insert CFBundleVersion -string 53 "$src/$2.app/Contents/Info.plist"
    ditto -c -k --sequesterRsrc --keepParent "$src/$2.app" "$1"
}
mk_zip "$tmp/MMTVL-Dev-1.4.1-build53.zip" "MMTVL Dev" dev.mmtvl.launcher.dev
mk_zip "$tmp/MMTVL-1.4.1-build53.zip" MMTVL dev.mmtvl.launcher
mkdir -p "$tmp/wrong"
mk_zip "$tmp/wrong/MMTVL-Dev-1.4.1-build53.zip" "MMTVL Dev" dev.mmtvl.launcher
mkdir -p "$tmp/noapp"
mk_zip "$tmp/noapp/MMTVL-Dev-1.4.1-build53.zip" MMTVL dev.mmtvl.launcher.dev

deploy "$tmp/MMTVL-Dev-1.4.1-build53.zip"
check "a Dev zip without --dev: refused" "$rc $([[ $out == *"--dev"* ]] && echo says-so)" "1 says-so"
check "a Dev zip without --dev: no ssh" "$called" ""
deploy --dev "$tmp/MMTVL-1.4.1-build53.zip"
check "a production zip with --dev: refused" "$rc" 1
check "a production zip with --dev: no ssh" "$called" ""
deploy --dev "$tmp/wrong/MMTVL-Dev-1.4.1-build53.zip"
check "a Dev-named zip with production's bundle id: refused" \
    "$rc $([[ $out == *"bundle id dev.mmtvl.launcher, not dev.mmtvl.launcher.dev"* ]] && echo says-so)" "1 says-so"
check "wrong bundle id: no ssh" "$called" ""
deploy --dev "$tmp/noapp/MMTVL-Dev-1.4.1-build53.zip"
check "a Dev zip without MMTVL Dev.app: refused" "$rc $([[ $out == *"has no MMTVL Dev.app"* ]] && echo says-so)" "1 says-so"
check "no MMTVL Dev.app: no ssh" "$called" ""
cp "$tmp/MMTVL-Dev-1.4.1-build53.zip" "$tmp/MMTVL-Dev-1.4.1-build53';x.zip"
deploy --dev "$tmp/MMTVL-Dev-1.4.1-build53';x.zip"
check "a zip name with a quote: refused" "$rc" 1
check "a zip name with a quote: no ssh" "$called" ""
# A good Dev zip passes every local check; the next step is the SSH login (the stub refuses it, nothing is copied).
deploy --dev "$tmp/MMTVL-Dev-1.4.1-build53.zip"
check "a good Dev zip reaches the SSH login check only" "$rc $called" \
    "1 ssh -o ConnectTimeout=5 -o UseKeychain=yes -o BatchMode=yes deploy-test.invalid true"
deploy --dev --no-sync "$tmp/MMTVL-Dev-1.4.1-build53.zip"
check "--dev --no-sync: the same" "$rc ${called%% *}" "1 ssh"

# --- deploy-mm.sh: the command lines sent to the mini (QA minor) -------------------------------------------------------
# ssh passes the BatchMode preflight here and records its arguments and the script it is given on stdin, which never
# runs; scp records its arguments. deploy-mm.sh runs from a copy in $tmp with HOME=$tmp/home, so its pruning on this
# Mac (~/Desktop, build/release/) only ever sees $tmp.
okstubs=$tmp/okstubs
mkdir -p "$okstubs" "$tmp/copy/scripts" "$tmp/home/Desktop"
cp "$here/deploy-mm.sh" "$here/variant.zsh" "$tmp/copy/scripts/"
print -r -- "#!/bin/zsh
if [[ \$* == *BatchMode=yes* ]]; then print -r -- \"preflight \$*\" >> '$tmp/called'; exit 0; fi
print -r -- \"ssh \$*\" >> '$tmp/called'
cat > '$tmp/remote-stdin'
exit 0" > "$okstubs/ssh"
print -r -- "#!/bin/zsh
print -r -- \"scp \$*\" >> '$tmp/called'
exit 0" > "$okstubs/scp"
chmod +x "$okstubs/ssh" "$okstubs/scp"
deploy_ok() {  # like deploy, with the passing stubs; sets $rc, $out, $called and $remote_cmd (ssh's last argument)
    rm -f "$tmp/called" "$tmp/remote-stdin"
    rc=0
    out=$(PATH="$okstubs:$PATH" HOME=$tmp/home MM_HOST=deploy-test.invalid SSH_AUTH_SOCK=/nonexistent \
        zsh "$tmp/copy/scripts/deploy-mm.sh" "$@" 2>&1) || rc=$?
    called=$( [[ -f $tmp/called ]] && cat "$tmp/called" || true )
    remote_cmd=$(print -r -- "$called" | awk '/^ssh / { line = $0 } END { print line }')
}
o='-o ConnectTimeout=5 -o UseKeychain=yes'
expect_remote() {  # $1: description, $2: expected remote command line
    check "$1: exit 0" "$rc" 0
    check "$1: the preflight comes first" "$(print -r -- "$called" | head -1)" "preflight $o -o BatchMode=yes deploy-test.invalid true"
    check "$1: the remote command line" "$remote_cmd" "ssh $o deploy-test.invalid $2"
    check "$1: the remote script went on stdin" \
        "$([[ -f $tmp/remote-stdin ]] && grep -c '^install_zip() {$' "$tmp/remote-stdin")" 1
}
dev_zip=$tmp/MMTVL-Dev-1.4.1-build53.zip
prod_zip=$tmp/MMTVL-1.4.1-build53.zip

deploy_ok --dev "$dev_zip"
expect_remote "--dev <zip>" "KEEP=3 VARIANT=dev SYNC=1 zsh -s install 'MMTVL-Dev-1.4.1-build53.zip' '53'"
check "--dev <zip>: copies the zip to the mini's Downloads" "$(print -r -- "$called" | grep '^scp ')" \
    "scp -q $o $dev_zip deploy-test.invalid:Downloads/MMTVL-Dev-1.4.1-build53.zip"
cp "$tmp/remote-stdin" "$tmp/remote-script.zsh"
deploy_ok --dev --no-sync "$dev_zip"
expect_remote "--dev --no-sync <zip>" "KEEP=3 VARIANT=dev SYNC=0 zsh -s install 'MMTVL-Dev-1.4.1-build53.zip' '53'"
deploy_ok --dev --rollback
expect_remote "--dev --rollback" "KEEP=3 VARIANT=dev SYNC=1 zsh -s rollback"
check "--dev --rollback: no scp" "$(print -r -- "$called" | grep -c '^scp ' || true)" 0
deploy_ok --dev --sync-only
expect_remote "--dev --sync-only" "KEEP=3 VARIANT=dev SYNC=1 zsh -s sync-only"
deploy_ok --switch prod
expect_remote "--switch prod" "KEEP=3 VARIANT=prod SYNC=0 zsh -s switch"
deploy_ok --switch dev
expect_remote "--switch dev" "KEEP=3 VARIANT=dev SYNC=0 zsh -s switch"
deploy_ok "$prod_zip"
expect_remote "a production <zip>" "KEEP=3 VARIANT=prod SYNC=1 zsh -s install 'MMTVL-1.4.1-build53.zip' '53'"
check "a production <zip>: copies it" "$(print -r -- "$called" | grep '^scp ')" \
    "scp -q $o $prod_zip deploy-test.invalid:Downloads/MMTVL-1.4.1-build53.zip"
deploy_ok --rollback
expect_remote "--rollback" "KEEP=3 VARIANT=prod SYNC=1 zsh -s rollback"
# The remote script as sent is valid zsh (it never runs here).
check "the remote script parses (zsh -n)" "$(zsh -n "$tmp/remote-script.zsh" 2>&1 && echo ok)" ok
check "the remote script starts with variant.zsh" "$(head -c 200 "$tmp/remote-script.zsh")" "$(head -c 200 "$here/variant.zsh")"

# --- deploy-mm.sh's remote script: production's app is named only to run the sync ---------------------------------
remote_text=$(awk '/<<.REMOTE.$/ { on = 1; next } /^REMOTE$/ { on = 0 } on' "$here/deploy-mm.sh")
check "the remote script is found" "$([[ $remote_text == *"install_zip()"* ]] && echo yes)" yes
named=$(print -r -- "$remote_text" | grep -F '/Applications/MMTVL.app' || true)
check "the remote script names /Applications/MMTVL.app once, as the sync's app" "$named" "prod_app=/Applications/MMTVL.app"
uses=$(print -r -- "$remote_text" | grep -o '"\$prod_app[^"]*"' | sort -u | tr '\n' ' ')
check "prod_app is used only by run_sync (its Info.plist, the open)" "$uses" '"$prod_app" "$prod_app/Contents/Info.plist" '
check "every use of prod_app is in run_sync" \
    "$(print -r -- "$remote_text" | awk '/^run_sync\(\)/ { in_sync = 1 } /^}/ { in_sync = 0 } /\$prod_app/ && !in_sync { print }')" ""


# --- the remote script's Dev path (security L-a, L-c, L-d, L-e; read, never run) -------------------------------------
fn_body() {  # $1: a function name in the remote script; prints its body
    print -r -- "$remote_text" | awk -v f="$1() {" '$0 == f { on = 1; next } on && /^}$/ { exit } on'
}
install_body=$(fn_body install_zip)
line_in() { print -r -- "$1" | grep -n -m1 -F -- "$2" | cut -d: -f1; }
spctl_at=$(line_in "$install_body" 'spctl -a -t exec -vv "$stage/$app_name.app"')
check "install_zip: Dev's spctl check comes before stop_production" \
    "$([[ -n $spctl_at ]] && (( spctl_at < $(line_in "$install_body" stop_production) )) && echo yes)" yes
check "install_zip: Dev needs source=Notarized Developer ID" \
    "$(print -r -- "$install_body" | grep -c '"source=Notarized Developer ID"')" 1
check "install_zip: spctl only once (not on production's path)" "$(print -r -- "$install_body" | grep -c 'spctl -a')" 1
check "sync-result.json is never cat'ed" "$(print -r -- "$remote_text" | grep -c 'cat -- "$result"' || true)" 0
check "run_sync prints it through print_sync_result" "$(fn_body run_sync | grep -c 'print_sync_result "$result"')" 1
check "run_sync never exits (returns; sync_and_open_dev decides)" "$(fn_body run_sync | grep -c 'exit' || true)" 0
open_dev=$(fn_body sync_and_open_dev)
check "sync_and_open_dev: Sparkle checked again after the sync, before Dev opens" \
    "$(( $(line_in "$open_dev" 'run_sync || synced=0') < $(line_in "$open_dev" 'sparkle_still_gone "during the sync"') \
        && $(line_in "$open_dev" 'sparkle_still_gone "during the sync"') < $(line_in "$open_dev" start_app) ))" 1
check "sync_and_open_dev: a failed sync opens production and exits 1" \
    "$(print -r -- "$open_dev" | grep -A3 'if (( ! synced )); then' | tr -s ' ' | tr '\n' '|')" \
    " if (( ! synced )); then| reopen_production| exit 1| fi|"
check "reopen_production opens production with start_app" \
    "$(fn_body reopen_production | grep -cE '^ +(variant_set prod|start_app)$')" 2
check "install and sync-only both go through sync_and_open_dev" \
    "$(print -r -- "$remote_text" | grep -cE '^ +sync_and_open_dev "\$(expected|current)"$')" 2

if (( failed )); then
    print -u2 -- "variant: ${failed} of $((passed + failed)) checks failed"
    exit 1
fi
echo "variant: ${passed} checks passed"
