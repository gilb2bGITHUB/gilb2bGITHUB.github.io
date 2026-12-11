#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════
#  AI SWAMI — Python Install Script
#  Creator: G.T. Burden | Blueflame Enterprise
#  Restricted: Creator/Developer & Designees Only
# ═══════════════════════════════════════════════════════════

import subprocess, os, sys, shutil

print("🕉 AI Swami — Python Installer")
print("━" * 40)

def run(cmd, cwd=None):
    result = subprocess.run(cmd, shell=True, cwd=cwd, capture_output=True, text=True)
    if result.returncode != 0:
        print(f"❌ Error: {result.stderr}")
        sys.exit(1)
    return result.stdout.strip()

# Check Node.js
try:
    ver = run("node --version")
    print(f"✅ Node.js: {ver}")
except:
    print("❌ Node.js not found. Please install from https://nodejs.org")
    sys.exit(1)

# Clone or update
repo_dir = os.path.join(os.getcwd(), "ai-swami")
if os.path.exists(repo_dir):
    print("📂 Repository exists. Pulling latest...")
    run("git pull origin main", cwd=repo_dir)
else:
    print("📥 Cloning AI Swami repository...")
    run("git clone <YOUR_GIT_URL> ai-swami")

# Install and build
print("📦 Installing dependencies...")
run("npm install", cwd=repo_dir)

print("🔨 Building production version...")
run("npm run build", cwd=repo_dir)

print()
print("═" * 50)
print("  ✅ AI Swami installed successfully!")
print("  cd ai-swami && npm run dev      # Development")
print("  cd ai-swami && npm run preview   # Production")
print("═" * 50)
