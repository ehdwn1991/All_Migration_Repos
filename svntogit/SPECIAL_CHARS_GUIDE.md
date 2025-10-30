# 비밀번호 특수문자 처리 가이드

SVN/Git 마이그레이션에서 비밀번호에 특수문자가 포함된 경우 처리 방법

---

## 문제점

비밀번호에 특수문자가 있을 경우 발생하는 문제:

1. **쉘 스크립트 파싱 오류**
   - `$`, `!`, `&`, `|`, `;`, `'`, `"`, `` ` ``, `\` 등

2. **repo_list.txt 파싱 오류**
   - 현재 구분자가 `|`이므로 비밀번호에 `|`가 있으면 문제

3. **SVN 인증 실패**
   - 특수문자가 쉘에 의해 해석되어 잘못 전달됨

---

## 해결 방법

### 방법 1: 작은따옴표 사용 (가장 안전) ⭐ 권장

#### repo_list.txt 형식
```bash
project-name|svn-url|username|'P@ssw0rd!#$'|git-url
```

**예시:**
```
my-project|file:///workspace/svn-repos/my-project/trunk|admin|'P@ss#w0rd!'|file:///workspace/git-repos/my-project.git
web-app|https://svn.example.com/repos/webapp/trunk|user123|'MyP@ss&2024!'|https://gitlab.com/team/webapp.git
```

**장점:**
- 모든 특수문자 보호
- 변경 최소화

**단점:**
- 비밀번호에 작은따옴표가 있으면 안됨

---

### 방법 2: URL 인코딩 (원격 저장소)

특수문자를 URL 인코딩으로 변환:

| 문자 | 인코딩 | 문자 | 인코딩 |
|------|--------|------|--------|
| `!` | `%21` | `@` | `%40` |
| `#` | `%23` | `$` | `%24` |
| `%` | `%25` | `&` | `%26` |
| `*` | `%2A` | `+` | `%2B` |
| `=` | `%3D` | `?` | `%3F` |
| `/` | `%2F` | `:` | `%3A` |

**예시:**
```bash
# 원본 비밀번호: P@ss#w0rd!
# 인코딩: P%40ss%23w0rd%21

project-name|https://user:P%40ss%23w0rd%21@svn.example.com/repos/project|||https://gitlab.com/project.git
```

**장점:**
- HTTP(S) URL에서 안전
- 표준 방식

**단점:**
- 수동 인코딩 필요
- 가독성 낮음

---

### 방법 3: 환경변수 사용

#### 1. 환경변수 설정
```bash
export SVN_USER="admin"
export SVN_PASS='P@ss#w0rd!'
export GIT_TOKEN='ghp_abc123!@#'
```

#### 2. 스크립트 수정
```bash
# migration_all.sh 수정
svn co "$SVNREPO" "$GIT_PROJECT_NAME" \
  --username="${SVN_USER:-$SVN_ID}" \
  --password="${SVN_PASS:-$SVN_PASS}"
```

**장점:**
- 안전하고 유연함
- 비밀번호가 파일에 노출 안됨

**단점:**
- 스크립트 수정 필요

---

### 방법 4: SVN 인증 캐시 사용

#### 1. 사전 인증
```bash
# SVN에 한번 인증하여 캐시 저장
svn list https://svn.example.com/repos/project \
  --username admin --password 'P@ss#w0rd!'
```

#### 2. repo_list.txt에서 인증 정보 제거
```
project-name|https://svn.example.com/repos/project/trunk|||https://gitlab.com/project.git
```

**장점:**
- 비밀번호 평문 저장 안함
- 자동 인증

**단점:**
- 초기 설정 필요
- 컨테이너 재시작 시 재인증 필요

---

### 방법 5: 별도 인증 파일 사용

#### 1. credentials.conf 생성
```bash
cat > /workspace/credentials.conf << 'EOF'
SVN_ADMIN_PASS='P@ss#w0rd!'
SVN_USER1_PASS='MyP@ss&2024!'
GIT_TOKEN='ghp_abc!@#123'
EOF
```

#### 2. 스크립트에서 읽기
```bash
source /workspace/credentials.conf
```

**장점:**
- 중앙 관리
- 재사용 가능

**단점:**
- 추가 파일 관리 필요

---

## 실전 예시

### 테스트 케이스

#### 비밀번호: `P@ss#w0rd!&2024`

**방법 1: 작은따옴표**
```
project|svn-url|admin|'P@ss#w0rd!&2024'|git-url
```

**방법 2: URL 인코딩**
```
P%40ss%23w0rd%21%262024
```

**방법 3: 환경변수**
```bash
export SVN_PASS='P@ss#w0rd!&2024'
```

---

## 개선된 스크립트

### create_all_repos_secure.sh

```bash
#!/bin/bash

# 안전한 비밀번호 처리 버전

# 환경변수로 받기 (우선순위 높음)
if [ ! -z "$SVN_ADMIN_PASS" ]; then
    SVN_ADMIN_PASS="$SVN_ADMIN_PASS"
else
    SVN_ADMIN_PASS="admin123"
fi

# 비밀번호에 작은따옴표 제거 (있다면)
SVN_ADMIN_PASS=$(echo "$SVN_ADMIN_PASS" | sed "s/'//g")

# SVN 작업 시 항상 큰따옴표로 감싸기
svn co "$SVNREPO" "$PROJECT" \
  --username="$SVN_ADMIN_USER" \
  --password="$SVN_ADMIN_PASS" \
  --no-auth-cache --non-interactive
```

---

## 테스트 방법

### 1. 작은따옴표 테스트

```bash
docker exec test-migration bash << 'SCRIPT'
cd /workspace

# 특수문자 비밀번호로 프로젝트 설정
cat > repo_list.txt << 'EOF'
test-special|file:///workspace/svn-repos/test-special/trunk|admin|'P@ss#w0rd!'|file:///workspace/git-repos/test-special.git
EOF

# SVN 저장소 생성 (특수문자 비밀번호로)
svnadmin create svn-repos/test-special
cat > svn-repos/test-special/conf/passwd << 'PASS'
[users]
admin = P@ss#w0rd!
PASS

# 테스트
svn list file:///workspace/svn-repos/test-special/trunk \
  --username admin --password 'P@ss#w0rd!'
SCRIPT
```

### 2. 환경변수 테스트

```bash
docker exec test-migration bash << 'SCRIPT'
export SVN_PASS='P@ss#w0rd!&2024'
export SVN_USER='admin'

svn list file:///workspace/svn-repos/project/trunk \
  --username "$SVN_USER" --password "$SVN_PASS"
SCRIPT
```

---

## 문제 상황별 해결

### 문제 1: 파이프 `|` 문자가 비밀번호에 있는 경우

**해결:**
```bash
# repo_list.txt 구분자 변경
# | 대신 :: 사용
project::svn-url::admin::pass|word::git-url
```

**스크립트 수정:**
```bash
while IFS="::" read -r GIT_PROJECT_NAME SVNREPO SVN_ID SVN_PASS GITLAB_URL; do
  migrate_repo "$GIT_PROJECT_NAME" "$SVNREPO" "$SVN_ID" "$SVN_PASS" "$GITLAB_URL" &
done < repo_list.txt
```

### 문제 2: 작은따옴표 `'`가 비밀번호에 있는 경우

**해결:**
```bash
# 큰따옴표 사용 + 이스케이프
"P@ss\'w0rd"

# 또는 URL 인코딩
P%40ss%27w0rd
```

### 문제 3: 백슬래시 `\`가 비밀번호에 있는 경우

**해결:**
```bash
# 더블 백슬래시
'P@ss\\w0rd'

# 또는 URL 인코딩
P%40ss%5Cw0rd
```

---

## 권장 사항

### 운영 환경

1. **환경변수 사용** (가장 안전) ⭐
   ```bash
   export SVN_ADMIN_PASS='복잡한비밀번호!@#'
   ./create_all_repos.sh
   ```

2. **별도 credentials 파일**
   ```bash
   source /secure/credentials.conf
   ./migration_all.sh
   ```

3. **Docker secrets 사용**
   ```bash
   docker secret create svn_password password.txt
   ```

### 테스트 환경

1. **작은따옴표 사용**
   ```
   project|url|user|'P@ss#w0rd!'|git-url
   ```

2. **간단한 비밀번호**
   ```
   # 특수문자 최소화
   admin123
   Pass1234
   ```

---

## 체크리스트

비밀번호 설정 전 확인사항:

- [ ] 비밀번호에 `|` 문자가 있는가?
  - Yes → 구분자 변경 또는 환경변수 사용

- [ ] 비밀번호에 작은따옴표 `'`가 있는가?
  - Yes → 큰따옴표 사용 또는 URL 인코딩

- [ ] 비밀번호에 `$` 문자가 있는가?
  - Yes → 작은따옴표로 감싸기 (필수)

- [ ] 비밀번호에 백슬래시 `\`가 있는가?
  - Yes → 더블 백슬래시 또는 URL 인코딩

- [ ] 원격 SVN 서버를 사용하는가?
  - Yes → URL 인코딩 고려

- [ ] 프로덕션 환경인가?
  - Yes → 환경변수 또는 시크릿 관리 도구 사용

---

## 빠른 참조

### 특수문자가 있는 비밀번호 예시

| 비밀번호 | repo_list.txt 작성법 |
|---------|---------------------|
| `P@ss123` | `\|user\|'P@ss123'\|` |
| `My$Pass` | `\|user\|'My$Pass'\|` |
| `Pass!2024` | `\|user\|'Pass!2024'\|` |
| `A&B#C` | `\|user\|'A&B#C'\|` |
| `P\|ass` | 환경변수 사용 권장 |
| `P'ass` | `\|user\|"P'ass"\|` |

### 명령어 예시

```bash
# 작은따옴표 사용
svn co URL project --username user --password 'P@ss#w0rd!'

# 환경변수 사용
export PASS='P@ss#w0rd!'
svn co URL project --username user --password "$PASS"

# URL 인코딩
svn co https://user:P%40ss%23w0rd%21@server/repo project
```

---

**마지막 업데이트:** 2025-10-30
**권장 방법:** 환경변수 사용 (프로덕션), 작은따옴표 사용 (테스트)
