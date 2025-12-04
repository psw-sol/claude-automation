# n8n Notion Credential 설정 가이드

## 1. n8n에서 Notion Credential 생성

### Step 1: Credentials 메뉴 이동
```
n8n → 좌측 메뉴 → Settings → Credentials → Add Credential
```

### Step 2: Notion API 검색 및 선택
- 검색창에 "Notion" 입력
- "Notion API" 선택

### Step 3: Credential 정보 입력
```
Credential Name: Notion Claude
Internal Integration Secret: secret_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

### Step 4: 저장
- "Save" 클릭

---

## 2. 워크플로우에서 Credential 연결

### Notion 노드에서 설정
1. Notion 노드 클릭
2. "Credential to connect with" 드롭다운
3. "Notion Claude" 선택

---

## 3. 환경 변수 설정 (권장)

### n8n 환경 변수 추가

Docker 환경:
```yaml
environment:
  - NOTION_DATABASE_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

또는 n8n UI에서:
```
Settings → Variables → Add Variable
Name: NOTION_DATABASE_ID
Value: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

---

## 4. 워크플로우 Import 후 수정할 부분

### 필수 수정 항목

| 노드 | 수정 항목 | 설명 |
|-----|---------|------|
| 대기중 요청 조회 | Credential | Notion Claude 선택 |
| 대기중 요청 조회 | Database ID | 환경변수 또는 직접 입력 |
| 상태: 처리중 | Credential | Notion Claude 선택 |
| Notion 응답 업데이트 | Credential | Notion Claude 선택 |

### Notion 전처리 노드에서 유저 매핑 수정

```javascript
// Notion User ID → Slack User ID 매핑
const notionUserMapping = {
  'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx': 'U08R07QUU06',  // parks
  'yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy': 'U09D7SR9GLD',  // hendlake
  'zzzzzzzz-zzzz-zzzz-zzzz-zzzzzzzzzzzz': 'U06PZ1FA21Z',  // psw
  'default': 'U08R07QUU06'
};
```

### Notion User ID 확인 방법
1. Notion에서 해당 유저의 프로필 페이지 열기
2. URL에서 유저 ID 확인
3. 또는 Notion API로 users.list 호출

---

## 5. 테스트

### 테스트 순서
1. Notion Database에 새 항목 추가
2. Status를 "대기중"으로 설정
3. Request에 테스트 메시지 입력
4. 1분 대기
5. Status가 "완료"로 변경되고 Response에 응답 확인

### 디버깅
- n8n → Executions에서 실행 로그 확인
- 각 노드의 입출력 데이터 검사
