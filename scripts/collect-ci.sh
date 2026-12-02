#!/usr/bin/env bash
# يجمع آخر تشغيلات GitHub Actions الفاشلة ويُخرج أحداثاً موحّدة (JSON).
# لا يعتمد على أي محرّر أو وكيل؛ consume it per events/ci-failure-watchdog/event.md.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RESET=0
[ "${1:-}" = "--reset" ] && { RESET=1; shift; }
MANIFEST="${1:-$ROOT/scripts/repos.txt}"
LIMIT="${LIMIT:-10}"
STATE="$ROOT/.state/emitted-runs.txt"
mkdir -p "$(dirname "$STATE")"
[ "$RESET" -eq 1 ] && : > "$STATE"
[ -f "$STATE" ] || : > "$STATE"

command -v gh >/dev/null || { echo "gh CLI مطلوب" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq مطلوب" >&2; exit 1; }

out='[]'
detected="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

while IFS= read -r repo || [ -n "$repo" ]; do
  repo="$(echo "$repo" | xargs)"
  [ -z "$repo" ] && continue
  case "$repo" in \#*) continue ;; esac

  runs="$(gh run list -R "$repo" --limit "$LIMIT" \
    --json databaseId,workflowName,conclusion,headBranch,url 2>/dev/null)" || continue

  while IFS= read -r run; do
    id="$(echo "$run" | jq -r '.databaseId')"
    grep -Fxq "$id" "$STATE" && continue
    wf="$(echo "$run" | jq -r '.workflowName')"
    concl="$(echo "$run" | jq -r '.conclusion // "unknown"')"
    branch="$(echo "$run" | jq -r '.headBranch // "unknown"')"
    url="$(echo "$run" | jq -r '.url')"
    protected=0
    case "$branch" in dev|prod|main|master|production|staging) protected=1 ;; esac

    log="$(gh run view "$id" -R "$repo" --log-failed 2>/dev/null \
      | grep -Ei 'error|failed|fatal|exception|denied' \
      | tail -n 15 | cut -c1-200 | head -c 1200)" || true
    [ -z "$log" ] && log="(لا توجد أسطر خطأ في السجل — راجع الرابط)"

    if [ "$protected" -eq 1 ] || echo "$wf $log" | grep -Eqi 'deploy|distribut|hosting|release|publish|shorebird|google play|secret|credential|permission|denied|network|rate limit|401|403'; then
      cls="external"
    else
      cls="code_fixable"
    fi
    [ "$protected" -eq 1 ] && log="[فرع محمي: $branch — لا إصلاح تلقائي] $log"

    event="$(jq -n \
      --arg schema "1.0" --arg detected "$detected" \
      --arg owner "${repo%%/*}" --arg repo "$repo" --argjson id "$id" \
      --arg wf "$wf" --arg concl "$concl" --arg branch "$branch" \
      --arg url "$url" --arg excerpt "$log" --arg cls "$cls" \
      '{schema_version:$schema, detected_at:$detected, owner:$owner, repo:$repo,
        run_id:$id, workflow:$wf, conclusion:$concl, branch:$branch, url:$url,
        failed_steps:[{name:"unknown", error_excerpt:$excerpt}],
        classification:$cls, status:"open"}')"
    out="$(jq -c --argjson e "$event" '. + [$e]' <<<"$out")"
    echo "$id" >> "$STATE"
  done < <(echo "$runs" | jq -c '.[] | select(.conclusion == "failure" or .conclusion == "cancelled" or .conclusion == "timed_out" or .conclusion == "startup_failure" or .conclusion == "action_required")')
done < "$MANIFEST"

printf '%s\n' "$out" | jq '.'
