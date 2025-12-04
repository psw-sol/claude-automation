#Requires -RunAsAdministrator
<#
.SYNOPSIS
    SSH 서버 원격 접속 문제 종합 진단 스크립트

.DESCRIPTION
    SSH 서버의 상태를 종합적으로 진단하고 원격 접속 문제를 해결합니다.

.NOTES
    - 관리자 권한 필요
    - SSH 서버가 설치된 PC에서 실행
#>

# UTF-8 인코딩 설정
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# 색상 함수
function Write-Status {
    param(
        [string]$Message,
        [ValidateSet("OK", "FAIL", "WARN", "INFO")]
        [string]$Status = "INFO"
    )

    $color = switch ($Status) {
        "OK"   { "Green" }
        "FAIL" { "Red" }
        "WARN" { "Yellow" }
        "INFO" { "Cyan" }
    }

    $symbol = switch ($Status) {
        "OK"   { "✓" }
        "FAIL" { "✗" }
        "WARN" { "⚠" }
        "INFO" { "ℹ" }
    }

    Write-Host "[$symbol] $Message" -ForegroundColor $color
}

# 배너
Clear-Host
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   SSH 서버 원격 접속 진단 도구          " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

$issues = @()
$recommendations = @()

# 1. SSH 서비스 상태
Write-Host "[1/7] SSH 서비스 상태 확인..." -ForegroundColor Yellow
Write-Host ""

$sshdService = Get-Service sshd -ErrorAction SilentlyContinue
if ($sshdService) {
    if ($sshdService.Status -eq "Running") {
        Write-Status "SSH 서비스 실행 중" "OK"
        Write-Host "  - Status: $($sshdService.Status)" -ForegroundColor Gray
        Write-Host "  - StartType: $($sshdService.StartType)" -ForegroundColor Gray
    } else {
        Write-Status "SSH 서비스가 중지되어 있습니다" "FAIL"
        $issues += "SSH 서비스 중지"
        $recommendations += "명령어: Start-Service sshd"
    }
} else {
    Write-Status "SSH 서버가 설치되지 않았습니다" "FAIL"
    $issues += "SSH 서버 미설치"
    $recommendations += "run_setup.ps1 스크립트를 실행하세요"
}

Write-Host ""

# 2. 포트 리스닝 확인
Write-Host "[2/7] SSH 포트 22 리스닝 확인..." -ForegroundColor Yellow
Write-Host ""

$listening = Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue
if ($listening) {
    Write-Status "포트 22 리스닝 중" "OK"
    Write-Host "  - LocalAddress: $($listening.LocalAddress):$($listening.LocalPort)" -ForegroundColor Gray
} else {
    Write-Status "포트 22가 리스닝되지 않습니다" "FAIL"
    $issues += "포트 22 미리스닝"
    $recommendations += "SSH 서비스를 재시작하세요: Restart-Service sshd"
}

Write-Host ""

# 3. 방화벽 규칙 확인
Write-Host "[3/7] 방화벽 규칙 확인..." -ForegroundColor Yellow
Write-Host ""

$fwRule = Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue
if ($fwRule) {
    if ($fwRule.Enabled -eq $true) {
        Write-Status "방화벽 규칙 활성화됨" "OK"

        # 프로필 확인
        $ruleProfile = (Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" | Get-NetFirewallProfile).Name
        Write-Host "  - Profile: $ruleProfile" -ForegroundColor Gray

        # RemoteAddress 확인
        $addressFilter = Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" | Get-NetFirewallAddressFilter
        Write-Host "  - RemoteAddress: $($addressFilter.RemoteAddress)" -ForegroundColor Gray

        if ($ruleProfile -notcontains "Public") {
            Write-Status "공용 네트워크 프로필에서 비활성화됨" "WARN"
            $issues += "공용 네트워크에서 방화벽 차단"
            $recommendations += "명령어: Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -Profile Any"
        }
    } else {
        Write-Status "방화벽 규칙이 비활성화되어 있습니다" "FAIL"
        $issues += "방화벽 규칙 비활성화"
        $recommendations += "명령어: Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -Enabled True -Profile Any"
    }
} else {
    Write-Status "방화벽 규칙이 없습니다" "FAIL"
    $issues += "방화벽 규칙 없음"
    $recommendations += "run_setup.ps1 스크립트를 다시 실행하세요"
}

Write-Host ""

# 4. 네트워크 프로필 확인
Write-Host "[4/7] 네트워크 프로필 확인..." -ForegroundColor Yellow
Write-Host ""

$profiles = Get-NetConnectionProfile
$hasPublic = $false

foreach ($profile in $profiles) {
    $category = $profile.NetworkCategory
    $color = switch ($category) {
        "Private" { "Green" }
        "DomainAuthenticated" { "Green" }
        "Public" { "Yellow" }
        default { "Gray" }
    }

    Write-Host "  - $($profile.Name): $category" -ForegroundColor $color

    if ($category -eq "Public") {
        $hasPublic = $true
    }
}

if ($hasPublic) {
    Write-Status "공용 네트워크 감지됨" "WARN"
    Write-Host "  → 공용 네트워크는 방화벽이 더 엄격합니다" -ForegroundColor Yellow
    $recommendations += "신뢰할 수 있는 네트워크라면 '개인' 네트워크로 변경하세요"
    $recommendations += "설정 → 네트워크 및 인터넷 → Wi-Fi/이더넷 → 네트워크 프로필"
} else {
    Write-Status "네트워크 프로필 정상" "OK"
}

Write-Host ""

# 5. IP 주소 확인
Write-Host "[5/7] 네트워크 인터페이스 및 IP 주소..." -ForegroundColor Yellow
Write-Host ""

$adapters = Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.InterfaceAlias -notlike '*Loopback*' -and $_.IPAddress -notlike '169.*' } |
    Sort-Object -Property InterfaceIndex

if ($adapters.Count -gt 0) {
    Write-Status "네트워크 인터페이스 발견: $($adapters.Count)개" "OK"
    Write-Host ""

    foreach ($adapter in $adapters) {
        Write-Host "  인터페이스: $($adapter.InterfaceAlias)" -ForegroundColor Cyan
        Write-Host "    IP 주소: $($adapter.IPAddress)" -ForegroundColor White
        Write-Host "    서브넷: $($adapter.PrefixLength)" -ForegroundColor Gray
        Write-Host ""
    }

    Write-Host "원격 PC에서 다음 명령어로 연결 시도:" -ForegroundColor Yellow
    foreach ($adapter in $adapters) {
        Write-Host "  ssh $env:USERNAME@$($adapter.IPAddress)" -ForegroundColor Green
    }
} else {
    Write-Status "사용 가능한 네트워크 인터페이스 없음" "FAIL"
    $issues += "네트워크 연결 없음"
}

Write-Host ""

# 6. SSH 설정 파일 확인
Write-Host "[6/7] SSH 설정 파일 확인..." -ForegroundColor Yellow
Write-Host ""

$sshdConfigPath = "$env:ProgramData\ssh\sshd_config"
if (Test-Path $sshdConfigPath) {
    Write-Status "SSH 설정 파일 존재" "OK"

    $config = Get-Content $sshdConfigPath

    # Port 확인
    $portLine = $config | Where-Object { $_ -match "^Port\s+(\d+)" }
    if ($portLine) {
        $port = $matches[1]
        Write-Host "  - Port: $port" -ForegroundColor Gray
        if ($port -ne "22") {
            Write-Status "비표준 포트 사용 중: $port" "WARN"
            $recommendations += "원격 PC에서 연결 시 포트 지정 필요: ssh user@ip -p $port"
        }
    }

    # PasswordAuthentication 확인
    $passwordAuth = $config | Where-Object { $_ -match "^PasswordAuthentication\s+(\w+)" }
    if ($passwordAuth) {
        $enabled = $matches[1]
        Write-Host "  - PasswordAuthentication: $enabled" -ForegroundColor Gray
        if ($enabled -eq "no") {
            Write-Status "비밀번호 인증 비활성화됨" "WARN"
            $recommendations += "공개키 인증만 사용 가능합니다"
        }
    }

    # ListenAddress 확인
    $listenAddr = $config | Where-Object { $_ -match "^ListenAddress\s+(.+)" }
    if ($listenAddr) {
        $addr = $matches[1]
        Write-Host "  - ListenAddress: $addr" -ForegroundColor Gray
        if ($addr -ne "0.0.0.0") {
            Write-Status "특정 IP에서만 리스닝 중" "WARN"
            $recommendations += "모든 인터페이스에서 리스닝하려면: ListenAddress 0.0.0.0"
        }
    }
} else {
    Write-Status "SSH 설정 파일 없음" "FAIL"
    $issues += "SSH 설정 파일 없음"
    $recommendations += "run_setup.ps1 스크립트를 다시 실행하세요"
}

Write-Host ""

# 7. 원격 접속 테스트 가이드
Write-Host "[7/7] 원격 접속 테스트 가이드..." -ForegroundColor Yellow
Write-Host ""

Write-Status "원격 PC에서 다음 단계로 테스트하세요" "INFO"
Write-Host ""

$primaryIP = ($adapters | Select-Object -First 1).IPAddress

Write-Host "1단계: 핑 테스트" -ForegroundColor Cyan
Write-Host "  ping $primaryIP" -ForegroundColor White
Write-Host ""

Write-Host "2단계: 포트 연결 테스트" -ForegroundColor Cyan
Write-Host "  Test-NetConnection -ComputerName $primaryIP -Port 22" -ForegroundColor White
Write-Host ""

Write-Host "3단계: SSH 연결" -ForegroundColor Cyan
Write-Host "  ssh $env:USERNAME@$primaryIP" -ForegroundColor White
Write-Host ""

# 요약 및 권장사항
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "              진단 결과 요약                " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

if ($issues.Count -eq 0) {
    Write-Host "✓ 모든 항목 정상!" -ForegroundColor Green
    Write-Host ""
    Write-Host "원격 PC에서 연결이 안 된다면:" -ForegroundColor Yellow
    Write-Host "1. 원격 PC와 이 PC가 같은 네트워크에 있는지 확인" -ForegroundColor White
    Write-Host "2. 라우터/스위치 방화벽 설정 확인" -ForegroundColor White
    Write-Host "3. 안티바이러스/보안 소프트웨어 확인" -ForegroundColor White
} else {
    Write-Host "발견된 문제:" -ForegroundColor Red
    foreach ($issue in $issues) {
        Write-Host "  ✗ $issue" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "권장 조치:" -ForegroundColor Yellow
    $i = 1
    foreach ($rec in $recommendations) {
        Write-Host "  $i. $rec" -ForegroundColor White
        $i++
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# JSON 저장
$diagnosticResult = @{
    timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    computerName = $env:COMPUTERNAME
    username = $env:USERNAME
    sshRunning = ($sshdService.Status -eq "Running")
    portListening = ($null -ne $listening)
    firewallEnabled = ($fwRule.Enabled -eq $true)
    ipAddresses = @($adapters | ForEach-Object { $_.IPAddress })
    issues = $issues
    recommendations = $recommendations
    allPassed = ($issues.Count -eq 0)
}

$jsonPath = "$env:USERPROFILE\ssh_diagnostic_result.json"
$diagnosticResult | ConvertTo-Json -Depth 3 | Set-Content -Path $jsonPath -Encoding UTF8

Write-Host "진단 결과 저장: $jsonPath" -ForegroundColor Gray
Write-Host ""
