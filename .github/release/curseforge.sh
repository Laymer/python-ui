#!/usr/bin/env bash
# curseforge.sh ZIP VERSION RELEASE_COMMIT, run by Release on GitHub Actions.
set -euo pipefail
zip=$1 version=$2 commit=$3
api=https://wow.curseforge.com/api
repo="repos/$GITHUB_REPOSITORY"
context="curseforge/v$version"
digest=$(sha256sum "$zip" | cut -d' ' -f1)
skipped="No upload attempted for $digest"
run="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"

report() {
  echo "CurseForge $version — $1" | tee -a "$GITHUB_STEP_SUMMARY"
}

status() {
  gh api "$repo/statuses/$commit" --silent -f context="$context" -f state="$1" \
    -f description="$2" -f target_url="${3:-$run}"
}

# Combined status keeps only the latest state of each context. A canceled or
# ambiguous POST leaves a pending/error state, so even a rerun must stop.
if [[ $GITHUB_EVENT_NAME == workflow_dispatch ]]; then
  if ! gh api "$repo/commits/$commit/status" | jq -e --arg key "$context" --arg reason "$skipped" \
      'any(.statuses[]; .context == $key and .state == "failure" and .description == $reason)' >/dev/null; then
    report 'No evidence of a skipped upload for this ZIP. Reconcile the project files before proceeding.'
    exit 1
  fi
fi

if [[ -z ${CF_API_TOKEN:-} ]]; then
  report 'Skipped because CF_API_TOKEN is missing.'
  status failure "$skipped"
  [[ $GITHUB_EVENT_NAME == push ]] || exit 1
  exit 0
fi

# Read metadata from the release commit, including when main has moved on.
trap 'report "Preparation failed before upload."; status failure "$skipped"' ERR
interface=$(git show "$commit:PythonUI/PythonUI.toc" | sed -n 's/^## Interface: *//p' | tr -d '\r')
game="$((interface / 10000)).$((interface / 100 % 100)).$((interface % 100))"
auth="X-Api-Token: $CF_API_TOKEN"
ids=$(curl -fsS -H "$auth" "$api/game/versions" |
  jq -ce --arg game "$game" '[.[] | select(.name == $game) | .id | numbers]
    | if length == 0 then error("No CurseForge version ID for " + $game) else . end')
metadata=$(git show "$commit:docs/release/$version.md" |
  jq -Rs --argjson ids "$ids" --arg name "Python UI $version" \
    '{changelog: ., changelogType: "markdown", displayName: $name, gameVersions: $ids, releaseType: "release"}')
response=$(mktemp)
trap 'rm -f "$response"' EXIT
trap - ERR

status pending "Attempting upload of $digest"
# Never retry this POST automatically. An interrupted response may hide a successful upload.
if ! code=$(curl -sS -H "$auth" --form-string "metadata=$metadata" -F "file=@$zip" \
    -o "$response" -w '%{http_code}' "$api/projects/$CURSEFORGE_PROJECT/upload-file") ||
    [[ $code != 2?? ]] ||
    ! file=$(jq -es 'select(length == 1) | .[0].id | numbers | select(. > 0 and floor == .)' "$response"); then
  report "Upload outcome unknown (HTTP $code). Check the author dashboard, including files in moderation. Do not retry."
  status error "Reconcile upload of $digest"
  exit 1
fi
url="https://www.curseforge.com/wow/addons/python-ui/files/$file"
report "Upload accepted for $game (version IDs $ids, release), file [$file]($url). Public availability requires separate verification."
status success "Accepted as file $file for $game" "$url"
