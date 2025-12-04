# Notion-Claude 연동 테스트 가이드

## 사전 준비 체크리스트

- [ ] Notion Integration 생성 및 API Key 확보
- [ ] Notion Database 생성 및 속성 설정
- [ ] Integration을 Database에 연결
- [ ] n8n Notion Credential 설정
- [ ] Notion_workflow.json import
- [ ] Credential ID 및 Database ID 수정

---

## 테스트 1: 기본 연결 테스트

### Step 1: Notion에서 테스트 요청 생성
```
Name: 테스트 요청
Request: 안녕하세요, 테스트입니다.
Status: 대기중
User: (본인 선택)
```

### Step 2: n8n 워크플로우 수동 실행
1. n8n → Notion-Claude-Automation 워크플로우
2. "Execute Workflow" 클릭 (또는 Test workflow)

### Step 3: 결과 확인
- Notion에서 Status가 "처리중" → "완료"로 변경
- Response 필드에 Claude 응답 표시

### 예상 결과
```
Status: 완료
Response: 안녕하세요! 무엇을 도와드릴까요?
```

---

## 테스트 2: 코드 분석 요청

### Step 1: 요청 생성
```
Name: 코드 분석 요청
Request: 현재 디렉토리의 파일 목록을 보여줘
Status: 대기중
```

### Step 2: 결과 확인
- Response에 파일 목록 표시

---

## 테스트 3: 세션 연속성 테스트

### Step 1: 첫 번째 요청
```
Name: 세션 테스트 1
Request: 내 이름은 홍길동이야. 기억해줘.
Status: 대기중
```

### Step 2: 완료 후 두 번째 요청 (같은 SessionId 사용)
```
Name: 세션 테스트 2
Request: 내 이름이 뭐라고 했지?
Status: 대기중
SessionId: (첫 번째 요청의 SessionId 복사)
```

### 예상 결과
- 두 번째 응답에서 "홍길동"을 기억하고 있어야 함

---

## 테스트 4: 오류 처리 테스트

### Step 1: 잘못된 요청
```
Name: 오류 테스트
Request: (빈 값)
Status: 대기중
```

### 예상 결과
- 빈 요청은 건너뛰어야 함 (처리되지 않음)

---

## 테스트 5: 긴 응답 처리

### Step 1: 긴 응답 유발 요청
```
Name: 긴 응답 테스트
Request: TypeScript의 주요 기능 10가지를 자세히 설명해줘
Status: 대기중
```

### 예상 결과
- Response가 2000자로 잘리고 "응답이 잘렸습니다" 메시지 표시

---

## 문제 해결

### 문제 1: 워크플로우가 실행되지 않음
**확인 사항:**
- 워크플로우가 "Active" 상태인지 확인
- Schedule Trigger가 정상 동작하는지 확인

### 문제 2: Notion 조회가 안 됨
**확인 사항:**
- Notion Credential이 올바른지 확인
- Database ID가 정확한지 확인
- Integration이 Database에 연결되어 있는지 확인

### 문제 3: SSH 연결 실패
**확인 사항:**
- SSH Credential이 올바른지 확인
- 대상 PC의 SSH 서버가 실행 중인지 확인
- 방화벽 설정 확인

### 문제 4: Claude 응답이 없음
**확인 사항:**
- Claude CLI가 설치되어 있는지 확인
- Claude 인증이 완료되었는지 확인
- 명령어가 올바르게 생성되었는지 확인 (n8n Execution 로그)

---

## n8n Execution 로그 확인

1. n8n → Executions (좌측 메뉴)
2. 해당 워크플로우의 실행 기록 클릭
3. 각 노드별 입출력 데이터 확인
4. 에러가 있는 노드는 빨간색으로 표시됨

---

## 성공 기준

| 테스트 | 성공 기준 |
|-------|---------|
| 기본 연결 | Status: 완료, Response 존재 |
| 코드 분석 | 파일 목록 정상 표시 |
| 세션 연속성 | 이전 대화 내용 기억 |
| 오류 처리 | 빈 요청 건너뛰기 |
| 긴 응답 | 2000자 이내로 자르기 |

모든 테스트 통과 시 Notion 연동 완료!
