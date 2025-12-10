#!/usr/bin/env python3
"""
Video Analyzer - Extract color statistics for smart color grading
Analyzes video frames to determine optimal cinematic corrections
"""

import argparse
import json
import subprocess
import sys
import re
from pathlib import Path


def run_ffprobe(video_path: str) -> dict:
    """Get basic video info."""
    cmd = [
        'ffprobe', '-v', 'error',
        '-select_streams', 'v:0',
        '-show_entries', 'stream=width,height,duration,r_frame_rate',
        '-show_entries', 'format=duration',
        '-of', 'json',
        video_path
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    return json.loads(result.stdout)


def analyze_color_stats(video_path: str, num_samples: int = 10) -> dict:
    """
    Analyze video color statistics using FFmpeg signalstats.
    Samples frames throughout the video for accurate analysis.
    """
    # Get video duration
    info = run_ffprobe(video_path)
    duration = float(info.get('format', {}).get('duration', 0) or 
                     info.get('streams', [{}])[0].get('duration', 10))
    
    # Sample frames at intervals throughout the video
    interval = duration / (num_samples + 1)
    
    stats = {
        'yavg': [],  # Luminance average
        'ymin': [],  # Luminance min
        'ymax': [],  # Luminance max
        'uavg': [],  # Chroma U average (blue projection)
        'vavg': [],  # Chroma V average (red projection)
        'satavg': [],  # Saturation average
        'hueavg': [],  # Hue average
    }
    
    for i in range(num_samples):
        timestamp = interval * (i + 1)
        
        # Extract signalstats for a single frame
        cmd = [
            'ffmpeg', '-hide_banner', '-loglevel', 'info',
            '-ss', str(timestamp),
            '-i', video_path,
            '-vframes', '1',
            '-vf', 'signalstats=stat=tout+vrep+brng,metadata=mode=print',
            '-f', 'null', '-'
        ]
        
        result = subprocess.run(cmd, capture_output=True, text=True)
        stderr = result.stderr
        
        # Parse the metadata output
        for line in stderr.split('\n'):
            if 'YAVG' in line:
                match = re.search(r'YAVG=(\d+\.?\d*)', line)
                if match:
                    stats['yavg'].append(float(match.group(1)))
            if 'YMIN' in line:
                match = re.search(r'YMIN=(\d+\.?\d*)', line)
                if match:
                    stats['ymin'].append(float(match.group(1)))
            if 'YMAX' in line:
                match = re.search(r'YMAX=(\d+\.?\d*)', line)
                if match:
                    stats['ymax'].append(float(match.group(1)))
            if 'UAVG' in line:
                match = re.search(r'UAVG=(\d+\.?\d*)', line)
                if match:
                    stats['uavg'].append(float(match.group(1)))
            if 'VAVG' in line:
                match = re.search(r'VAVG=(\d+\.?\d*)', line)
                if match:
                    stats['vavg'].append(float(match.group(1)))
            if 'SATAVG' in line:
                match = re.search(r'SATAVG=(\d+\.?\d*)', line)
                if match:
                    stats['satavg'].append(float(match.group(1)))
            if 'HUEAVG' in line:
                match = re.search(r'HUEAVG=(\d+\.?\d*)', line)
                if match:
                    stats['hueavg'].append(float(match.group(1)))
    
    return stats


def compute_averages(stats: dict) -> dict:
    """Compute average values from sampled stats."""
    averages = {}
    for key, values in stats.items():
        if values:
            averages[key] = sum(values) / len(values)
        else:
            averages[key] = 128.0  # Default neutral value
    return averages


def analyze_video(video_path: str, verbose: bool = False) -> dict:
    """
    Main analysis function - determines video characteristics and recommends grades.
    
    Returns analysis with:
    - brightness (0-1 scale, 0.5 is neutral)
    - contrast (0-1 scale)
    - saturation (0-1 scale)
    - color_temp ("warm", "neutral", "cool")
    - scene_type estimation
    - recommended corrections
    """
    if verbose:
        print(f"🔍 Analyzing: {video_path}")
        print("   Sampling frames...")
    
    # Get raw stats
    raw_stats = analyze_color_stats(video_path, num_samples=8)
    avgs = compute_averages(raw_stats)
    
    if verbose:
        print(f"   Raw stats: YAVG={avgs.get('yavg', 0):.1f}, UAVG={avgs.get('uavg', 0):.1f}, VAVG={avgs.get('vavg', 0):.1f}")
    
    # Normalize values (YUV uses 16-235 range typically, but can be 0-255)
    # YAVG: luminance, 128 is middle gray
    yavg = avgs.get('yavg', 128)
    ymin = min(raw_stats.get('ymin', [16])) if raw_stats.get('ymin') else 16
    ymax = max(raw_stats.get('ymax', [235])) if raw_stats.get('ymax') else 235
    
    # Calculate normalized brightness (0-1 scale)
    brightness = yavg / 255.0  # 0.5 is neutral
    
    # Calculate contrast (dynamic range utilization)
    contrast = (ymax - ymin) / 219.0  # 219 is full range (235-16)
    contrast = min(1.0, max(0.0, contrast))
    
    # Saturation - SATAVG typically 0-127 (128 neutral)
    satavg = avgs.get('satavg', 64)
    saturation = satavg / 127.0 if satavg else 0.5
    
    # Color temperature from U/V channels
    # U = Blue-Yellow axis (128 neutral, <128 yellow, >128 blue)
    # V = Red-Cyan axis (128 neutral, <128 cyan, >128 red)
    uavg = avgs.get('uavg', 128)
    vavg = avgs.get('vavg', 128)
    
    # Determine color cast
    u_shift = uavg - 128  # negative = warm (yellow), positive = cool (blue)
    v_shift = vavg - 128  # negative = cyan/green, positive = red/magenta
    
    if u_shift < -10 or v_shift > 10:
        color_temp = "warm"
    elif u_shift > 10 or v_shift < -10:
        color_temp = "cool"
    else:
        color_temp = "neutral"
    
    # Scene type detection
    if brightness < 0.35:
        scene_type = "dark/night"
    elif brightness > 0.65:
        scene_type = "bright/outdoor"
    else:
        scene_type = "balanced"
    
    # Determine what corrections are needed
    needs_exposure_fix = brightness < 0.35 or brightness > 0.70
    needs_contrast_fix = contrast < 0.5
    needs_saturation_boost = saturation < 0.4
    needs_white_balance = color_temp != "neutral"
    
    # Recommended grade based on analysis
    if brightness < 0.4 and saturation < 0.5:
        recommended_grade = "moody"
    elif brightness > 0.6 and color_temp == "warm":
        recommended_grade = "warm_summer"
    elif color_temp == "cool":
        recommended_grade = "cold_winter"
    else:
        recommended_grade = "cinematic"
    
    analysis = {
        "brightness": round(brightness, 3),
        "contrast": round(contrast, 3),
        "saturation": round(saturation, 3),
        "color_temp": color_temp,
        "scene_type": scene_type,
        "raw": {
            "yavg": round(yavg, 1),
            "ymin": round(ymin, 1),
            "ymax": round(ymax, 1),
            "uavg": round(uavg, 1),
            "vavg": round(vavg, 1),
            "satavg": round(satavg, 1)
        },
        "corrections": {
            "exposure": needs_exposure_fix,
            "contrast": needs_contrast_fix,
            "saturation": needs_saturation_boost,
            "white_balance": needs_white_balance
        },
        "recommended_grade": recommended_grade
    }
    
    if verbose:
        print(f"\n📊 Analysis Results:")
        print(f"   Brightness:  {brightness:.2f} ({scene_type})")
        print(f"   Contrast:    {contrast:.2f}")
        print(f"   Saturation:  {saturation:.2f}")
        print(f"   Color Temp:  {color_temp}")
        print(f"   Recommended: {recommended_grade}")
    
    return analysis


def main():
    parser = argparse.ArgumentParser(
        description="Analyze video for smart color grading"
    )
    parser.add_argument("video", help="Input video file")
    parser.add_argument("-o", "--output", help="Output JSON file")
    parser.add_argument("-v", "--verbose", action="store_true", help="Verbose output")
    
    args = parser.parse_args()
    
    if not Path(args.video).exists():
        print(f"Error: Video not found: {args.video}")
        sys.exit(1)
    
    analysis = analyze_video(args.video, verbose=args.verbose)
    
    if args.output:
        with open(args.output, 'w') as f:
            json.dump(analysis, f, indent=2)
        print(f"\n✅ Analysis saved to: {args.output}")
    else:
        print(json.dumps(analysis, indent=2))


if __name__ == "__main__":
    main()
