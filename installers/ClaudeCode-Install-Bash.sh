#!/bin/bash
# ═══════════════════════════════════════════════════════════
#  CLAUDE CODE — Bash Install Script (macOS/Linux/WSL)
#  Integrated by AI Swami | Blueflame Enterprise
#  Creator: G.T. Burden
# ═══════════════════════════════════════════════════════════

echo "🤖 Claude Code — AI Swami Integrated Installer"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Detect OS
OS="$(uname -s)"
case "$OS" in
    Linux*)  PLATFORM="Linux";;
    Darwin*) PLATFORM="macOS";;
    MINGW*|MSYS*|CYGWIN*) PLATFORM="WSL/Windows";;
    *)       PLATFORM="Unknown";;
esac

echo "🖥  Detected platform: $PLATFORM"
echo ""

# Install Claude Code via native installer
echo "📥 Installing Claude Code (native method)..."
curl -fsSL https://claude.ai/install.sh | bash

if [ $? -ne 0 ]; then
    echo "❌ Native install failed. Trying Homebrew..."
    if command -v brew &> /dev/null; then
        brew install --cask claude-code
    else
        echo "❌ Homebrew not found. Please install manually from https://code.claude.com"
        exit 1
    fi
fi

echo ""
echo "✅ Claude Code installed successfully!"
echo ""

# Verify installation
if command -v claude &> /dev/null; then
    echo "🔍 Version: $(claude --version 2>/dev/null || echo 'installed')"
else
    echo "⚠️  'claude' command not found in PATH. You may need to restart your terminal."
fi

echo ""
echo "═══════════════════════════════════════════════════"
echo "  🕉  AI SWAMI + CLAUDE CODE INTEGRATION"
echo "  ─────────────────────────────────────────────"
echo "  Quick Start:"
echo "    cd your-project"
echo "    claude"
echo ""
echo "  AI Swami Project:"
echo "    cd ai-swami && claude"
echo ""
echo "  Key Commands:"
echo "    claude \"fix the auth bug\"     # Direct task"
echo "    claude --remote \"task\"        # Remote session"
echo "    claude -p \"review changes\"   # Pipe mode"
echo ""
echo "  Surfaces: Terminal, VS Code, Desktop, Web, JetBrains"
echo "  Docs: https://code.claude.com"
echo "═══════════════════════════════════════════════════"
