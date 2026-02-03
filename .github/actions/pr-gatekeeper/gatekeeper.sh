#!/usr/bin/env bash
set -euo pipefail

# Parse thresholds (format: "0:30,1:100,2:200,3:300")
declare -A LIMITS
MAX_TIER=0
IFS=',' read -ra PAIRS <<< "$THRESHOLDS"
for pair in "${PAIRS[@]}"; do
  pair="${pair// /}"
  merges="${pair%%:*}"
  loc="${pair##*:}"
  LIMITS[$merges]=$loc
  (( merges > MAX_TIER )) && MAX_TIER=$merges
done

# Count prior merged PRs by this author into the base branch.
# Only fetch enough results to determine the tier.
NEEDED=$((MAX_TIER + 1))
MERGE_COUNT=$(gh pr list --repo "$REPO" --author "$PR_AUTHOR" --state merged --base "$BASE_REF" \
  --limit "$NEEDED" --json number --jq 'length' 2>/dev/null || echo 0)
MERGE_COUNT=$((MERGE_COUNT + 0))

echo "::group::PR Gatekeeper"
echo "Author:         ${PR_AUTHOR}"
echo "Merged PRs:     ${MERGE_COUNT}"

# Author exceeds all configured tiers — no limit.
if (( MERGE_COUNT > MAX_TIER )); then
  echo "Status:         No limit (${MERGE_COUNT} > tier max ${MAX_TIER})"
  echo "::endgroup::"
  {
    echo "allowed=true"
    echo "prior_commits=${MERGE_COUNT}"
    echo "loc=0"
    echo "limit=-1"
  } >> "$GITHUB_OUTPUT"
  exit 0
fi

# Find the LOC limit for this contributor's tier.
MAX_LOC=0
for (( i = MAX_TIER; i >= 0; i-- )); do
  if (( MERGE_COUNT >= i )) && [[ -v "LIMITS[$i]" ]]; then
    MAX_LOC=${LIMITS[$i]}
    break
  fi
done

echo "LOC limit:      ${MAX_LOC}"

# Count changed lines of code in the PR diff.
# Excludes: blank lines, comment-only lines, generated/lock files.
COMMENT_RE="^[+-][[:space:]]*(//|/\*|\*/|\*[[:space:]]|#[[:space:]]|#$|--[[:space:]]|<!--|\"\"\"|''')"

LOC=$(
  set +o pipefail
  git diff --no-color "origin/${BASE_REF}...HEAD" --unified=0 \
    -- . \
    ':(exclude)*.lock' \
    ':(exclude)package-lock.json' \
    ':(exclude)*.sum' \
    ':(exclude)*.snap' \
    ':(exclude)*.min.js' \
    ':(exclude)*.min.css' \
    ':(exclude)*.map' |
  grep -E '^[+-]' |
  grep -vE '^(\+\+\+|---)' |
  grep -vE '^[+-][[:space:]]*$' |
  grep -vE "$COMMENT_RE" |
  wc -l
) || LOC=0
LOC=$((LOC + 0))

echo "PR LOC:         ${LOC}"
echo "::endgroup::"

{
  echo "prior_commits=${MERGE_COUNT}"
  echo "loc=${LOC}"
  echo "limit=${MAX_LOC}"
} >> "$GITHUB_OUTPUT"

# Enforce the limit.
if (( LOC > MAX_LOC )); then
  echo "allowed=false" >> "$GITHUB_OUTPUT"

  # Build threshold table for the close message.
  TABLE=""
  for (( i = 0; i <= MAX_TIER; i++ )); do
    [[ -v "LIMITS[$i]" ]] && TABLE+="| ${i} | ${LIMITS[$i]} |"$'\n'
  done
  TABLE+="| $((MAX_TIER + 1))+ | no limit |"

  # Substitute placeholders.
  MSG="${CLOSE_MESSAGE}"
  MSG="${MSG//\{loc\}/$LOC}"
  MSG="${MSG//\{max_loc\}/$MAX_LOC}"
  MSG="${MSG//\{merges\}/$MERGE_COUNT}"
  MSG="${MSG//\{needed\}/$((MAX_TIER + 1))}"
  MSG="${MSG//\{threshold_table\}/$TABLE}"

  MSG_FILE="${RUNNER_TEMP:-/tmp}/pr-gatekeeper-msg.txt"
  printf '%s' "$MSG" > "$MSG_FILE"

  gh pr comment "$PR_NUMBER" --repo "$REPO" --body-file "$MSG_FILE"
  gh pr close "$PR_NUMBER" --repo "$REPO"

  echo "::error::PR exceeds LOC limit: ${LOC} > ${MAX_LOC} (${MERGE_COUNT} prior merged PRs)"
  exit 1
fi

echo "allowed=true" >> "$GITHUB_OUTPUT"
