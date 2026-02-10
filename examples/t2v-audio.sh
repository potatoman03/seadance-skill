#!/bin/bash
# ============================================================================
# Audio + Video — Seedance 1.5 Pro Example
# ============================================================================
# Demonstrates native audio generation with the 1.5 Pro model:
#   - Ambient sound cues embedded in the prompt
#   - Sound effects (SFX) descriptions
#   - Music and instrument references
#   - Voice and dialogue with lip sync
#   - Only seedance-1-5-pro-251215 supports audio generation
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -z "${ARK_API_KEY:-}" ]]; then
  echo "Error: ARK_API_KEY environment variable is required."
  echo "Get your key at: https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey"
  exit 1
fi

bash "$SCRIPT_DIR/../skills.sh" \
  --prompt "A street musician sits on a wooden crate in a cobblestone alley at dusk, playing a soulful acoustic guitar melody. Rain begins to fall softly, each drop tapping on the stones and a nearby tin roof. Passersby open umbrellas with quiet clicks. The musician hums along to the tune, voice warm and slightly raspy. Distant church bells ring twice. Medium shot, handheld camera with slight sway, cinematic color grading." \
  --model seedance-1-5-pro-251215 \
  --ratio 16:9 \
  --resolution 1080p \
  --duration 10 \
  --camera-fixed false \
  --output "$SCRIPT_DIR/output"
