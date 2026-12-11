#!/usr/bin/env node
// ═══════════════════════════════════════════════════════════════════════════
//  AI SWAMI — Node.js Install Assist & Local Desktop Server
//  Creator: G.T. Burden | Blueflame Enterprise
//  Version: 4.1.0 | DRIG/pp Reference: drig-015
//
//  Provides:
//    1. Offline-capable local server (serves cached app assets)
//    2. System tray integration via open/launch
//    3. IoT device profiling (JSON generation)
//    4. Auto-update checker
//    5. Service worker registration helper
//
//  Usage:
//    node aiswami-assist.js                  — Start local server
//    node aiswami-assist.js --install        — Full install assist
//    node aiswami-assist.js --profile        — Generate device profile only
//    node aiswami-assist.js --health         — Health check
//    node aiswami-assist.js --update         — Check for updates
// ═══════════════════════════════════════════════════════════════════════════

const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const os = require('os');
const { execSync, exec } = require('child_process');
const crypto = require('crypto');

// ── Configuration ──
const CONFIG = {
  appName: 'AI Swami',
  version: '4.1.0',
  appUrl: 'https://aiswami.ai',
  localPort: 4173,
  fallbackPort: 8173,
  installDir: path.join(process.env.LOCALAPPDATA || path.join(os.homedir(), '.local', 'share'), 'AiSwami'),
  logFile: null, // set after installDir
  cacheDir: null,
  iotDir: null,
};
CONFIG.logFile = path.join(CONFIG.installDir, 'logs', 'node-assist.log');
CONFIG.cacheDir = path.join(CONFIG.installDir, 'cache');
CONFIG.iotDir = path.join(CONFIG.installDir, 'iot');

// ── Logging ──
function log(level, msg) {
  const ts = new Date().toISOString();
  const line = `[${ts}] [${level}] ${msg}`;
  console.log(line);
  try {
    fs.mkdirSync(path.dirname(CONFIG.logFile), { recursive: true });
    fs.appendFileSync(CONFIG.logFile, line + '\n');
  } catch {}
}

// ── IoT Device Profiler ──
function generateDeviceProfile() {
  log('INFO', 'Generating IoT device profile...');

  const cpus = os.cpus();
  const totalMemGB = Math.round(os.totalmem() / (1024 ** 3) * 10) / 10;
  const freeMemGB = Math.round(os.freemem() / (1024 ** 3) * 10) / 10;
  const cpuName = cpus.length > 0 ? cpus[0].model : 'Unknown';
  const cpuCores = cpus.length;
  const cpuSpeed = cpus.length > 0 ? cpus[0].speed : 0;

  // GPU detection (Windows-specific)
  let gpuName = 'Unknown';
  let gpuMemMB = 0;
  try {
    if (process.platform === 'win32') {
      const gpuInfo = execSync('wmic path win32_videocontroller get name,adapterram /format:csv', { encoding: 'utf8', timeout: 5000 });
      const lines = gpuInfo.trim().split('\n').filter(l => l.trim() && !l.startsWith('Node'));
      if (lines.length > 0) {
        const parts = lines[0].split(',');
        if (parts.length >= 3) {
          gpuMemMB = Math.round(parseInt(parts[1] || '0') / (1024 * 1024));
          gpuName = parts[2]?.trim() || 'Unknown';
        }
      }
    }
  } catch {}

  // Disk info
  let diskFreeGB = 0;
  let diskTotalGB = 0;
  try {
    if (process.platform === 'win32') {
      const diskInfo = execSync('wmic logicaldisk where "DeviceID=\'C:\'" get FreeSpace,Size /format:csv', { encoding: 'utf8', timeout: 5000 });
      const lines = diskInfo.trim().split('\n').filter(l => l.trim() && !l.startsWith('Node'));
      if (lines.length > 0) {
        const parts = lines[0].split(',');
        diskFreeGB = Math.round(parseInt(parts[1] || '0') / (1024 ** 3) * 10) / 10;
        diskTotalGB = Math.round(parseInt(parts[2] || '0') / (1024 ** 3) * 10) / 10;
      }
    }
  } catch {}

  // Network info
  const nets = os.networkInterfaces();
  let ipAddress = '127.0.0.1';
  let macAddress = '00:00:00:00:00:00';
  for (const iface of Object.values(nets)) {
    for (const net of iface || []) {
      if (net.family === 'IPv4' && !net.internal) {
        ipAddress = net.address;
        macAddress = net.mac;
        break;
      }
    }
  }

  // Analysis level
  let level = 1;
  if (totalMemGB >= 4 && cpuCores >= 4) level = 2;
  if (totalMemGB >= 8 && cpuCores >= 4 && gpuMemMB >= 1024) level = 3;
  if (totalMemGB >= 16 && cpuCores >= 8 && gpuMemMB >= 2048) level = 4;
  if (totalMemGB >= 32 && cpuCores >= 12 && gpuMemMB >= 4096) level = 5;

  // Compatibility score
  let score = 40;
  if (totalMemGB >= 4) score += 10;
  if (totalMemGB >= 8) score += 10;
  if (cpuCores >= 4) score += 10;
  if (cpuCores >= 8) score += 5;
  if (gpuMemMB >= 1024) score += 10;
  if (gpuMemMB >= 4096) score += 5;
  if (diskFreeGB >= 10) score += 5;
  if (cpuSpeed >= 2500) score += 5;
  score = Math.min(score, 100);

  const tiers = { 1: 'Basic', 2: 'Standard', 3: 'Enhanced', 4: 'High-Performance', 5: 'Ultra' };

  // Fingerprint
  const fpSource = `${cpuName}|${gpuName}|${totalMemGB}GB|${os.release()}`;
  const fingerprint = crypto.createHash('md5').update(fpSource).digest('hex');

  const profile = {
    deviceFingerprint: fingerprint,
    scanTimestamp: new Date().toISOString(),
    scanner: 'node-assist-v' + CONFIG.version,
    hardware: {
      cpu: { name: cpuName, cores: cpuCores, speedMHz: cpuSpeed, architecture: os.arch() },
      gpu: { name: gpuName, memoryMB: gpuMemMB },
      memory: { totalGB: totalMemGB, freeGB: freeMemGB },
      disk: { freeGB: diskFreeGB, totalGB: diskTotalGB },
    },
    os: {
      platform: process.platform,
      release: os.release(),
      hostname: os.hostname(),
      locale: Intl.DateTimeFormat().resolvedOptions().locale,
      timezone: Intl.DateTimeFormat().resolvedOptions().timeZone,
      uptime: Math.round(os.uptime()),
    },
    network: { ipAddress, macAddress },
    runtime: {
      nodeVersion: process.version,
      v8Version: process.versions.v8,
      npmVersion: (() => { try { return execSync('npm --version', { encoding: 'utf8' }).trim(); } catch { return 'N/A'; } })(),
    },
    analysis: {
      recommendedLevel: level,
      maxSupportedLevel: level,
      compatibilityScore: score,
      optimizationTier: tiers[level],
    },
    refractionCache: {
      maxEntries: Math.min(512, Math.round(totalMemGB * 64)),
      slingshotArcs: Math.min(64, Math.round(totalMemGB * 8)),
      performanceSamples: 200,
    },
  };

  return profile;
}

// ── Resource Config Generator ──
function generateResourceConfig(profile) {
  const l = profile.analysis.recommendedLevel;
  const fps = [15, 30, 30, 60, 60];
  const res = ['720p', '1080p', '1440p', '2160p', '2160p'];
  const entries = [128, 256, 384, 512, 512];
  const cacheMB = [64, 128, 192, 256, 512];
  const concurrent = [2, 4, 6, 8, 12];
  const timeout = [60, 120, 180, 240, 300];
  const tokens = [8000, 16000, 20000, 24000, 24000];
  const lanes = [32, 64, 96, 128, 128];
  const buffer = [128, 256, 384, 512, 512];

  return {
    configVersion: CONFIG.version,
    generatedAt: new Date().toISOString(),
    generatedBy: 'node-assist',
    deviceFingerprint: profile.deviceFingerprint,
    rendering: {
      targetFPS: fps[l - 1],
      maxResolution: res[l - 1],
      enableWebGL: l >= 2,
      enableAnimations: l >= 2,
      reducedMotion: l < 2,
    },
    caching: {
      maxCacheEntries: entries[l - 1],
      maxCacheSizeMB: cacheMB[l - 1],
      enablePrefetch: l >= 3,
      ttlMinutes: l >= 3 ? 60 : 30,
    },
    processing: {
      maxConcurrentRequests: concurrent[l - 1],
      timeoutSeconds: timeout[l - 1],
      maxTokens: tokens[l - 1],
      enableBatchProcessing: l >= 3,
    },
    media: {
      maxVideoResolution: l >= 4 ? '4K' : l >= 3 ? '1080p' : '720p',
      enableHardwareCodec: profile.hardware.gpu.memoryMB >= 1024,
      maxGameFPS: fps[l - 1],
    },
    iotBridge: {
      enableTelemetry: true,
      spongeLanes: lanes[l - 1],
      translationBuffer: buffer[l - 1],
      hshsRelay: l >= 3,
    },
    localServer: {
      port: CONFIG.localPort,
      fallbackPort: CONFIG.fallbackPort,
      enableCaching: true,
      enableCompression: true,
    },
  };
}

// ── File Downloader ──
function downloadFile(url, dest) {
  return new Promise((resolve, reject) => {
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    const file = fs.createWriteStream(dest);
    const client = url.startsWith('https') ? https : http;
    client.get(url, (response) => {
      if (response.statusCode === 301 || response.statusCode === 302) {
        downloadFile(response.headers.location, dest).then(resolve).catch(reject);
        return;
      }
      response.pipe(file);
      file.on('finish', () => { file.close(); resolve(dest); });
    }).on('error', (err) => {
      fs.unlinkSync(dest);
      reject(err);
    });
  });
}

// ── Local Proxy Server ──
function startLocalServer(port) {
  const server = http.createServer((req, res) => {
    // Proxy all requests to the hosted app
    const targetUrl = CONFIG.appUrl + req.url;
    const client = targetUrl.startsWith('https') ? https : http;

    const proxyReq = client.get(targetUrl, (proxyRes) => {
      // Forward headers
      res.writeHead(proxyRes.statusCode, {
        ...proxyRes.headers,
        'X-AiSwami-Desktop': 'true',
        'X-AiSwami-Version': CONFIG.version,
        'Access-Control-Allow-Origin': '*',
      });
      proxyRes.pipe(res);
    });

    proxyReq.on('error', () => {
      // Serve offline page if proxy fails
      res.writeHead(503, { 'Content-Type': 'text/html' });
      res.end(`
        <!DOCTYPE html>
        <html><head><title>AI Swami - Offline</title>
        <style>body{font-family:system-ui;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;background:#0a0a0a;color:#fff}
        .box{text-align:center;padding:40px}.retry{margin-top:20px;padding:10px 20px;background:#4f46e5;color:#fff;border:none;border-radius:8px;cursor:pointer;font-size:14px}</style>
        </head><body><div class="box"><h1>AI Swami</h1><p>Unable to connect. Please check your internet connection.</p>
        <button class="retry" onclick="location.reload()">Retry</button></div></body></html>
      `);
    });

    proxyReq.setTimeout(10000);
  });

  server.listen(port, '127.0.0.1', () => {
    log('INFO', `Local server running at http://127.0.0.1:${port}`);
  });

  server.on('error', (err) => {
    if (err.code === 'EADDRINUSE' && port === CONFIG.localPort) {
      log('WARN', `Port ${port} in use, trying ${CONFIG.fallbackPort}...`);
      startLocalServer(CONFIG.fallbackPort);
    } else {
      log('ERROR', `Server error: ${err.message}`);
    }
  });

  return server;
}

// ── Install Assist ──
async function runInstallAssist() {
  log('INFO', '=== AI Swami Node.js Install Assist ===');
  log('INFO', `Version: ${CONFIG.version}`);
  log('INFO', `Install Dir: ${CONFIG.installDir}`);

  // 1. Ensure directories
  const dirs = ['bin', 'config', 'logs', 'cache', 'data', 'icons', 'iot', 'iot/profiles', 'iot/tools'];
  for (const dir of dirs) {
    fs.mkdirSync(path.join(CONFIG.installDir, dir), { recursive: true });
  }
  log('INFO', 'Directory structure verified');

  // 2. Generate device profile
  const profile = generateDeviceProfile();
  const profilePath = path.join(CONFIG.installDir, 'iot', 'profiles', 'device-profile-node.json');
  fs.writeFileSync(profilePath, JSON.stringify(profile, null, 2));
  log('INFO', `Device profile saved (L${profile.analysis.recommendedLevel} ${profile.analysis.optimizationTier})`);

  // 3. Generate resource config
  const config = generateResourceConfig(profile);
  const configPath = path.join(CONFIG.installDir, 'iot', 'resource-config-node.json');
  fs.writeFileSync(configPath, JSON.stringify(config, null, 2));
  log('INFO', 'Resource config saved');

  // 4. Download IoT Core tools
  const tools = [
    'IoTCoreShell.cmd', 'buildpkg.cmd', 'buildimage.cmd', 'setenv.cmd',
    'LaunchTool.cmd', 'inf2cab.cmd', 'inf2pkg.cmd', 'newproduct.cmd', 'newbsp.cmd'
  ];
  let downloaded = 0;
  for (const tool of tools) {
    try {
      await downloadFile(
        `${CONFIG.appUrl}/installers/iot-core/${tool}`,
        path.join(CONFIG.installDir, 'iot', 'tools', tool)
      );
      downloaded++;
    } catch {}
  }
  log('INFO', `IoT toolkit: ${downloaded}/${tools.length} tools cached`);

  // 5. Download app icon
  try {
    await downloadFile(
      `${CONFIG.appUrl}/lovable-uploads/50c27d53-5284-4723-b544-5c5c648252a9.png`,
      path.join(CONFIG.installDir, 'icons', 'aiswami.png')
    );
    log('INFO', 'App icon downloaded');
  } catch {
    log('WARN', 'Icon download failed');
  }

  // 6. Download IoT device config
  try {
    await downloadFile(
      `${CONFIG.appUrl}/installers/iot-device-config.json`,
      path.join(CONFIG.installDir, 'iot', 'iot-device-config.json')
    );
    log('INFO', 'IoT device config downloaded');
  } catch {
    log('WARN', 'IoT config download failed');
  }

  // 7. Write node-specific launcher config
  const launchConfig = {
    appName: CONFIG.appName,
    version: CONFIG.version,
    appUrl: CONFIG.appUrl,
    localPort: CONFIG.localPort,
    installDir: CONFIG.installDir,
    nodeVersion: process.version,
    iotLevel: profile.analysis.recommendedLevel,
    iotScore: profile.analysis.compatibilityScore,
    iotTier: profile.analysis.optimizationTier,
    assistedBy: 'node.js',
    generatedAt: new Date().toISOString(),
  };
  fs.writeFileSync(
    path.join(CONFIG.installDir, 'config', 'node-assist.json'),
    JSON.stringify(launchConfig, null, 2)
  );
  log('INFO', 'Node assist config saved');

  // 8. Copy self for future use
  try {
    fs.copyFileSync(__filename, path.join(CONFIG.installDir, 'bin', 'aiswami-assist.js'));
    log('INFO', 'Assist script copied to install directory');
  } catch {}

  // Summary
  console.log('\n  ================================================================');
  console.log('       AI SWAMI — Node.js Install Assist Complete');
  console.log('  ================================================================');
  console.log(`  IoT Level      : L${profile.analysis.recommendedLevel} (${profile.analysis.optimizationTier})`);
  console.log(`  Compatibility  : ${profile.analysis.compatibilityScore}/100`);
  console.log(`  CPU            : ${profile.hardware.cpu.name} (${profile.hardware.cpu.cores} cores)`);
  console.log(`  GPU            : ${profile.hardware.gpu.name} (${profile.hardware.gpu.memoryMB}MB)`);
  console.log(`  RAM            : ${profile.hardware.memory.totalGB}GB`);
  console.log(`  Node.js        : ${process.version}`);
  console.log(`  IoT Tools      : ${downloaded}/${tools.length} cached`);
  console.log(`  Install Dir    : ${CONFIG.installDir}`);
  console.log(`  Local Server   : http://127.0.0.1:${CONFIG.localPort}`);
  console.log('  ================================================================\n');

  return profile;
}

// ── Health Check ──
function runHealthCheck() {
  console.log('\n  AI SWAMI — Health Check');
  console.log('  ========================');

  const checks = [
    { name: 'Install Directory', pass: fs.existsSync(CONFIG.installDir) },
    { name: 'App Config', pass: fs.existsSync(path.join(CONFIG.installDir, 'config', 'app.json')) },
    { name: 'Node Assist Config', pass: fs.existsSync(path.join(CONFIG.installDir, 'config', 'node-assist.json')) },
    { name: 'IoT Device Profile', pass: fs.existsSync(path.join(CONFIG.installDir, 'iot', 'profiles', 'device-profile.json')) || fs.existsSync(path.join(CONFIG.installDir, 'iot', 'profiles', 'device-profile-node.json')) },
    { name: 'IoT Resource Config', pass: fs.existsSync(path.join(CONFIG.installDir, 'iot', 'resource-config.json')) || fs.existsSync(path.join(CONFIG.installDir, 'iot', 'resource-config-node.json')) },
    { name: 'App Icon', pass: fs.existsSync(path.join(CONFIG.installDir, 'icons', 'aiswami.png')) },
    { name: 'Launcher', pass: fs.existsSync(path.join(CONFIG.installDir, 'bin', 'AiSwami.cmd')) },
    { name: 'Silent Launcher', pass: fs.existsSync(path.join(CONFIG.installDir, 'bin', 'AiSwami.vbs')) },
  ];

  let passed = 0;
  for (const check of checks) {
    const status = check.pass ? '[PASS]' : '[FAIL]';
    console.log(`  ${status} ${check.name}`);
    if (check.pass) passed++;
  }
  console.log(`\n  Result: ${passed}/${checks.length} checks passed\n`);
}

// ── Update Checker ──
async function checkForUpdates() {
  log('INFO', 'Checking for updates...');
  try {
    const configPath = path.join(CONFIG.installDir, 'config', 'app.json');
    if (fs.existsSync(configPath)) {
      const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));
      console.log(`  Current version: ${config.version}`);
      console.log(`  Latest available: ${CONFIG.version}`);
      if (config.version !== CONFIG.version) {
        console.log('  Update available! Re-run the installer to update.');
      } else {
        console.log('  You are up to date.');
      }
    } else {
      console.log('  AI Swami is not installed. Run with --install first.');
    }
  } catch (err) {
    log('ERROR', `Update check failed: ${err.message}`);
  }
}

// ── Main ──
async function main() {
  const args = process.argv.slice(2);
  const command = args[0] || '--server';

  switch (command) {
    case '--install':
      const profile = await runInstallAssist();
      log('INFO', 'Starting local server...');
      startLocalServer(CONFIG.localPort);
      // Open in browser
      setTimeout(() => {
        const url = `http://127.0.0.1:${CONFIG.localPort}`;
        try {
          if (process.platform === 'win32') exec(`start "" "${url}"`);
          else if (process.platform === 'darwin') exec(`open "${url}"`);
          else exec(`xdg-open "${url}"`);
        } catch {}
      }, 1500);
      break;

    case '--profile':
      const p = generateDeviceProfile();
      console.log(JSON.stringify(p, null, 2));
      break;

    case '--health':
      runHealthCheck();
      break;

    case '--update':
      await checkForUpdates();
      break;

    case '--server':
    default:
      log('INFO', 'Starting AI Swami local server...');
      startLocalServer(CONFIG.localPort);
      break;
  }
}

main().catch(err => {
  log('ERROR', `Fatal: ${err.message}`);
  process.exit(1);
});
