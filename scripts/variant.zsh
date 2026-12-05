# M17 L8: which MMTVL a script works on, production or MMTVL Dev (the Staging configuration, D65). Sourced by
# scripts/release.sh and scripts/deploy-mm.sh (which also sends it to the mini, inside its remote script) and by
# scripts/test_variant.sh. Defines functions only.
#
#   variant_set prod|dev   sets, for that variant:
#     variant          prod | dev
#     app_name         "MMTVL" | "MMTVL Dev"      (the .app's name, its executable and its process name)
#     bundle_id        dev.mmtvl.launcher | dev.mmtvl.launcher.dev
#     configuration    Release | Staging          (xcodebuild -configuration)
#     zip_prefix       "MMTVL-" | "MMTVL-Dev-"     (zips are <prefix><version>-build<N>.zip)
#     zip_glob         'MMTVL-[0-9]*-build*.zip' | 'MMTVL-Dev-*-build*.zip'  (a pattern: use it as ${~zip_glob});
#                      production's needs a digit after "MMTVL-", so it never matches a Dev zip, and the reverse
#     support_folder   "MMTVL" | "MMTVL Dev"      (the folder in ~/Library/Application Support)
#   It returns 1 (and sets nothing) for anything else.
#
#   prune_zips <dir> <n> <glob>   deletes all but the newest n zips in dir that match glob, by the build number at
#                                 the end of the name (…-build<N>.zip), each with its checksum file <zip>.sha256 if
#                                 there is one; zips of the other variant are never touched.
#
#   print_sync_result <file>      (M17 L7, security L-e) prints MMTVL Dev's sync-result.json without ever printing a
#                                 value it doesn't expect: ok, date, version, build, and each name in the files and
#                                 keychain maps with its status. A value that isn't of the expected form (statuses:
#                                 copied, removed, absent, kept, failed <number>) prints as "<unexpected value>", a
#                                 name that isn't plain as "<unexpected name>". Returns 0 only when the file parses and
#                                 ok is true; a file that doesn't parse is a failed sync.

variant_set() {
    case ${1:-} in
    prod)
        variant=prod
        app_name=MMTVL
        bundle_id=dev.mmtvl.launcher
        configuration=Release
        zip_prefix=MMTVL-
        zip_glob='MMTVL-[0-9]*-build*.zip'
        support_folder=MMTVL
        ;;
    dev)
        variant=dev
        app_name="MMTVL Dev"
        bundle_id=dev.mmtvl.launcher.dev
        configuration=Staging
        zip_prefix=MMTVL-Dev-
        zip_glob='MMTVL-Dev-*-build*.zip'
        support_folder="MMTVL Dev"
        ;;
    *)
        return 1
        ;;
    esac
}

prune_zips() {
    local dir=$1 keep=$2 glob=$3 f n
    local -a lines old
    for f in "$dir"/${~glob}(N); do
        n=${f:t}; n=${n##*build}; n=${n%.zip}
        [[ "$n" == <-> ]] && lines+=("$n $f")
    done
    (( ${#lines} > keep )) || return 0
    old=("${(@f)$(print -rl -- "${lines[@]}" | sort -n | head -n $(( ${#lines} - keep )) | cut -d' ' -f2-)}")
    for f in "${old[@]}"; do
        echo "Removing ${f:t}"
        rm -f -- "$f"
        if [[ -e "$f.sha256" ]]; then rm -f -- "$f.sha256"; fi
    done
}

print_sync_result() {
    python3 -I -c '
import json, re, sys
unexpected = "<unexpected value>"
def show(value, pattern):
    if isinstance(value, bool) or not isinstance(value, (str, int)):
        return unexpected
    text = str(value)
    return text if re.fullmatch(pattern, text) else unexpected
try:
    with open(sys.argv[1], "rb") as f:
        result = json.loads(f.read(65536).decode("utf-8"))
except Exception:
    print("sync-result.json does not parse")
    sys.exit(1)
if not isinstance(result, dict):
    print("sync-result.json is not an object")
    sys.exit(1)
ok = result.get("ok")
print("ok:", "true" if ok is True else "false" if ok is False else unexpected)
print("date:", show(result.get("date"), r"[0-9][0-9T:.+Z-]{0,39}"))
print("version:", show(result.get("version"), r"[0-9]{1,4}(\.[0-9]{1,4}){0,3}"))
print("build:", show(result.get("build"), r"[0-9]{1,9}"))
for section in ("files", "keychain"):
    entries = result.get(section)
    if not isinstance(entries, dict):
        print(f"{section}:", unexpected)
        continue
    print(f"{section}:")
    for name, status in entries.items():
        name = name if re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._/-]{0,63}", name) else "<unexpected name>"
        print(f"  {name}:", show(status, r"copied|removed|absent|kept|failed -?[0-9]{1,10}"))
sys.exit(0 if ok is True else 1)
' "$1"
}
