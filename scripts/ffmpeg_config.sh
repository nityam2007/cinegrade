#!/bin/bash
#
# 🔧 FFmpeg Resource Config - Dynamic Resource Management
# 
# Uses up to 90% of AVAILABLE system resources (not total)
# Keeps 10% free for other applications
#
# Usage: source scripts/ffmpeg_config.sh
# Or include at top of scripts: source "$(dirname "${BASH_SOURCE[0]}")/ffmpeg_config.sh"
#

# ═══════════════════════════════════════════════════════════════
# AUTO-DETECT AVAILABLE SYSTEM RESOURCES
# ═══════════════════════════════════════════════════════════════

# --- CPU: Use 90% of available cores (based on current load) ---
get_available_cpu_threads() {
    local total_cores=$(nproc)
    local load_avg=$(cat /proc/loadavg | cut -d' ' -f1)
    # Estimate cores in use based on 1-min load average
    local cores_in_use=$(echo "$load_avg" | awk '{printf "%.0f", $1}')
    # Available = total - in_use
    local available=$((total_cores - cores_in_use))
    [ "$available" -lt 1 ] && available=1
    # Use 90% of available
    local use_cores=$((available * 90 / 100))
    [ "$use_cores" -lt 1 ] && use_cores=1
    [ "$use_cores" -gt $total_cores ] && use_cores=$total_cores
    echo $use_cores
}

# --- RAM: Use 90% of available RAM ---
get_available_ram_kb() {
    local available_kb=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
    if [ -z "$available_kb" ]; then
        # Fallback if MemAvailable not present (older kernels)
        local free_kb=$(grep MemFree /proc/meminfo | awk '{print $2}')
        local buffers_kb=$(grep Buffers /proc/meminfo | awk '{print $2}')
        local cached_kb=$(grep "^Cached:" /proc/meminfo | awk '{print $2}')
        available_kb=$((free_kb + buffers_kb + cached_kb))
    fi
    # Use 90% of available
    local use_ram=$((available_kb * 90 / 100))
    echo $use_ram
}

# --- GPU VRAM: Use 90% of free VRAM (NVIDIA) ---
get_available_vram_mb() {
    if command -v nvidia-smi &>/dev/null; then
        local free_vram=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2>/dev/null | head -1)
        if [ -n "$free_vram" ] && [ "$free_vram" -gt 0 ]; then
            # Use 90% of free VRAM
            local use_vram=$((free_vram * 90 / 100))
            echo $use_vram
            return 0
        fi
    fi
    echo 0
}

# --- GPU Detection and Encoder Selection ---
detect_gpu_encoder() {
    if command -v nvidia-smi &>/dev/null && nvidia-smi &>/dev/null; then
        if ffmpeg -encoders 2>/dev/null | grep -q h264_nvenc; then
            echo "h264_nvenc"
            return 0
        fi
    fi
    echo "libx264"
}

# ═══════════════════════════════════════════════════════════════
# SET RESOURCE VALUES
# ═══════════════════════════════════════════════════════════════

# Allow environment overrides, but default to dynamic detection
export FFMPEG_THREADS=${FFMPEG_THREADS:-$(get_available_cpu_threads)}
export FFMPEG_MAX_MEM_KB=${FFMPEG_MAX_MEM_KB:-$(get_available_ram_kb)}
export FFMPEG_MAX_VRAM_MB=${FFMPEG_MAX_VRAM_MB:-$(get_available_vram_mb)}
export FFMPEG_ENCODER=${FFMPEG_ENCODER:-$(detect_gpu_encoder)}

# Set GPU flag for convenience
if [ "$FFMPEG_ENCODER" = "h264_nvenc" ]; then
    export FFMPEG_GPU="nvidia"
    # CQ 12 = near-lossless quality, p7 = highest quality preset
    export FFMPEG_ENCODER_OPTS="-preset p7 -cq 12 -b:v 0 -rc vbr -profile:v high"
else
    export FFMPEG_GPU="cpu"
    # CRF 12 = near-lossless quality
    export FFMPEG_ENCODER_OPTS="-preset slow -crf 12 -profile:v high"
fi

# ═══════════════════════════════════════════════════════════════
# APPLY RESOURCE LIMITS
# ═══════════════════════════════════════════════════════════════

# Set memory limit for current process
ulimit -v $FFMPEG_MAX_MEM_KB 2>/dev/null || true

# ═══════════════════════════════════════════════════════════════
# HELPER FUNCTIONS
# ═══════════════════════════════════════════════════════════════

# Run FFmpeg with all resource limits applied
run_ffmpeg() {
    ulimit -v $FFMPEG_MAX_MEM_KB 2>/dev/null || true
    nice -n 10 ffmpeg -threads $FFMPEG_THREADS "$@"
}
export -f run_ffmpeg

# Display current config (useful for debugging)
show_ffmpeg_config() {
    local total_cores=$(nproc)
    local total_ram_mb=$(($(grep MemTotal /proc/meminfo | awk '{print $2}') / 1024))
    local avail_ram_mb=$(($(grep MemAvailable /proc/meminfo | awk '{print $2}') / 1024))
    local using_ram_mb=$((FFMPEG_MAX_MEM_KB / 1024))
    
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║  🔧 FFmpeg Resource Config (90% of AVAILABLE resources)   ║"
    echo "╠════════════════════════════════════════════════════════════╣"
    printf "║  CPU Threads:  %-3s of %-3s cores (based on current load)   ║\n" "$FFMPEG_THREADS" "$total_cores"
    printf "║  RAM Limit:    %-5s MB of %-5s MB available              ║\n" "$using_ram_mb" "$avail_ram_mb"
    
    if [ "$FFMPEG_GPU" = "nvidia" ]; then
        local total_vram=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -1)
        local free_vram=$(nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits 2>/dev/null | head -1)
        printf "║  VRAM Limit:   %-5s MB of %-5s MB free                   ║\n" "$FFMPEG_MAX_VRAM_MB" "$free_vram"
        echo "║  GPU Encoder:  h264_nvenc (NVIDIA GPU)                    ║"
    else
        echo "║  GPU:          Not available (using CPU encoding)         ║"
        echo "║  Encoder:      libx264                                    ║"
    fi
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
}
export -f show_ffmpeg_config

# Show config only if sourced interactively (not from other scripts)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    show_ffmpeg_config
fi
