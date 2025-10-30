# SVN & Git 저장소 일괄 생성 가이드

이 가이드는 ID/Pass 인증이 적용된 SVN과 Git 저장소를 한번에 생성하는 방법을 설명합니다.

## 📋 목차

1. [개요](#개요)
2. [스크립트 종류](#스크립트-종류)
3. [빠른 시작](#빠른-시작)
4. [설정 파일 커스터마이징](#설정-파일-커스터마이징)
5. [상세 사용법](#상세-사용법)
6. [인증 정보](#인증-정보)
7. [검증 방법](#검증-방법)
8. [문제 해결](#문제-해결)

---

## 개요

### 생성되는 것들

1. **SVN 저장소** - 인증 설정이 적용된 SVN 저장소
   - `svnserve.conf`: SVN 서버 설정
   - `passwd`: 사용자 비밀번호
   - `authz`: 권한 설정

2. **Git Bare 저장소** - GitLab/GitHub과 같은 형식의 저장소

3. **설정 파일**
   - `repo_list.txt`: migration_all.sh에서 사용할 저장소 목록
   - `REPOSITORY_INFO.txt`: 모든 저장소의 접근 정보

---

## 스크립트 종류

### 1. `create_all_repos.sh` (코드 내장형)
프로젝트 목록이 스크립트 내부에 하드코딩되어 있음

**장점:**
- 단독 실행 가능 (설정 파일 불필요)
- 간단한 테스트에 적합

**단점:**
- 프로젝트 추가/수정 시 스크립트 편집 필요

### 2. `create_repos_from_config.sh` (설정 파일 사용) ⭐ 권장
`projects.conf` 파일에서 프로젝트 목록을 읽음

**장점:**
- 프로젝트 관리가 쉬움
- 설정 파일만 수정하면 됨
- 버전 관리 용이

**단점:**
- 설정 파일이 필요

---

## 빠른 시작

### 방법 1: 기본 스크립트 사용 (가장 빠름)

```bash
# alpine 컨테이너에서 실행
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"
```

**결과:**
- 3개의 SVN 저장소 생성 (project-alpha, beta, gamma)
- 3개의 Git 저장소 생성
- repo_list.txt 자동 생성
- 인증 정보 설정 완료

### 방법 2: 설정 파일 사용 (커스터마이징)

```bash
# 1. 설정 파일 확인/수정
docker exec alpine bash -c "cat /workspace/projects.conf"

# 2. 저장소 생성
docker exec alpine bash -c "cd /workspace && ./create_repos_from_config.sh /workspace/projects.conf"
```

### 전체 프로세스 (생성 + 마이그레이션)

```bash
# 1. 저장소 생성
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"

# 2. 마이그레이션 실행
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"

# 3. 결과 확인
docker exec alpine bash -c "cat /workspace/Elapsed_Time.txt"
```

---

## 설정 파일 커스터마이징

### projects.conf 편집

```bash
# 로컬에서 편집
vim /Users/codex/data/docker/alpine/data/projects.conf

# 또는 컨테이너 내에서 편집
docker exec -it alpine vi /workspace/projects.conf
```

### 설정 파일 형식

```ini
# 인증 정보
SVN_ADMIN_USER=svnadmin
SVN_ADMIN_PASS=admin123
SVN_DEV_USER=developer
SVN_DEV_PASS=dev123
USER_PASSWORD=user123

# 프로젝트 목록
# 형식: project-name|Description|user1,user2,user3
project-alpha|Web Application|alice,bob,carol
project-beta|API Server|david,eve,frank
project-gamma|Database Scripts|grace,henry
```

### 프로젝트 추가 예시

```ini
# 기존 프로젝트
project-alpha|Web Application|alice,bob,carol
project-beta|API Server|david,eve,frank
project-gamma|Database Scripts|grace,henry

# 새로운 프로젝트 추가
project-delta|Mobile Application|john,jane,jack
project-epsilon|Data Pipeline|emma,oliver,sophia
project-zeta|Machine Learning|liam,noah,ava
```

### 인증 정보 변경 예시

```ini
# 보안 강화 비밀번호
SVN_ADMIN_USER=admin
SVN_ADMIN_PASS=SecurePass123!
SVN_DEV_USER=dev
SVN_DEV_PASS=DevPass456!
USER_PASSWORD=TeamPass789!
```

---

## 상세 사용법

### 스크립트 옵션

```bash
# 기본 실행
./create_all_repos.sh

# 설정 파일 지정
./create_repos_from_config.sh /workspace/projects.conf

# 다른 설정 파일 사용
./create_repos_from_config.sh /workspace/custom_projects.conf
```

### 단계별 실행 과정

스크립트는 다음 순서로 실행됩니다:

1. **디렉토리 초기화**
   ```
   svn-repos/  - SVN 저장소 위치
   git-repos/  - Git 저장소 위치
   work/       - 임시 작업 공간
   ```

2. **SVN 저장소 생성**
   - svnadmin create 실행
   - 인증 설정 (svnserve.conf, passwd, authz)
   - 사용자 및 권한 설정

3. **Git Bare 저장소 생성**
   - git init --bare 실행
   - description 파일 생성

4. **초기 데이터 추가**
   - SVN checkout
   - trunk 구조 생성 (src, docs, config)
   - README.md 및 샘플 파일 생성
   - 초기 커밋

5. **설정 파일 생성**
   - repo_list.txt 생성 (마이그레이션용)
   - REPOSITORY_INFO.txt 생성 (정보 문서)

### 생성된 파일 구조

```
/workspace/
├── svn-repos/
│   ├── project-alpha/
│   │   ├── conf/
│   │   │   ├── svnserve.conf  # SVN 서버 설정
│   │   │   ├── passwd          # 사용자 비밀번호
│   │   │   └── authz           # 권한 설정
│   │   ├── db/                 # SVN 데이터
│   │   └── hooks/
│   ├── project-beta/
│   └── project-gamma/
│
├── git-repos/
│   ├── project-alpha.git/
│   ├── project-beta.git/
│   └── project-gamma.git/
│
├── repo_list.txt              # 마이그레이션 설정
├── REPOSITORY_INFO.txt        # 저장소 정보
└── projects.conf              # 프로젝트 설정 (옵션)
```

---

## 인증 정보

### 기본 인증 정보

스크립트 실행 후 생성되는 기본 계정:

| 계정 유형 | 사용자명 | 비밀번호 | 권한 |
|----------|---------|---------|------|
| 관리자 | svnadmin | admin123 | 전체 읽기/쓰기 |
| 개발자 | developer | dev123 | 읽기/쓰기 |
| 팀원 | alice, bob, carol 등 | user123 | 읽기/쓰기 |

### 프로젝트별 사용자

각 프로젝트는 독립적인 사용자 목록을 가집니다:

**project-alpha:**
- alice (user123)
- bob (user123)
- carol (user123)

**project-beta:**
- david (user123)
- eve (user123)
- frank (user123)

**project-gamma:**
- grace (user123)
- henry (user123)

### SVN 인증 사용 예시

```bash
# 관리자 계정으로 checkout
svn checkout file:///workspace/svn-repos/project-alpha/trunk project-alpha \
  --username svnadmin --password admin123

# 팀원 계정으로 checkout
svn checkout file:///workspace/svn-repos/project-alpha/trunk project-alpha \
  --username alice --password user123

# 커밋
svn commit -m "Update code" \
  --username alice --password user123
```

### 인증 정보 확인

```bash
# 저장소 정보 파일 확인
cat /workspace/REPOSITORY_INFO.txt

# SVN passwd 파일 확인
cat /workspace/svn-repos/project-alpha/conf/passwd

# SVN 권한 파일 확인
cat /workspace/svn-repos/project-alpha/conf/authz
```

---

## 검증 방법

### 1. 저장소 생성 확인

```bash
# SVN 저장소 목록
docker exec alpine bash -c "ls -la /workspace/svn-repos/"

# Git 저장소 목록
docker exec alpine bash -c "ls -la /workspace/git-repos/"
```

### 2. SVN 인증 설정 확인

```bash
# svnserve.conf 확인
docker exec alpine bash -c "cat /workspace/svn-repos/project-alpha/conf/svnserve.conf"

# passwd 파일 확인
docker exec alpine bash -c "cat /workspace/svn-repos/project-alpha/conf/passwd"

# authz 파일 확인
docker exec alpine bash -c "cat /workspace/svn-repos/project-alpha/conf/authz"
```

**예상 출력 (passwd):**
```ini
[users]
svnadmin = admin123
developer = dev123
alice = user123
bob = user123
carol = user123
```

### 3. SVN 데이터 확인

```bash
# SVN trunk 내용 확인
docker exec alpine bash -c "
svn list file:///workspace/svn-repos/project-alpha/trunk \
  --username svnadmin --password admin123
"

# README 내용 확인
docker exec alpine bash -c "
svn cat file:///workspace/svn-repos/project-alpha/trunk/README.md \
  --username svnadmin --password admin123
"
```

### 4. repo_list.txt 확인

```bash
docker exec alpine bash -c "cat /workspace/repo_list.txt"
```

**예상 출력:**
```
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|svnadmin|admin123|file:///workspace/git-repos/project-alpha.git
project-beta|file:///workspace/svn-repos/project-beta/trunk|svnadmin|admin123|file:///workspace/git-repos/project-beta.git
project-gamma|file:///workspace/svn-repos/project-gamma/trunk|svnadmin|admin123|file:///workspace/git-repos/project-gamma.git
```

### 5. 전체 검증 스크립트

```bash
docker exec alpine bash << 'VERIFY'
cd /workspace

echo "=== 1. SVN Repositories ==="
ls -1 svn-repos/

echo ""
echo "=== 2. Git Repositories ==="
ls -1 git-repos/

echo ""
echo "=== 3. SVN Authentication (project-alpha) ==="
echo "Users:"
grep "^[^#\[]" svn-repos/project-alpha/conf/passwd | tail -n +2

echo ""
echo "=== 4. SVN Data Check ==="
svn list file:///workspace/svn-repos/project-alpha/trunk \
  --username svnadmin --password admin123

echo ""
echo "=== 5. repo_list.txt ==="
cat repo_list.txt

echo ""
echo "=== All checks complete ==="
VERIFY
```

---

## 문제 해결

### 1. "Permission denied" 오류

**문제:**
```bash
bash: ./create_all_repos.sh: Permission denied
```

**해결:**
```bash
docker exec alpine bash -c "chmod +x /workspace/create_all_repos.sh"
docker exec alpine bash -c "chmod +x /workspace/create_repos_from_config.sh"
```

### 2. "Configuration file not found" 오류

**문제:**
```
[ERROR] Configuration file not found: /workspace/projects.conf
```

**해결:**
```bash
# 설정 파일 존재 확인
docker exec alpine bash -c "ls -la /workspace/projects.conf"

# 없으면 복사
docker cp /Users/codex/data/docker/alpine/data/projects.conf alpine:/workspace/
```

### 3. SVN 저장소 이미 존재

**문제:**
```
svnadmin: E200011: Repository creation failed
```

**해결:**
```bash
# 기존 저장소 삭제 후 재생성
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work
./create_all_repos.sh
"
```

### 4. 인증 실패

**문제:**
```
svn: E170001: Authentication failed
```

**해결:**
```bash
# passwd 파일 확인
docker exec alpine bash -c "cat /workspace/svn-repos/project-alpha/conf/passwd"

# 올바른 사용자명과 비밀번호 사용
# 기본값: svnadmin / admin123
```

### 5. repo_list.txt 형식 오류

**문제:**
마이그레이션 실행 시 오류 발생

**해결:**
```bash
# repo_list.txt 재생성
docker exec alpine bash -c "
cd /workspace
rm -f repo_list.txt
./create_all_repos.sh
"
```

---

## 고급 사용법

### 실제 네트워크 환경에서 사용

실제 SVN 서버와 GitLab을 사용하는 경우:

#### projects.conf 수정

```ini
# 실제 SVN 서버
SVN_ADMIN_USER=myuser
SVN_ADMIN_PASS=mypassword

# 실제 프로젝트
webapp|Web Application|alice,bob|https://svn.company.com/repos/webapp/trunk|https://gitlab.company.com/team/webapp.git
api|API Server|david,eve|https://svn.company.com/repos/api/trunk|https://gitlab.company.com/team/api.git
```

#### 스크립트 수정 필요 사항

`create_repos_from_config.sh`의 `generate_repo_list()` 함수에서:

```bash
# 원격 URL 사용 시
echo "${project_name}|${svn_url}|${SVN_ADMIN_USER}|${SVN_ADMIN_PASS}|${git_url}" >> "${repo_list_file}"
```

### 대량 프로젝트 생성

```bash
# projects.conf에 100개 프로젝트 정의
# 스크립트는 모두 자동 처리
./create_repos_from_config.sh /workspace/projects.conf
```

### 백업 및 복원

```bash
# 백업
docker exec alpine bash -c "
cd /workspace
tar czf repos-backup-$(date +%Y%m%d).tar.gz svn-repos git-repos *.txt *.conf
"

# 복원
docker exec alpine bash -c "
cd /workspace
tar xzf repos-backup-20251030.tar.gz
"
```

---

## 체크리스트

### 실행 전 체크리스트

- [ ] alpine 컨테이너가 실행 중인가?
- [ ] 스크립트에 실행 권한이 있는가?
- [ ] (설정 파일 사용 시) projects.conf가 존재하는가?
- [ ] 충분한 디스크 공간이 있는가?

### 실행 후 체크리스트

- [ ] SVN 저장소가 생성되었는가?
- [ ] Git 저장소가 생성되었는가?
- [ ] repo_list.txt가 생성되었는가?
- [ ] REPOSITORY_INFO.txt가 생성되었는가?
- [ ] SVN 인증이 설정되었는가? (passwd, authz)
- [ ] SVN 초기 데이터가 커밋되었는가?

### 마이그레이션 준비 체크리스트

- [ ] repo_list.txt 형식이 올바른가?
- [ ] SVN 인증 정보가 정확한가?
- [ ] Git 저장소 URL이 올바른가?
- [ ] migration_all.sh가 실행 가능한가?

---

## 참고 자료

- SVN 공식 문서: https://svnbook.red-bean.com/
- Git 공식 문서: https://git-scm.com/doc
- migration_all.sh: SVN to Git 마이그레이션 스크립트
- MIGRATION_MANUAL.md: 상세 마이그레이션 가이드

---

**작성일:** 2025-10-30
**버전:** 1.0
