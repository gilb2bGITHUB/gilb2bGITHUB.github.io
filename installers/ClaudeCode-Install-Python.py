#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════
#  CLAUDE CODE — Python Install Script (Cross-Platform)
#  Integrated by AI Swami | Blueflame Enterprise
#  Creator: G.T. Burden
# ═══════════════════════════════════════════════════════════

import subprocess, os, sys, platform

print("🤖 Claude Code — AI Swami Integrated Installer")
print("━" * 48)
print()

os_name = platform.system()
print(f"🖥  Detected platform: {os_name} ({platform.machine()})")
print()

def run(cmd, shell=True):
    result = subprocess.run(cmd, shell=shell, capture_output=True, text=True)
    return result.returncode == 0, result.stdout.strip(), result.stderr.strip()

# Check for Git
ok, ver, _ = run("git --version")
if ok:
    print(f"✅ Git: {ver}")
else:
    print("⚠️  Git not found. Please install Git first:")
    if os_name == "Windows":
        print("   https://git-scm.com/downloads/win")
    elif os_name == "Darwin":
        print("   xcode-select --install")
    else:
        print("   sudo apt install git  (or yum install git)")
    sys.exit(1)

# Install Claude Code
print()
print("📥 Installing Claude Code...")

if os_name in ("Linux", "Darwin"):
    ok, out, err = run("curl -fsSL https://claude.ai/install.sh | bash")
    if not ok:
        print(f"⚠️  Native install issue: {err[:200]}")
        # Try Homebrew on macOS
        if os_name == "Darwin":
            print("   Trying Homebrew...")
            ok, _, err = run("brew install --cask claude-code")
            if not ok:
                print(f"❌ Homebrew failed: {err[:200]}")
                print("   Visit https://code.claude.com for manual install")
                sys.exit(1)
    print("✅ Claude Code installed!")

elif os_name == "Windows":
    # Try winget first
    ok, _, err = run("winget install Anthropic.ClaudeCode --accept-package-agreements --accept-source-agreements")
    if not ok:
        print("⚠️  WinGet failed. Trying CMD installer...")
        ok, _, err = run("curl -fsSL https://claude.ai/install.cmd -o install.cmd && install.cmd && del install.cmd")
        if not ok:
            print(f"❌ All methods failed: {err[:200]}")
            print("   Visit https://code.claude.com for manual install")
            sys.exit(1)
    print("✅ Claude Code installed!")

else:
    print(f"❌ Unsupported platform: {os_name}")
    print("   Visit https://code.claude.com for manual install")
    sys.exit(1)

print()
print("═" * 50)
print("  🕉  AI SWAMI + CLAUDE CODE INTEGRATION")
print("  " + "─" * 45)
print("  Quick Start:")
print("    cd your-project")
print("    claude")
print()
print("  AI Swami Project:")
print("    cd ai-swami && claude")
print()
print("  Key Commands:")
print('    claude "fix the auth bug"     # Direct task')
print('    claude --remote "task"        # Remote session')
print('    claude -p "review changes"   # Pipe mode')
print()
print("  Surfaces: Terminal, VS Code, Desktop, Web, JetBrains")
print("  Docs: https://code.claude.com")
print("═" * 50)
