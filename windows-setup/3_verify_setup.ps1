# ============================================
# 설정 검증 스크립트
# ============================================

# 설정 파일 로드
. "$PSScriptRoot\config.ps1"

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $color = switch ($Level) {
        "ERROR" { "Red" }
        "WARN"  { "Yellow" }
        "SUCCESS" { "Green" }
        "CHECK" { "Cyan" }
        default { "White" }
    }
    Write-Host "[$Level] $Message" -ForegroundColor $color
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "         설정 검증 시작                    " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$allPassed = $true

# 1. SSH 서비스 확인
Write-Log "SSH 서비스 상태 확인..." "CHECK"
$sshdService = Get-Service sshd -ErrorAction SilentlyContinue
if ($sshdService -and $sshdService.Status -eq "Running") {
    Write-Log "SSH 서비스: 실행 중" "SUCCESS"
} else {
    Write-Log "SSH 서비스: 중지됨 또는 없음" "ERROR"
    $allPassed = $false
}

# 2. SSH 포트 리스닝 확인
Write-Log "SSH 포트 확인..." "CHECK"
$sshPort = Get-NetTCPConnection -LocalPort $SSH_PORT -State Listen -ErrorAction SilentlyContinue
if ($sshPort) {
    Write-Log "SSH 포트 ${SSH_PORT}: 리스닝 중" "SUCCESS"
} else {
    Write-Log "SSH 포트 ${SSH_PORT}: 리스닝 안 됨" "ERROR"
    $allPassed = $false
}

# 3. 방화벽 규칙 확인
Write-Log "방화벽 규칙 확인..." "CHECK"
$fwRule = Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue
if ($fwRule -and $fwRule.Enabled -eq $true) {
    Write-Log "방화벽 규칙: 활성화됨" "SUCCESS"
} else {
    Write-Log "방화벽 규칙: 비활성화 또는 없음" "ERROR"
    $allPassed = $false
}

# 4. Claude CLI 확인
Write-Log "Claude CLI 확인..." "CHECK"
$claudeCmd = Get-Command claude -ErrorAction SilentlyContinue
if ($claudeCmd) {
    $version = & claude --version 2>&1
    Write-Log "Claude CLI: $version" "SUCCESS"
} else {
    Write-Log "Claude CLI: 설치 안 됨" "ERROR"
    $allPassed = $false
}

# 5. 네트워크 정보 출력
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "         네트워크 정보                     " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

$networkAdapters = Get-NetIPAddress -AddressFamily IPv4 | 
    Where-Object { $_.InterfaceAlias -notlike "*Loopback*" -and $_.IPAddress -notlike "169.*" }

foreach ($adapter in $networkAdapters) {
    Write-Host ""
    Write-Host "인터페이스: $($adapter.InterfaceAlias)" -ForegroundColor Yellow
    Write-Host "IP 주소: $($adapter.IPAddress)" -ForegroundColor White
}

# 6. n8n 설정 정보 출력
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "         n8n 설정 정보                     " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$primaryIP = ($networkAdapters | Select-Object -First 1).IPAddress
$currentUser = $env:USERNAME
$computerName = $env:COMPUTERNAME

Write-Host "n8n SSH Credentials 설정값:" -ForegroundColor Yellow
Write-Host "  Host: $primaryIP"
Write-Host "  Port: $SSH_PORT"
Write-Host "  Username: $currentUser"
Write-Host "  Authentication: Password 또는 Private Key"
Write-Host ""
Write-Host "SSH 테스트 명령어:" -ForegroundColor Yellow
Write-Host "  ssh $currentUser@$primaryIP -p $SSH_PORT"
Write-Host ""
Write-Host "Claude 테스트 명령어 (SSH 접속 후):" -ForegroundColor Yellow
Write-Host "  claude -p `"Hello, Claude!`""
Write-Host ""

# 7. 최종 결과
Write-Host "============================================" -ForegroundColor Cyan
if ($allPassed) {
    Write-Host "         모든 검증 통과!                   " -ForegroundColor Green
} else {
    Write-Host "         일부 검증 실패                    " -ForegroundColor Red
    Write-Host "         위의 오류를 확인하세요            " -ForegroundColor Red
}
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# JSON으로 저장
$result = @{
    computerName = $computerName
    ipAddress = $primaryIP
    sshPort = $SSH_PORT
    username = $currentUser
    sshRunning = ($sshdService.Status -eq "Running")
    claudeInstalled = ($null -ne $claudeCmd)
    allPassed = $allPassed
    timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
}

$jsonPath = "$env:USERPROFILE\n8n_ssh_config.json"
$result | ConvertTo-Json | Set-Content -Path $jsonPath
Write-Host "설정 정보 저장: $jsonPath" -ForegroundColor Gray
