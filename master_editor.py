#!/usr/bin/env python3
"""
🎨 Video Color Grading CLI
Simple interface for cinematic color grading
"""

import subprocess
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).parent / "scripts"


def print_banner():
    print("""
╔═══════════════════════════════════════════════════════════════╗
║  🎨  Video Color Grading - Cinematic Made Easy                ║
║                                                               ║
║  Make your videos look professional with one command!         ║
╚═══════════════════════════════════════════════════════════════╝
    """)


def print_menu():
    print("""
┌─────────────────────────────────────────────────────────────┐
│                    COLOR GRADING MENU                       │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  🌟 1. AUTO Grade      (Intelligent - just works!)         │
│                                                             │
│     2. Manual Presets  (Choose from 20+ presets)            │
│     3. Vignette        (Add cinematic vignette)             │
│                                                             │
│     0. Exit                                                 │
│                                                             │
└─────────────────────────────────────────────────────────────┘
""")


def get_input(prompt: str, default: str = None) -> str:
    if default:
        result = input(f"{prompt} [{default}]: ").strip()
        return result if result else default
    return input(f"{prompt}: ").strip()


def run_script(script_path: str, args: list):
    full_path = SCRIPT_DIR / script_path
    if not full_path.exists():
        print(f"Error: Script not found: {full_path}")
        return False
    
    cmd = ["bash", str(full_path)] + args
    print(f"\n🔧 Running: {' '.join(cmd)}\n")
    
    result = subprocess.run(cmd)
    return result.returncode == 0


def auto_grade():
    """Intelligent auto color grading."""
    print("\n🌟 AUTO Color Grade - Intelligent Cinematic Grading")
    print("="*50)
    print("Analyzes your video and applies optimal cinematic grade.")
    print("No presets needed - just works!\n")
    
    video = get_input("Input video")
    output = get_input("Output video")
    
    print("\nModes:")
    print("  auto       - Analyzes video, applies optimal grade (default)")
    print("  natural    - Light corrections, preserves original look")
    print("  aggressive - Strong cinematic punch, high contrast")
    print("  film       - Classic film emulation with grain")
    
    mode = get_input("Mode", "auto")
    preview = get_input("Generate 5-second preview first? (y/n)", "n")
    
    args = [video, output, "-m", mode, "--verbose"]
    if preview.lower() == 'y':
        args.append("--preview")
    
    run_script("effects/auto_grade.sh", args)


def manual_grade():
    """Manual preset color grading."""
    print("\n🎨 Manual Color Grade - Choose Your Preset")
    print("="*50)
    print("\nPresets available:")
    print("  CINEMATIC:  cinematic, blockbuster, indie, noir")
    print("  FILM:       kodak_portra, kodak_ektar, fuji_pro400, fuji_velvia")
    print("  MOOD:       warm_summer, cold_winter, sunset, moody, dreamy")
    print("  STYLIZED:   cyberpunk, vintage_70s, vintage_80s, sepia, bleach_bypass")
    print("  TECHNICAL:  vibrant, muted, clean, hdr_look")
    print()
    
    video = get_input("Input video")
    preset = get_input("Preset", "cinematic")
    output = get_input("Output video")
    vignette = get_input("Add vignette? (0.0-1.0, 0=none)", "0.2")
    grain = get_input("Add film grain? (0-30, 0=none)", "0")
    
    args = [video, preset, output]
    if float(vignette) > 0:
        args.extend(["-v", vignette])
    if int(grain) > 0:
        args.extend(["-g", grain])
    
    run_script("effects/color_grade.sh", args)


def vignette():
    """Add vignette effect."""
    print("\n🔲 Vignette Effect")
    print("="*40)
    
    video = get_input("Input video")
    output = get_input("Output video")
    strength = get_input("Strength (0.0-1.0)", "0.5")
    
    run_script("effects/vignette.sh", [video, output, "-s", strength])


def main():
    print_banner()
    
    while True:
        print_menu()
        choice = get_input("Enter choice")
        
        try:
            choice = int(choice)
        except ValueError:
            print("Invalid choice. Enter a number.")
            continue
        
        if choice == 0:
            print("\n👋 Goodbye!")
            break
        elif choice == 1:
            auto_grade()
        elif choice == 2:
            manual_grade()
        elif choice == 3:
            vignette()
        else:
            print("Invalid choice.")
        
        input("\nPress Enter to continue...")


if __name__ == "__main__":
    main()
