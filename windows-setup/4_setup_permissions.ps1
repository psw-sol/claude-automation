# ============================================
# Claude CLI 권한 사전 설정 스크립트
# ============================================

param(
    [ValidateSet("full", "limited", "readonly")]
    [string]$PermissionMode = "full",
    
    [string]$WorkDir = "$env:USERPROFILE\workspace"
)

# 설정 파일 로드
. "$PSScriptRoot\config.ps1"

$claudeConfigDir = "$env:USERPROFILE\.claude"
$settingsPath = "$claudeConfigDir\settings.json"

# 디렉토리 생성
if (-not (Test-Path $claudeConfigDir)) {
    New-Item -ItemType Directory -Path $claudeConfigDir -Force | Out-Null
    Write-Host "Claude 설정 디렉토리 생성: $claudeConfigDir" -ForegroundColor Green
}

# 작업 디렉토리 생성
if (-not (Test-Path $WorkDir)) {
    New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null
    Write-Host "작업 디렉토리 생성: $WorkDir" -ForegroundColor Green
}

# 권한 모드별 설정
$settings = switch ($PermissionMode) {
    "full" {
        @{
            permissions = @{
                allow = @("View", "Edit", "Write", "Bash", "WebSearch", "WebFetch", "mcp__*")
                deny = @()
            }
            security = @{
                autoApprove = $true
            }
        }
    }
    "limited" {
        @{
            permissions = @{
                allow = @("View", "Edit", "Write")
                deny = @("Bash", "mcp__*")
            }
            security = @{
                autoApprove = $true
            }
        }
    }
    "readonly" {
        @{
            permissions = @{
                allow = @("View")
                deny = @("Edit", "Write", "Bash", "mcp__*")
            }
            security = @{
                autoApprove = $true
            }
        }
    }
}

# 설정 저장
$settings | ConvertTo-Json -Depth 10 | Set-Content -Path $settingsPath -Encoding UTF8

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "     Claude 권한 설정 완료                 " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  모드: $PermissionMode" -ForegroundColor Yellow
Write-Host "  설정 파일: $settingsPath" -ForegroundColor White
Write-Host "  작업 디렉토리: $WorkDir" -ForegroundColor White
Write-Host ""
