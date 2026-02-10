#!/bin/bash
# ============================================================================
# Quick Draft — Lite Model Fast Iteration Example
# ============================================================================
# Demonstrates the fast iteration workflow:
#   - Lite T2V model for fastest generation
#   - 480p resolution to minimize generation time
#   - Short 4-second clip
#   - Great for testing prompts before committing to Pro quality
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "${ARK_API_KEY:-}" ]]; then
  echo "Error: ARK_API_KEY environment variable is required."
  echo "Get your key at: https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey"
  exit 1
fi

echo "Generating quick draft at 480p with Lite model..."
echo "Tip: Once you're happy with the prompt, switch to Pro + 1080p for final render."

bash "$SCRIPT_DIR/../skills.sh" \
  --prompt "A fluffy orange tabby cat sits at a tiny piano and plays a lively jazz melody, bobbing its head to the rhythm. Cozy living room, warm lamplight, close-up shot." \
  --model seedance-1-0-lite-t2v-250428 \
  --ratio 16:9 \
  --resolution 480p \
  --duration 4 \
  --output "$SCRIPT_DIR/output"
