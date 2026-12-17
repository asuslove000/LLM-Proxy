<#
.SYNOPSIS
    Check OpenRouter daily quota, Groq rate-limit headers, and recent LiteLLM proxy 429 errors.
.EXAMPLE
    .\check-limits.ps1
    .\check-limits.ps1 -SkipGroq -SkipGemini
#>
param(
    [switch]$SkipGroq,
    [switch]$SkipGemini,
    [string]$GroqModel = "openai/gpt-oss-120b",
    [string]$GeminiModel = "gemini-3.5-flash-lite",
    [string]$LogWindow = "1h"
)

$ErrorActionPreference = "Stop"

# Load .env from script directory
$envPath = Join-Path $PSScriptRoot ".env"
$envMap = @{}
if (Test-Path $envPath) {
    Get-Content $envPath -Encoding UTF8 | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            $parts = $line.Split("=", 2)
            $envMap[$parts[0].Trim()] = $parts[1].Trim()
        }
    }
}

Write-Host "`n=== 1. OpenRouter Quota ===" -ForegroundColor Cyan
$orKey = $envMap["OPENROUTER_API_KEY"]
if (-not $orKey) {
    Write-Host "OPENROUTER_API_KEY not found in .env" -ForegroundColor Yellow
} else {
    try {
        $or = (Invoke-RestMethod -Uri "https://openrouter.ai/api/v1/key" -Headers @{ Authorization = "Bearer $orKey" }).data
        $daily = $or.free_model_daily_requests
        $tier = if ($or.is_free_tier) { "Free tier" } else { "Paid / Unlocked" }
        Write-Host ("Tier        : {0}" -f $tier)
        if ($daily) {
            $remColor = if ([int]$daily.remaining -le 5) { "Red" } elseif ([int]$daily.remaining -le 15) { "Yellow" } else { "Green" }
            Write-Host ("Daily Free  : used {0} / {1}  (remaining: " -f $daily.used, $daily.limit) -NoNewline
            Write-Host $daily.remaining -ForegroundColor $remColor -NoNewline
            Write-Host ")"
        }
        Write-Host ("Spend (USD) : `${0}" -f $or.usage)
    } catch {
        Write-Host ("Failed to query OpenRouter: {0}" -f $_.Exception.Message) -ForegroundColor Red
    }
}

Write-Host "`n=== 2. Groq Rate Limits ($GroqModel) ===" -ForegroundColor Cyan
$groqKey = $envMap["GROQ_API_KEY"]
if ($SkipGroq) {
    Write-Host "Skipped (-SkipGroq)" -ForegroundColor DarkGray
} elseif (-not $groqKey) {
    Write-Host "GROQ_API_KEY not found in .env" -ForegroundColor Yellow
} else {
    try {
        $body = @{
            model = $GroqModel
            messages = @(@{ role = "user"; content = "hi" })
            max_tokens = 1
        } | ConvertTo-Json -Compress

        $resp = Invoke-WebRequest -Method Post -Uri "https://api.groq.com/openai/v1/chat/completions" `
            -Headers @{ Authorization = "Bearer $groqKey" } `
            -ContentType "application/json" -Body $body -UseBasicParsing

        $h = $resp.Headers
        $reqRem   = $h["x-ratelimit-remaining-requests"]
        $reqLim   = $h["x-ratelimit-limit-requests"]
        $reqReset = $h["x-ratelimit-reset-requests"]
        $tokRem   = $h["x-ratelimit-remaining-tokens"]
        $tokLim   = $h["x-ratelimit-limit-tokens"]
        $tokReset = $h["x-ratelimit-reset-tokens"]

        Write-Host ("Requests    : {0} / {1} remaining (resets in {2})" -f $reqRem, $reqLim, $reqReset)
        Write-Host ("Tokens/min  : {0} / {1} remaining (resets in {2})" -f $tokRem, $tokLim, $tokReset)
    } catch {
        Write-Host ("Groq probe error: {0}" -f $_.Exception.Message) -ForegroundColor Red
    }
}

Write-Host "`n=== 3. Google Gemini ($GeminiModel) ===" -ForegroundColor Cyan
$geminiKey = $envMap["GEMINI_API_KEY"]
if ($SkipGemini) {
    Write-Host "Skipped (-SkipGemini)" -ForegroundColor DarkGray
} elseif (-not $geminiKey) {
    Write-Host "GEMINI_API_KEY not found in .env" -ForegroundColor Yellow
} else {
    try {
        $gBody = @{
            contents = @(@{ parts = @(@{ text = "hi" }) })
            generationConfig = @{ maxOutputTokens = 1 }
        } | ConvertTo-Json -Depth 4 -Compress
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $null = Invoke-RestMethod -Method Post -Uri "https://generativelanguage.googleapis.com/v1beta/models/${GeminiModel}:generateContent?key=$geminiKey" `
            -ContentType "application/json" -Body $gBody
        Write-Host ("Status      : Available (200 OK in {0}s)" -f $sw.Elapsed.TotalSeconds.ToString("0.0")) -ForegroundColor Green
        Write-Host "Quota note  : Google AI Studio does not expose remaining quota headers; check aistudio.google.com" -ForegroundColor DarkGray
    } catch {
        $msg = $_.Exception.Message
        if ($msg -match "429") {
            Write-Host "Status      : Rate limited (429)" -ForegroundColor Red
        } else {
            Write-Host ("Gemini probe error: {0}" -f $msg) -ForegroundColor Red
        }
    }
}

Write-Host "`n=== 4. LiteLLM Proxy ($LogWindow logs) ===" -ForegroundColor Cyan
try {
    $status = docker ps --filter "name=^litellm-proxy$" --format "{{.Status}}" 2>$null
    if (-not $status) {
        Write-Host "Container   : litellm-proxy is not running" -ForegroundColor Red
    } else {
        Write-Host ("Container   : {0}" -f $status)
        $prevPref = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        $logs = cmd /c "docker logs --since $LogWindow litellm-proxy 2>&1"
        $ErrorActionPreference = $prevPref
        $count429 = ($logs | Select-String -Pattern '" 429 |RateLimitError').Count
        $count200 = ($logs | Select-String -Pattern 'POST /v1/chat/completions.*" 200 ').Count
        Write-Host ("Completions : {0} succeeded (200), {1} rate-limited (429) in last {2}" -f $count200, $count429, $LogWindow)
    }
} catch {
    Write-Host ("Docker check failed: {0}" -f $_.Exception.Message) -ForegroundColor Red
}
Write-Host ""
