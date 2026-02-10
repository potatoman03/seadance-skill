#!/bin/bash
# ============================================================================
# Cinematic Drone Aerial — Text-to-Video Example
# ============================================================================
# Demonstrates best practices for cinematic prompt construction:
#   - Subject + Movement + Scene + Camera + Style structure
#   - Pro model at 1080p, 16:9, 8 seconds
#   - Dynamic camera movement (camerafixed=false)
#   - Degree adverbs for motion specificity
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "${ARK_API_KEY:-}" ]]; then
  echo "Error: ARK_API_KEY environment variable is required."
  echo "Get your key at: https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey"
  exit 1
fi

bash "$SCRIPT_DIR/../skills.sh" \
  --prompt "Sweeping aerial drone shot slowly gliding over a misty fjord at golden hour. Towering granite cliffs draped in emerald moss rise from mirror-still water reflecting peach and violet clouds. A lone sailboat drifts gently across the center of frame. Camera gradually descends and pushes forward through a thin veil of fog. Photorealistic, cinematic film grain, anamorphic lens flare." \
  --model seedance-1-0-pro-250528 \
  --ratio 16:9 \
  --resolution 1080p \
  --duration 8 \
  --camera-fixed false \
  --output "$SCRIPT_DIR/output"
