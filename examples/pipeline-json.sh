#!/bin/bash
# ============================================================================
# JSON Pipeline Mode — Integration Example
# ============================================================================
# Demonstrates --json-only mode for programmatic integration:
#   - Outputs raw JSON response without downloading the video
#   - Captures task ID, status, video URL, and token usage via jq
#   - Useful for CI/CD pipelines, automation scripts, or custom downloaders
#
# Requires: jq (brew install jq / apt-get install jq)
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "${ARK_API_KEY:-}" ]]; then
  echo "Error: ARK_API_KEY environment variable is required."
  echo "Get your key at: https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey"
  exit 1
fi

if ! command -v jq &>/dev/null; then
  echo "Error: jq is required for JSON parsing."
  echo "Install with: brew install jq (macOS) or apt-get install jq (Linux)"
  exit 1
fi

# Generate video and capture JSON response
echo "Submitting generation task..."
RESPONSE=$(bash "$SCRIPT_DIR/../skills.sh" \
  --prompt "A single red maple leaf falls slowly through golden autumn light, spinning gently. Soft focus forest background. Close-up, slow motion, photorealistic." \
  --model seedance-1-0-pro-fast-251015 \
  --ratio 1:1 \
  --resolution 720p \
  --duration 4 \
  --json-only)

# Parse the JSON response (fields match skills.sh --json-only output)
TASK_ID=$(echo "$RESPONSE" | jq -r '.task_id')
STATUS=$(echo "$RESPONSE" | jq -r '.status')
VIDEO_URL=$(echo "$RESPONSE" | jq -r '.video_url')
TOKENS=$(echo "$RESPONSE" | jq -r '.usage.total_tokens')

echo "Task ID:    $TASK_ID"
echo "Status:     $STATUS"
echo "Tokens:     $TOKENS"
echo "Video URL:  $VIDEO_URL"

# Example: download with a custom filename
if [[ "$STATUS" == "succeeded" && "$VIDEO_URL" != "null" ]]; then
  OUTPUT_FILE="$SCRIPT_DIR/output/custom-name-$(date +%s).mp4"
  mkdir -p "$(dirname "$OUTPUT_FILE")"
  curl -sL "$VIDEO_URL" -o "$OUTPUT_FILE"
  echo "Downloaded: $OUTPUT_FILE"
fi
