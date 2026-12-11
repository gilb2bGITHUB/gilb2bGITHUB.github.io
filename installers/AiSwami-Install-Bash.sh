#!/bin/bash
# ═══════════════════════════════════════════════════════════
#  AI SWAMI — Bash Install Script (Linux/macOS)
#  Creator: G.T. Burden | Blueflame Enterprise
#  Restricted: Creator/Developer & Designees Only
# ═══════════════════════════════════════════════════════════

echo "🕉 AI Swami — Bash Installer"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Check Node.js
if ! command -v node &> /dev/null; then
    echo "❌ Node.js not found. Installing via nvm..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
    nvm install --lts
fi

echo "✅ Node.js: $(node --version)"

# Clone or update
if [ -d "ai-swami" ]; then
    echo "📂 Repository exists. Pulling latest..."
    cd ai-swami && git pull origin main
else
    echo "📥 Cloning AI Swami repository..."
    git clone <YOUR_GIT_URL> ai-swami && cd ai-swami
fi

# Install and build
echo "📦 Installing dependencies..."
npm install

echo "🔨 Building production version..."
npm run build

echo ""
echo "═══════════════════════════════════════════════"
echo "  ✅ AI Swami installed successfully!"
echo "  npm run dev       # Development server"
echo "  npm run preview   # Production preview"
echo "═══════════════════════════════════════════════"
