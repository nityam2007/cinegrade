#!/bin/bash
#
# Vignette - Add vignette and optional film grain
# GPU-accelerated encoding with NVENC
#

set -e

# Source common config
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../ffmpeg_config.sh" 2>/dev/null || {
    FFMPEG_THREADS=${FFMPEG_THREADS:-$(( $(nproc) * 90 / 100 ))}
    FFMPEG_ENCODER="libx264"
    FFMPEG_ENCODER_OPTS="-preset medium -crf 18"
}
ENCODER=${FFMPEG_ENCODER:-libx264}
ENCODER_OPTS=${FFMPEG_ENCODER_OPTS:-"-preset medium -crf 18"}
USE_GPU=${FFMPEG_GPU:-cpu}

show_help() {
    cat << EOF
🔲 Vignette Effect (Encoder: $ENCODER)

USAGE:
    $(basename "$0") <input_video> <output_video> [options]

OPTIONS:
    -s, --strength FLOAT   Vignette strength 0.0-1.0 (default: 0.5)
    -g, --grain            Add film grain overlay
    -ga, --grain-amount    Grain intensity 1-100 (default: 25)
    --cpu                  Force CPU encoding
    -h, --help             Show this help

EOF
}

STRENGTH=0.5
GRAIN=false
GRAIN_AMOUNT=25
FORCE_CPU=false

POSITIONAL=()
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help) show_help; exit 0 ;;
        -s|--strength) STRENGTH="$2"; shift 2 ;;
        -g|--grain) GRAIN=true; shift ;;
        -ga|--grain-amount) GRAIN_AMOUNT="$2"; shift 2 ;;
        --cpu) FORCE_CPU=true; shift ;;
        *) POSITIONAL+=("$1"); shift ;;
    esac
done
set -- "${POSITIONAL[@]}"

if [ $# -lt 2 ]; then
    show_help
    exit 1
fi

if [ "$FORCE_CPU" = true ]; then
    USE_GPU="cpu"
    ENCODER="libx264"
    ENCODER_OPTS="-preset medium -crf 18"
fi

INPUT="$1"
OUTPUT="$2"

echo "🔲 Vignette Effect"
echo "=================="
echo "   Strength: $STRENGTH"
echo "   Grain: $GRAIN"
echo "   Encoder: $ENCODER"

ANGLE=$(echo "scale=4; 3.14159 / (3 + $STRENGTH * 3)" | bc)
FILTER="vignette=angle=${ANGLE}:mode=forward"

if [ "$GRAIN" = true ]; then
    FILTER="${FILTER},noise=alls=${GRAIN_AMOUNT}:allf=t"
fi

echo "🔧 Applying vignette..."

nice -n 10 ffmpeg -y -hide_banner -loglevel warning \
    -threads $FFMPEG_THREADS \
    -i "$INPUT" \
    -vf "$FILTER" \
    -c:v $ENCODER $ENCODER_OPTS \
    -c:a copy \
    "$OUTPUT"

echo "✅ Done! Output: $OUTPUT"
