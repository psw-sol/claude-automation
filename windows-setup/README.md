# Windows SSH + Claude CLI 자동 설정

Windows 환경에서 SSH 서버와 Claude CLI를 자동으로 설치 및 설정하는 스크립트 모음입니다.

## 📋 개요

이 프로젝트는 n8n 자동화 워크플로우에서 Claude Code를 원격으로 실행하기 위해 필요한 Windows 환경 설정을 자동화합니다.

### 설치되는 구성 요소

1. **OpenSSH Server** - Windows SSH 서버 활성화 및 구성
2. **Claude CLI** - Claude Code 명령줄 도구 설정
3. **방화벽 규칙** - SSH 포트 22 접근 허용
4. **권한 설정** - Claude CLI 작업 디렉토리 및 세션 관리

---

## 🚀 빠른 시작

### 사전 요구사항

- **Windows 10 1809 이상** 또는 **Windows 11**
- **관리자 권한** 필수
- **인터넷 연결** (OpenSSH Server 다운로드)

### 설치 방법

#### 방법 1: PowerShell 스크립트 (권장) ⭐

**PowerShell을 관리자 권한으로 실행:**

```powershell
# 디렉토리 이동
cd C:\test\slack-claude-automation\windows-setup

# 스크립트 실행
.\run_setup.ps1
```

**Git Bash에서 실행:**

```bash
cd /c/test/slack-claude-automation/windows-setup
powershell -ExecutionPolicy Bypass -File "./run_setup.ps1"
```

#### 방법 2: Batch 파일

**CMD 또는 PowerShell에서:**

```cmd
cd C:\test\slack-claude-automation\windows-setup
run_setup.bat
```

**또는 Windows 탐색기에서:**
- `run_setup.bat` 우클릭 → **"관리자 권한으로 실행"**

---

## 📂 파일 구조

```
windows-setup/
├── run_setup.ps1              # 메인 설치 스크립트 (PowerShell)
├── run_setup.bat              # 메인 설치 스크립트 (Batch)
├── diagnose_ssh.ps1          # SSH 원격 접속 진단 도구
├── config.ps1                 # 설정 파일
├── 1_setup_ssh.ps1           # SSH 서버 설치/설정
├── 2_setup_claude.ps1        # Claude CLI 설정
├── 3_verify_setup.ps1        # 설정 검증
├── 4_setup_permissions.ps1   # 권한 설정
└── README.md                 # 이 파일
```

---

## 🔧 설정 단계

### 1. SSH 서버 설치 (`1_setup_ssh.ps1`)

- OpenSSH Server Windows 기능 설치
- SSH 서비스 자동 시작 설정
- 포트 22 방화벽 규칙 생성
- SSH 설정 파일 구성 (`C:\ProgramData\ssh\sshd_config`)

**소요 시간**: 약 5-10분 (네트워크 속도에 따라 다름)

### 2. Claude CLI 설정 (`2_setup_claude.ps1`)

- Claude CLI 설치 확인
- 세션 디렉토리 생성 (`~\.claude\sessions`)
- 작업 디렉토리 생성 (`~\workspace`)
- 래퍼 스크립트 생성

**소요 시간**: 약 10-20초

### 3. 권한 설정 (`4_setup_permissions.ps1`)

- Claude CLI 작업 디렉토리 권한 설정
- 설정 파일 생성 (`~\.claude\settings.json`)

**소요 시간**: 약 5초

### 4. 설정 검증 (`3_verify_setup.ps1`)

- SSH 서비스 상태 확인
- 포트 22 리스닝 확인
- Claude CLI 설치 확인
- n8n 설정 정보 JSON 생성

**소요 시간**: 약 5초

---

## 📊 설치 결과

### 생성되는 파일

1. **로그 파일**
   - `%USERPROFILE%\ssh_setup_powershell.log` - PowerShell 실행 로그
   - `%USERPROFILE%\ssh_setup_batch.log` - Batch 실행 로그
   - `%USERPROFILE%\ssh_claude_setup.log` - 개별 스크립트 로그

2. **설정 파일**
   - `%USERPROFILE%\n8n_ssh_config.json` - n8n 연동 정보
   - `%USERPROFILE%\.claude\settings.json` - Claude 설정
   - `C:\ProgramData\ssh\sshd_config` - SSH 서버 설정

3. **디렉토리**
   - `%USERPROFILE%\.ssh` - SSH 사용자 키
   - `%USERPROFILE%\.claude\sessions` - Claude 세션
   - `%USERPROFILE%\workspace` - Claude 작업 공간

### 서비스 상태

```powershell
# SSH 서비스 확인
Get-Service sshd

# 출력:
# Status   Name               DisplayName
# ------   ----               -----------
# Running  sshd               OpenSSH SSH Server
```

### 네트워크 정보

설치 완료 후 `n8n_ssh_config.json`에서 확인:

```json
{
  "computerName": "YOUR-PC",
  "ipAddress": "192.168.x.x",
  "sshPort": 22,
  "username": "your-username",
  "sshRunning": true,
  "claudeInstalled": true,
  "allPassed": true
}
```

---

## 🧪 테스트

### SSH 연결 테스트

**로컬 테스트:**

```bash
ssh your-username@localhost
# 또는
ssh your-username@127.0.0.1
```

**네트워크 테스트:**

```bash
ssh your-username@192.168.x.x
```

### Claude CLI 테스트

**SSH 접속 후:**

```bash
# Claude 버전 확인
claude --version

# Claude 테스트 실행
claude -p "Hello, Claude!"
```

---

## 🔗 n8n 통합

### SSH Credentials 설정

n8n에서 Credentials 추가:

```yaml
Credential Type: SSH
Name: Windows Claude Server

Host: 192.168.x.x  # n8n_ssh_config.json의 ipAddress
Port: 22
Username: your-username  # n8n_ssh_config.json의 username
Authentication: Password 또는 Private Key
```

### Execute Command 노드 예시

**워크플로우 노드:**

```json
{
  "name": "Execute Claude Command",
  "type": "n8n-nodes-base.ssh",
  "credentials": "Windows Claude Server",
  "parameters": {
    "command": "claude -p \"{{ $json.prompt }}\""
  }
}
```

---

## ⚙️ 설정 커스터마이징

### `config.ps1` 파일 수정

```powershell
# SSH 설정
$SSH_PORT = 22                    # SSH 포트 변경
$ALLOWED_IPS = @("192.168.1.0/24") # 허용 IP 대역

# Claude 디렉토리
$CLAUDE_SESSION_DIR = "$env:USERPROFILE\.claude\sessions"
$WORK_DIR = "$env:USERPROFILE\workspace"

# 권한 모드
$PERMISSION_MODE = "full"  # full, limited, readonly
```

수정 후 다시 실행:

```powershell
.\run_setup.ps1
```

---

## 🔍 원격 접속 진단 도구

### SSH 원격 접속이 안 될 때

다른 PC에서 SSH 연결이 안 되면 **진단 스크립트**를 실행하세요:

```powershell
# SSH 서버가 설치된 PC에서 실행
.\diagnose_ssh.ps1
```

### 진단 항목

진단 스크립트는 다음 항목을 자동으로 확인합니다:

1. **SSH 서비스 상태** - 실행 중인지 확인
2. **포트 22 리스닝** - SSH 포트가 열려있는지 확인
3. **방화벽 규칙** - 모든 네트워크 프로필에서 허용되는지 확인
4. **네트워크 프로필** - 공용/개인 네트워크 설정 확인
5. **IP 주소 정보** - 연결할 IP 주소 표시
6. **SSH 설정 파일** - 올바른 설정인지 확인
7. **연결 테스트 가이드** - 원격 PC에서 실행할 명령어 제공

### 출력 예시

```
[✓] SSH 서비스 실행 중
[✓] 포트 22 리스닝 중
[✓] 방화벽 규칙 활성화됨
[⚠] 공용 네트워크 감지됨
[✓] 네트워크 인터페이스 발견: 2개

원격 PC에서 다음 명령어로 연결:
  ssh parks@192.168.0.4
```

### 진단 결과 저장

진단 결과는 JSON 파일로 저장됩니다:

```powershell
# 저장 위치
%USERPROFILE%\ssh_diagnostic_result.json
```

---

## 🚨 원격 접속 문제 해결

### Connection timed out 오류

**증상:**
```bash
ssh user@192.168.0.x -p 22
ssh: connect to host 192.168.0.x port 22: Connection timed out
```

**원인 및 해결:**

#### 1. 방화벽이 공용 네트워크에서 차단 (가장 흔함)

**진단:**
```powershell
Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" | Format-List
Get-NetConnectionProfile
```

**해결:**
```powershell
# 모든 네트워크 프로필에서 SSH 허용
Set-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -Enabled True -Profile Any

# SSH 서비스 재시작
Restart-Service sshd
```

#### 2. 네트워크가 "공용"으로 설정됨

**진단:**
```powershell
Get-NetConnectionProfile
# NetworkCategory가 "Public"인지 확인
```

**해결:**
```powershell
# 신뢰할 수 있는 네트워크라면 "개인"으로 변경
Get-NetConnectionProfile | Select-Object InterfaceIndex, Name, NetworkCategory
Set-NetConnectionProfile -InterfaceIndex <번호> -NetworkCategory Private
```

또는 Windows 설정에서:
1. 설정 → 네트워크 및 인터넷
2. Wi-Fi 또는 이더넷 클릭
3. 연결 속성 → 네트워크 프로필을 "개인"으로 변경

#### 3. SSH 서비스가 중지됨

**진단:**
```powershell
Get-Service sshd
```

**해결:**
```powershell
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic
```

#### 4. 잘못된 IP 주소 사용

**진단:**
```powershell
# SSH 서버 PC에서 실행
ipconfig | findstr "IPv4"

# 또는
Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object {$_.InterfaceAlias -notlike '*Loopback*'} |
    Format-Table IPAddress, InterfaceAlias
```

**해결:**
올바른 IP 주소로 연결 시도

### Connection refused 오류

**증상:**
```bash
ssh: connect to host 192.168.0.x port 22: Connection refused
```

**의미:** 방화벽은 통과했지만 SSH 서비스가 실행되지 않음

**해결:**
```powershell
# SSH 서비스 시작
Start-Service sshd

# 포트 확인
Get-NetTCPConnection -LocalPort 22 -State Listen
```

### Permission denied (publickey)

**증상:**
```bash
Permission denied (publickey).
```

**원인:** 비밀번호 인증이 비활성화됨

**해결:**
```powershell
# sshd_config 수정
notepad C:\ProgramData\ssh\sshd_config

# 다음 줄 확인/수정
PasswordAuthentication yes

# 서비스 재시작
Restart-Service sshd
```

---

## 🔧 빠른 수정 명령어

SSH 서버 PC에서 다음 명령어를 실행하세요:

```powershell
# 1. 방화벽 규칙 수정 (모든 프로필 허용)
Set-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -Enabled True -Profile Any -RemoteAddress Any

# 2. SSH 서비스 시작
Start-Service sshd
Set-Service -Name sshd -StartupType Automatic

# 3. 네트워크 프로필 확인
Get-NetConnectionProfile

# 4. 진단 스크립트 실행
.\diagnose_ssh.ps1
```

---

## 🐛 문제 해결

### SSH 서비스가 시작되지 않음

**확인:**

```powershell
Get-Service sshd
Get-NetTCPConnection -LocalPort 22 -State Listen
```

**해결:**

```powershell
# 서비스 재시작
Restart-Service sshd

# 로그 확인
Get-EventLog -LogName Application -Source OpenSSH -Newest 10
```

### 포트 22가 이미 사용 중

**확인:**

```powershell
Get-Process -Id (Get-NetTCPConnection -LocalPort 22).OwningProcess
```

**해결:**
- `config.ps1`에서 `$SSH_PORT` 변경 (예: 2222)
- 스크립트 다시 실행

### Claude CLI를 찾을 수 없음

**확인:**

```powershell
where.exe claude
```

**해결:**

```powershell
# Claude CLI 재설치
npm install -g @anthropic-ai/claude-code

# 또는 PowerShell 재시작 (PATH 갱신)
```

### 방화벽 규칙이 작동하지 않음

**확인:**

```powershell
Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" | Format-List
```

**해결:**

```powershell
# 수동으로 방화벽 규칙 추가
New-NetFirewallRule -Name "OpenSSH-Server-In-TCP" `
    -DisplayName "OpenSSH Server (sshd)" `
    -Enabled True `
    -Direction Inbound `
    -Protocol TCP `
    -Action Allow `
    -LocalPort 22
```

---

## 📝 로그 확인

### PowerShell 스크립트 로그

```powershell
# 로그 파일 열기
notepad $env:USERPROFILE\ssh_setup_powershell.log

# 또는 Git Bash에서
cat ~/ssh_setup_powershell.log
```

### SSH 서버 로그

```powershell
# Windows 이벤트 로그
Get-EventLog -LogName Application -Source OpenSSH -Newest 20
```

---

## 🔐 보안 고려사항

### 권장 설정

1. **비밀번호 인증보다 키 기반 인증 사용**

```bash
# SSH 키 생성
ssh-keygen -t ed25519 -C "your-email@example.com"

# 공개 키를 authorized_keys에 추가
# Windows: C:\ProgramData\ssh\administrators_authorized_keys
```

2. **방화벽 규칙을 특정 IP로 제한**

`config.ps1`에서:

```powershell
$ALLOWED_IPS = @("192.168.1.100")  # n8n 서버 IP만 허용
```

3. **SSH 포트 변경 (선택사항)**

```powershell
$SSH_PORT = 2222  # 기본 22 대신 다른 포트 사용
```

4. **정기적인 보안 업데이트**

```powershell
# Windows Update 실행
# OpenSSH 최신 버전 확인
```

---

## 🔄 제거/초기화

### 설정 제거

```powershell
# SSH 서버 중지 및 비활성화
Stop-Service sshd
Set-Service -Name sshd -StartupType 'Disabled'

# 방화벽 규칙 제거
Remove-NetFirewallRule -Name "OpenSSH-Server-In-TCP"

# 설정 파일 제거 (선택)
Remove-Item C:\ProgramData\ssh\sshd_config.backup*
Remove-Item $env:USERPROFILE\n8n_ssh_config.json
```

### OpenSSH Server 완전 제거

```powershell
# Windows 기능 제거
Remove-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
```

---

## 📚 추가 문서

- **n8n 통합 가이드**: `C:\Test\claudedocs\Slack-n8n-ClaudeCode-Guide.md`
- **Notion 통합**: `C:\Test\ClaudeCode-Notion.md`
- **Claude Code 공식 문서**: https://claude.com/claude-code

---

## ❓ FAQ

### Q: 관리자 권한 없이 설치할 수 있나요?
A: 아니요. OpenSSH Server 설치와 방화벽 규칙 설정은 관리자 권한이 필수입니다.

### Q: 설치에 얼마나 걸리나요?
A: 전체 설치는 약 5-15분 소요됩니다. (대부분 OpenSSH Server 다운로드 시간)

### Q: 이미 설치된 SSH 서버가 있으면?
A: 스크립트가 기존 설치를 감지하고 설정만 업데이트합니다.

### Q: Claude CLI가 이미 설치되어 있으면?
A: 재설치하지 않고 설정만 추가/업데이트합니다.

### Q: Git Bash에서 실행해도 되나요?
A: PowerShell 스크립트(`run_setup.ps1`)는 Git Bash에서도 작동하지만, PowerShell에서 실행하는 것을 권장합니다.

### Q: 로그 파일의 한글이 깨져 보이는데?
A: 파일 자체는 UTF-8로 정상 저장되어 있으며, 콘솔 표시만 깨져 보입니다. 기능에는 영향 없습니다.

---

## 🤝 기여

이 프로젝트는 Claude Code를 활용한 자동화 통합을 위해 작성되었습니다.

개선 사항이나 버그 리포트는 환영합니다!

---

## 📄 라이선스

이 프로젝트는 Claude Code 통합 예제로 제공됩니다.

---

**작성일**: 2025-12-03
**버전**: 1.0.0
**테스트 환경**: Windows 11, PowerShell 7.x
