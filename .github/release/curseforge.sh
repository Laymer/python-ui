#!/usr/bin/env bash
# curseforge.sh ZIP VERSION: upload a release. Needs CF_API_TOKEN and CURSEFORGE_PROJECT.
set -euo pipefail
if [ -z "${CF_API_TOKEN:-}" ]; then
  echo "::notice::CF_API_TOKEN is not set, so this version was not uploaded to CurseForge."
  exit 0
fi
api=https://wow.curseforge.com/api
interface=$(sed -n 's/^## Interface: *//p' PythonUI/PythonUI.toc | tr -d '\r')
# 16001 -> 1.60.1
game="$((interface / 10000)).$((interface / 100 % 100)).$((interface % 100))"
ids=$(curl -fsS -H "X-Api-Token: $CF_API_TOKEN" "$api/game/versions" | jq -c --arg v "$game" '[.[] | select(.name == $v) | .id]')
if [ "$ids" = "[]" ]; then
  echo "::error::CurseForge does not list game version $game."
  exit 1
fi
metadata=$(jq -n --rawfile log "docs/release/$2.md" --argjson ids "$ids" --arg name "Python UI $2" \
  '{changelog: $log, changelogType: "markdown", displayName: $name, gameVersions: $ids, releaseType: "release"}')
curl -fsS -H "X-Api-Token: $CF_API_TOKEN" --form-string "metadata=$metadata" -F "file=@$1" \
  "$api/projects/$CURSEFORGE_PROJECT/upload-file"
