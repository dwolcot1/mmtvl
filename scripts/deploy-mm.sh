#!/bin/zsh
# Installs a build on the Mac mini over SSH and relaunches it there.
#
# Production (MMTVL): copies the zip (default: the newest ~/Desktop/MMTVL-<version>-build<N>.zip) to the mini's
# ~/Downloads, unzips and checks it there (signature, build number), stops MMTVL Dev if it runs and the running MMTVL,
# replaces /Applications/MMTVL.app and opens it. Afterwards only the last 3 builds' zips are kept, on the mini
# (~/Downloads) and on this Mac (~/Desktop); older ones are deleted. The zips on the mini are what --rollback installs.
#
# MMTVL Dev (M17 L8, --dev): the zip (default: the newest build/release/MMTVL-Dev-<version>-build<N>.zip, from
# scripts/release.sh --dev) must hold "MMTVL Dev.app" with bundle id dev.mmtvl.launcher.dev (checked here and on the
# mini). On the mini: boots out production's Sparkle jobs (a staged update would install and relaunch production the
# moment it quits), stops both apps, installs /Applications/MMTVL Dev.app, has production copy its settings and
# Keychain items to Dev (open -W -g -n /Applications/MMTVL.app --args -syncToDev YES, 60 s at most; prints the
# expected fields of ~/Library/Application Support/MMTVL Dev/sync-result.json, never other values; a production build
# from before the sync is skipped with "Production has no sync yet: skipped"), checks production's Sparkle jobs are
# still gone, opens MMTVL Dev and checks it stays up 5 s. The Dev app must be notarized (spctl) before anything is
# stopped. A sync that fails or times out opens production again instead (Dev stays installed, not opened), and the
# script exits 1. Dev zips kept: 3, on the mini (~/Downloads) and in build/release/. Production's login item is
# untouched, so a restart brings production back.
#
# Usage (from the repo root):
#   scripts/deploy-mm.sh                       the newest production build zip on the Desktop
#   scripts/deploy-mm.sh <zip>                 a given production zip
#   scripts/deploy-mm.sh --rollback            install the newest kept production build older than the installed one
#   scripts/deploy-mm.sh --dev [<zip>]         install MMTVL Dev (the newest Dev zip in build/release/, or <zip>),
#                                              sync production's settings to it, open it
#   scripts/deploy-mm.sh --dev --no-sync [<zip>]   the same without the sync (Dev keeps its own settings)
#   scripts/deploy-mm.sh --dev --rollback [--no-sync]  install the newest kept Dev build older than the installed Dev
#   scripts/deploy-mm.sh --dev --sync-only     stop both, sync production's settings to the installed Dev, open Dev
#                                              (a failed sync opens production again)
#   scripts/deploy-mm.sh --switch prod|dev     stop the one running (production's Sparkle jobs booted out first) and
#                                              open the other; no install, no sync (--switch prod gives the TV back)
#   scripts/deploy-mm.sh --help                this text
#
# Needs SSH key login to the mini (Remote Login on). The mini is the host alias "mm" in ~/.ssh/config, which holds its
# HostName, User and IdentityFile. Override with MM_HOST=user@host and MM_KEY=<private key> (with MM_KEY set, only that
# key is offered). The key is used through macOS's SSH agent, found even when SSH_AUTH_SOCK isn't set (a Claude Code
# shell). Load it in Terminal: once ever, ssh-add --apple-use-keychain <your key> (saves the passphrase in the Keychain);
# after each restart of this Mac, ssh-add --apple-load-keychain (no passphrase asked).
set -euo pipefail

scripts_dir=${0:A:h}
source "$scripts_dir/variant.zsh"

usage() {
    awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "$scripts_dir/deploy-mm.sh"
}
usage_error() {
    print -u2 -- "deploy-mm.sh: $*"
    print -u2 -- "Usage: scripts/deploy-mm.sh [--dev [--no-sync | --sync-only]] [--rollback | <zip>] | --switch prod|dev | --help"
    exit 2
}

# The options. Everything is checked before anything goes to the mini.
dev=0 no_sync=0 sync_only=0 rollback=0 switch_to='' zip=''
while (( $# )); do
    case "$1" in
    --help|-h) usage; exit 0 ;;
    --dev) dev=1 ;;
    --no-sync) no_sync=1 ;;
    --sync-only) sync_only=1 ;;
    --rollback) rollback=1 ;;
    --switch)
        (( $# >= 2 )) || usage_error "--switch needs prod or dev"
        switch_to=$2
        shift
        [[ $switch_to == prod || $switch_to == dev ]] || usage_error "--switch takes prod or dev, not ${switch_to}"
        ;;
    -*) usage_error "unknown option $1" ;;
    *)
        [[ -z $zip ]] || usage_error "one zip at most"
        zip=$1
        ;;
    esac
    shift
done
if [[ -n $switch_to ]]; then
    (( dev || no_sync || sync_only || rollback )) && usage_error "--switch goes alone"
    [[ -z $zip ]] || usage_error "--switch installs nothing; no zip"
fi
(( no_sync || sync_only )) && (( ! dev )) && usage_error "--no-sync and --sync-only go with --dev"
(( no_sync && sync_only )) && usage_error "--no-sync and --sync-only exclude each other"
(( sync_only && rollback )) && usage_error "--sync-only installs nothing; no --rollback"
(( sync_only )) && [[ -n $zip ]] && usage_error "--sync-only installs nothing; no zip"
(( rollback )) && [[ -n $zip ]] && usage_error "--rollback picks a kept zip on the mini; no zip"

if (( dev )); then variant_set dev; else variant_set prod; fi
sync=1
(( no_sync )) && sync=0

host=${MM_HOST:-mm}
key=${MM_KEY:-}
keep=3
opts=(-o ConnectTimeout=5 -o UseKeychain=yes)
if [[ -n $key ]]; then opts=(-i "$key" -o IdentitiesOnly=yes "${opts[@]}"); fi

# The zip to install (not for --rollback, --sync-only or --switch), checked on this Mac first.
name='' build=''
if [[ -z $switch_to ]] && (( ! rollback && ! sync_only )); then
    if [[ -z $zip ]]; then
        if [[ $variant == dev ]]; then
            found=("$scripts_dir/../build/release"/${~zip_glob}(N.om))
        else
            found=(~/Desktop/${~zip_glob}(N.om))
        fi
        zip=${found[1]:-}
    fi
    if [[ -z $zip || ! -f $zip ]]; then
        if [[ $variant == dev ]]; then
            echo "No MMTVL Dev zip found (run scripts/release.sh --dev first)"
        else
            echo "No build zip found (run scripts/test-build.sh first)"
        fi
        exit 1
    fi
    name=${zip:t}
    # The name goes into the remote command line: plain characters only.
    [[ $name =~ '^[A-Za-z0-9._-]+$' ]] || { echo "Unexpected characters in the zip's name: ${name}"; exit 1; }
    [[ "$name" =~ 'build([0-9]+)\.zip$' ]] || { echo "Can't read the build number from ${name}"; exit 1; }
    build=${match[1]}
    if [[ $name != ${~zip_glob} ]]; then
        if [[ $variant == dev ]]; then
            echo "${name} isn't an MMTVL Dev zip (MMTVL-Dev-<version>-build<N>.zip)"
        else
            echo "${name} isn't a production zip (an MMTVL Dev zip goes with --dev)"
        fi
        exit 1
    fi
    if [[ $variant == dev ]]; then
        check_dir=$(mktemp -d)
        trap 'rm -rf "$check_dir"' EXIT
        unzip -p "$zip" "$app_name.app/Contents/Info.plist" > "$check_dir/Info.plist" 2>/dev/null \
            || { echo "${name} has no ${app_name}.app"; exit 1; }
        zip_bundle_id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$check_dir/Info.plist" 2>/dev/null) || zip_bundle_id=''
        [[ $zip_bundle_id == "$bundle_id" ]] \
            || { echo "${name}'s app has bundle id ${zip_bundle_id:-none}, not ${bundle_id}"; exit 1; }
    fi
fi

if [[ -z ${SSH_AUTH_SOCK:-} ]]; then
    sock=$(launchctl print "gui/$(id -u)/com.openssh.ssh-agent" 2>/dev/null | awk '/SSH_AUTH_SOCK =>/ {print $3; exit}')
    if [[ -S ${sock:-} ]]; then export SSH_AUTH_SOCK=$sock; fi
fi

# The steps on the mini, after variant.zsh. $1: "install" <zip name> <build> | "rollback" | "switch" prod|dev |
# "sync-only". Environment: VARIANT (prod | dev; for switch, the one to open), SYNC (1 | 0, Dev installs), KEEP (how
# many zips to keep).
remote="$(<"$scripts_dir/variant.zsh")"$'\n'$(cat <<'REMOTE'
set -euo pipefail
variant_set "$VARIANT"
# The app this run installs or opens: /Applications/<app_name>.app, production's or Dev's.
app="/Applications/$app_name.app"
process=$app_name
# Production's app, named only to run the sync (run_sync); production is stopped by its process name.
prod_app=/Applications/MMTVL.app
downloads=~/Downloads

# installed_build [<app>]: the build of <app> (default: $app), 0 when it isn't installed.
installed_build() {
    local a=${1:-$app}
    if [[ -d "$a" ]]; then
        /usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$a/Contents/Info.plist"
    else
        echo 0
    fi
}

# stop_app <process name>: MMTVL or MMTVL Dev.
stop_app() {
    pgrep -x "$1" >/dev/null || return 0
    # SIGTERM, not a quit request: with the kiosk lock on, a quit request asks for the PIN on the TV.
    pkill -TERM -x "$1" || true
    for _ in {1..50}; do pgrep -x "$1" >/dev/null || return 0; sleep 0.2; done
    echo "$1 didn't stop; killing it"
    pkill -KILL -x "$1" || true
    sleep 0.5
}

# M15 step 9: Sparkle installs a staged update whenever MMTVL exits, SIGTERM included, which could replace the build
# being deployed. So before MMTVL is stopped, its jobs are booted out and the deploy stops if any of them, or its
# installer, is still there. From Sparkle 2.10.1's InstallerLauncher/SUInstallerLauncher.m:
#   jobs: "<bundle id>-sparkle-updater" (:259, Autoupdate) and "<bundle id>-sparkle-progress" (:60, Updater.app),
#         submitted to kSMDomainUserLaunchd (:258, :59), so both gui/<uid> and user/<uid> are tried;
#   processes: Autoupdate runs from the app's own Sparkle.framework (:483, not copied) with the arguments
#         <bundle id> <home> <user> (:129, Autoupdate/main.m:11-18); Updater.app with <host bundle path> <0|1> (:55).
# These are production's (MMTVL Dev never updates itself, M17 L3); every stop of production boots them out first.
sparkle_jobs=(dev.mmtvl.launcher-sparkle-updater dev.mmtvl.launcher-sparkle-progress)
# The updater job goes to the system domain only for installs that need authorization (:258), which the silent path
# never uses. A user can't boot it out, so it is only checked: if it's there, the deploy stops.
sparkle_system_job=dev.mmtvl.launcher-sparkle-updater
# Extended regexes for pgrep -f: MMTVL's own copies only, never another app's Sparkle.
sparkle_procs=('/Autoupdate dev\.mmtvl\.launcher ' '/Updater\.app/Contents/MacOS/Updater /Applications/MMTVL\.app ')

# job_loaded <domain/label>: true while launchd still has the job, waiting up to 2 s for a bootout to finish.
job_loaded() {
    for _ in {1..10}; do
        launchctl print "$1" >/dev/null 2>&1 || return 1
        sleep 0.2
    done
    return 0
}

remove_sparkle_jobs() {
    local uid domain label
    local -a removed
    uid=$(id -u)
    for label in "${sparkle_jobs[@]}"; do
        for domain in gui user; do
            launchctl print "$domain/$uid/$label" >/dev/null 2>&1 || continue
            launchctl bootout "$domain/$uid/$label" >/dev/null 2>&1 || true
            if job_loaded "$domain/$uid/$label"; then
                echo "Sparkle job ${label} (${domain} domain) is still loaded after bootout; not deploying; MMTVL wasn't stopped"
                exit 1
            fi
            removed+=("$label")
        done
    done
    if launchctl print "system/$sparkle_system_job" >/dev/null 2>&1; then
        echo "Sparkle job ${sparkle_system_job} is in the system domain (needs an admin to remove); not deploying; MMTVL wasn't stopped"
        exit 1
    fi
    if (( ${#removed} )); then echo "Sparkle jobs: removed ${(@u)removed}"; else echo "Sparkle jobs: none"; fi
    sparkle_procs_gone "is still running; not deploying; MMTVL wasn't stopped"
}

# sparkle_procs_gone <rest of the message>: fails the deploy while MMTVL's Sparkle installer runs (waits up to 2 s).
sparkle_procs_gone() {
    local pattern
    for pattern in "${sparkle_procs[@]}"; do
        for _ in {1..10}; do pgrep -f "$pattern" >/dev/null || continue 2; sleep 0.2; done
        echo "A Sparkle installer for MMTVL $1"
        exit 1
    done
}

# sparkle_still_gone [<when> <state>]: after MMTVL has stopped, only checks (never removes, never reports) that no
# Sparkle job or installer appeared between remove_sparkle_jobs and the stop, e.g. from a check that finished just
# then. Also after the sync (M17 security L-d), which ran production once more. <when>: "after MMTVL stopped" by
# default; <state>: what the mini is left with, "the app wasn't replaced, MMTVL is stopped" by default.
sparkle_still_gone() {
    local uid domain label when=${1:-} state=${2:-}
    local -a where
    [[ -n "$when" ]] || when="after MMTVL stopped"
    [[ -n "$state" ]] || state="the app wasn't replaced, MMTVL is stopped"
    uid=$(id -u)
    for label in "${sparkle_jobs[@]}"; do where+=("gui/$uid/$label" "user/$uid/$label"); done
    where+=("system/$sparkle_system_job")
    for domain in "${where[@]}"; do
        if launchctl print "$domain" >/dev/null 2>&1; then
            label=${domain:t}
            echo "Sparkle job ${label} (${domain%%/*} domain) appeared ${when}; ${state}"
            exit 1
        fi
    done
    sparkle_procs_gone "started ${when}; ${state}"
}

# remove_relaunch_marker: M15 L8's update-relaunch.json ("the TV is off", written just before an idle install during
# Power-off, read and deleted at the next launch) is deleted once MMTVL has stopped (M15 step 12, L-2): a deploy's
# SIGTERM right after it was written would otherwise make the deployed build start "off". Production's only.
remove_relaunch_marker() {
    local marker="$HOME/Library/Application Support/MMTVL/update-relaunch.json"
    [[ -e "$marker" || -L "$marker" ]] || return 0
    rm -f -- "$marker"
    echo "Removed a pending update's relaunch marker"
}

# stop_production: boots out production's Sparkle jobs, stops it, checks no job or installer came back, and
# deletes the relaunch marker (the same steps as a production deploy).
stop_production() {
    remove_sparkle_jobs
    stop_app MMTVL
    sparkle_still_gone
    remove_relaunch_marker
}

# check_build_holds <build> [<process>]: reads the installed build every 0.5 s for 5 s; a late Sparkle swap would
# change it. With <process> (Dev), that process must also keep running (MMTVL Dev quits when production runs, L6).
check_build_holds() {
    local now
    for _ in {1..10}; do
        now=$(installed_build 2>/dev/null) || now=unreadable
        [[ "$now" == "$1" ]] || { echo "The installed app is build ${now}, expected $1; ${process} is running, check ${app}"; exit 1; }
        if [[ -n ${2:-} ]] && ! pgrep -x "$2" >/dev/null; then
            echo "$2 quit within 5 s of opening (is MMTVL running? log category AppVariant)"
            exit 1
        fi
        sleep 0.5
    done
}

start_app() {
    # Right after the swap, LaunchServices can refuse the new bundle (error -600, build 34); a second open works.
    local try
    for try in 1 2 3; do
        open "$app" && break
        echo "open failed (try $try of 3); trying again in 2 s"
        sleep 2
    done
    for _ in {1..25}; do
        if pgrep -x "$process" >/dev/null; then
            echo "${process} $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist") build $(installed_build) is running"
            return 0
        fi
        sleep 0.2
    done
    echo "${process} didn't start (is someone logged in on the mini?)"
    exit 1
}

# M17 L7: production copies its settings and Keychain items to MMTVL Dev, in a launch mode that exits when done.
# Production 1.4.1 is the first with the sync (L10); an older one would start normally, so it isn't asked.
# Returns 0 when the sync worked or was skipped, 1 when it failed or timed out (sync_and_open_dev decides what then).
sync_min_version=1.4.1
run_sync() {
    local result="$HOME/Library/Application Support/MMTVL Dev/sync-result.json" prod_version pid waited=0
    if [[ ! -d "$prod_app" ]]; then
        echo "No production MMTVL on the mini: sync skipped"
        return 0
    fi
    prod_version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$prod_app/Contents/Info.plist")
    autoload -Uz is-at-least
    if ! is-at-least "$sync_min_version" "$prod_version"; then
        echo "Production has no sync yet: skipped (MMTVL ${prod_version}; the sync is in ${sync_min_version} and later)"
        return 0
    fi
    rm -f -- "$result"
    echo "Syncing production's settings to MMTVL Dev…"
    # Not from stdin: this script is read from stdin (zsh -s).
    open -W -g -n "$prod_app" --args -syncToDev YES < /dev/null &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        if (( waited >= 600 )); then
            kill "$pid" 2>/dev/null || true
            stop_app MMTVL
            echo "The sync didn't finish in 60 s; stopped it"
            return 1
        fi
        sleep 0.1
        waited=$(( waited + 1 ))
    done
    wait "$pid" || true
    if [[ ! -f "$result" ]]; then
        echo "The sync wrote no sync-result.json"
        return 1
    fi
    # Security L-e: never cat it; print_sync_result (variant.zsh) prints only the fields and statuses it expects.
    echo "sync-result.json:"
    if ! print_sync_result "$result"; then
        echo "The sync failed (above)"
        return 1
    fi
}

# reopen_production: after a failed sync neither app runs and the TV would sit on the desktop without the kiosk lock
# (M17 security L-c), so production opens again (its normal start, start_app's retries). MMTVL Dev stays installed.
reopen_production() {
    variant_set prod
    app="/Applications/$app_name.app"
    process=$app_name
    echo "Opening production MMTVL again; MMTVL Dev stays installed, not opened" \
        "(scripts/deploy-mm.sh --dev --sync-only to try the sync again)"
    start_app
}

# sync_and_open_dev <build>: the sync (unless SYNC=0), then MMTVL Dev, which must stay up 5 s at <build>. The sync ran
# production once more, so its Sparkle jobs are checked again first (security L-d). A failed or timed-out sync opens
# production again instead and exits 1.
sync_and_open_dev() {
    local synced=1
    if [[ "$SYNC" == 1 ]]; then
        run_sync || synced=0
        sparkle_still_gone "during the sync" \
            "MMTVL Dev is installed but not opened, MMTVL is stopped (scripts/deploy-mm.sh --switch prod gives the TV back)"
    else
        echo "Sync skipped (--no-sync)"
    fi
    if (( ! synced )); then
        reopen_production
        exit 1
    fi
    start_app
    check_build_holds "$1" "$process"
}

# install_zip <zip> <build>: unzips, checks the signature, the build number (and Dev's bundle id), stops what runs,
# swaps the app in (Dev: syncs) and opens it.
install_zip() {
    local zip=$1 expected=$2 built got_id
    stage=$(mktemp -d "$downloads/mmtvl-deploy.XXXXXX")
    trap 'rm -rf "$stage"' EXIT
    ditto -x -k "$zip" "$stage"
    codesign --verify --deep --strict "$stage/$app_name.app"
    built=$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$stage/$app_name.app/Contents/Info.plist")
    [[ "$built" == "$expected" ]] || { echo "The unzipped app is build ${built}, expected ${expected}"; exit 1; }
    if [[ "$variant" == dev ]]; then
        got_id=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$stage/$app_name.app/Contents/Info.plist")
        [[ "$got_id" == "$bundle_id" ]] || { echo "The unzipped app is ${got_id}, not ${bundle_id}"; exit 1; }
        # Security L-a: a Dev build must be notarized (release.sh --dev notarizes and staples it); checked before
        # anything is stopped.
        assessment=$(spctl -a -t exec -vv "$stage/$app_name.app" 2>&1) || assessment=''
        [[ "$assessment" == *"source=Notarized Developer ID"* ]] || {
            echo "The unzipped ${app_name}.app isn't a notarized Developer ID app (spctl); nothing was stopped"
            exit 1
        }
        stop_production
        stop_app "MMTVL Dev"
    else
        # No spctl notarization check on the production path: a separate decision for the user (M17 security L-a).
        remove_sparkle_jobs
        stop_app "MMTVL Dev"
        stop_app MMTVL
        sparkle_still_gone
        remove_relaunch_marker
    fi
    rm -rf "$app"
    mv "$stage/$app_name.app" "$app"
    if [[ "$variant" == dev ]]; then
        sync_and_open_dev "$expected"
    else
        start_app
        check_build_holds "$expected"
    fi
}

current=$(installed_build)
case "$1" in
install)
    # Keep the installed build's zip for --rollback if it isn't there yet (e.g. installed by hand).
    kept=("$downloads"/${~zip_glob}(N))
    kept=(${(M)kept:#*-build${current}.zip})
    if [[ "$current" != 0 && "$current" != "$3" && ${#kept} -eq 0 ]]; then
        version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
        echo "Keeping the installed build ${current} as ${zip_prefix}${version}-build${current}.zip"
        ditto -c -k --keepParent "$app" "$downloads/${zip_prefix}${version}-build${current}.zip"
    fi
    install_zip "$downloads/$2" "$3"
    prune_zips "$downloads" "$KEEP" "$zip_glob"
    ;;
rollback)
    best=0; best_zip=""
    for f in "$downloads"/${~zip_glob}(N); do
        n=${f:t}; n=${n##*build}; n=${n%.zip}
        if [[ "$n" == <-> ]] && (( n < current && n > best )); then best=$n; best_zip=$f; fi
    done
    [[ -n "$best_zip" ]] || { echo "No kept ${app_name} build older than build ${current} on the mini"; exit 1; }
    echo "Rolling back ${app_name} from build ${current} to ${best_zip:t}"
    install_zip "$best_zip" "$best"
    ;;
sync-only)
    [[ -d "$app" ]] || { echo "MMTVL Dev isn't installed on the mini"; exit 1; }
    stop_production
    stop_app "MMTVL Dev"
    sync_and_open_dev "$current"
    ;;
switch)
    # VARIANT is the one to open; the other one is stopped first.
    [[ -d "$app" ]] || { echo "${app_name} isn't installed on the mini"; exit 1; }
    if [[ "$variant" == dev ]]; then
        stop_production
        start_app
        check_build_holds "$current" "$process"
    else
        stop_app "MMTVL Dev"
        start_app
        check_build_holds "$current"
    fi
    ;;
*)
    echo "Unknown step $1"
    exit 1
    ;;
esac
REMOTE
)

if ! ssh "${opts[@]}" -o BatchMode=yes "$host" true 2>/dev/null; then
    echo "Can't log in to ${host} with an SSH key. Is the mini awake? Is the key in the SSH agent?"
    echo "In Terminal: ssh-add --apple-load-keychain (or, the first time: ssh-add --apple-use-keychain ${key:-<your key>})"
    exit 1
fi

if [[ -n $switch_to ]]; then
    ssh "${opts[@]}" "$host" "KEEP=$keep VARIANT=$switch_to SYNC=0 zsh -s switch" <<< "$remote"
    exit 0
fi
if (( sync_only )); then
    ssh "${opts[@]}" "$host" "KEEP=$keep VARIANT=dev SYNC=1 zsh -s sync-only" <<< "$remote"
    exit 0
fi
if (( rollback )); then
    ssh "${opts[@]}" "$host" "KEEP=$keep VARIANT=$variant SYNC=$sync zsh -s rollback" <<< "$remote"
    exit 0
fi

echo "Installing ${name} on ${host}"
scp -q "${opts[@]}" "$zip" "${host}:Downloads/${name}"
ssh "${opts[@]}" "$host" "KEEP=$keep VARIANT=$variant SYNC=$sync zsh -s install '${name}' '${build}'" <<< "$remote"

# This Mac: keep the last $keep build zips (production: on the Desktop; Dev: in build/release/).
if [[ $variant == dev ]]; then
    prune_zips "$scripts_dir/../build/release" "$keep" "$zip_glob"
else
    prune_zips ~/Desktop "$keep" "$zip_glob"
fi
