# ═══════════════════════════════════════════════════════════
#  CLAUDE CODE — PowerShell Install Script (Windows)
#  Integrated by AI Swami | Blueflame Enterprise
#  Creator: G.T. Burden
# ═══════════════════════════════════════════════════════════

Write-Host "🤖 Claude Code — AI Swami Integrated Installer" -ForegroundColor Cyan
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
Write-Host ""

# Check for Git (required on Windows)
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "⚠️  Git for Windows is required. Installing via winget..." -ForegroundColor Yellow
    winget install Git.Git --accept-package-agreements --accept-source-agreements
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
}

Write-Host "✅ Git: $(git --version)" -ForegroundColor Green

# Try native install first
Write-Host ""
Write-Host "📥 Installing Claude Code (native method)..." -ForegroundColor Cyan

try {
    Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression
    Write-Host "✅ Native install completed!" -ForegroundColor Green
} catch {
    Write-Host "⚠️  Native install failed. Trying winget..." -ForegroundColor Yellow
    try {
        winget install Anthropic.ClaudeCode --accept-package-agreements --accept-source-agreements
        Write-Host "✅ WinGet install completed!" -ForegroundColor Green
    } catch {
        Write-Host "❌ All install methods failed." -ForegroundColor Red
        Write-Host "   Please install manually:" -ForegroundColor White
        Write-Host "   CMD: curl -fsSL https://claude.ai/install.cmd -o install.cmd && install.cmd && del install.cmd" -ForegroundColor Gray
        Write-Host "   Or visit: https://code.claude.com" -ForegroundColor Gray
        exit 1
    }
}

# Refresh PATH
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

Write-Host ""
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Green
Write-Host "  🕉  AI SWAMI + CLAUDE CODE INTEGRATION" -ForegroundColor Cyan
Write-Host "  ─────────────────────────────────────────────" -ForegroundColor DarkGray
Write-Host "  Quick Start:" -ForegroundColor White
Write-Host "    cd your-project" -ForegroundColor Gray
Write-Host "    claude" -ForegroundColor Gray
Write-Host "" 
Write-Host "  AI Swami Project:" -ForegroundColor White
Write-Host "    cd ai-swami; claude" -ForegroundColor Gray
Write-Host ""
Write-Host "  Key Commands:" -ForegroundColor White
Write-Host "    claude `"fix the auth bug`"      # Direct task" -ForegroundColor Gray
Write-Host "    claude --remote `"task`"          # Remote session" -ForegroundColor Gray
Write-Host "    claude -p `"review changes`"     # Pipe mode" -ForegroundColor Gray
Write-Host ""
Write-Host "  Surfaces: Terminal, VS Code, Desktop, Web, JetBrains" -ForegroundColor White
Write-Host "  Docs: https://code.claude.com" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════" -ForegroundColor Green
