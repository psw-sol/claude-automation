#Requires -RunAsAdministrator
# ============================================
# SSH 서버 설치 및 설정 스크립트
# 관리자 권한으로 실행 필요
# ============================================

# 설정 파일 로드
. "$PSScriptRoot\config.ps1"

# 로그 함수
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    Write-Host $logMessage -ForegroundColor $(
        switch ($Level) {
            "ERROR" { "Red" }
            "WARN"  { "Yellow" }
            "SUCCESS" { "Green" }
            default { "White" }
        }
    )
    Add-Content -Path $LOG_FILE -Value $logMessage
}

Write-Log "========== SSH 서버 설정 시작 =========="

# 1. OpenSSH Server 설치 상태 확인
Write-Log "OpenSSH Server 설치 상태 확인 중..."
$sshCapability = Get-WindowsCapability -Online | Where-Object Name -like 'OpenSSH.Server*'

if ($sshCapability.State -eq "Installed") {
    Write-Log "OpenSSH Server가 이미 설치되어 있습니다." "SUCCESS"
} else {
    Write-Log "OpenSSH Server 설치 중..."
    try {
        Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
        Write-Log "OpenSSH Server 설치 완료" "SUCCESS"
    } catch {
        Write-Log "OpenSSH Server 설치 실패: $_" "ERROR"
        exit 1
    }
}

# 2. SSH 서비스 설정
Write-Log "SSH 서비스 설정 중..."
try {
    Start-Service sshd -ErrorAction SilentlyContinue
    Set-Service -Name sshd -StartupType 'Automatic'
    Set-Service -Name ssh-agent -StartupType 'Automatic'
    Start-Service ssh-agent -ErrorAction SilentlyContinue
    Write-Log "SSH 서비스 설정 완료" "SUCCESS"
} catch {
    Write-Log "SSH 서비스 설정 실패: $_" "ERROR"
    exit 1
}

# 3. 방화벽 규칙 설정 (모든 네트워크 프로필)
Write-Log "방화벽 규칙 설정 중..."
try {
    $existingRule = Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue

    if ($existingRule) {
        Write-Log "기존 SSH 방화벽 규칙 발견, 업데이트 중..."
        Set-NetFirewallRule -Name "OpenSSH-Server-In-TCP" `
            -Enabled True `
            -Profile Any `
            -RemoteAddress Any
        Write-Log "방화벽 규칙을 모든 네트워크 프로필에서 활성화" "SUCCESS"
    } else {
        Write-Log "SSH 방화벽 규칙 생성 중..."
        New-NetFirewallRule -Name "OpenSSH-Server-In-TCP" `
            -DisplayName "OpenSSH Server (sshd)" `
            -Enabled True `
            -Direction Inbound `
            -Protocol TCP `
            -Action Allow `
            -LocalPort $SSH_PORT `
            -Profile Any `
            -RemoteAddress Any
        Write-Log "방화벽 규칙 생성 완료 (모든 프로필 허용)" "SUCCESS"
    }

    # 네트워크 프로필 확인
    Write-Log "현재 네트워크 프로필 확인 중..."
    $profiles = Get-NetConnectionProfile
    foreach ($profile in $profiles) {
        Write-Log "- $($profile.Name): $($profile.NetworkCategory)" "INFO"
        if ($profile.NetworkCategory -eq "Public") {
            Write-Log "경고: 공용 네트워크 감지됨. 원격 접속이 제한될 수 있습니다." "WARN"
            Write-Log "신뢰할 수 있는 네트워크라면 '개인' 네트워크로 변경을 권장합니다." "WARN"
        }
    }

    Write-Log "방화벽 규칙 설정 완료" "SUCCESS"
} catch {
    Write-Log "방화벽 설정 실패: $_" "ERROR"
    exit 1
}

# 4. 기본 셸을 PowerShell로 설정 (UTF-8 인코딩 지원)
Write-Log "기본 셸을 PowerShell로 설정 중..."
try {
    New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" -Name DefaultShell `
        -Value "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" `
        -PropertyType String -Force | Out-Null
  Write-Log "기본 셸 PowerShell 설정 완료" "SUCCESS"
} catch {
  Write-Log "기본 셸 설정 실패: $_" "WARN"
}

# 5. SSH 설정 파일 구성
Write-Log "SSH 설정 파일 구성 중..."
$sshdConfigPath = "$env:ProgramData\ssh\sshd_config"

try {
    if (Test-Path $sshdConfigPath) {
        Copy-Item $sshdConfigPath "$sshdConfigPath.backup.$(Get-Date -Format 'yyyyMMddHHmmss')"
    }

    $sshdConfig = @"
# SSH Server Configuration for Claude CLI Integration
Port $SSH_PORT
AddressFamily any
ListenAddress 0.0.0.0

# Authentication
PubkeyAuthentication yes
PasswordAuthentication yes

# Logging
SyslogFacility LOCAL0
LogLevel INFO

# Session settings
MaxSessions 10
ClientAliveInterval 60
ClientAliveCountMax 3

# Subsystem
Subsystem sftp sftp-server.exe

# Match block for administrators
Match Group administrators
    AuthorizedKeysFile __PROGRAMDATA__/ssh/administrators_authorized_keys
    PasswordAuthentication yes
"@

    Set-Content -Path $sshdConfigPath -Value $sshdConfig -Force
    Write-Log "SSH 설정 파일 구성 완료" "SUCCESS"
    
    Restart-Service sshd
    Write-Log "SSH 서비스 재시작 완료" "SUCCESS"
} catch {
    Write-Log "SSH 설정 파일 구성 실패: $_" "ERROR"
    exit 1
}

# 6. 사용자 SSH 디렉토리 생성
$userSshDir = "$env:USERPROFILE\.ssh"
if (-not (Test-Path $userSshDir)) {
    New-Item -ItemType Directory -Path $userSshDir -Force | Out-Null
    Write-Log ".ssh 디렉토리 생성 완료" "SUCCESS"
}

# 결과 출력
Write-Log "========== SSH 서버 설정 완료 =========="
Write-Log "SSH 포트: $SSH_PORT"
Write-Log "서비스 상태: $((Get-Service sshd).Status)"

$localIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { 
    $_.InterfaceAlias -notlike "*Loopback*" -and $_.PrefixOrigin -ne "WellKnown" 
} | Select-Object -First 1).IPAddress

Write-Log "로컬 IP: $localIP"
Write-Log "SSH 접속 테스트: ssh $SSH_USER@$localIP"

# 7. n8n 자동화용 SSH 공개 키 등록
Write-Log "n8n 자동화용 SSH 공개 키 설정 중..."
$authorizedKeysPath = "C:\ProgramData\ssh\administrators_authorized_keys"
$n8nPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJVqcKeqEM8PgqSAN1ejP66x6VbjBg/b2RTIxY4Iwigu n8n-automation"

try {
  # 파일이 없으면 생성
  if (-not (Test-Path $authorizedKeysPath)) {
      New-Item -ItemType File -Path $authorizedKeysPath -Force | Out-Null
  }

  # 이미 등록되어 있는지 확인
  $existingKeys = Get-Content $authorizedKeysPath -ErrorAction SilentlyContinue
  if ($existingKeys -contains $n8nPublicKey) {
      Write-Log "n8n 공개 키가 이미 등록되어 있습니다." "SUCCESS"
  } else {
      Add-Content -Path $authorizedKeysPath -Value $n8nPublicKey
      Write-Log "n8n 공개 키 등록 완료" "SUCCESS"
  }

  # 권한 설정 (SYSTEM과 Administrators만 접근 가능)
  icacls $authorizedKeysPath /inheritance:r /grant "SYSTEM:F" /grant "Administrators:F" | Out-Null
  Write-Log "공개 키 파일 권한 설정 완료" "SUCCESS"
} catch {
  Write-Log "공개 키 설정 실패: $_" "WARN"
}