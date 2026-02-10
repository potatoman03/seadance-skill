# BytePlus ModelArk Seedance API — Research Notes

Researched 2026-02-11 from official BytePlus documentation and supplementary sources.

---

## 1. Model IDs (Verified from Model List Page)

| Model Name | Model ID (API) | Modes | Duration | Notes |
|---|---|---|---|---|
| **seedance-1.5-pro** | `seedance-1-5-pro-251215` | T2V, I2V (first frame, first+last frame) | 4-12s | Audio-visual sync, newest model |
| **seedance-1.0-pro** | `seedance-1-0-pro-250528` | T2V, I2V (first frame, first+last frame) | 2-12s | Flagship 1.0 model |
| **seedance-1.0-pro-fast** | `seedance-1-0-pro-fast-251015` | T2V, I2V (first frame) | 2-12s | 3x faster, 72% cheaper than Pro |
| **seedance-1.0-lite (T2V)** | `seedance-1-0-lite-t2v-250428` | T2V only | 2-12s | Separate model IDs for T2V/I2V |
| **seedance-1.0-lite (I2V)** | `seedance-1-0-lite-i2v-250428` | I2V (ref images, first+last, first) | 2-12s | Separate model IDs for T2V/I2V |

**All models**: 24 fps, mp4 output, resolutions 480p/720p/1080p.

---

## 2. API Base URL and Authentication

- **Base URL**: `https://ark.ap-southeast.bytepluses.com/api/v3`
- **Auth Header**: `Authorization: Bearer $ARK_API_KEY`
- **Region**: AP-Southeast (Singapore)
- **API Key source**: BytePlus console -> Ark -> API Key page
- **Alternative auth**: Access Key (via IAM) — uses Endpoint ID instead of Model ID

---

## 3. Python SDK

**Package**: `byteplus-python-sdk-v2`
**Install**: `pip install byteplus-python-sdk-v2`
**Import**: `from byteplussdkarkruntime import Ark`
**Python**: 3.7+

**Client initialization**:
```python
import os
from byteplussdkarkruntime import Ark

client = Ark(
    base_url="https://ark.ap-southeast.bytepluses.com/api/v3",
    api_key=os.environ.get("ARK_API_KEY"),
)
```

**OpenAI SDK compatible** — can also use:
```python
from openai import OpenAI
client = OpenAI(
    base_url="https://ark.ap-southeast.bytepluses.com/api/v3",
    api_key=os.environ.get("ARK_API_KEY")
)
```

---

## 4. Video Generation API (Async Task Pattern)

Video generation is **asynchronous**: create a task, then poll for results.

### 4a. Create Task

**SDK Method**: `client.content_generation.tasks.create(model=..., content=[...])`

**Parameters**:
- `model` (string, required): Model ID, e.g. `"seedance-1-5-pro-251215"`
- `content` (array, required): Array of content items

**Content item types**:
- `{"type": "text", "text": "prompt text --param value ..."}` — text prompt with inline parameters
- `{"type": "image_url", "image_url": {"url": "https://..."}}` — image URL for I2V (first frame)
- Second `image_url` entry = last frame image (optional, for first+last frame mode)

**T2V Example**:
```python
create_result = client.content_generation.tasks.create(
    model="seedance-1-5-pro-251215",
    content=[
        {
            "type": "text",
            "text": "A woman walking on streets at night --ratio 16:9 --resolution 720p --duration 5 --camerafixed false"
        }
    ]
)
task_id = create_result.id
```

**I2V (first frame) Example**:
```python
create_result = client.content_generation.tasks.create(
    model="seedance-1-5-pro-251215",
    content=[
        {
            "type": "text",
            "text": "The woman picks up a glass --resolution 720p --duration 5"
        },
        {
            "type": "image_url",
            "image_url": {
                "url": "https://example.com/first_frame.png"
            }
        }
    ]
)
```

**I2V (first + last frame) Example**:
```python
create_result = client.content_generation.tasks.create(
    model="seedance-1-5-pro-251215",
    content=[
        {
            "type": "text",
            "text": "Smooth transition --resolution 720p --duration 5"
        },
        {
            "type": "image_url",
            "image_url": {"url": "https://example.com/first_frame.png"}
        },
        {
            "type": "image_url",
            "image_url": {"url": "https://example.com/last_frame.png"}
        }
    ]
)
```

### 4b. Poll/Retrieve Task

**SDK Method**: `client.content_generation.tasks.get(task_id)`

**Response fields**:
- `id` — Task ID
- `model` — Model used
- `status` — `"succeeded"` | `"failed"` | (other in-progress states)
- `content.video_url` — URL to generated video (when succeeded)
- `usage.completion_tokens` — Tokens consumed
- `created_at` — Timestamp
- `updated_at` — Timestamp

**Polling pattern**:
```python
import time

while True:
    result = client.content_generation.tasks.get(task_id)
    if result.status == "succeeded":
        print(f"Video URL: {result.content.video_url}")
        break
    elif result.status == "failed":
        print("Task failed!")
        break
    time.sleep(10)
```

### 4c. Additional Endpoints

- **List tasks**: `client.content_generation.tasks.list()`
- **Cancel/Delete task**: Referenced in docs at `/en/docs/ModelArk/1521720`

### 4d. HTTP API Equivalent (curl)

Based on the OpenAI-compatible pattern:
- **Create**: `POST https://ark.ap-southeast.bytepluses.com/api/v3/content_generation/tasks`
- **Retrieve**: `GET https://ark.ap-southeast.bytepluses.com/api/v3/content_generation/tasks/{task_id}`

---

## 5. Inline Prompt Parameters (appended to text with --)

These are appended at the end of the text prompt string after the natural language description:

| Parameter | Abbreviation | Values | Default | Notes |
|---|---|---|---|---|
| `--resolution` | `rs` | `480p`, `720p`, `1080p` | `720p` | Output resolution |
| `--duration` | `dur` | Integer seconds. 1.0: 2-12, 1.5: 4-12 | `5` | `-1` may mean "smart duration" |
| `--ratio` | — | `16:9`, `9:16`, `1:1`, `4:3`, `3:4`, `21:9` | `16:9` | Aspect ratio |
| `--camerafixed` | `cf` | `true`, `false` | `false` | Lock camera position |
| `--with_audio` | — | `true`, `false` | `true` (1.5 Pro) | Audio toggle (1.5 Pro only) |
| `--seed` | — | integer, `-1` for random | random | Reproducibility |

**Format**: `"Your prompt text here --ratio 16:9 --resolution 720p --duration 5 --camerafixed false"`

**Note on `--with_audio`**: The exact inline flag name is not 100% confirmed from official BytePlus docs (the JS-rendered pages couldn't be scraped). Third-party sources reference `generate_audio` as a separate API parameter. It may be `--with_audio` inline or a separate top-level parameter. The fal.ai prompt guide suggests `generate_audio: false` as a parameter (not inline). This needs testing.

---

## 6. Seedance 1.5 Pro — New Features vs 1.0

1. **Native audio-video joint generation**: Dual-Branch Diffusion Transformer (DB-DiT) with 4.5B parameters generates audio and video simultaneously
2. **Millisecond-level audio-visual sync**: Lip movements align with dialogue precisely
3. **Multi-language dialogue with lip-sync**: English, Mandarin, Japanese, Korean, Spanish, Portuguese, Indonesian, Cantonese, Sichuanese
4. **Audio types**: Ambient sounds, action sounds, synthesized SFX, musical instruments, background music, human voices
5. **Duration range**: 4-12s (vs 2-12s for 1.0)
6. **Audio encoding**: 48 kHz AAC in MP4 container with H.264 video

### Prompt Structure for 1.5 Pro (Four-Layer):
1. **Primary Action/Subject**: Core visual element
2. **Dialogue/Key Sound Event**: Speech in quotes triggers lip-sync
3. **Environmental Audio Cues**: Comma-separated ambient sound descriptions
4. **Visual Style/Mood**: Aesthetic and emotional tone

### Audio Prompt Tips:
- Put dialogue in **quotation marks** within the prompt to trigger lip-sync
- Describe sounds naturally: "footsteps on marble", "rain pelting windows"
- For sound-first scenes, lead with the soundscape description
- Omitting sound cues wastes the model's primary differentiating capability

---

## 7. Rate Limits & Constraints

| Constraint | Value |
|---|---|
| Max concurrent requests per model per account | 10 |
| RPM (requests per minute) | 600 |
| Excess concurrent requests | Queued |
| Excess RPM | Error on task creation |
| Supported languages | Chinese and English (prompts) |
| I2V image ratios | Auto-cropped to nearest supported ratio if non-conforming |
| Supported aspect ratios | 1:1, 3:4, 4:3, 16:9, 9:16, 21:9 |

---

## 8. Pricing

### Seedance 1.5 Pro

| Mode | Online (USD/M tokens) | Offline (USD/M tokens) |
|---|---|---|
| With audio | 2.4 | 1.2 |
| Without audio | 1.2 | 0.6 |

Draft video (480p) conversion coefficients: 0.7 (no audio), 0.6 (with audio)

**Token formula**: `(Width x Height x FrameRate x Duration) / 1024`

**Example costs (1.5 Pro, 5s, with audio)**:
- 480p 16:9: ~$0.12
- 720p 16:9: ~$0.26
- 1080p 16:9: ~$0.58

**Free tier**: 2M tokens for new users (~5-10 videos)

### Seedance 1.0 Pro
- Online: $2.5/M tokens
- Example: 720p 16:9 5s = ~$0.26

### Seedance 1.0 Pro-Fast
- Online: $1.0/M tokens (60% cheaper than Pro)

---

## 9. Camera Movement Support

Supported camera movements (natural language in prompt):
- Push/Pull (dolly in/out)
- Pan Left/Right
- Truck Left/Right
- Circle around (orbital)
- Follow/Tracking shot
- Rise (crane up)
- Zoom (lens zoom, distinct from push)
- Complex combinations
- Camera/scene switch (for multi-shot)

---

## 10. Style Support

Supported style keywords in prompts:
- 2D/3D, voxel, pixel, felt, clay, illustration
- Black-and-white line drawing, Japanese manga, American comic
- Oil painting, film style, retro Hong Kong film, horror movie aesthetics
- Watercolor, ink wash, steampunk, sketch

---

## 11. Multi-Shot/Multi-Lens Capability

Use "Camera switch" or "Scene switch" as textual connectors between shots in a single prompt. Maintains consistency in subject, style, and atmosphere across shots.

---

## 12. Video URL TTL

Not explicitly documented in accessible pages. Video URLs are likely time-limited presigned URLs. The exact TTL needs to be verified through testing.

---

## 13. Image Input for I2V

- Images passed via `image_url` type in the content array
- URL can be an HTTPS URL to the image
- Base64 encoding likely supported via `data:image/png;base64,...` URL format (standard for OpenAI-compatible APIs — needs verification)
- Non-conforming aspect ratios are auto-cropped to nearest supported ratio
- First `image_url` = first frame, second `image_url` = last frame

---

## 14. Error Handling

- Failed generations (e.g., content moderation blocks) are free — no charge
- Content pre-filter exists (ModelArk Content Pre-filter)
- `enable_safety_checker` parameter defaults to `true`
- Error code reference at `/en/docs/ModelArk/1299023`

---

## 15. Documentation Links

| Resource | URL |
|---|---|
| Model List (with IDs) | https://docs.byteplus.com/en/docs/ModelArk/1330310 |
| Base URL & Auth | https://docs.byteplus.com/en/docs/ModelArk/1298459 |
| Create Video Task API | https://docs.byteplus.com/en/docs/ModelArk/1520757 |
| Retrieve Video Task API | https://docs.byteplus.com/en/docs/ModelArk/1521309 |
| List Video Tasks API | https://docs.byteplus.com/en/docs/ModelArk/1521675 |
| Cancel/Delete Task API | https://docs.byteplus.com/en/docs/ModelArk/1521720 |
| Seedance 1.0 Pro Model Page | https://docs.byteplus.com/en/docs/ModelArk/1587798 |
| Seedance 1.0 Pro Prompt Guide | https://docs.byteplus.com/en/docs/ModelArk/1631633 |
| Seedance 1.5 Pro Prompt Guide | https://docs.byteplus.com/en/docs/ModelArk/2168087 |
| Quick Start | https://docs.byteplus.com/en/docs/ModelArk/1399008 |
| Video Generation Tutorial | https://docs.byteplus.com/en/docs/ModelArk/1366799 |
| SDK Install | https://docs.byteplus.com/en/docs/ModelArk/1541595 |
| Pricing | https://docs.byteplus.com/en/docs/ModelArk/1544106 |
| OpenAI Compatibility | https://docs.byteplus.com/en/docs/ModelArk/1330626 |
| Error Codes | https://docs.byteplus.com/en/docs/ModelArk/1299023 |

---

## 16. Open Questions / Needs Verification

1. **`--with_audio` exact syntax**: Is it an inline prompt parameter (`--with_audio true`) or a separate top-level API parameter (`generate_audio`)? The fal.ai guide uses `generate_audio: false` as a separate param, not inline. BytePlus native SDK may differ.

2. **Base64 image support**: Can `image_url.url` accept `data:image/png;base64,...` format? Standard for OpenAI-compatible APIs but needs confirmation.

3. **Video URL TTL**: How long do generated video URLs remain valid? Not documented in scraped pages.

4. **`--seed` parameter**: Is this supported as an inline parameter for reproducibility? The fal.ai guide mentions it; needs BytePlus native confirmation.

5. **Smart duration (`-1`)**: Some sources mention `-1` as "smart duration" where the model picks optimal length. Needs confirmation.

6. **Task status values**: Confirmed `"succeeded"` and `"failed"`. What are the in-progress status strings? Likely `"queued"`, `"processing"`, or similar.

7. **1080p support for Seedance 1.5 Pro**: The model list says 480p/720p/1080p, but the fal.ai guide only lists 480p and 720p. The pricing page shows 1080p pricing for 1.5 Pro, so it's likely supported.
