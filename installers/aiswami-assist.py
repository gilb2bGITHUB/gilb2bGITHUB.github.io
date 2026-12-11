#!/usr/bin/env python3
# ═══════════════════════════════════════════════════════════════════════════
#  AI SWAMI — Python Install Assist & Device Profiler
#  Creator: G.T. Burden | Blueflame Enterprise
#  Version: 4.1.0 | DRIG/pp Reference: drig-015
#
#  Provides:
#    1. Cross-platform installer (works on Windows, macOS, Linux)
#    2. IoT device profiling with JSON output
#    3. Desktop shortcut creation
#    4. Dependency verification
#    5. Health check and diagnostics
#
#  Usage:
#    python aiswami-assist.py                — Full install
#    python aiswami-assist.py --profile      — Device profile only
#    python aiswami-assist.py --health       — Health check
#    python aiswami-assist.py --uninstall    — Remove installation
# ═══════════════════════════════════════════════════════════════════════════

import os
import sys
import json
import platform
import hashlib
import subprocess
import shutil
import urllib.request
import ssl
import socket
import time
from pathlib import Path
from datetime import datetime

# ── Configuration ──
APP_NAME = "AI Swami"
APP_VERSION = "4.1.0"
APP_URL = "https://aiswami.ai"
ICON_URL = f"{APP_URL}/lovable-uploads/50c27d53-5284-4723-b544-5c5c648252a9.png"
IOT_CONFIG_URL = f"{APP_URL}/installers/iot-device-config.json"
IOT_TOOLS_URL = f"{APP_URL}/installers/iot-core"
PROTOCOL = "aiswami"

if sys.platform == "win32":
    INSTALL_DIR = os.path.join(os.environ.get("LOCALAPPDATA", ""), "AiSwami")
elif sys.platform == "darwin":
    INSTALL_DIR = os.path.expanduser("~/Library/Application Support/AiSwami")
else:
    INSTALL_DIR = os.path.expanduser("~/.local/share/AiSwami")

IOT_TOOLS = [
    "IoTCoreShell.cmd", "buildpkg.cmd", "buildimage.cmd", "setenv.cmd",
    "LaunchTool.cmd", "inf2cab.cmd", "inf2pkg.cmd", "newproduct.cmd", "newbsp.cmd"
]

# ── Utilities ──
class Colors:
    OK = "\033[92m"
    WARN = "\033[93m"
    FAIL = "\033[91m"
    CYAN = "\033[96m"
    DIM = "\033[90m"
    BOLD = "\033[1m"
    END = "\033[0m"

def cprint(color, msg):
    print(f"  {color}{msg}{Colors.END}")

def log_status(component, status, detail=""):
    color = {
        "OK": Colors.OK, "WARN": Colors.WARN,
        "FAIL": Colors.FAIL, "SKIP": Colors.DIM
    }.get(status, Colors.END)
    comp = component.ljust(28)
    stat = status.ljust(10)
    print(f"  {comp} {color}{stat}{Colors.END} {Colors.DIM}{detail}{Colors.END}")
    return {"component": component, "status": status, "detail": detail}

def download_file(url, dest):
    """Download a file with SSL fallback."""
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    try:
        ctx = ssl.create_default_context()
        urllib.request.urlretrieve(url, dest, context=ctx)
        return True
    except Exception:
        try:
            ctx = ssl._create_unverified_context()
            urllib.request.urlretrieve(url, dest, context=ctx)
            return True
        except Exception:
            return False

def run_cmd(cmd, timeout=10):
    """Run a shell command and return output."""
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
        return result.stdout.strip()
    except Exception:
        return ""

# ── IoT Device Profiler ──
def generate_device_profile():
    """Scan hardware and generate IoT device profile."""

    # CPU
    cpu_name = platform.processor() or "Unknown"
    cpu_cores = os.cpu_count() or 1
    cpu_arch = platform.machine()
    cpu_speed = 0

    if sys.platform == "win32":
        wmi_cpu = run_cmd('wmic cpu get name,maxclockspeed /format:csv')
        for line in wmi_cpu.split('\n'):
            parts = line.strip().split(',')
            if len(parts) >= 3 and not line.startswith('Node'):
                try:
                    cpu_speed = int(parts[1])
                    cpu_name = parts[2].strip()
                except (ValueError, IndexError):
                    pass

    # GPU
    gpu_name = "Unknown"
    gpu_mem_mb = 0

    if sys.platform == "win32":
        wmi_gpu = run_cmd('wmic path win32_videocontroller get name,adapterram /format:csv')
        for line in wmi_gpu.split('\n'):
            parts = line.strip().split(',')
            if len(parts) >= 3 and not line.startswith('Node'):
                try:
                    gpu_mem_mb = int(parts[1]) // (1024 * 1024)
                    gpu_name = parts[2].strip()
                except (ValueError, IndexError):
                    pass
    elif sys.platform == "linux":
        lspci = run_cmd("lspci | grep -i vga")
        if lspci:
            gpu_name = lspci.split(":")[-1].strip() if ":" in lspci else lspci

    # Memory
    import ctypes
    total_mem_gb = 0
    free_mem_gb = 0
    try:
        if sys.platform == "win32":
            kernel32 = ctypes.windll.kernel32
            class MEMORYSTATUSEX(ctypes.Structure):
                _fields_ = [
                    ("dwLength", ctypes.c_ulong),
                    ("dwMemoryLoad", ctypes.c_ulong),
                    ("ullTotalPhys", ctypes.c_ulonglong),
                    ("ullAvailPhys", ctypes.c_ulonglong),
                    ("ullTotalPageFile", ctypes.c_ulonglong),
                    ("ullAvailPageFile", ctypes.c_ulonglong),
                    ("ullTotalVirtual", ctypes.c_ulonglong),
                    ("ullAvailVirtual", ctypes.c_ulonglong),
                    ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
                ]
            mem = MEMORYSTATUSEX()
            mem.dwLength = ctypes.sizeof(MEMORYSTATUSEX)
            kernel32.GlobalMemoryStatusEx(ctypes.byref(mem))
            total_mem_gb = round(mem.ullTotalPhys / (1024**3), 1)
            free_mem_gb = round(mem.ullAvailPhys / (1024**3), 1)
        else:
            meminfo = run_cmd("free -b | grep Mem")
            if meminfo:
                parts = meminfo.split()
                total_mem_gb = round(int(parts[1]) / (1024**3), 1)
                free_mem_gb = round(int(parts[3]) / (1024**3), 1)
    except Exception:
        total_mem_gb = 4.0  # fallback

    # Disk
    disk_free_gb = 0
    disk_total_gb = 0
    try:
        usage = shutil.disk_usage(INSTALL_DIR if os.path.exists(INSTALL_DIR) else os.path.expanduser("~"))
        disk_total_gb = round(usage.total / (1024**3), 1)
        disk_free_gb = round(usage.free / (1024**3), 1)
    except Exception:
        pass

    # Network
    ip_address = "127.0.0.1"
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip_address = s.getsockname()[0]
        s.close()
    except Exception:
        pass

    # Analysis level
    level = 1
    if total_mem_gb >= 4 and cpu_cores >= 4: level = 2
    if total_mem_gb >= 8 and cpu_cores >= 4 and gpu_mem_mb >= 1024: level = 3
    if total_mem_gb >= 16 and cpu_cores >= 8 and gpu_mem_mb >= 2048: level = 4
    if total_mem_gb >= 32 and cpu_cores >= 12 and gpu_mem_mb >= 4096: level = 5

    # Score
    score = 40
    if total_mem_gb >= 4: score += 10
    if total_mem_gb >= 8: score += 10
    if cpu_cores >= 4: score += 10
    if cpu_cores >= 8: score += 5
    if gpu_mem_mb >= 1024: score += 10
    if gpu_mem_mb >= 4096: score += 5
    if disk_free_gb >= 10: score += 5
    if cpu_speed >= 2500: score += 5
    score = min(score, 100)

    tiers = {1: "Basic", 2: "Standard", 3: "Enhanced", 4: "High-Performance", 5: "Ultra"}

    # Fingerprint
    fp_src = f"{cpu_name}|{gpu_name}|{total_mem_gb}GB|{platform.release()}"
    fingerprint = hashlib.md5(fp_src.encode()).hexdigest()

    return {
        "deviceFingerprint": fingerprint,
        "scanTimestamp": datetime.now().isoformat(),
        "scanner": f"python-assist-v{APP_VERSION}",
        "hardware": {
            "cpu": {"name": cpu_name, "cores": cpu_cores, "speedMHz": cpu_speed, "architecture": cpu_arch},
            "gpu": {"name": gpu_name, "memoryMB": gpu_mem_mb},
            "memory": {"totalGB": total_mem_gb, "freeGB": free_mem_gb},
            "disk": {"freeGB": disk_free_gb, "totalGB": disk_total_gb},
        },
        "os": {
            "platform": sys.platform,
            "system": platform.system(),
            "release": platform.release(),
            "version": platform.version(),
            "hostname": platform.node(),
            "pythonVersion": platform.python_version(),
        },
        "network": {"ipAddress": ip_address},
        "analysis": {
            "recommendedLevel": level,
            "compatibilityScore": score,
            "optimizationTier": tiers[level],
        },
        "refractionCache": {
            "maxEntries": min(512, int(total_mem_gb * 64)),
            "slingshotArcs": min(64, int(total_mem_gb * 8)),
            "performanceSamples": 200,
        },
    }

def generate_resource_config(profile):
    """Generate device-optimized resource configuration."""
    l = profile["analysis"]["recommendedLevel"]
    idx = l - 1
    fps = [15, 30, 30, 60, 60]
    res = ["720p", "1080p", "1440p", "2160p", "2160p"]
    entries = [128, 256, 384, 512, 512]
    cache_mb = [64, 128, 192, 256, 512]
    concurrent = [2, 4, 6, 8, 12]
    timeout = [60, 120, 180, 240, 300]
    tokens = [8000, 16000, 20000, 24000, 24000]
    lanes = [32, 64, 96, 128, 128]
    buffers = [128, 256, 384, 512, 512]

    return {
        "configVersion": APP_VERSION,
        "generatedAt": datetime.now().isoformat(),
        "generatedBy": "python-assist",
        "rendering": {"targetFPS": fps[idx], "maxResolution": res[idx], "enableWebGL": l >= 2, "enableAnimations": l >= 2},
        "caching": {"maxCacheEntries": entries[idx], "maxCacheSizeMB": cache_mb[idx], "enablePrefetch": l >= 3},
        "processing": {"maxConcurrent": concurrent[idx], "timeoutSec": timeout[idx], "maxTokens": tokens[idx]},
        "iotBridge": {"spongeLanes": lanes[idx], "translationBuffer": buffers[idx], "hshsRelay": l >= 3},
    }

# ── Installer ──
def run_install():
    print()
    print("  ================================================================")
    print(f"       {APP_NAME}  —  Python Install Assist v{APP_VERSION}")
    print("       Blueflame Enterprise  |  G.T. Burden  |  drig-015")
    print("  ================================================================")
    print()

    results = []
    step = 0
    total = 8

    # Step 1: Directories
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Creating directories...")
    dirs = ["bin", "config", "logs", "cache", "data", "icons", "iot", "iot/profiles", "iot/tools"]
    for d in dirs:
        os.makedirs(os.path.join(INSTALL_DIR, d), exist_ok=True)
    results.append(log_status("Directories", "OK", INSTALL_DIR))

    # Step 2: IoT Scan
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Running IoT/HASPA hardware scan...")
    try:
        profile = generate_device_profile()
        profile_path = os.path.join(INSTALL_DIR, "iot", "profiles", "device-profile-python.json")
        with open(profile_path, "w") as f:
            json.dump(profile, f, indent=2)
        cprint(Colors.DIM, f"   CPU: {profile['hardware']['cpu']['name']} ({profile['hardware']['cpu']['cores']} cores)")
        cprint(Colors.DIM, f"   GPU: {profile['hardware']['gpu']['name']} ({profile['hardware']['gpu']['memoryMB']}MB)")
        cprint(Colors.DIM, f"   RAM: {profile['hardware']['memory']['totalGB']}GB")
        cprint(Colors.DIM, f"   Level: L{profile['analysis']['recommendedLevel']} ({profile['analysis']['optimizationTier']}) | Score: {profile['analysis']['compatibilityScore']}/100")
        results.append(log_status("IoT Scan", "OK", f"L{profile['analysis']['recommendedLevel']} {profile['analysis']['optimizationTier']}"))
    except Exception as e:
        profile = None
        results.append(log_status("IoT Scan", "WARN", str(e)))

    # Step 3: Resource Config
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Generating resource configuration...")
    if profile:
        config = generate_resource_config(profile)
        config_path = os.path.join(INSTALL_DIR, "iot", "resource-config-python.json")
        with open(config_path, "w") as f:
            json.dump(config, f, indent=2)
        results.append(log_status("Resource Config", "OK", "Device-optimized"))
    else:
        results.append(log_status("Resource Config", "SKIP", "No profile"))

    # Step 4: Download IoT tools
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Fetching IoT Core toolkit...")
    downloaded = 0
    for tool in IOT_TOOLS:
        dest = os.path.join(INSTALL_DIR, "iot", "tools", tool)
        if download_file(f"{IOT_TOOLS_URL}/{tool}", dest):
            downloaded += 1
    results.append(log_status("IoT Toolkit", "OK", f"{downloaded}/{len(IOT_TOOLS)} tools cached"))

    # Step 5: Download configs
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Downloading configuration files...")
    if download_file(IOT_CONFIG_URL, os.path.join(INSTALL_DIR, "iot", "iot-device-config.json")):
        results.append(log_status("IoT Config JSON", "OK", "Downloaded"))
    else:
        results.append(log_status("IoT Config JSON", "WARN", "Download failed"))

    if download_file(ICON_URL, os.path.join(INSTALL_DIR, "icons", "aiswami.png")):
        results.append(log_status("App Icon", "OK", "Downloaded"))
    else:
        results.append(log_status("App Icon", "WARN", "Download failed"))

    # Step 6: Check for Node.js — invoke Node assist if available
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Checking Node.js availability...")
    node_available = False
    try:
        node_ver = run_cmd("node --version")
        if node_ver:
            node_available = True
            cprint(Colors.DIM, f"   Node.js {node_ver} found")
            # Download and run node assist
            assist_path = os.path.join(INSTALL_DIR, "bin", "aiswami-assist.js")
            if download_file(f"{APP_URL}/installers/aiswami-assist.js", assist_path):
                cprint(Colors.DIM, "   Node.js assist script downloaded")
                results.append(log_status("Node.js Assist", "OK", f"{node_ver} — assist ready"))
            else:
                results.append(log_status("Node.js Assist", "WARN", f"{node_ver} — script download failed"))
        else:
            results.append(log_status("Node.js Assist", "SKIP", "Not installed"))
    except Exception:
        results.append(log_status("Node.js Assist", "SKIP", "Not available"))

    # Step 7: Detect browser and create launcher (Windows)
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Creating application launcher...")
    browser_path = None
    browser_name = "Default Browser"

    if sys.platform == "win32":
        edge_paths = [
            os.path.join(os.environ.get("ProgramFiles(x86)", ""), "Microsoft", "Edge", "Application", "msedge.exe"),
            os.path.join(os.environ.get("ProgramFiles", ""), "Microsoft", "Edge", "Application", "msedge.exe"),
            os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "Edge", "Application", "msedge.exe"),
            os.path.join(os.environ.get("ProgramFiles", ""), "Google", "Chrome", "Application", "chrome.exe"),
        ]
        for bp in edge_paths:
            if os.path.exists(bp):
                browser_path = bp
                browser_name = "Microsoft Edge" if "edge" in bp.lower() else "Google Chrome"
                break

        # Create launcher
        iot_params = ""
        if profile:
            iot_params = f"?iot_level={profile['analysis']['recommendedLevel']}&iot_score={profile['analysis']['compatibilityScore']}&desktop=true"

        launcher_path = os.path.join(INSTALL_DIR, "bin", "AiSwami.cmd")
        if browser_path:
            launcher = f"""@echo off
title AI Swami - Desktop Application
echo [%DATE% %TIME%] AI Swami launched (Python assist) >> "%~dp0..\\logs\\app.log"
start "" "{browser_path}" --app="{APP_URL}{iot_params}" --user-data-dir="{os.path.join(INSTALL_DIR, 'data', 'browser-profile')}" --window-size=1400,900 --no-first-run --no-default-browser-check
exit /b 0
"""
        else:
            launcher = f"""@echo off
start "" "{APP_URL}{iot_params}"
exit /b 0
"""
        with open(launcher_path, "w") as f:
            f.write(launcher)

        # VBS silent launcher
        vbs_path = os.path.join(INSTALL_DIR, "bin", "AiSwami.vbs")
        vbs = f"""Dim args : args = ""
If WScript.Arguments.Count > 0 Then args = WScript.Arguments(0)
Set WshShell = CreateObject("WScript.Shell")
WshShell.Run Chr(34) & "{launcher_path}" & Chr(34) & " " & args, 0, False
"""
        with open(vbs_path, "w") as f:
            f.write(vbs)

        results.append(log_status("Launcher", "OK", f"{browser_name} app-mode"))

        # Create desktop shortcut
        try:
            desktop = os.path.join(os.path.expanduser("~"), "Desktop")
            shortcut_path = os.path.join(desktop, "AI Swami.lnk")
            ps_cmd = f'''powershell -NoProfile -Command "$ws=New-Object -ComObject WScript.Shell;$s=$ws.CreateShortcut('{shortcut_path}');$s.TargetPath='wscript.exe';$s.Arguments='\\"{vbs_path}\\"';$s.WorkingDirectory='{INSTALL_DIR}';$s.Description='AI Swami';$s.WindowStyle=7;$s.Save()"'''
            subprocess.run(ps_cmd, shell=True, capture_output=True, timeout=10)
            results.append(log_status("Desktop Shortcut", "OK", shortcut_path))
        except Exception:
            results.append(log_status("Desktop Shortcut", "WARN", "Creation failed"))

    else:
        # Linux/macOS — create .desktop file or open command
        launcher_path = os.path.join(INSTALL_DIR, "bin", "aiswami-launch.sh")
        launcher = f"""#!/bin/bash
echo "[$(date)] AI Swami launched" >> "{os.path.join(INSTALL_DIR, 'logs', 'app.log')}"
xdg-open "{APP_URL}" 2>/dev/null || open "{APP_URL}" 2>/dev/null
"""
        with open(launcher_path, "w") as f:
            f.write(launcher)
        os.chmod(launcher_path, 0o755)
        results.append(log_status("Launcher", "OK", "Shell script"))

    # Step 8: Save master config
    step += 1
    cprint(Colors.CYAN, f"[{step}/{total}] Saving configuration...")
    master_config = {
        "appName": APP_NAME,
        "version": APP_VERSION,
        "installDir": INSTALL_DIR,
        "appUrl": APP_URL,
        "browser": browser_name,
        "iotEnabled": profile is not None,
        "iotLevel": profile["analysis"]["recommendedLevel"] if profile else None,
        "iotScore": profile["analysis"]["compatibilityScore"] if profile else None,
        "iotTier": profile["analysis"]["optimizationTier"] if profile else None,
        "nodeAvailable": node_available,
        "pythonVersion": platform.python_version(),
        "assistedBy": "python",
        "installedAt": datetime.now().isoformat(),
        "installedBy": os.environ.get("USERNAME", os.environ.get("USER", "unknown")),
    }
    config_path = os.path.join(INSTALL_DIR, "config", "python-assist.json")
    with open(config_path, "w") as f:
        json.dump(master_config, f, indent=2)

    # Copy self
    try:
        shutil.copy2(__file__, os.path.join(INSTALL_DIR, "bin", "aiswami-assist.py"))
    except Exception:
        pass

    results.append(log_status("Configuration", "OK", config_path))

    # ── Status Report ──
    all_ok = all(r["status"] in ("OK", "SKIP") for r in results)
    fail_count = sum(1 for r in results if r["status"] == "FAIL")
    warn_count = sum(1 for r in results if r["status"] == "WARN")

    print()
    color = Colors.OK if all_ok else Colors.WARN
    print(f"  {color}================================================================{Colors.END}")
    print(f"  {color}       INSTALLATION STATUS REPORT (Python Assist){Colors.END}")
    print(f"  {color}================================================================{Colors.END}")
    print()

    print(f"  {Colors.CYAN}Component                    Status     Detail{Colors.END}")
    print(f"  {Colors.DIM}----------------------------+----------+---------------------------{Colors.END}")
    for r in results:
        log_status(r["component"], r["status"], r["detail"])

    if profile:
        print()
        cprint(Colors.CYAN, "IoT/HASPA Profile:")
        cprint(Colors.DIM, f"  Fingerprint    : {profile['deviceFingerprint'][:16]}...")
        print(f"    Level          : L{profile['analysis']['recommendedLevel']} ({profile['analysis']['optimizationTier']})")
        print(f"    Compatibility  : {profile['analysis']['compatibilityScore']}/100")
        print(f"    Refraction     : {profile['refractionCache']['maxEntries']} entries, {profile['refractionCache']['slingshotArcs']} arcs")

    print()
    if fail_count == 0:
        cprint(Colors.OK, f"[SUCCESS] {APP_NAME} v{APP_VERSION} install assist complete!")
    else:
        cprint(Colors.WARN, f"[PARTIAL] {APP_NAME} v{APP_VERSION} — {warn_count} warnings, {fail_count} failures")

    print()
    cprint(Colors.CYAN, "How to Launch:")
    if sys.platform == "win32":
        print("    - Double-click 'AI Swami' on Desktop")
        print("    - Win+R → AiSwami → Enter")
    if node_available:
        print(f"    - node \"{os.path.join(INSTALL_DIR, 'bin', 'aiswami-assist.js')}\" --server")
    print(f"    - Open {APP_URL}")

    print()
    cprint(Colors.DIM, f"  Install Dir  : {INSTALL_DIR}")
    cprint(Colors.DIM, f"  Python       : {platform.python_version()}")
    cprint(Colors.DIM, f"  Node.js      : {'Available' if node_available else 'Not installed'}")
    cprint(Colors.DIM, f"  Installed    : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print()
    print(f"  {Colors.DIM}================================================================{Colors.END}")
    print(f"  {Colors.DIM} Blueflame Enterprise | G.T. Burden | DRIG/pp: drig-015{Colors.END}")
    print(f"  {Colors.DIM}================================================================{Colors.END}")
    print()

    # Save report
    report_path = os.path.join(INSTALL_DIR, "logs", "install-report-python.txt")
    with open(report_path, "w") as f:
        f.write(f"AI SWAMI - PYTHON INSTALL ASSIST REPORT\n")
        f.write(f"{'='*40}\n")
        f.write(f"Version: {APP_VERSION}\n")
        f.write(f"Date: {datetime.now().isoformat()}\n")
        f.write(f"Python: {platform.python_version()}\n")
        f.write(f"Node.js: {'Available' if node_available else 'N/A'}\n")
        f.write(f"Location: {INSTALL_DIR}\n\n")
        for r in results:
            f.write(f"  {r['component']}: {r['status']} - {r['detail']}\n")

# ── Health Check ──
def run_health_check():
    print(f"\n  {APP_NAME} — Health Check (Python)\n  {'='*30}")
    checks = [
        ("Install Directory", os.path.isdir(INSTALL_DIR)),
        ("App Config", os.path.isfile(os.path.join(INSTALL_DIR, "config", "app.json")) or os.path.isfile(os.path.join(INSTALL_DIR, "config", "python-assist.json"))),
        ("IoT Device Profile", any(os.path.isfile(os.path.join(INSTALL_DIR, "iot", "profiles", f)) for f in ["device-profile.json", "device-profile-python.json", "device-profile-node.json"])),
        ("IoT Resource Config", any(os.path.isfile(os.path.join(INSTALL_DIR, "iot", f)) for f in ["resource-config.json", "resource-config-python.json"])),
        ("App Icon", os.path.isfile(os.path.join(INSTALL_DIR, "icons", "aiswami.png"))),
        ("Launcher", os.path.isfile(os.path.join(INSTALL_DIR, "bin", "AiSwami.cmd")) or os.path.isfile(os.path.join(INSTALL_DIR, "bin", "aiswami-launch.sh"))),
        ("Node.js Assist", os.path.isfile(os.path.join(INSTALL_DIR, "bin", "aiswami-assist.js"))),
        ("Python Assist", os.path.isfile(os.path.join(INSTALL_DIR, "bin", "aiswami-assist.py"))),
    ]
    passed = 0
    for name, ok in checks:
        status = f"{Colors.OK}[PASS]{Colors.END}" if ok else f"{Colors.FAIL}[FAIL]{Colors.END}"
        print(f"  {status} {name}")
        if ok: passed += 1
    print(f"\n  Result: {passed}/{len(checks)} checks passed\n")

# ── Uninstall ──
def run_uninstall():
    print(f"\n  Uninstalling {APP_NAME}...\n")
    if sys.platform == "win32":
        shortcut = os.path.join(os.path.expanduser("~"), "Desktop", "AI Swami.lnk")
        if os.path.exists(shortcut):
            os.remove(shortcut)
            print("  [OK] Desktop shortcut removed")
        run_cmd('reg delete "HKCU\\Software\\Classes\\aiswami" /f')
        run_cmd('reg delete "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\AiSwami" /f')
        run_cmd('reg delete "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\App Paths\\AiSwami.exe" /f')
        print("  [OK] Registry entries removed")
    if os.path.isdir(INSTALL_DIR):
        shutil.rmtree(INSTALL_DIR, ignore_errors=True)
        print("  [OK] Install directory removed")
    print(f"\n  {APP_NAME} uninstalled.\n")

# ── Main ──
if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "--install"

    if cmd == "--profile":
        p = generate_device_profile()
        print(json.dumps(p, indent=2))
    elif cmd == "--health":
        run_health_check()
    elif cmd == "--uninstall":
        run_uninstall()
    else:
        run_install()
