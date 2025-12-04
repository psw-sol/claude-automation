# ============================================
# 설정 파일 - 각 PC에 맞게 수정하세요
# ============================================

# SSH 설정
$SSH_PORT = 22
$ALLOWED_IPS = @("192.168.1.0/24")  # n8n 서버가 있는 네트워크 대역

# SSH 접속 허용 사용자 (Windows 로컬 계정명)
$SSH_USER = $env:USERNAME

# Claude CLI 세션 저장 경로
$CLAUDE_SESSION_DIR = "$env:USERPROFILE\.claude\sessions"

# 작업 디렉토리 (Claude가 파일 작업을 수행할 기본 경로)
$WORK_DIR = "$env:USERPROFILE\workspace"

# 로그 파일 경로
$LOG_FILE = "$env:USERPROFILE\ssh_claude_setup.log"

# 권한 모드: full, limited, readonly
$PERMISSION_MODE = "full"
