#!/bin/bash
#
# 🎨 Color Grade - Professional cinematic color grading
# GPU-accelerated with NVENC | Comprehensive film look presets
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

# ═══════════════════════════════════════════════════════════════
# HELP
# ═══════════════════════════════════════════════════════════════
show_help() {
    cat << EOF
🎨 Color Grade - Professional Cinematic Color Grading

USAGE:
    $(basename "$0") <input> <preset> <output> [options]

PRESETS - CINEMATIC:
    cinematic       Classic teal & orange Hollywood look
    blockbuster     High contrast action movie style  
    indie           Soft, desaturated indie film look
    noir            Classic black & white film noir
    
PRESETS - FILM EMULATION:
    kodak_portra    Kodak Portra 400 - warm skin tones
    kodak_ektar     Kodak Ektar 100 - vivid colors
    fuji_pro400     Fuji Pro 400H - soft greens & pastels
    fuji_velvia     Fuji Velvia 50 - ultra vivid landscapes
    
PRESETS - MOOD:
    warm_summer     Golden hour warm tones
    cold_winter     Cool blue winter atmosphere
    sunset          Orange/pink sunset vibes
    moody           Dark, desaturated moody look
    dreamy          Soft, hazy dreamlike feel
    
PRESETS - STYLIZED:
    cyberpunk       Neon pink/cyan high contrast
    vintage_70s     Faded 70s retro look
    vintage_80s     VHS-style 80s aesthetic  
    vintage_90s     Grainy 90s camcorder
    sepia           Classic sepia tone
    bleach_bypass   Desaturated high contrast
    cross_process   Cross-processed film look
    
PRESETS - TECHNICAL:
    vibrant         Boost saturation and contrast
    muted           Soft, low contrast look
    clean           Natural, balanced colors
    hdr_look        Fake HDR tonemapped look

OPTIONS:
    -i, --intensity FLOAT   Effect intensity 0.0-1.0 (default: 1.0)
    -v, --vignette FLOAT    Add vignette 0.0-1.0 (default: 0)
    -g, --grain INT         Add film grain 0-100 (default: 0)
    -s, --sharpen           Add subtle sharpening
    --list                  List all presets
    -h, --help              Show this help

EXAMPLES:
    $(basename "$0") video.mp4 cinematic output.mp4
    $(basename "$0") video.mp4 kodak_portra output.mp4 -v 0.3 -g 15
    $(basename "$0") video.mp4 cyberpunk output.mp4 -i 0.8 --sharpen

GPU: $ENCODER

EOF
}

list_presets() {
    echo "Available presets:"
    echo ""
    echo "CINEMATIC:    cinematic, blockbuster, indie, noir"
    echo "FILM:         kodak_portra, kodak_ektar, fuji_pro400, fuji_velvia"
    echo "MOOD:         warm_summer, cold_winter, sunset, moody, dreamy"
    echo "STYLIZED:     cyberpunk, vintage_70s, vintage_80s, vintage_90s, sepia, bleach_bypass, cross_process"
    echo "TECHNICAL:    vibrant, muted, clean, hdr_look"
}

# ═══════════════════════════════════════════════════════════════
# PARSE ARGUMENTS
# ═══════════════════════════════════════════════════════════════
INTENSITY=1.0
VIGNETTE=0
GRAIN=0
SHARPEN=false

POSITIONAL=()
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help) show_help; exit 0 ;;
        --list) list_presets; exit 0 ;;
        -i|--intensity) INTENSITY="$2"; shift 2 ;;
        -v|--vignette) VIGNETTE="$2"; shift 2 ;;
        -g|--grain) GRAIN="$2"; shift 2 ;;
        -s|--sharpen) SHARPEN=true; shift ;;
        *) POSITIONAL+=("$1"); shift ;;
    esac
done
set -- "${POSITIONAL[@]}"

if [ $# -lt 3 ]; then
    show_help
    exit 1
fi

INPUT="$1"
PRESET="$2"
OUTPUT="$3"

echo ""
echo "🎨 Color Grade - Professional"
echo "════════════════════════════════════════"
echo "   Input:     $(basename "$INPUT")"
echo "   Preset:    $PRESET"
echo "   Intensity: $INTENSITY"
echo "   Encoder:   $ENCODER"
[ "$VIGNETTE" != "0" ] && echo "   Vignette:  $VIGNETTE"
[ "$GRAIN" != "0" ] && echo "   Grain:     $GRAIN"
[ "$SHARPEN" = true ] && echo "   Sharpen:   yes"
echo ""

# ═══════════════════════════════════════════════════════════════
# COLOR GRADING PRESETS - PROFESSIONAL QUALITY
# ═══════════════════════════════════════════════════════════════
case $PRESET in
    # ─────────────────────────────────────────────────────────
    # CINEMATIC
    # ─────────────────────────────────────────────────────────
    cinematic)
        # Teal shadows, orange highlights - the classic Hollywood look
        FILTER="curves=r='0/0 0.25/0.22 0.5/0.5 0.75/0.82 1/1':g='0/0 0.5/0.5 1/1':b='0/0.08 0.25/0.28 0.5/0.5 0.75/0.68 1/0.92'"
        FILTER="$FILTER,colorbalance=rs=-0.08:gs=0:bs=0.12:rm=0:gm=0:bm=0:rh=0.12:gh=0.02:bh=-0.1"
        FILTER="$FILTER,eq=contrast=1.08:saturation=1.05:brightness=0.01"
        ;;
        
    blockbuster)
        # High contrast action movie style
        FILTER="eq=contrast=1.25:saturation=1.2:brightness=-0.03"
        FILTER="$FILTER,colorbalance=rs=-0.05:gs=0:bs=0.08:rh=0.1:gh=0:bh=-0.05"
        FILTER="$FILTER,curves=all='0/0 0.1/0.05 0.5/0.5 0.9/0.98 1/1'"
        ;;
        
    indie)
        # Soft, desaturated indie film look
        FILTER="eq=saturation=0.75:contrast=0.92:brightness=0.03"
        FILTER="$FILTER,curves=all='0/0.04 0.5/0.52 1/0.96'"
        FILTER="$FILTER,colorbalance=rs=0.05:gs=0.03:bs=-0.02"
        ;;
        
    noir)
        # Classic black & white film noir with deep shadows
        FILTER="hue=s=0"
        FILTER="$FILTER,eq=contrast=1.35:brightness=-0.05"
        FILTER="$FILTER,curves=all='0/0 0.15/0.08 0.5/0.5 0.85/0.95 1/1'"
        ;;

    # ─────────────────────────────────────────────────────────
    # FILM EMULATION
    # ─────────────────────────────────────────────────────────
    kodak_portra)
        # Kodak Portra 400 - beautiful skin tones, slightly warm
        FILTER="curves=r='0/0.01 0.18/0.16 0.5/0.52 0.82/0.86 1/1':g='0/0 0.5/0.49 1/0.98':b='0/0.02 0.5/0.48 1/0.94'"
        FILTER="$FILTER,colorbalance=rs=0.06:gs=0.02:bs=-0.04:rm=0.03:gm=0.01:bm=-0.02"
        FILTER="$FILTER,eq=saturation=0.95:contrast=1.02"
        ;;
        
    kodak_ektar)
        # Kodak Ektar 100 - vivid colors, punchy
        FILTER="eq=saturation=1.35:contrast=1.15"
        FILTER="$FILTER,curves=r='0/0 0.5/0.52 1/1':g='0/0 0.5/0.5 1/1':b='0/0 0.5/0.48 1/0.98'"
        FILTER="$FILTER,colorbalance=rs=0.03:gs=0:bs=-0.03"
        ;;
        
    fuji_pro400)
        # Fuji Pro 400H - soft greens, pastel tones
        FILTER="curves=r='0/0 0.5/0.48 1/0.98':g='0/0.02 0.5/0.52 1/1':b='0/0.03 0.5/0.5 1/0.97'"
        FILTER="$FILTER,colorbalance=rs=-0.03:gs=0.05:bs=0.02"
        FILTER="$FILTER,eq=saturation=0.9:contrast=0.95:brightness=0.02"
        ;;
        
    fuji_velvia)
        # Fuji Velvia 50 - ultra vivid, great for landscapes
        FILTER="eq=saturation=1.5:contrast=1.2"
        FILTER="$FILTER,curves=r='0/0 0.5/0.55 1/1':g='0/0 0.5/0.52 1/1':b='0/0 0.5/0.5 1/1'"
        FILTER="$FILTER,colorbalance=rs=0.02:gs=0.03:bs=0.01"
        ;;

    # ─────────────────────────────────────────────────────────
    # MOOD
    # ─────────────────────────────────────────────────────────
    warm_summer)
        # Golden hour warm tones
        FILTER="colorbalance=rs=0.18:gs=0.08:bs=-0.12:rm=0.12:gm=0.05:bm=-0.08:rh=0.08:gh=0.03:bh=-0.05"
        FILTER="$FILTER,eq=saturation=1.15:brightness=0.03"
        FILTER="$FILTER,curves=all='0/0 0.5/0.52 1/1'"
        ;;
        
    cold_winter)
        # Cool blue winter atmosphere
        FILTER="colorbalance=rs=-0.12:gs=-0.02:bs=0.18:rm=-0.08:gm=0:bm=0.1:rh=-0.05:gh=0.02:bh=0.08"
        FILTER="$FILTER,eq=saturation=0.85:contrast=1.05:brightness=-0.02"
        ;;
        
    sunset)
        # Orange/pink sunset vibes
        FILTER="colorbalance=rs=0.2:gs=0.05:bs=-0.08:rm=0.15:gm=-0.02:bm=0.05:rh=0.12:gh=0.03:bh=0.08"
        FILTER="$FILTER,eq=saturation=1.2:contrast=1.05"
        FILTER="$FILTER,curves=r='0/0 0.5/0.55 1/1':b='0/0.05 0.5/0.5 1/1'"
        ;;
        
    moody)
        # Dark, desaturated moody look
        FILTER="eq=saturation=0.6:contrast=1.15:brightness=-0.08"
        FILTER="$FILTER,colorbalance=rs=-0.05:gs=-0.02:bs=0.08"
        FILTER="$FILTER,curves=all='0/0 0.2/0.12 0.5/0.48 0.8/0.85 1/0.95'"
        ;;
        
    dreamy)
        # Soft, hazy dreamlike feel
        FILTER="gblur=sigma=0.5"
        FILTER="$FILTER,eq=saturation=0.9:contrast=0.88:brightness=0.05"
        FILTER="$FILTER,colorbalance=rs=0.08:gs=0.05:bs=0.1"
        FILTER="$FILTER,curves=all='0/0.05 0.5/0.55 1/0.98'"
        ;;

    # ─────────────────────────────────────────────────────────
    # STYLIZED
    # ─────────────────────────────────────────────────────────
    cyberpunk)
        # Neon pink/cyan high contrast
        FILTER="eq=contrast=1.3:saturation=1.4:brightness=-0.05"
        FILTER="$FILTER,colorbalance=rs=0.15:gs=-0.1:bs=0.25:rm=-0.1:gm=0.05:bm=0.15:rh=0.2:gh=-0.05:bh=0.1"
        FILTER="$FILTER,curves=r='0/0.05 0.5/0.5 1/1':b='0/0.1 0.5/0.55 1/1'"
        ;;
        
    vintage_70s)
        # Faded 70s retro look
        FILTER="curves=all='0/0.06 0.1/0.14 0.5/0.5 0.9/0.86 1/0.94'"
        FILTER="$FILTER,colorbalance=rs=0.1:gs=0.05:bs=-0.08:rm=0.05:gm=0.02:bm=-0.05"
        FILTER="$FILTER,eq=saturation=0.8:contrast=0.9"
        ;;
        
    vintage_80s)
        # VHS-style 80s aesthetic
        FILTER="eq=saturation=1.2:contrast=1.1"
        FILTER="$FILTER,colorbalance=rs=0.08:gs=-0.02:bs=0.12:rh=0.1:gh=0:bh=0.08"
        FILTER="$FILTER,curves=all='0/0.02 0.5/0.5 1/0.98'"
        ;;
        
    vintage_90s)
        # Grainy 90s camcorder feel
        FILTER="eq=saturation=0.85:contrast=1.05:brightness=-0.02"
        FILTER="$FILTER,colorbalance=rs=0.02:gs=0.02:bs=-0.04"
        FILTER="$FILTER,curves=all='0/0.03 0.5/0.5 1/0.97'"
        ;;
        
    sepia)
        # Classic sepia tone
        FILTER="colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131"
        FILTER="$FILTER,eq=saturation=0.7:contrast=1.05"
        ;;
        
    bleach_bypass)
        # Desaturated high contrast (like skipping bleach in film dev)
        FILTER="eq=saturation=0.5:contrast=1.4:brightness=-0.02"
        FILTER="$FILTER,curves=all='0/0 0.25/0.18 0.5/0.5 0.75/0.85 1/1'"
        ;;
        
    cross_process)
        # Cross-processed film look - shifted colors
        FILTER="curves=r='0/0.1 0.5/0.5 1/0.9':g='0/0 0.5/0.55 1/1':b='0/0 0.5/0.45 1/1'"
        FILTER="$FILTER,eq=saturation=1.2:contrast=1.15"
        ;;

    # ─────────────────────────────────────────────────────────
    # TECHNICAL
    # ─────────────────────────────────────────────────────────
    vibrant)
        # Boost saturation and contrast
        FILTER="eq=saturation=1.4:contrast=1.15"
        FILTER="$FILTER,curves=all='0/0 0.5/0.52 1/1'"
        ;;
        
    muted)
        # Soft, low contrast look
        FILTER="eq=saturation=0.65:contrast=0.85:brightness=0.04"
        FILTER="$FILTER,curves=all='0/0.05 0.5/0.5 1/0.95'"
        ;;
        
    clean)
        # Natural, balanced colors
        FILTER="eq=saturation=1.02:contrast=1.02"
        FILTER="$FILTER,curves=all='0/0 0.5/0.5 1/1'"
        ;;
        
    hdr_look)
        # Fake HDR tonemapped look
        FILTER="eq=contrast=0.9:brightness=0.02"
        FILTER="$FILTER,unsharp=5:5:0.5:5:5:0"
        FILTER="$FILTER,eq=saturation=1.25"
        FILTER="$FILTER,curves=all='0/0.02 0.25/0.28 0.5/0.52 0.75/0.78 1/0.98'"
        ;;
        
    *)
        echo "❌ Error: Unknown preset '$PRESET'"
        echo ""
        list_presets
        exit 1
        ;;
esac

# ═══════════════════════════════════════════════════════════════
# BUILD FINAL FILTER CHAIN
# ═══════════════════════════════════════════════════════════════
FINAL_FILTER="$FILTER"

# Add vignette if requested
if [ "$VIGNETTE" != "0" ] && (( $(echo "$VIGNETTE > 0" | bc -l) )); then
    VIGNETTE_ANGLE=$(echo "scale=4; 3.14159 / (3 + $VIGNETTE * 3)" | bc)
    FINAL_FILTER="$FINAL_FILTER,vignette=angle=${VIGNETTE_ANGLE}"
fi

# Add film grain if requested
if [ "$GRAIN" != "0" ] && [ "$GRAIN" -gt 0 ]; then
    FINAL_FILTER="$FINAL_FILTER,noise=alls=${GRAIN}:allf=t"
fi

# Add sharpening if requested
if [ "$SHARPEN" = true ]; then
    FINAL_FILTER="$FINAL_FILTER,unsharp=3:3:0.5:3:3:0"
fi

# Apply intensity blending if not 1.0
if [ "$INTENSITY" != "1.0" ] && [ "$INTENSITY" != "1" ]; then
    FINAL_FILTER="split[original][graded];[graded]${FINAL_FILTER}[processed];[original][processed]blend=all_mode=normal:all_opacity=${INTENSITY}"
fi

# ═══════════════════════════════════════════════════════════════
# APPLY COLOR GRADE
# ═══════════════════════════════════════════════════════════════
echo "🔧 Processing..."
echo ""

nice -n 10 ffmpeg -y -hide_banner -loglevel warning -stats \
    -threads $FFMPEG_THREADS \
    -i "$INPUT" \
    -vf "$FINAL_FILTER" \
    -c:v $ENCODER $ENCODER_OPTS \
    -c:a copy \
    "$OUTPUT"

# Get output info
OUTPUT_SIZE=$(du -h "$OUTPUT" | cut -f1)
OUTPUT_DUR=$(ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$OUTPUT" | awk '{printf "%.1f", $1}')

echo ""
echo "════════════════════════════════════════"
echo "✅ Color grade applied!"
echo ""
echo "   Preset:   $PRESET"
echo "   Output:   $OUTPUT"
echo "   Size:     $OUTPUT_SIZE"
echo "   Duration: ${OUTPUT_DUR}s"
echo "════════════════════════════════════════"
