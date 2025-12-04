# Slack ↔ Claude CLI 자동화 상세 설정 가이드

## 목차

1. [사전 요구사항](#1-사전-요구사항)
2. [Windows PC 설정](#2-windows-pc-설정)
3. [n8n 워크플로우 설정](#3-n8n-워크플로우-설정)
4. [Slack 앱 설정](#4-slack-앱-설정)
5. [테스트 및 검증](#5-테스트-및-검증)
6. [트러블슈팅](#6-트러블슈팅)

---

## 1. 사전 요구사항

### Windows PC
- Windows 10/11 (Pro 이상 권장)
- Node.js 18+ 설치
- Claude CLI 설치 (`npm install -g @anthropic-ai/claude-code`)
- 네트워크 접근 가능 (n8n 서버에서)

### n8n 서버
- n8n 설치 및 실행 중
- SSH 노드 사용 가능

### Slack
- Slack 워크스페이스 관리자 권한
- Slack 앱 생성 권한

---

## 2. Windows PC 설정

### 2.1 자동 설정 (권장)

```powershell
# 1. 스크립트 폴더로 이동
cd C:\Test\slack-claude-automation\windows-setup

# 2. 관리자 권한 PowerShell에서 실행
powershell -ExecutionPolicy Bypass -File all_in_one_setup.ps1

# 또는 배치파일 실행 (관리자 권한으로)
.\run_setup.bat
```

### 2.2 수동 설정

#### OpenSSH Server 설치
```powershell
# 관리자 권한 PowerShell
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Start-Service sshd
Set-Service -Name sshd -StartupType 'Automatic'
```

#### 방화벽 설정
```powershell
New-NetFirewallRule -Name "OpenSSH-Server-In-TCP" `
    -DisplayName "OpenSSH Server (sshd)" `
    -Enabled True -Direction Inbound -Protocol TCP `
    -Action Allow -LocalPort 22
```

#### Claude CLI 설치 및 로그인
```powershell
npm install -g @anthropic-ai/claude-code
claude login
```

### 2.3 설정 확인
```powershell
# SSH 서비스 상태
Get-Service sshd

# SSH 포트 리스닝 확인
Get-NetTCPConnection -LocalPort 22 -State Listen

# Claude CLI 확인
claude --version

# IP 주소 확인
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notlike "*Loopback*" }
```

---

## 3. n8n 워크플로우 설정

### 3.1 SSH Credentials 등록

1. n8n 접속 → Settings → Credentials
2. "Add Credential" → "SSH" 선택
3. 각 PC별로 Credentials 생성:

| 항목 | 값 |
|------|-----|
| Host | Windows PC IP (예: 192.168.1.101) |
| Port | 22 |
| Username | Windows 계정명 |
| Authentication | Password |
| Password | Windows 로그인 비밀번호 |

### 3.2 워크플로우 Import

1. Workflows → Import from File
2. `n8n-workflow/workflow.json` 선택
3. Import 후 각 노드 설정 확인

### 3.3 유저 매핑 수정

"유저-PC 매핑" 노드에서 `userPcMapping` 객체 수정:

```javascript
const userPcMapping = {
  'UXXXXXXXX': {  // Slack 유저 ID
    host: '192.168.1.101',
    username: 'your_username',
    credentialName: 'SSH_PC_A',
    workDir: 'C:\\Projects',
    permissionMode: 'full'
  }
  // 추가 유저...
};
```

**Slack 유저 ID 확인 방법:**
1. Slack에서 유저 프로필 클릭
2. "더보기" → "Member ID 복사"

---

## 4. Slack 앱 설정

### 4.1 Slack 앱 생성

1. https://api.slack.com/apps 접속
2. "Create New App" → "From scratch"
3. 앱 이름 및 워크스페이스 선택

### 4.2 OAuth & Permissions

**Bot Token Scopes:**
- `channels:history`
- `channels:read`
- `chat:write`
- `users:read`

### 4.3 Event Subscriptions

1. "Enable Events" 활성화
2. Request URL: n8n 웹훅 URL 입력
3. Subscribe to bot events:
   - `message.channels`
   - `message.groups`
   - `message.im`

### 4.4 앱 설치

1. "Install to Workspace" 클릭
2. Bot Token 복사 → n8n Slack Credentials에 등록

---

## 5. 테스트 및 검증

### 5.1 SSH 연결 테스트

```bash
# n8n 서버 또는 로컬에서
ssh username@192.168.1.101 -p 22

# 접속 후 Claude 테스트
claude -p "Hello, Claude!"
```

### 5.2 n8n 워크플로우 테스트

1. 워크플로우 활성화
2. Slack 채널에서 봇 멘션하여 메시지 전송
3. n8n Execution 로그 확인

### 5.3 예상 결과

- Slack 메시지 → n8n 수신 → SSH로 Windows PC 접속
- Claude CLI 실행 → 응답 생성 → Slack 스레드에 답변

---

## 6. 트러블슈팅

### SSH 연결 실패

| 문제 | 해결 |
|------|------|
| Connection refused | SSH 서비스 실행 확인: `Get-Service sshd` |
| Timeout | 방화벽 규칙 확인, IP 주소 확인 |
| Authentication failed | 사용자명/비밀번호 확인 |

### Claude CLI 오류

| 문제 | 해결 |
|------|------|
| 'claude' 명령 없음 | PATH 환경변수 확인, 재설치 |
| 인증 오류 | `claude login` 재실행 |
| 권한 프롬프트 대기 | `--dangerously-skip-permissions` 플래그 사용 |

### Slack 응답 없음

1. n8n Execution 로그 확인
2. Slack 앱 권한 확인
3. 봇이 채널에 초대되었는지 확인

### 타임아웃 발생

- SSH 노드 timeout 값 증가 (기본 120초)
- Claude 작업이 오래 걸리는 경우 더 긴 timeout 설정

---

## 권한 모드 참고

| 모드 | 플래그 | 위험도 | 용도 |
|------|--------|--------|------|
| full | `--dangerously-skip-permissions` | 높음 | 신뢰할 수 있는 환경 |
| limited | `--allowedTools "View,Edit,Write"` | 중간 | 일반 개발 |
| readonly | `--allowedTools "View"` | 낮음 | 조회 전용 |

---

## 지원

문제 발생 시:
1. 로그 파일 확인: `%USERPROFILE%\ssh_claude_setup.log`
2. n8n Execution 로그 확인
3. Windows 이벤트 뷰어 확인
