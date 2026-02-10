# Seedance Skill

Generate AI videos from text or images using [BytePlus Seedance](https://www.byteplus.com) models — directly from Claude Code or the command line.

> **Model change:** On **24 February 2026 at 18:00**, the default model switches from `seedance-1-5-pro-251215` to `seedance-2-0-260128`. Override with `--model` or the `SEEDANCE_MODEL` env var.

## Install

### Via npx (recommended)

```bash
npx skills add potatoman03/seadance-skill
```

### Via skills.sh

```bash
git clone git@github.com:potatoman03/seadance-skill.git
cd seadance-skill
./skills.sh install /path/to/your-project
```

### Manual

Copy `skills.sh` and `.claude/commands/seedance.md` into your project.

## Setup

1. Get a BytePlus API key from the [Ark Console](https://console.byteplus.com/ark/region:ark+ap-southeast-1/apikey)
2. Create a `.env` file in your project root:
   ```
   ARK_API_KEY=your-key-here
   ```

Python 3.7+ required. The SDK (`byteplus-python-sdk-v2`) installs automatically on first run.

## Usage

### Claude Code

```
/seedance A hawk soaring over a canyon at sunset, cinematic, 1080p, 8 seconds
```

Or just describe what you want — the skill activates when you ask to generate a video.

### CLI

```bash
# Text-to-video
./skills.sh --prompt "A lighthouse beam sweeping across a stormy sea at night, cinematic" \
  --resolution 1080p --duration 8

# Image-to-video
./skills.sh --prompt "The flower slowly blooms, petals unfurling" \
  --image flower.jpg --duration 6

# Quick draft (3x faster model)
./skills.sh --prompt "A robot dancing in a disco" \
  --model seedance-1-0-pro-fast-251015 --resolution 480p --duration 3

# JSON output for pipelines
./skills.sh --prompt "Waves crashing on rocks" --json-only
```

## Models

| Model | Type | Speed | Audio |
|-------|------|-------|-------|
| `seedance-2-0-260128` | T2V, I2V | Standard | TBD |
| `seedance-1-5-pro-251215` | T2V, I2V | Standard | Native audio |
| `seedance-1-0-pro-250528` | T2V, I2V | Standard | No |
| `seedance-1-0-pro-fast-251015` | T2V, I2V | 3x faster | No |
| `seedance-1-0-lite-t2v-250428` | T2V only | Fastest | No |
| `seedance-1-0-lite-i2v-250428` | I2V only | Fastest | No |

## Options

| Flag | Description | Default |
|------|-------------|---------|
| `--prompt` | Scene description (required) | — |
| `--image` | Source image for I2V (path or URL) | — |
| `--model` | Model ID | `seedance-1-5-pro-251215` |
| `--ratio` | Aspect ratio: `1:1` `3:4` `4:3` `16:9` `9:16` `21:9` | `16:9` |
| `--resolution` | `480p` `720p` `1080p` | `720p` |
| `--duration` | Seconds (2–12) | `5` |
| `--camera-fixed` | Lock camera: `true`/`false` | `true` |
| `--output` | Download directory | Current directory |
| `--json-only` | Print JSON, skip download | Off |
| `--timeout` | Max wait in seconds | `300` |

## Prompting Tips

Structure prompts as: **Subject + Movement + Scene + Camera + Style**

```
A young woman in a red dress gracefully twirls and lifts her arms
on a rain-soaked city street at night with neon reflections,
slow tracking shot pulling back, cinematic film grain
```

- Be specific about motion — "a hawk slowly gliding downward, wings spread" beats "a bird flying"
- Use camera keywords: tracking shot, pan, zoom in, aerial, surround, handheld
- For I2V: describe the **motion**, not the scene (the model sees the image)
- For audio (1.5 Pro): describe sounds, music, or dialogue in the prompt
- Use "Cut to" for multi-shot sequences

## License

MIT
