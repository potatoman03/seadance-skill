#!/usr/bin/env bash
# skills.sh — Seedance video generation skill
# Single-file bash + embedded Python for the full T2V / I2V lifecycle.
# Usage: ./skills.sh --prompt "A cat riding a skateboard" [options]
#        ./skills.sh install [TARGET_DIR]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ---------------------------------------------------------------------------
# Install command — copy skill into a target project
# ---------------------------------------------------------------------------
if [ "${1:-}" = "install" ]; then
  TARGET="${2:-.}"
  TARGET="$(cd "$TARGET" && pwd)"

  echo "[seedance] Installing into $TARGET ..."

  # Copy skills.sh
  cp "$SCRIPT_DIR/skills.sh" "$TARGET/skills.sh"
  chmod +x "$TARGET/skills.sh"
  echo "  Copied skills.sh"

  # Copy Claude Code slash command
  mkdir -p "$TARGET/.claude/commands"
  cp "$SCRIPT_DIR/.claude/commands/seedance.md" "$TARGET/.claude/commands/seedance.md"
  echo "  Copied .claude/commands/seedance.md"

  # Copy .env.example if target doesn't have .env
  if [ ! -f "$TARGET/.env" ] && [ -f "$SCRIPT_DIR/.env.example" ]; then
    cp "$SCRIPT_DIR/.env.example" "$TARGET/.env.example"
    echo "  Copied .env.example"
  fi

  echo ""
  echo "[seedance] Installed! Next steps:"
  echo "  1. Add your API key:  cp .env.example .env && edit .env"
  echo "  2. Generate a video:  ./skills.sh --prompt \"A cat on a skateboard\""
  echo "  3. Or use Claude:     /seedance a cat on a skateboard"
  exit 0
fi

# ---------------------------------------------------------------------------
# Defaults & environment
# ---------------------------------------------------------------------------
PROMPT=""
IMAGE=""
# Default model switches to seedance-2-0-260128 after 2026-02-24 18:00
if [ "$(date +%s)" -ge "$(date -j -f '%Y-%m-%d %H:%M:%S' '2026-02-24 18:00:00' +%s 2>/dev/null || date -d '2026-02-24 18:00:00' +%s)" ]; then
  DEFAULT_MODEL="seedance-2-0-260128"
else
  DEFAULT_MODEL="seedance-1-5-pro-251215"
fi
MODEL="${SEEDANCE_MODEL:-$DEFAULT_MODEL}"
RATIO="16:9"
RESOLUTION="720p"
DURATION="5"
CAMERA_FIXED="true"
OUTPUT_DIR="${SEEDANCE_OUTPUT_DIR:-$(pwd)}"
JSON_ONLY="false"
POLL_INTERVAL="10"
TIMEOUT="300"

# ---------------------------------------------------------------------------
# usage / help
# ---------------------------------------------------------------------------
usage() {
cat <<'HELPTEXT'
Seedance — AI video generation via BytePlus Seedance API

USAGE
  skills.sh install [TARGET_DIR]                       Install into a project.
  skills.sh --prompt "description" [options]            Text-to-video.
  skills.sh --prompt "description" --image photo.jpg    Image-to-video.

MODES
  Text-to-Video (T2V)   Provide --prompt only.
  Image-to-Video (I2V)  Provide --prompt and --image.

REQUIRED
  --prompt TEXT          Scene description for the generated video.

OPTIONS
  --image PATH|URL      Source image for I2V. Local path or URL.
  --model ID            Model endpoint (default: seedance-2-0-260128 after 24 Feb 2026, else seedance-1-5-pro-251215).
  --ratio RATIO         Aspect ratio: 1:1 3:4 4:3 16:9 9:16 21:9 (default: 16:9).
  --resolution RES      Output resolution: 480p 720p 1080p (default: 720p).
  --duration SECS       Video length in seconds, 2-12 (default: 5).
  --camera-fixed BOOL   Lock camera: true/false (default: true).
  --output DIR          Download directory (default: cwd or $SEEDANCE_OUTPUT_DIR).
  --json-only           Print final JSON response; skip download.
  --poll-interval SECS  Seconds between status checks (default: 10).
  --timeout SECS        Max seconds to wait before giving up (default: 300).
  --help                Show this help message and exit.

ENVIRONMENT
  ARK_API_KEY           (required) BytePlus Ark API key.
  SEEDANCE_MODEL        Default model if --model is not passed.
  SEEDANCE_OUTPUT_DIR   Default output directory if --output is not passed.

MODELS
  seedance-2-0-260128            Seedance 2.0 (default after 24 Feb 2026 18:00)
  seedance-1-5-pro-251215       Seedance 1.5 Pro (audio+video)
  seedance-1-0-pro-250528       Seedance 1.0 Pro
  seedance-1-0-pro-fast-251015  Seedance 1.0 Pro Fast
  seedance-1-0-lite-t2v-250428  Seedance 1.0 Lite — T2V only
  seedance-1-0-lite-i2v-250428  Seedance 1.0 Lite — I2V only

EXIT CODES
  0  Success — video downloaded (or JSON printed with --json-only).
  1  Validation error (missing arguments, bad values).
  2  API / generation error.
  3  Timeout — generation did not finish in time.
HELPTEXT
}

# ---------------------------------------------------------------------------
# Parse arguments
# ---------------------------------------------------------------------------
if [ $# -eq 0 ]; then
  usage
  exit 1
fi

while [ $# -gt 0 ]; do
  case "$1" in
    --prompt)       PROMPT="$2";        shift 2 ;;
    --image)        IMAGE="$2";         shift 2 ;;
    --model)        MODEL="$2";         shift 2 ;;
    --ratio)        RATIO="$2";         shift 2 ;;
    --resolution)   RESOLUTION="$2";    shift 2 ;;
    --duration)     DURATION="$2";      shift 2 ;;
    --camera-fixed) CAMERA_FIXED="$2";  shift 2 ;;
    --output)       OUTPUT_DIR="$2";    shift 2 ;;
    --json-only)    JSON_ONLY="true";   shift   ;;
    --poll-interval) POLL_INTERVAL="$2"; shift 2 ;;
    --timeout)      TIMEOUT="$2";       shift 2 ;;
    --help|-h)      usage;              exit 0  ;;
    *)
      echo "Error: unknown option '$1'" >&2
      echo "Run with --help for usage." >&2
      exit 1
      ;;
  esac
done

# ---------------------------------------------------------------------------
# Load .env file (script directory, then cwd)
# ---------------------------------------------------------------------------
load_dotenv() {
  local envfile="$1"
  [ -f "$envfile" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"                        # strip comments
    line="${line#"${line%%[![:space:]]*}"}"   # trim leading whitespace
    line="${line%"${line##*[![:space:]]}"}"   # trim trailing whitespace
    [ -z "$line" ] && continue
    case "$line" in
      *=*)
        key="${line%%=*}"
        val="${line#*=}"
        val="${val%\"}" ; val="${val#\"}"     # strip double quotes
        val="${val%\'}" ; val="${val#\'}"     # strip single quotes
        if [ -z "${!key:-}" ]; then
          export "$key=$val"
        fi
        ;;
    esac
  done < "$envfile"
}

load_dotenv "$SCRIPT_DIR/.env"
load_dotenv ".env"

# ---------------------------------------------------------------------------
# Validate inputs (bash-side, fast-fail)
# ---------------------------------------------------------------------------
if [ -z "$PROMPT" ]; then
  echo "Error: --prompt is required." >&2
  exit 1
fi

if [ -z "${ARK_API_KEY:-}" ]; then
  echo "Error: ARK_API_KEY is not set. Add it to .env or export it in your shell." >&2
  exit 1
fi

# ---------------------------------------------------------------------------
# Ensure Python SDK is available
# ---------------------------------------------------------------------------
ensure_sdk() {
  python3 -c "import byteplussdkarkruntime" 2>/dev/null && return 0
  echo "Installing byteplus-python-sdk-v2 ..." >&2
  pip3 install --quiet byteplus-python-sdk-v2 >&2 || {
    echo "Error: failed to install byteplus-python-sdk-v2. Install it manually:" >&2
    echo "  pip3 install byteplus-python-sdk-v2" >&2
    exit 1
  }
}
ensure_sdk

# ---------------------------------------------------------------------------
# Embedded Python — does all API work
# ---------------------------------------------------------------------------
exec python3 - \
  "$PROMPT" \
  "$IMAGE" \
  "$MODEL" \
  "$RATIO" \
  "$RESOLUTION" \
  "$DURATION" \
  "$CAMERA_FIXED" \
  "$OUTPUT_DIR" \
  "$JSON_ONLY" \
  "$POLL_INTERVAL" \
  "$TIMEOUT" \
  <<'PYTHON_SCRIPT'
import sys
import os
import time
import json
import base64
import urllib.request

# ── Unpack CLI args ──────────────────────────────────────────────────────────
(
    _,          # argv[0] = "-"
    prompt,
    image,
    model,
    ratio,
    resolution,
    duration,
    camera_fixed,
    output_dir,
    json_only,
    poll_interval_s,
    timeout_s,
) = sys.argv

poll_interval = int(poll_interval_s)
timeout = int(timeout_s)
json_only = json_only == "true"

# ── Validate values ─────────────────────────────────────────────────────────
VALID_RATIOS = {"1:1", "3:4", "4:3", "16:9", "9:16", "21:9"}
VALID_RESOLUTIONS = {"480p", "720p", "1080p"}

errors = []

if ratio not in VALID_RATIOS:
    errors.append(f"Invalid --ratio '{ratio}'. Choose from: {', '.join(sorted(VALID_RATIOS))}")

if resolution not in VALID_RESOLUTIONS:
    errors.append(f"Invalid --resolution '{resolution}'. Choose from: {', '.join(sorted(VALID_RESOLUTIONS))}")

try:
    dur = int(duration)
    if dur < 2 or dur > 12:
        errors.append(f"Invalid --duration '{duration}'. Must be 2-12.")
except ValueError:
    errors.append(f"Invalid --duration '{duration}'. Must be an integer 2-12.")

if camera_fixed not in ("true", "false"):
    errors.append(f"Invalid --camera-fixed '{camera_fixed}'. Must be true or false.")

if errors:
    for e in errors:
        print(f"Error: {e}", file=sys.stderr)
    sys.exit(1)

# ── Resolve image (local file → base64 data URI) ────────────────────────────
image_url = ""
if image:
    if image.startswith("http://") or image.startswith("https://"):
        image_url = image
    elif image.startswith("data:"):
        image_url = image
    else:
        # Local file
        abs_path = os.path.abspath(image)
        if not os.path.isfile(abs_path):
            print(f"Error: image file not found: {abs_path}", file=sys.stderr)
            sys.exit(1)
        with open(abs_path, "rb") as f:
            b64 = base64.b64encode(f.read()).decode()
        lower = abs_path.lower()
        if lower.endswith((".jpg", ".jpeg")):
            mime = "image/jpeg"
        elif lower.endswith(".webp"):
            mime = "image/webp"
        else:
            mime = "image/png"
        image_url = f"data:{mime};base64,{b64}"

# ── Build prompt text with inline params ─────────────────────────────────────
prompt_text = (
    f"{prompt} "
    f"--ratio {ratio} "
    f"--resolution {resolution} "
    f"--duration {duration} "
    f"--camerafixed {camera_fixed}"
)

# ── Build content blocks ─────────────────────────────────────────────────────
content = [{"type": "text", "text": prompt_text}]

if image_url:
    content.append({"type": "image_url", "image_url": {"url": image_url}})

# ── SDK client ───────────────────────────────────────────────────────────────
try:
    from byteplussdkarkruntime import Ark
except ImportError:
    print("Error: byteplussdkarkruntime is not installed.", file=sys.stderr)
    print("Run: pip3 install byteplus-python-sdk-v2", file=sys.stderr)
    sys.exit(2)

client = Ark(
    api_key=os.environ["ARK_API_KEY"],
    base_url="https://ark.ap-southeast.bytepluses.com/api/v3",
)

# ── Create task ──────────────────────────────────────────────────────────────
mode = "I2V" if image_url else "T2V"
print(f"[seedance] Mode: {mode}", file=sys.stderr)
print(f"[seedance] Model: {model}", file=sys.stderr)
print(f"[seedance] Params: ratio={ratio} resolution={resolution} duration={duration}s camera_fixed={camera_fixed}", file=sys.stderr)
print(f"[seedance] Creating generation task ...", file=sys.stderr)

try:
    create_resp = client.content_generation.tasks.create(
        model=model,
        content=content,
    )
except Exception as exc:
    print(f"Error: API call failed: {exc}", file=sys.stderr)
    sys.exit(2)

task_id = create_resp.id
if not task_id:
    print("Error: API returned no task ID.", file=sys.stderr)
    sys.exit(2)

print(f"[seedance] Task ID: {task_id}", file=sys.stderr)

# ── Poll for completion ──────────────────────────────────────────────────────
start = time.time()

while True:
    elapsed = int(time.time() - start)

    if elapsed > timeout:
        print(f"Error: timed out after {timeout}s waiting for task {task_id}.", file=sys.stderr)
        sys.exit(3)

    try:
        status_resp = client.content_generation.tasks.get(task_id=task_id)
    except Exception as exc:
        print(f"Error: polling failed: {exc}", file=sys.stderr)
        sys.exit(2)

    status = status_resp.status
    print(f"[seedance] Status: {status} ({elapsed}s elapsed)", file=sys.stderr)

    if status == "succeeded":
        break

    if status == "failed":
        err_msg = getattr(status_resp, "error", None) or "unknown error"
        print(f"Error: generation failed — {err_msg}", file=sys.stderr)
        sys.exit(2)

    time.sleep(poll_interval)

# ── Handle result ────────────────────────────────────────────────────────────
video_url = None
if hasattr(status_resp, "content") and status_resp.content:
    video_url = getattr(status_resp.content, "video_url", None)

# Build JSON output
result = {
    "task_id": task_id,
    "model": model,
    "status": "succeeded",
}
if video_url:
    result["video_url"] = video_url
if hasattr(status_resp, "usage") and status_resp.usage:
    usage = status_resp.usage
    result["usage"] = {
        "completion_tokens": getattr(usage, "completion_tokens", 0),
        "total_tokens": getattr(usage, "total_tokens", 0),
    }
if hasattr(status_resp, "created_at"):
    result["created_at"] = getattr(status_resp, "created_at", None)
if hasattr(status_resp, "updated_at"):
    result["updated_at"] = getattr(status_resp, "updated_at", None)

if json_only:
    print(json.dumps(result, indent=2))
    sys.exit(0)

if not video_url:
    print("Error: task succeeded but no video URL in response.", file=sys.stderr)
    print(json.dumps(result, indent=2))
    sys.exit(2)

# ── Download video ───────────────────────────────────────────────────────────
os.makedirs(output_dir, exist_ok=True)
filename = f"{task_id}.mp4"
dest = os.path.join(output_dir, filename)

print(f"[seedance] Downloading video to {dest} ...", file=sys.stderr)

try:
    urllib.request.urlretrieve(video_url, dest)
except Exception as exc:
    print(f"Error: download failed: {exc}", file=sys.stderr)
    print(f"Video URL: {video_url}", file=sys.stderr)
    sys.exit(2)

file_size = os.path.getsize(dest)
size_mb = file_size / (1024 * 1024)
elapsed_total = int(time.time() - start)

print(f"[seedance] Done — {size_mb:.1f} MB, {elapsed_total}s total", file=sys.stderr)
print(dest)
PYTHON_SCRIPT
