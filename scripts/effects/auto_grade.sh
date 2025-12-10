#!/bin/bash
#
# 🎬 Auto Grade - Intelligent Cinematic Color Grading
# Analyzes your video and automatically applies professional color grades
# No presets to choose, no parameters to understand - just cinematic output!
#

set -e

# ═══════════════════════════════════════════════════════════════
# SOURCE COMMON CONFIG
# ═══════════════════════════════════════════════════════════════
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../ffmpeg_config.sh" 2>/dev/null || {
    FFMPEG_THREADS=${FFMPEG_THREADS:-$(( $(nproc) * 90 / 100 ))}
    FFMPEG_ENCODER="libx264"
    FFMPEG_ENCODER_OPTS="-preset medium -crf 18"
}
ENCODER=${FFMPEG_ENCODER:-libx264}
ENCODER_OPTS=${FFMPEG_ENCODER_OPTS:-"-preset medium -crf 18"}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ═══════════════════════════════════════════════════════════════
# HELP
# ═══════════════════════════════════════════════════════════════
show_help() {
    cat << EOF
🎬 Auto Grade - Intelligent Cinematic Color Grading

One command for professional-looking video. No presets needed!

USAGE:
    $(basename "$0") <input> <output> [options]

MODES:
    auto        (default) Analyzes video and applies optimal cinematic grade
    natural     Light corrections, preserves original look  
    aggressive  Strong cinematic punch, high contrast
    film        Classic film emulation with grain

OPTIONS:
    -m, --mode MODE      Grading mode (default: auto)
    -v, --vignette       Add cinematic vignette
    -g, --grain AMOUNT   Add film grain 0-30 (default: 8 for film mode)
    --preview            Generate 5-second preview first
    --verbose            Show detailed analysis
    -h, --help           Show this help

EXAMPLES:
    $(basename "$0") video.mp4 output.mp4
    $(basename "$0") video.mp4 output.mp4 -m aggressive -v
    $(basename "$0") video.mp4 output.mp4 --preview

The script will:
  ✓ Analyze your video's brightness, contrast, colors
  ✓ Auto-correct exposure and white balance issues
  ✓ Apply cinematic teal & orange color grade
  ✓ Add film-like curves and subtle enhancements
  ✓ Protect skin tones for natural faces

GPU: $ENCODER

EOF
}

# ═══════════════════════════════════════════════════════════════
# PARSE ARGUMENTS
# ═══════════════════════════════════════════════════════════════
MODE="auto"
ADD_VIGNETTE=false
GRAIN=0
PREVIEW=false
VERBOSE=false

POSITIONAL=()
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help) show_help; exit 0 ;;
        -m|--mode) MODE="$2"; shift 2 ;;
        -v|--vignette) ADD_VIGNETTE=true; shift ;;
        -g|--grain) GRAIN="$2"; shift 2 ;;
        --preview) PREVIEW=true; shift ;;
        --verbose) VERBOSE=true; shift ;;
        *) POSITIONAL+=("$1"); shift ;;
    esac
done
set -- "${POSITIONAL[@]}"

if [ $# -lt 2 ]; then
    show_help
    exit 1
fi

INPUT="$1"
OUTPUT="$2"

# ═══════════════════════════════════════════════════════════════
# ANALYZE VIDEO
# ═══════════════════════════════════════════════════════════════

echo ""
echo "🎬 Auto Grade - Intelligent Cinematic Color Grading"
echo "════════════════════════════════════════════════════"
echo "   Input:   $(basename "$INPUT")"
echo "   Mode:    $MODE"
echo "   Encoder: $ENCODER"
echo ""

# Run video analysis
echo "🔍 Analyzing video..."

ANALYSIS_JSON=$(mktemp)
trap "rm -f $ANALYSIS_JSON" EXIT

if [ "$VERBOSE" = true ]; then
    uv run python3 "$SCRIPT_DIR/../video_analyzer.py" "$INPUT" -o "$ANALYSIS_JSON" --verbose
else
    uv run python3 "$SCRIPT_DIR/../video_analyzer.py" "$INPUT" -o "$ANALYSIS_JSON" 2>/dev/null
fi

# Parse analysis results
BRIGHTNESS=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['brightness'])")
CONTRAST=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['contrast'])")
SATURATION=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['saturation'])")
COLOR_TEMP=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['color_temp'])")
NEEDS_EXPOSURE=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['corrections']['exposure'])")
NEEDS_WB=$(uv run python3 -c "import json; print(json.load(open('$ANALYSIS_JSON'))['corrections']['white_balance'])")

echo "   Brightness: $BRIGHTNESS"
echo "   Contrast:   $CONTRAST"
echo "   Color:      $COLOR_TEMP"
echo ""

# ═══════════════════════════════════════════════════════════════
# BUILD INTELLIGENT FILTER CHAIN
# ═══════════════════════════════════════════════════════════════

echo "🎨 Building color grade..."

FILTER=""

# ─────────────────────────────────────────────────────────────
# STEP 1: Gentle Exposure Adjustment (NOT normalize - it causes banding!)
# ─────────────────────────────────────────────────────────────
if [ "$NEEDS_EXPOSURE" = "True" ]; then
    # Use gentle eq filter instead of normalize to avoid pixelation
    FILTER="eq=brightness=0.03:gamma=1.05"
    echo "   ✓ Gentle exposure boost"
fi

# ─────────────────────────────────────────────────────────────
# STEP 2: White Balance Correction
# ─────────────────────────────────────────────────────────────
WB_FILTER=""
if [ "$NEEDS_WB" = "True" ]; then
    if [ "$COLOR_TEMP" = "warm" ]; then
        # Video is too warm, cool it down
        WB_FILTER="colorbalance=rs=-0.05:gs=0:bs=0.08:rm=-0.03:gm=0:bm=0.05"
        echo "   ✓ Cooling warm cast"
    elif [ "$COLOR_TEMP" = "cool" ]; then
        # Video is too cool, warm it up
        WB_FILTER="colorbalance=rs=0.08:gs=0.02:bs=-0.05:rm=0.05:gm=0.01:bm=-0.03"
        echo "   ✓ Warming cool cast"
    fi
fi

if [ -n "$WB_FILTER" ]; then
    if [ -n "$FILTER" ]; then
        FILTER="$FILTER,$WB_FILTER"
    else
        FILTER="$WB_FILTER"
    fi
fi

# ─────────────────────────────────────────────────────────────
# STEP 3: MODERN Contrast Enhancement
# ─────────────────────────────────────────────────────────────
case $MODE in
    natural)
        # Clean, bright contrast
        CONTRAST_FILTER="curves=all='0/0 0.5/0.52 1/1'"
        BRIGHTNESS="eq=brightness=0.02:contrast=1.02"
        ;;
    aggressive)
        # Punchy modern look - bright with deep blacks
        CONTRAST_FILTER="curves=all='0/0 0.08/0.04 0.5/0.54 0.92/0.98 1/1'"
        BRIGHTNESS="eq=brightness=0.03:contrast=1.12"
        ;;
    film)
        # Slightly lifted blacks, film softness
        CONTRAST_FILTER="curves=all='0/0.02 0.5/0.5 1/0.98'"
        BRIGHTNESS="eq=brightness=0.01:contrast=1.0"
        ;;
    *)
        # Auto - MODERN bright cinematic (NOT dark 90s!)
        CONTRAST_FILTER="curves=all='0/0 0.1/0.08 0.5/0.52 0.9/0.95 1/1'"
        BRIGHTNESS="eq=brightness=0.02:contrast=1.05"
        ;;
esac

if [ -n "$FILTER" ]; then
    FILTER="$FILTER,$CONTRAST_FILTER,$BRIGHTNESS"
else
    FILTER="$CONTRAST_FILTER,$BRIGHTNESS"
fi
echo "   ✓ Modern contrast"

# ─────────────────────────────────────────────────────────────
# STEP 4: CLEAN CINEMATIC COLOR (NO green tint!)
# ─────────────────────────────────────────────────────────────
case $MODE in
    natural)
        # Very subtle - just contrast and slight warmth
        CINE_FILTER="colorbalance=rs=0:gs=0:bs=0:rh=0.02:gh=0:bh=0"
        SAT_ADJUST="eq=saturation=1.05"
        ;;
    aggressive)
        # Bold but CLEAN - slight cool shadows, warm highlights, NO GREEN
        CINE_FILTER="colorbalance=rs=0:gs=0:bs=0.04:rm=0:gm=0:bm=0:rh=0.05:gh=0:bh=-0.03"
        SAT_ADJUST="eq=saturation=1.15"
        ;;
    film)
        # Warm film tones - NO GREEN
        CINE_FILTER="colorbalance=rs=0.02:gs=0:bs=0:rm=0.01:gm=0:bm=0:rh=0.03:gh=0:bh=0"
        SAT_ADJUST="eq=saturation=0.98"
        ;;
    *)
        # Auto - CLEAN cinematic
        # Very subtle cool in shadows, warm highlights
        # ALL GREEN VALUES = 0 to prevent tint
        CINE_FILTER="colorbalance=rs=0:gs=0:bs=0.03:rm=0:gm=0:bm=0:rh=0.04:gh=0:bh=-0.02"
        SAT_ADJUST="eq=saturation=1.1"
        ;;
esac

FILTER="$FILTER,$CINE_FILTER,$SAT_ADJUST"
echo "   ✓ Modern cinematic color"

# ─────────────────────────────────────────────────────────────
# STEP 5: SKIN TONE Enhancement (using selectivecolor)
# ─────────────────────────────────────────────────────────────
# Reds/Yellows = skin tones - reduce cyan, keep natural
# This prevents skin from looking too orange or muddy
SKIN_FILTER="selectivecolor=reds='0 -0.05 0.02 0':yellows='0 -0.03 0.01 0'"
FILTER="$FILTER,$SKIN_FILTER"
echo "   ✓ Skin tone enhancement"

# ─────────────────────────────────────────────────────────────
# STEP 6: SKY/CLOUDS Enhancement (boost blues, clean cyans)
# ─────────────────────────────────────────────────────────────
# Blues = sky - add slight cyan and reduce yellow for cleaner blue
# Cyans = add slight depth
# Whites = make clouds pop with slight contrast
SKY_FILTER="selectivecolor=blues='0.08 0 -0.05 0':cyans='0.05 0 0 0':whites='0 0 0 0.03'"
FILTER="$FILTER,$SKY_FILTER"
echo "   ✓ Sky & clouds enhancement"

# ─────────────────────────────────────────────────────────────
# STEP 6: Vignette (optional or for aggressive/film modes)
# ─────────────────────────────────────────────────────────────
if [ "$ADD_VIGNETTE" = true ] || [ "$MODE" = "aggressive" ] || [ "$MODE" = "film" ]; then
    case $MODE in
        aggressive)
            VIGNETTE_STRENGTH=0.4
            ;;
        film)
            VIGNETTE_STRENGTH=0.3
            ;;
        *)
            VIGNETTE_STRENGTH=0.25
            ;;
    esac
    VIGNETTE_ANGLE=$(echo "scale=4; 3.14159 / (3 + $VIGNETTE_STRENGTH * 3)" | bc)
    FILTER="$FILTER,vignette=angle=${VIGNETTE_ANGLE}"
    echo "   ✓ Cinematic vignette"
fi

# ─────────────────────────────────────────────────────────────
# STEP 7: Film Grain (for film mode or if specified)
# ─────────────────────────────────────────────────────────────
if [ "$MODE" = "film" ] && [ "$GRAIN" = "0" ]; then
    GRAIN=8  # Default for film mode
fi

if [ "$GRAIN" -gt 0 ] 2>/dev/null; then
    FILTER="$FILTER,noise=alls=${GRAIN}:allf=t"
    echo "   ✓ Film grain ($GRAIN%)"
fi

# ─────────────────────────────────────────────────────────────
# STEP 8: Subtle Sharpening
# ─────────────────────────────────────────────────────────────
if [ "$MODE" = "aggressive" ]; then
    FILTER="$FILTER,unsharp=3:3:0.4:3:3:0"
    echo "   ✓ Subtle sharpening"
fi

echo ""

# ═══════════════════════════════════════════════════════════════
# APPLY GRADE
# ═══════════════════════════════════════════════════════════════

# Preview mode - only process first 5 seconds
if [ "$PREVIEW" = true ]; then
    echo "🎬 Generating 5-second preview..."
    PREVIEW_OUTPUT="${OUTPUT%.*}_preview.${OUTPUT##*.}"
    
    nice -n 10 ffmpeg -y -hide_banner -loglevel warning -stats \
        -threads $FFMPEG_THREADS \
        -t 5 -i "$INPUT" \
        -vf "$FILTER" \
        -c:v $ENCODER $ENCODER_OPTS \
        -c:a aac -b:a 192k \
        "$PREVIEW_OUTPUT"
    
    echo ""
    echo "════════════════════════════════════════════════════"
    echo "✅ Preview saved: $PREVIEW_OUTPUT"
    echo ""
    echo "Generate full output? Run:"
    echo "  $(basename "$0") \"$INPUT\" \"$OUTPUT\" -m $MODE"
    echo "════════════════════════════════════════════════════"
    exit 0
fi

# Full processing
echo "🎬 Applying grade to full video..."
echo ""

# Detect input pixel format and bit depth to preserve quality
INPUT_PIX_FMT=$(ffprobe -v error -select_streams v:0 -show_entries stream=pix_fmt -of default=noprint_wrappers=1:nokey=1 "$INPUT")
INPUT_BITS=$(ffprobe -v error -select_streams v:0 -show_entries stream=bits_per_raw_sample -of default=noprint_wrappers=1:nokey=1 "$INPUT")

# Default to yuv420p if not detected
[ -z "$INPUT_PIX_FMT" ] && INPUT_PIX_FMT="yuv420p"

# Check for 10-bit input and use HEVC encoder if available
if [ "$INPUT_BITS" = "10" ] || [[ "$INPUT_PIX_FMT" == *"10"* ]]; then
    if ffmpeg -encoders 2>/dev/null | grep -q hevc_nvenc; then
        ENCODER="hevc_nvenc"
        ENCODER_OPTS="-preset p7 -cq 15 -b:v 0 -rc vbr"
        echo "   Using 10-bit HEVC encoding"
    fi
fi

nice -n 10 ffmpeg -y -hide_banner -loglevel warning -stats \
    -threads $FFMPEG_THREADS \
    -i "$INPUT" \
    -vf "$FILTER" \
    -pix_fmt "$INPUT_PIX_FMT" \
    -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
    -c:v $ENCODER $ENCODER_OPTS \
    -c:a copy \
    "$OUTPUT"

# Get output info
OUTPUT_SIZE=$(du -h "$OUTPUT" | cut -f1)
OUTPUT_DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT" | awk '{printf "%.1f", $1}')

echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ✅ CINEMATIC GRADE COMPLETE!                              ║"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  Mode:     $MODE"
echo "║  Output:   $OUTPUT"
echo "║  Size:     $OUTPUT_SIZE"
echo "║  Duration: ${OUTPUT_DUR}s"
echo "╠════════════════════════════════════════════════════════════╣"
echo "║  Applied:"
[ "$NEEDS_EXPOSURE" = "True" ] && echo "║    • Auto-exposure correction"
[ "$NEEDS_WB" = "True" ] && echo "║    • White balance fix ($COLOR_TEMP → neutral)"
echo "║    • Contrast S-curve"
echo "║    • Teal & orange cinematic grade"
echo "║    • Skin tone protection"
[ "$ADD_VIGNETTE" = true ] || [ "$MODE" = "aggressive" ] || [ "$MODE" = "film" ] && echo "║    • Cinematic vignette"
[ "$GRAIN" -gt 0 ] 2>/dev/null && echo "║    • Film grain"
echo "╚════════════════════════════════════════════════════════════╝"
