# Notion Integration 설정 가이드

## 1. Notion Integration 생성

### Step 1: Notion Developers 접속
1. https://www.notion.so/my-integrations 접속
2. "New integration" 클릭

### Step 2: Integration 설정
```
Name: Claude Automation
Type: Internal
Associated workspace: [본인 워크스페이스 선택]
```

### Step 3: Capabilities 설정
```
Content Capabilities:
  ✅ Read content
  ✅ Update content
  ✅ Insert content

User Capabilities:
  ✅ Read user information (including email)
```

### Step 4: API Key 복사
- "Internal Integration Secret" 복사
- 형식: `secret_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`

---

## 2. Notion Database 생성

### Step 1: 새 페이지에서 Database 생성
Notion에서 새 페이지 생성 → `/database` → "Table - Full page"

### Step 2: Database 속성 설정

| 속성 이름 | 타입 | 설명 |
|----------|------|------|
| Name | Title | 요청 제목 |
| Request | Text | Claude에게 보낼 질문 |
| Status | Select | 대기중, 처리중, 완료, 오류 |
| Response | Text | Claude 응답 |
| User | Person | 요청자 |
| SessionId | Text | 세션 ID (자동 생성) |
| CreatedAt | Created time | 생성 시간 |
| ProcessedAt | Date | 처리 완료 시간 |

### Step 3: Status 옵션 생성
```
- 대기중 (회색)
- 처리중 (노란색)
- 완료 (초록색)
- 오류 (빨간색)
```

### Step 4: Integration 연결
1. Database 페이지 우측 상단 "..." 클릭
2. "Connections" → "Connect to" 클릭
3. "Claude Automation" Integration 선택

---

## 3. Database ID 확인

### URL에서 추출
```
https://www.notion.so/workspace/xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx?v=yyyyyyyy
                                ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
                                      이 부분이 Database ID
```

### 32자리 형식으로 변환
```
원본: xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
변환: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

---

## 4. n8n Notion Credential 설정

### n8n에서 설정
1. n8n → Settings → Credentials → Add Credential
2. "Notion API" 선택
3. 설정:
```
Credential Name: Notion Claude
API Key: secret_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

---

## 5. 환경 변수 (선택)

`.env` 파일 또는 n8n 환경 변수:
```env
NOTION_API_KEY=secret_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
NOTION_DATABASE_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

---

## 6. 사용 방법

### Claude에게 질문하기
1. Notion Database에서 "New" 클릭
2. 입력:
   - Name: 요청 제목 (예: "코드 리뷰 요청")
   - Request: 질문 내용 (예: "auth.js 파일을 리뷰해줘")
   - Status: "대기중" 선택
   - User: 본인 선택
3. 저장 → 자동으로 처리됨 (1분 이내)
4. Status가 "완료"로 변경되면 Response 확인

---

## 체크리스트

- [ ] Notion Integration 생성 완료
- [ ] API Key 복사 완료
- [ ] Database 생성 및 속성 설정 완료
- [ ] Integration을 Database에 연결 완료
- [ ] Database ID 확인 완료
- [ ] n8n Credential 설정 완료
