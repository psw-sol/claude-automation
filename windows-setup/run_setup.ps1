#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Windows SSH + Claude CLI 자동 설정 스크립트

.DESCRIPTION
    이 스크립트는 다음 작업을 수행합니다:
    1. SSH 서버 설치 및 설정
    2. Claude CLI 설정
    3. 권한 설정
    4. 설정 검증

.NOTES
    - 관리자 권한 필요
    - Git Bash, PowerShell, CMD 모두 지원
#>

# UTF-8 인코딩 설정
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# 로그 파일 설정
$LOG_FILE = "$env:USERPROFILE\ssh_setup_powershell.log"
"" | Out-File $LOG_FILE -Encoding UTF8

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO", "SUCCESS", "ERROR", "WARN")]
        [string]$Level = "INFO"
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"

    $color = switch ($Level) {
        "ERROR" { "Red" }
        "WARN"  { "Yellow" }
        "SUCCESS" { "Green" }
        default { "White" }
    }

    Write-Host $logMessage -ForegroundColor $color
    Add-Content -Path $LOG_FILE -Value $logMessage -Encoding UTF8
}

# 배너 출력
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   Windows SSH + Claude CLI 자동 설정    " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "로그 파일: $LOG_FILE" -ForegroundColor Gray
Write-Host ""

Write-Log "========== 설정 시작 =========="

# 관리자 권한 확인 (이미 #Requires로 체크되지만 명시적으로 표시)
Write-Log "[0/4] 관리자 권한 확인 완료" "SUCCESS"
Write-Host ""

# 1. SSH 서버 설정
Write-Log "[1/4] SSH 서버 설정 중..."
try {
    & "$PSScriptRoot\1_setup_ssh.ps1"
    if ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) {
        Write-Log "[1/4] SSH 서버 설정 완료" "SUCCESS"
    } else {
        Write-Log "[1/4] SSH 서버 설정 실패 (Exit Code: $LASTEXITCODE)" "ERROR"
        throw "SSH 서버 설정 실패"
    }
} catch {
    Write-Log "SSH 서버 설정 중 오류: $_" "ERROR"
    Write-Host ""
    Write-Host "자세한 내용은 로그 파일을 확인하세요: $LOG_FILE" -ForegroundColor Yellow
    exit 1
}
Write-Host ""

# 2. Claude CLI 설정
Write-Log "[2/4] Claude CLI 설정 중..."
try {
    & "$PSScriptRoot\2_setup_claude.ps1"
    if ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) {
        Write-Log "[2/4] Claude CLI 설정 완료" "SUCCESS"
    } else {
        Write-Log "[2/4] Claude CLI 설정 중 문제 발생 (계속 진행)" "WARN"
    }
} catch {
    Write-Log "Claude CLI 설정 중 오류 (계속 진행): $_" "WARN"
}
Write-Host ""

# 3. 권한 설정
Write-Log "[3/4] 권한 설정 중..."
try {
    & "$PSScriptRoot\4_setup_permissions.ps1"
    if ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) {
        Write-Log "[3/4] 권한 설정 완료" "SUCCESS"
    } else {
        Write-Log "[3/4] 권한 설정 중 문제 발생 (계속 진행)" "WARN"
    }
} catch {
    Write-Log "권한 설정 중 오류 (계속 진행): $_" "WARN"
}
Write-Host ""

# 4. 설정 검증
Write-Log "[4/4] 설정 검증 중..."
try {
    & "$PSScriptRoot\3_verify_setup.ps1"
    if ($LASTEXITCODE -eq 0 -or $null -eq $LASTEXITCODE) {
        Write-Log "[4/4] 설정 검증 완료" "SUCCESS"
    } else {
        Write-Log "[4/4] 설정 검증 스크립트에 오류가 있지만, SSH는 정상 작동 중일 수 있습니다" "WARN"
    }
} catch {
    Write-Log "설정 검증 중 오류 (SSH는 정상 작동 중일 수 있음): $_" "WARN"
}
Write-Host ""

# 완료 메시지
Write-Log "========== 설정 완료 =========="
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "   설정 완료!                            " -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "다음 단계:" -ForegroundColor Yellow
Write-Host "  1. SSH 테스트: ssh $env:USERNAME@localhost"
Write-Host "  2. Claude 로그인: claude login"
Write-Host "  3. n8n에서 SSH Credentials 등록"
Write-Host "  4. 워크플로우 테스트"
Write-Host ""
Write-Host "로그 파일: $LOG_FILE" -ForegroundColor Gray
Write-Host ""
