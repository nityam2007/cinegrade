# � Auto Color Grade - Cinematic Made Easy

**One command to transform your videos into cinematic masterpieces.**

No presets to learn. No parameters to tweak. Just run and get professional results.

## ✨ What It Does

```bash
./scripts/effects/auto_grade.sh video.mp4 output.mp4
```

The script **analyzes your video** and automatically applies:

| Feature | Description |
|---------|-------------|
| 🔍 **Auto Analysis** | Detects brightness, contrast, color temperature |
| ⚖️ **White Balance** | Fixes warm/cool color casts automatically |
| 📈 **Contrast** | Modern S-curve for depth and punch |
| 🎨 **Cinematic Color** | Subtle teal shadows, warm highlights |
| 👤 **Skin Tones** | Keeps faces natural, not orange |
| ☁️ **Sky Enhancement** | Cleaner blues, clouds that pop |
| 🎞️ **Quality Preservation** | Maintains pixel format, 10-bit support |

## 🚀 Quick Start

```bash
# Basic usage - auto mode
./scripts/effects/auto_grade.sh input.mp4 output.mp4

# Preview first (5 seconds)
./scripts/effects/auto_grade.sh input.mp4 output.mp4 --preview

# Different modes
./scripts/effects/auto_grade.sh input.mp4 output.mp4 -m natural     # Light touch
./scripts/effects/auto_grade.sh input.mp4 output.mp4 -m aggressive  # Bold look
./scripts/effects/auto_grade.sh input.mp4 output.mp4 -m film        # Film emulation

# Add vignette
./scripts/effects/auto_grade.sh input.mp4 output.mp4 -v

# Interactive CLI
python master_editor.py
```

## 🎯 Modes

| Mode | Description |
|------|-------------|
| `auto` | Analyzes video, applies optimal cinematic grade |
| `natural` | Light corrections, preserves original look |
| `aggressive` | Strong contrast, bold colors |
| `film` | Classic film look with subtle grain |

## 🔧 Technical Details

### Filter Pipeline
```
Input → Exposure Fix → White Balance → Contrast S-Curve 
      → Cinematic Color → Skin Tones → Sky Enhancement → Output
```

### Quality Settings
- **NVENC**: CQ 12, preset p7, profile high (near-lossless)
- **x264**: CRF 12, preset slow, profile high
- **Bitrate**: 15-20 Mbps typical output
- **Pixel format**: Preserved from input (10-bit support)

### Resource Management
- Uses **90% of AVAILABLE** CPU/RAM/GPU (not total)
- Keeps 10% free for other apps
- Dynamic adjustment based on system load

## 📁 Project Structure

```
scripts/
├── ffmpeg_config.sh      # Resource config (auto-detects available resources)
├── video_analyzer.py     # Analyzes video colors
└── effects/
    ├── auto_grade.sh     # 🌟 Intelligent auto color grading
    ├── color_grade.sh    # Manual presets (20+ options)
    └── vignette.sh       # Standalone vignette effect
```

## 🛠️ Requirements

- **FFmpeg** (with libx264, h264_nvenc recommended)
- **Python 3.8+**
- **NVIDIA GPU** (optional, but faster)

## 📝 Examples

### Before & After
The auto grader handles various scenarios:

- **Outdoor/Nature** → Enhances greens, sky blues
- **Indoor/People** → Protects skin tones, balances lighting
- **Sunset/Golden Hour** → Cools excess warmth, maintains mood
- **Overcast/Flat** → Adds contrast and color depth

---

Made for creators who want cinematic looks without the headache. 🎬
