# Slack ↔ Claude CLI 자동화 시스템

## 개요

Slack 메시지를 n8n을 통해 각 Windows PC의 Claude CLI로 전달하고, 
결과를 다시 Slack으로 반환하는 자동화 시스템입니다.

## 아키텍처

```
┌─────────┐     ┌─────────┐     ┌─────────────────────────────┐     ┌─────────┐
│  Slack  │────▶│  n8n    │────▶│  Windows PC (Remote)        │────▶│  Slack  │
│         │     │         │     │  └─ Claude CLI (로컬 설치)  │     │         │
└─────────┘     └─────────┘     └─────────────────────────────┘     └─────────┘
```

## 주요 기능

- **유저별 Remote 분리**: Slack 유저 ID별로 다른 Windows PC에서 Claude 작업 수행
- **스레드별 세션 유지**: Slack 스레드가 Claude 대화 세션과 매핑되어 컨텍스트 유지
- **권한 자동 승인**: Claude CLI의 권한 요청을 자동으로 처리

## 폴더 구조

```
slack-claude-automation/
├── README.md                    # 이 문서
├── n8n-workflow/
│   ├── workflow.json           # n8n 워크플로우 (import용)
│   └── user-mapping.json       # 유저-PC 매핑 설정
├── windows-setup/
│   ├── config.ps1              # 설정값 (수정 필요)
│   ├── 1_setup_ssh.ps1         # SSH 서버 설치
│   ├── 2_setup_claude.ps1      # Claude CLI 설정
│   ├── 3_verify_setup.ps1      # 설정 검증
│   ├── 4_setup_permissions.ps1 # 권한 사전 설정
│   ├── run_setup.bat           # 통합 실행 배치파일
│   └── all_in_one_setup.ps1    # 단일 통합 스크립트
└── docs/
    └── SETUP_GUIDE.md          # 상세 설정 가이드
```

## 빠른 시작

### 1. Windows PC 설정 (각 PC에서 실행)

```powershell
# 관리자 권한 PowerShell에서 실행
cd C:\Test\slack-claude-automation\windows-setup
powershell -ExecutionPolicy Bypass -File all_in_one_setup.ps1
```

### 2. Claude 로그인

```powershell
claude login
```

### 3. n8n 워크플로우 Import

1. n8n 접속
2. Workflows → Import from File
3. `n8n-workflow/workflow.json` 선택
4. SSH Credentials 설정
5. 유저 매핑 수정

## 권한 모드

| 모드 | 플래그 | 설명 |
|------|--------|------|
| full | `--dangerously-skip-permissions` | 모든 권한 자동 승인 |
| limited | `--allowedTools "View,Edit,Write"` | 파일 작업만 허용 |
| readonly | `--allowedTools "View"` | 읽기만 허용 |

## 주의사항

- `--dangerously-skip-permissions` 사용 시 보안에 주의
- 신뢰할 수 있는 내부 네트워크에서만 사용 권장
- 각 PC의 작업 디렉토리를 제한하여 사용

## 문의

문제 발생 시 로그 파일 확인:
- Windows: `%USERPROFILE%\ssh_claude_setup.log`
- n8n: Execution 로그
