# ============================================
# Claude CLI 설정 스크립트
# ============================================

# 설정 파일 로드
. "$PSScriptRoot\config.ps1"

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

Write-Log "========== Claude CLI 설정 시작 =========="

# 1. Claude CLI 설치 확인
Write-Log "Claude CLI 설치 확인 중..."
$claudePath = Get-Command claude -ErrorAction SilentlyContinue

if ($claudePath) {
    $claudeVersion = & claude --version 2>&1
    Write-Log "Claude CLI 발견: $claudeVersion" "SUCCESS"
} else {
    Write-Log "Claude CLI가 설치되어 있지 않습니다." "ERROR"
    Write-Log "npm install -g @anthropic-ai/claude-code 명령으로 설치하세요." "WARN"
    
    $nodePath = Get-Command node -ErrorAction SilentlyContinue
    if (-not $nodePath) {
        Write-Log "Node.js도 설치되어 있지 않습니다." "ERROR"
        Write-Log "https://nodejs.org 에서 Node.js를 먼저 설치하세요." "WARN"
    } else {
        Write-Log "Node.js 발견. Claude CLI 자동 설치를 시도합니다..."
        try {
            npm install -g @anthropic-ai/claude-code
            Write-Log "Claude CLI 설치 완료" "SUCCESS"
        } catch {
            Write-Log "Claude CLI 설치 실패: $_" "ERROR"
        }
    }
}

# 2. Claude 인증 상태 확인
Write-Log "Claude 인증 상태 확인 중..."
try {
    $authStatus = & claude auth status 2>&1
    if ($authStatus -match "logged in" -or $authStatus -match "authenticated") {
        Write-Log "Claude 인증 완료 상태" "SUCCESS"
    } else {
        Write-Log "Claude 로그인이 필요합니다." "WARN"
        Write-Log "수동으로 'claude login' 명령을 실행하세요." "WARN"
    }
} catch {
    Write-Log "Claude 인증 상태 확인 실패. 수동으로 'claude login' 실행 필요" "WARN"
}

# 3. 세션 디렉토리 생성
Write-Log "Claude 세션 디렉토리 설정 중..."
if (-not (Test-Path $CLAUDE_SESSION_DIR)) {
    New-Item -ItemType Directory -Path $CLAUDE_SESSION_DIR -Force | Out-Null
    Write-Log "세션 디렉토리 생성: $CLAUDE_SESSION_DIR" "SUCCESS"
} else {
    Write-Log "세션 디렉토리 존재: $CLAUDE_SESSION_DIR" "SUCCESS"
}

# 4. 작업 디렉토리 생성
Write-Log "작업 디렉토리 설정 중..."
if (-not (Test-Path $WORK_DIR)) {
    New-Item -ItemType Directory -Path $WORK_DIR -Force | Out-Null
    Write-Log "작업 디렉토리 생성: $WORK_DIR" "SUCCESS"
} else {
    Write-Log "작업 디렉토리 존재: $WORK_DIR" "SUCCESS"
}

# 5. Claude CLI 래퍼 스크립트 생성
Write-Log "Claude CLI 래퍼 스크립트 생성 중..."
$wrapperScript = @'
# claude_wrapper.ps1
# n8n SSH에서 호출하는 래퍼 스크립트

param(
    [Parameter(Mandatory=$true)]
    [string]$SessionId,
    
    [Parameter(Mandatory=$true)]
    [string]$Message,

    [string]$PermissionMode = "full"
)

try {
    $cmd = switch ($PermissionMode) {
        "full" { "claude --dangerously-skip-permissions --session-id `"$SessionId`" -p `"$Message`"" }
        "limited" { "claude --allowedTools `"View,Edit,Write`" --session-id `"$SessionId`" -p `"$Message`"" }
        "readonly" { "claude --allowedTools `"View`" --session-id `"$SessionId`" -p `"$Message`"" }
        default { "claude --dangerously-skip-permissions --session-id `"$SessionId`" -p `"$Message`"" }
    }
    
    $result = Invoke-Expression $cmd 2>&1
    Write-Output $result
    exit 0
} catch {
    Write-Error "Claude CLI 실행 오류: $_"
    exit 1
}
'@

$wrapperPath = "$env:USERPROFILE\claude_wrapper.ps1"
Set-Content -Path $wrapperPath -Value $wrapperScript -Force
Write-Log "래퍼 스크립트 생성 완료: $wrapperPath" "SUCCESS"

# 6. 환경 변수 PATH 확인
Write-Log "환경 변수 확인 중..."
$npmGlobalPath = "$env:APPDATA\npm"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")

if ($currentPath -notlike "*$npmGlobalPath*") {
    Write-Log "npm 글로벌 경로를 PATH에 추가 중..."
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$npmGlobalPath", "User")
    Write-Log "PATH 업데이트 완료" "SUCCESS"
}

Write-Log "========== Claude CLI 설정 완료 =========="
