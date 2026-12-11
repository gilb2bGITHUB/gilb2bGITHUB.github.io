#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
#  AI SWAMI — macOS/Linux Desktop App Installer (Bash)
#  Creator: G.T. Burden | Blueflame Enterprise
#  Restricted: Creator/Developer & Designees Only
#  Version: 4.2.0 | DRIG/pp Reference: drig-016
#  Method: Standalone Desktop Application (Chrome/Edge --app mode)
#  Enhancement: IoT/HASPA + JSON + Node.js/Python Assist
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────
APP_NAME="AI Swami"
APP_VERSION="4.2.1"
APP_URL="https://aiswami.ai"
LAUNCH_URL="${APP_URL}/?desktop=true&desktop_restore=1&desktop_lkg=1&safe_mode=1&velocity=off&creator_bypass=gtburden&sync_source=published-lkg-current"
ICON_URL="https://aiswami.ai/lovable-uploads/50c27d53-5284-4723-b544-5c5c648252a9.png"
PROTOCOL_NAME="aiswami"
APP_ID="blueflame-enterprise.aiswami"
PUBLISHER="Blueflame Enterprise - G.T. Burden"

IOT_CONFIG_URL="$APP_URL/installers/iot-device-config.json"
NODE_ASSIST_URL="$APP_URL/installers/aiswami-assist.js"
PYTHON_ASSIST_URL="$APP_URL/installers/aiswami-assist.py"

INSTALL_LOG=()
STEPS_DONE=0
TOTAL_STEPS=10
ERRORS=()

# ── Detect OS ─────────────────────────────────────────────────────────────
detect_os() {
  case "$(uname -s)" in
    Darwin*) OS="macos" ;;
    Linux*)  OS="linux" ;;
    *)       echo "❌ Unsupported OS: $(uname -s)"; exit 1 ;;
  esac
  ARCH="$(uname -m)"
  log "Detected OS: $OS ($ARCH)"
}

# ── Install Directories ──────────────────────────────────────────────────
set_install_dirs() {
  if [[ "$OS" == "macos" ]]; then
    INSTALL_DIR="$HOME/Library/Application Support/AiSwami"
    ICON_DIR="$INSTALL_DIR/icons"
    APP_BUNDLE_DIR="$HOME/Applications/AI Swami.app"
  else
    INSTALL_DIR="$HOME/.local/share/aiswami"
    ICON_DIR="$HOME/.local/share/icons/hicolor/256x256/apps"
    DESKTOP_DIR="$HOME/.local/share/applications"
  fi
  CONFIG_DIR="$INSTALL_DIR/config"
  IOT_DIR="$INSTALL_DIR/iot"
}

# ── Helpers ───────────────────────────────────────────────────────────────
log() {
  local msg="[$(date '+%H:%M:%S')] $1"
  INSTALL_LOG+=("$msg")
  echo "$msg"
}

progress() {
  STEPS_DONE=$((STEPS_DONE + 1))
  local pct=$((STEPS_DONE * 100 / TOTAL_STEPS))
  printf "\r  [%-20s] %d%% — Step %d/%d" \
    "$(printf '#%.0s' $(seq 1 $((pct / 5))))" \
    "$pct" "$STEPS_DONE" "$TOTAL_STEPS"
  echo ""
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

download_file() {
  local url="$1" dest="$2"
  if command_exists curl; then
    curl -fsSL -o "$dest" "$url" 2>/dev/null && return 0
  elif command_exists wget; then
    wget -qO "$dest" "$url" 2>/dev/null && return 0
  fi
  return 1
}

# ── Browser Detection ─────────────────────────────────────────────────────
detect_browser() {
  BROWSER_PATH=""
  BROWSER_NAME=""

  if [[ "$OS" == "macos" ]]; then
    local candidates=(
      "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
      "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
      "/Applications/Chromium.app/Contents/MacOS/Chromium"
      "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser"
    )
    local names=("Microsoft Edge" "Google Chrome" "Chromium" "Brave")
    for i in "${!candidates[@]}"; do
      if [[ -f "${candidates[$i]}" ]]; then
        BROWSER_PATH="${candidates[$i]}"
        BROWSER_NAME="${names[$i]}"
        break
      fi
    done
  else
    local candidates=(microsoft-edge-stable microsoft-edge google-chrome-stable google-chrome chromium-browser chromium brave-browser)
    local names=("Microsoft Edge" "Microsoft Edge" "Google Chrome" "Google Chrome" "Chromium" "Chromium" "Brave")
    for i in "${!candidates[@]}"; do
      if command_exists "${candidates[$i]}"; then
        BROWSER_PATH="$(command -v "${candidates[$i]}")"
        BROWSER_NAME="${names[$i]}"
        break
      fi
    done
  fi

  if [[ -z "$BROWSER_PATH" ]]; then
    ERRORS+=("No Chromium-based browser found")
    log "⚠️  No compatible browser found — install Edge or Chrome first"
    return 1
  fi

  log "✅ Browser: $BROWSER_NAME"
  return 0
}

# ── Step 1: Create Directories ────────────────────────────────────────────
step_create_dirs() {
  log "📁 Creating install directories..."
  mkdir -p "$INSTALL_DIR" "$CONFIG_DIR" "$IOT_DIR"
  if [[ "$OS" == "macos" ]]; then
    mkdir -p "$ICON_DIR"
  else
    mkdir -p "$ICON_DIR" "$DESKTOP_DIR"
  fi
  progress
}

# ── Step 2: Download Icon ─────────────────────────────────────────────────
step_download_icon() {
  log "🎨 Downloading application icon..."
  local icon_path="$INSTALL_DIR/icons/aiswami.png"
  mkdir -p "$(dirname "$icon_path")"
  if download_file "$ICON_URL" "$icon_path"; then
    log "✅ Icon downloaded"
    # Copy to system icon dir on Linux
    if [[ "$OS" == "linux" ]]; then
      cp "$icon_path" "$ICON_DIR/aiswami.png" 2>/dev/null || true
    fi
  else
    log "⚠️  Icon download failed — using fallback"
  fi
  progress
}

# ── Step 3: Create Launcher Script ────────────────────────────────────────
step_create_launcher() {
  log "🚀 Creating launcher script..."
  local launcher="$INSTALL_DIR/aiswami-launch.sh"

  cat > "$launcher" << LAUNCHER
#!/usr/bin/env bash
# AI Swami Desktop Launcher — v${APP_VERSION}
BROWSER_PATH="${BROWSER_PATH}"
APP_URL="${LAUNCH_URL}"

if [[ ! -f "\$BROWSER_PATH" ]] && ! command -v "\$BROWSER_PATH" >/dev/null 2>&1; then
  echo "Browser not found at \$BROWSER_PATH"
  # Fallback: try xdg-open / open
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "\$APP_URL"
  elif command -v open >/dev/null 2>&1; then
    open "\$APP_URL"
  fi
  exit 0
fi

"\$BROWSER_PATH" \\
  --app="\$APP_URL" \\
  --class="${APP_ID}" \\
  --user-data-dir="\$HOME/.aiswami-desktop" \\
  --no-first-run \\
  --disable-default-apps \\
  --window-size=1280,900 \\
  "\$@" &
disown
LAUNCHER

  chmod +x "$launcher"
  log "✅ Launcher created"
  progress
}

# ── Step 4: Desktop Integration (macOS) ───────────────────────────────────
step_macos_integration() {
  if [[ "$OS" != "macos" ]]; then
    progress
    return
  fi

  log "🍎 Creating macOS .app bundle..."
  local app_dir="$APP_BUNDLE_DIR"
  local contents="$app_dir/Contents"
  local macos_dir="$contents/MacOS"
  local resources="$contents/Resources"

  mkdir -p "$macos_dir" "$resources"

  # Info.plist
  cat > "$contents/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key>
  <string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key>
  <string>com.blueflame.aiswami</string>
  <key>CFBundleVersion</key>
  <string>${APP_VERSION}</string>
  <key>CFBundleShortVersionString</key>
  <string>${APP_VERSION}</string>
  <key>CFBundleExecutable</key>
  <string>aiswami</string>
  <key>CFBundleIconFile</key>
  <string>aiswami</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key>
      <string>AI Swami Protocol</string>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>${PROTOCOL_NAME}</string>
      </array>
    </dict>
  </array>
</dict>
</plist>
PLIST

  # Executable wrapper
  cat > "$macos_dir/aiswami" << EXEC
#!/bin/bash
exec "$INSTALL_DIR/aiswami-launch.sh" "\$@"
EXEC
  chmod +x "$macos_dir/aiswami"

  # Copy icon if PNG → create .icns via sips if available
  local png_icon="$INSTALL_DIR/icons/aiswami.png"
  if [[ -f "$png_icon" ]] && command_exists sips; then
    local iconset="$resources/aiswami.iconset"
    mkdir -p "$iconset"
    sips -z 256 256 "$png_icon" --out "$iconset/icon_256x256.png" 2>/dev/null || true
    sips -z 128 128 "$png_icon" --out "$iconset/icon_128x128.png" 2>/dev/null || true
    sips -z 64 64   "$png_icon" --out "$iconset/icon_64x64.png"   2>/dev/null || true
    sips -z 32 32   "$png_icon" --out "$iconset/icon_32x32.png"   2>/dev/null || true
    sips -z 16 16   "$png_icon" --out "$iconset/icon_16x16.png"   2>/dev/null || true
    if command_exists iconutil; then
      iconutil -c icns "$iconset" -o "$resources/aiswami.icns" 2>/dev/null || true
    fi
    rm -rf "$iconset"
  fi

  log "✅ macOS .app bundle created at ~/Applications/AI Swami.app"
  progress
}

# ── Step 5: Desktop Integration (Linux) ───────────────────────────────────
step_linux_integration() {
  if [[ "$OS" != "linux" ]]; then
    progress
    return
  fi

  log "🐧 Creating Linux .desktop entry..."
  local desktop_file="$DESKTOP_DIR/aiswami.desktop"

  cat > "$desktop_file" << DESKTOP
[Desktop Entry]
Name=${APP_NAME}
Comment=AI-powered knowledge search engine — credible answers with context
Exec=$INSTALL_DIR/aiswami-launch.sh %u
Icon=aiswami
Terminal=false
Type=Application
Categories=Network;Education;Science;
StartupWMClass=${APP_ID}
MimeType=x-scheme-handler/${PROTOCOL_NAME};
Keywords=AI;search;knowledge;swami;quantum;
DESKTOP

  chmod +x "$desktop_file"

  # Register protocol handler
  if command_exists xdg-mime; then
    xdg-mime default aiswami.desktop "x-scheme-handler/${PROTOCOL_NAME}" 2>/dev/null || true
  fi

  # Update desktop database
  if command_exists update-desktop-database; then
    update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
  fi

  # Update icon cache
  if command_exists gtk-update-icon-cache; then
    gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
  fi

  log "✅ Linux .desktop entry created"
  progress
}

# ── Step 6: IoT/HASPA Hardware Scan ───────────────────────────────────────
step_iot_scan() {
  log "🔬 Running IoT/HASPA hardware scan..."

  local cpu_cores cpu_model total_ram gpu_info disk_total
  local analysis_level=1
  local compat_score=50

  if [[ "$OS" == "macos" ]]; then
    cpu_cores=$(sysctl -n hw.ncpu 2>/dev/null || echo "4")
    cpu_model=$(sysctl -n machdep.cpu.brand_string 2>/dev/null || echo "Unknown")
    total_ram=$(( $(sysctl -n hw.memsize 2>/dev/null || echo "8589934592") / 1073741824 ))
    gpu_info=$(system_profiler SPDisplaysDataType 2>/dev/null | grep "Chipset Model" | head -1 | sed 's/.*: //' || echo "Unknown")
    disk_total=$(df -g / 2>/dev/null | awk 'NR==2 {print $2}' || echo "256")
  else
    cpu_cores=$(nproc 2>/dev/null || grep -c ^processor /proc/cpuinfo 2>/dev/null || echo "4")
    cpu_model=$(grep 'model name' /proc/cpuinfo 2>/dev/null | head -1 | sed 's/.*: //' || echo "Unknown")
    total_ram=$(( $(grep MemTotal /proc/meminfo 2>/dev/null | awk '{print $2}' || echo "8388608") / 1048576 ))
    gpu_info=$(lspci 2>/dev/null | grep -i 'vga\|3d\|display' | head -1 | sed 's/.*: //' || echo "Unknown")
    disk_total=$(df -BG / 2>/dev/null | awk 'NR==2 {print $2}' | tr -d 'G' || echo "256")
  fi

  # Calculate analysis level
  if (( total_ram >= 32 && cpu_cores >= 8 )); then
    analysis_level=5; compat_score=98
  elif (( total_ram >= 16 && cpu_cores >= 6 )); then
    analysis_level=4; compat_score=92
  elif (( total_ram >= 8 && cpu_cores >= 4 )); then
    analysis_level=3; compat_score=82
  elif (( total_ram >= 4 && cpu_cores >= 2 )); then
    analysis_level=2; compat_score=65
  else
    analysis_level=1; compat_score=45
  fi

  # Generate device fingerprint
  local fingerprint
  fingerprint=$(echo "${cpu_model}${total_ram}${cpu_cores}${ARCH}" | md5sum 2>/dev/null | cut -d' ' -f1 || echo "$(date +%s)")

  # Write device profile JSON
  cat > "$IOT_DIR/device-profile.json" << PROFILE
{
  "appName": "${APP_NAME}",
  "appVersion": "${APP_VERSION}",
  "generatedAt": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "platform": "${OS}",
  "architecture": "${ARCH}",
  "deviceFingerprint": "${fingerprint}",
  "hardware": {
    "cpuModel": "${cpu_model}",
    "cpuCores": ${cpu_cores},
    "totalRAM_GB": ${total_ram},
    "gpuInfo": "${gpu_info}",
    "diskTotal_GB": ${disk_total}
  },
  "analysisLevel": ${analysis_level},
  "compatibilityScore": ${compat_score},
  "recommendedConfig": {
    "maxConcurrentSearches": $(( analysis_level * 2 )),
    "cacheSize_MB": $(( analysis_level * 100 )),
    "renderQuality": "$([ $analysis_level -ge 4 ] && echo 'ultra' || ([ $analysis_level -ge 3 ] && echo 'high' || echo 'standard'))",
    "animationLevel": "$([ $analysis_level -ge 3 ] && echo 'full' || echo 'reduced')",
    "sonoluminescenceEnabled": $([ $analysis_level -ge 3 ] && echo 'true' || echo 'false'),
    "vortexProcessorThreads": $(( analysis_level ))
  }
}
PROFILE

  # Write resource config
  cat > "$CONFIG_DIR/resource-config.json" << RESCONFIG
{
  "analysisLevel": ${analysis_level},
  "rendering": {
    "quality": "$([ $analysis_level -ge 4 ] && echo 'ultra' || echo 'high')",
    "animations": true,
    "particleEffects": $([ $analysis_level -ge 3 ] && echo 'true' || echo 'false')
  },
  "caching": {
    "maxEntries": $(( analysis_level * 500 )),
    "maxSize_MB": $(( analysis_level * 100 )),
    "ttlMinutes": $(( analysis_level * 30 ))
  },
  "processing": {
    "maxConcurrent": $(( analysis_level * 2 )),
    "timeout_ms": $(( 30000 / analysis_level )),
    "batchSize": $(( analysis_level * 5 ))
  }
}
RESCONFIG

  log "✅ IoT scan: L${analysis_level} | Score: ${compat_score}% | RAM: ${total_ram}GB | Cores: ${cpu_cores}"
  progress
}

# ── Step 7: Download IoT Config Template ──────────────────────────────────
step_download_iot_config() {
  log "📥 Downloading IoT config template..."
  if download_file "$IOT_CONFIG_URL" "$IOT_DIR/iot-device-config.json"; then
    log "✅ IoT config template downloaded"
  else
    log "⚠️  IoT config download failed — using local profile only"
  fi
  progress
}

# ── Step 8: Node.js Assist ────────────────────────────────────────────────
step_node_assist() {
  if command_exists node; then
    local node_ver
    node_ver=$(node -v 2>/dev/null | tr -d 'v' | cut -d. -f1)
    if (( node_ver >= 18 )); then
      log "📦 Node.js ${node_ver} detected — downloading assist script..."
      if download_file "$NODE_ASSIST_URL" "$INSTALL_DIR/aiswami-assist.js"; then
        node "$INSTALL_DIR/aiswami-assist.js" --profile > "$IOT_DIR/device-profile-node.json" 2>/dev/null || true
        log "✅ Node.js assist configured"
      fi
    else
      log "⚠️  Node.js v${node_ver} too old (need 18+) — skipping assist"
    fi
  else
    log "ℹ️  Node.js not found — skipping Node assist (optional)"
  fi
  progress
}

# ── Step 9: Python Assist ─────────────────────────────────────────────────
step_python_assist() {
  local py_cmd=""
  if command_exists python3; then
    py_cmd="python3"
  elif command_exists python; then
    py_cmd="python"
  fi

  if [[ -n "$py_cmd" ]]; then
    local py_ver
    py_ver=$($py_cmd -c "import sys; print(sys.version_info.major)" 2>/dev/null || echo "0")
    if (( py_ver >= 3 )); then
      log "🐍 Python 3 detected — downloading assist script..."
      if download_file "$PYTHON_ASSIST_URL" "$INSTALL_DIR/aiswami-assist.py"; then
        $py_cmd "$INSTALL_DIR/aiswami-assist.py" --profile > "$IOT_DIR/device-profile-python.json" 2>/dev/null || true
        log "✅ Python assist configured"
      fi
    else
      log "⚠️  Python $py_ver too old (need 3+) — skipping assist"
    fi
  else
    log "ℹ️  Python not found — skipping Python assist (optional)"
  fi
  progress
}

# ── Step 10: Generate Install Report ──────────────────────────────────────
step_install_report() {
  log "📋 Generating installation report..."

  local report_file="$INSTALL_DIR/install-report.json"
  local status="success"
  if (( ${#ERRORS[@]} > 0 )); then
    status="partial"
  fi

  cat > "$report_file" << REPORT
{
  "installReport": {
    "appName": "${APP_NAME}",
    "appVersion": "${APP_VERSION}",
    "status": "${status}",
    "platform": "${OS}",
    "architecture": "${ARCH}",
    "browser": "${BROWSER_NAME}",
    "installedAt": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
    "installDir": "${INSTALL_DIR}",
    "components": {
      "launcher": true,
      "desktopEntry": true,
      "protocolHandler": true,
      "icon": $([ -f "$INSTALL_DIR/icons/aiswami.png" ] && echo 'true' || echo 'false'),
      "iotScan": $([ -f "$IOT_DIR/device-profile.json" ] && echo 'true' || echo 'false'),
      "nodeAssist": $([ -f "$INSTALL_DIR/aiswami-assist.js" ] && echo 'true' || echo 'false'),
      "pythonAssist": $([ -f "$INSTALL_DIR/aiswami-assist.py" ] && echo 'true' || echo 'false')
    },
    "errors": [$(printf '"%s",' "${ERRORS[@]}" 2>/dev/null | sed 's/,$//' || echo '')]
  }
}
REPORT

  progress
}

# ── Uninstall ─────────────────────────────────────────────────────────────
uninstall() {
  echo "🗑️  Uninstalling ${APP_NAME}..."

  if [[ "$OS" == "macos" ]]; then
    rm -rf "$APP_BUNDLE_DIR"
    echo "  ✅ Removed .app bundle"
  else
    rm -f "$DESKTOP_DIR/aiswami.desktop"
    rm -f "$ICON_DIR/aiswami.png"
    if command_exists update-desktop-database; then
      update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
    fi
    echo "  ✅ Removed .desktop entry"
  fi

  rm -rf "$INSTALL_DIR"
  rm -rf "$HOME/.aiswami-desktop"
  echo "  ✅ Removed install directory"
  echo ""
  echo "✅ ${APP_NAME} has been uninstalled."
  exit 0
}

# ── Main ──────────────────────────────────────────────────────────────────
main() {
  echo ""
  echo "╔══════════════════════════════════════════════════════════════╗"
  echo "║          AI SWAMI — Desktop Installer v${APP_VERSION}              ║"
  echo "║          macOS / Linux • Blueflame Enterprise              ║"
  echo "║          Creator: G.T. Burden • drig-016                   ║"
  echo "╚══════════════════════════════════════════════════════════════╝"
  echo ""

  # Handle --uninstall flag
  if [[ "${1:-}" == "--uninstall" ]]; then
    detect_os
    set_install_dirs
    uninstall
  fi

  detect_os
  set_install_dirs

  echo "  Platform:  $OS ($ARCH)"
  echo "  Install:   $INSTALL_DIR"
  echo ""

  detect_browser || true

  if [[ -z "$BROWSER_PATH" ]]; then
    echo ""
    echo "⚠️  No Chromium-based browser found."
    echo "   Please install Microsoft Edge or Google Chrome first."
    echo "   macOS: brew install --cask microsoft-edge"
    echo "   Linux: sudo apt install microsoft-edge-stable"
    echo ""
    exit 1
  fi

  echo ""
  echo "  Installing ${APP_NAME} v${APP_VERSION}..."
  echo "  ────────────────────────────────────────"

  step_create_dirs
  step_download_icon
  step_create_launcher
  step_macos_integration
  step_linux_integration
  step_iot_scan
  step_download_iot_config
  step_node_assist
  step_python_assist
  step_install_report

  echo ""
  echo "╔══════════════════════════════════════════════════════════════╗"
  echo "║                 INSTALLATION COMPLETE                      ║"
  echo "╠══════════════════════════════════════════════════════════════╣"

  if [[ "$OS" == "macos" ]]; then
    echo "║  ✅ App:     ~/Applications/AI Swami.app                   ║"
    echo "║  ✅ Launch:  Open from Launchpad or Spotlight               ║"
  else
    echo "║  ✅ App:     AI Swami in application menu                   ║"
    echo "║  ✅ Launch:  Click AI Swami in app launcher                 ║"
  fi

  echo "║  ✅ URL:     Type aiswami:// in browser                    ║"
  echo "║  ✅ Browser: ${BROWSER_NAME}$(printf '%*s' $((34 - ${#BROWSER_NAME})) '')║"

  if [[ -f "$IOT_DIR/device-profile.json" ]]; then
    local level
    level=$(grep '"analysisLevel"' "$IOT_DIR/device-profile.json" 2>/dev/null | head -1 | tr -dc '0-9' || echo "?")
    echo "║  ✅ IoT:     Level L${level} hardware profile generated        ║"
  fi

  echo "║                                                            ║"
  echo "║  Uninstall:  bash AiSwami-Desktop-Install.sh --uninstall   ║"
  echo "╚══════════════════════════════════════════════════════════════╝"

  if (( ${#ERRORS[@]} > 0 )); then
    echo ""
    echo "⚠️  Warnings:"
    for err in "${ERRORS[@]}"; do
      echo "   • $err"
    done
  fi

  echo ""

  # Launch the app
  read -rp "Launch AI Swami now? [Y/n] " reply
  if [[ "${reply,,}" != "n" ]]; then
    "$INSTALL_DIR/aiswami-launch.sh" &
    echo "🚀 AI Swami is launching..."
  fi
}

main "$@"
