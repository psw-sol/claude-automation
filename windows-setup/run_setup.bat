@echo off
setlocal enabledelayedexpansion
chcp 65001 > nul

:: 로그 파일 설정
set "LOG_FILE=%USERPROFILE%\ssh_setup_batch.log"
echo. > "%LOG_FILE%"

:: 배너 출력
echo.
echo ============================================
echo   Windows SSH + Claude CLI 자동 설정
echo ============================================
echo.
echo 로그 파일: %LOG_FILE%
echo.

:: 관리자 권한 확인 (PowerShell 사용 - Git Bash 친화적)
echo [0/4] 관리자 권한 확인 중...
powershell -Command "if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { exit 1 } else { exit 0 }"

if %errorLevel% neq 0 (
    echo [오류] 관리자 권한이 필요합니다. >> "%LOG_FILE%"
    echo.
    echo [오류] 관리자 권한이 필요합니다.
    echo 해결 방법:
    echo   1. PowerShell 또는 CMD를 "관리자 권한으로 실행"
    echo   2. 그 터미널에서 이 스크립트 실행
    echo.
    echo 또는 파일 탐색기에서:
    echo   - run_setup.bat 우클릭
    echo   - "관리자 권한으로 실행" 선택
    echo.

    :: TERM 환경변수로 대화형 터미널 감지 (Git Bash 지원)
    if not defined TERM (
        pause
    ) else (
        echo [Enter 키를 눌러 종료하세요]
        set /p dummy=
    )
    exit /b 1
)
echo [성공] 관리자 권한 확인됨 >> "%LOG_FILE%"
echo [성공] 관리자 권한 확인됨
echo.

:: 1. SSH 서버 설정
echo [1/4] SSH 서버 설정 중...
echo [1/4] SSH 서버 설정 시작 >> "%LOG_FILE%"
powershell -ExecutionPolicy Bypass -File "%~dp0\1_setup_ssh.ps1"

if %errorLevel% neq 0 (
    echo [오류] SSH 설정 실패 >> "%LOG_FILE%"
    echo [오류] SSH 설정 실패
    echo 자세한 내용은 로그 파일을 확인하세요: %LOG_FILE%
    echo.

    if not defined TERM (
        pause
    ) else (
        echo [Enter 키를 눌러 종료하세요]
        set /p dummy=
    )
    exit /b 1
)
echo [1/4] SSH 서버 설정 완료 >> "%LOG_FILE%"
echo.

:: 2. Claude CLI 설정
echo [2/4] Claude CLI 설정 중...
echo [2/4] Claude CLI 설정 시작 >> "%LOG_FILE%"
powershell -ExecutionPolicy Bypass -File "%~dp0\2_setup_claude.ps1"

if %errorLevel% neq 0 (
    echo [경고] Claude CLI 설정 중 문제 발생 >> "%LOG_FILE%"
    echo [경고] Claude CLI 설정 중 문제 발생
    echo 계속 진행합니다...
)
echo [2/4] Claude CLI 설정 완료 >> "%LOG_FILE%"
echo.

:: 3. 권한 설정
echo [3/4] 권한 설정 중...
echo [3/4] 권한 설정 시작 >> "%LOG_FILE%"
powershell -ExecutionPolicy Bypass -File "%~dp0\4_setup_permissions.ps1"

if %errorLevel% neq 0 (
    echo [경고] 권한 설정 중 문제 발생 >> "%LOG_FILE%"
    echo [경고] 권한 설정 중 문제 발생
    echo 계속 진행합니다...
)
echo [3/4] 권한 설정 완료 >> "%LOG_FILE%"
echo.

:: 4. 설정 검증
echo [4/4] 설정 검증 중...
echo [4/4] 설정 검증 시작 >> "%LOG_FILE%"
powershell -ExecutionPolicy Bypass -File "%~dp0\3_verify_setup.ps1"

if %errorLevel% neq 0 (
    echo [경고] 설정 검증 중 문제 발생 >> "%LOG_FILE%"
    echo [경고] 설정 검증 스크립트에 오류가 있지만, SSH는 정상 작동 중일 수 있습니다.
)
echo.

:: 완료 메시지
echo ============================================ >> "%LOG_FILE%"
echo   설정 완료! >> "%LOG_FILE%"
echo ============================================ >> "%LOG_FILE%"
echo.
echo ============================================
echo   설정 완료!
echo ============================================
echo.
echo 다음 단계:
echo 1. SSH 테스트: ssh %USERNAME%@localhost
echo 2. Claude 로그인: claude login
echo 3. n8n에서 SSH Credentials 등록
echo 4. 워크플로우 테스트
echo.
echo 로그 파일: %LOG_FILE%
echo.

:: 대화형 터미널 감지하여 pause (Git Bash 지원)
if not defined TERM (
    pause
) else (
    echo [완료] Enter 키를 눌러 종료하세요
    set /p dummy=
)

endlocal
