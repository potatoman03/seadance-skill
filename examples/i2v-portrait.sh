#!/bin/bash
# ============================================================================
# Portrait Animation — Image-to-Video Example
# ============================================================================
# Demonstrates image-to-video generation:
#   - Uses --image flag with a local file path
#   - Prompt describes MOTION, not the scene (the image provides the scene)
#   - Pro model for high-quality facial animation
#   - 4:3 ratio to match typical portrait framing
#
# Usage: Place a portrait photo at ./input/portrait.jpg then run this script.
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_PATH="${1:-$SCRIPT_DIR/input/portrait.jpg}"

if [[ -z "${ARK_API_KEY:-}" ]]; then
  echo "Error: ARK_API_KEY environment variable is required."
  echo "Get your key at: https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey"
  exit 1
fi

if [[ ! -f "$IMAGE_PATH" ]]; then
  echo "Error: Image not found at $IMAGE_PATH"
  echo "Usage: $0 [path/to/portrait.jpg]"
  exit 1
fi

bash "$SCRIPT_DIR/../skills.sh" \
  --prompt "The person slowly turns their head to the right and breaks into a warm, natural smile. A gentle breeze lifts a few strands of hair. Soft bokeh lights shimmer in the background." \
  --image "$IMAGE_PATH" \
  --model seedance-1-0-pro-250528 \
  --ratio 4:3 \
  --resolution 1080p \
  --duration 5 \
  --output "$SCRIPT_DIR/output"
