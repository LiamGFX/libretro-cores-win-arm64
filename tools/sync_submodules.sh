#!/usr/bin/env bash
# Makes cores/ match the cores SuperViewer2 ships on windows-arm64.
#
# Reads SuperViewer2's core list (assets/data/libretro_cores.txt, through its
# own tools/core_list.sh so the target rules mean the same thing) and, for
# every core used on windows-arm64 except DOSBox Pure (built by the
# LiamGFX/dosbox-pure fork):
#   - adds a submodule at cores/<core> from cores.txt, pinned to the upstream
#     default branch's current commit, when it is missing;
#   - removes submodules for cores SuperViewer2 no longer ships there.
# Submodules are recorded without cloning them (git ls-remote gives the
# commit), so this takes seconds even for the big cores; each gets an empty
# folder, as git expects for a submodule that isn't cloned. Commit afterwards.
#
# Usage (Git Bash or Linux):  bash tools/sync_submodules.sh [superviewer2 dir]
# Default superviewer2 dir: ../superviewer2 next to this repo.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SV2_DIR="${1:-$REPO/../superviewer2}"
TARGET=windows-arm64

# shellcheck source=/dev/null
. "$SV2_DIR/tools/core_list.sh" \
  || { echo "Cannot read $SV2_DIR/tools/core_list.sh"; exit 1; }
load_core_list "$SV2_DIR/assets/data/libretro_cores.txt"

# cores.txt: core -> git url (plain arrays, same as core_list.sh).
R_CORE=(); R_URL=()
while IFS='|' read -r core url _ || [ -n "$core" ]; do
  core="${core%%$'\r'}"
  case "$core" in ''|\#*) continue ;; esac
  R_CORE+=("$core"); R_URL+=("$url")
done < "$REPO/cores.txt"

url_for() {
  local i
  for i in "${!R_CORE[@]}"; do
    [ "${R_CORE[$i]}" = "$1" ] && { echo "${R_URL[$i]}"; return; }
  done
}

cd "$REPO"
[ -d .git ] || { echo "$REPO is not a git repo yet (git init first)"; exit 1; }

wanted=()
for core in "${CORES[@]}"; do
  name="$(core_for "$TARGET" "$core")"
  [ -n "$name" ] || continue                 # rule says "not on windows-arm64"
  [ "$name" = dosbox_pure ] && continue      # the fork builds it
  wanted+=("$name")
done

missing=()
for name in "${wanted[@]}"; do
  [ -n "$(url_for "$name")" ] || missing+=("$name")
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "No build line in cores.txt for: ${missing[*]}"
  exit 1
fi

added=0; removed=0
for name in "${wanted[@]}"; do
  path="cores/$name"
  # An empty folder marks a submodule that isn't cloned; without it,
  # "git add -A" sees the path gone and drops the submodule from the commit.
  mkdir -p "$path"
  # Already recorded (the commit is in the index): leave its pin alone.
  git ls-files --stage -- "$path" | grep -q '^160000' && continue
  url="$(url_for "$name")"
  sha="$(git ls-remote "$url" HEAD | cut -f1)"
  [ -n "$sha" ] || { echo "Cannot read HEAD of $url"; exit 1; }
  git config -f .gitmodules "submodule.$path.path" "$path"
  git config -f .gitmodules "submodule.$path.url" "$url"
  # Shallow: CI and Dependabot only need the pinned commit, not history.
  git config -f .gitmodules "submodule.$path.shallow" true
  git update-index --add --cacheinfo "160000,$sha,$path"
  echo "added   $path  ${sha:0:10}"
  added=$((added + 1))
done

# Submodules for cores no longer shipped on windows-arm64.
while read -r _ path; do
  name="${path#cores/}"
  keep=0
  for w in "${wanted[@]}"; do [ "$w" = "$name" ] && keep=1 && break; done
  [ $keep -eq 1 ] && continue
  git rm -q --cached "$path"
  git config -f .gitmodules --remove-section "submodule.$path"
  rm -rf "$path" ".git/modules/$path"
  echo "removed $path"
  removed=$((removed + 1))
done < <(git config -f .gitmodules --get-regexp '^submodule\..*\.path$' 2>/dev/null || true)

[ -f .gitmodules ] && git add .gitmodules
echo "${#wanted[@]} cores for $TARGET: $added added, $removed removed."
