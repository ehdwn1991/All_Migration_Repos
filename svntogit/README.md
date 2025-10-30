# SVN to Git Migration - 빠른 사용 가이드

## 🚀 5분 안에 시작하기

### 1단계: 저장소 생성
```bash
cd /Users/codex/data/docker/alpine/data
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"
```

### 2단계: 마이그레이션 실행
```bash
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

### 3단계: 결과 확인
```bash
docker exec alpine bash -c "cat /workspace/Elapsed_Time.txt"
```

---

## 📁 주요 파일 (저장 위치: /Users/codex/data/docker/alpine/data/)

### 🔧 실행 스크립트

| 파일 | 용도 | 사용 시점 |
|------|------|----------|
| **create_all_repos.sh** | SVN/Git 저장소 자동 생성 | 처음 시작할 때 |
| **migration_all.sh** | SVN → Git 마이그레이션 | 저장소 생성 후 |
| **create_repos_from_config.sh** | 설정 파일 기반 생성 | 프로젝트 많을 때 |
| **create_all_repos_secure.sh** | 특수문자 비밀번호 지원 | 복잡한 비밀번호 |
| **migration_all_secure.sh** | 안전한 마이그레이션 | 복잡한 비밀번호 |

### ⚙️ 설정 파일

| 파일 | 내용 |
|------|------|
| **projects.conf** | 프로젝트 목록 정의 |
| **repo_list.txt** | 마이그레이션 설정 (자동 생성) |

### 📚 문서

| 파일 | 내용 |
|------|------|
| **QUICK_REFERENCE.md** | 자주 쓰는 명령어 모음 ⭐ |
| **MIGRATION_MANUAL.md** | 상세 설명서 |
| **REPO_CREATION_GUIDE.md** | 저장소 생성 가이드 |
| **SPECIAL_CHARS_GUIDE.md** | 특수문자 처리 가이드 |

---

## 🎯 실전 사용법

### Case 1: 기본 사용 (테스트)

```bash
# alpine 컨테이너에서
cd /workspace
./create_all_repos.sh          # 저장소 생성
./migration_all.sh             # 마이그레이션
cat Elapsed_Time.txt           # 결과 확인
```

**결과:**
- 3개 프로젝트 자동 생성
- SVN → Git 변환 완료
- 실행 시간 기록

---

### Case 2: 프로젝트 추가/변경

```bash
# 1. 설정 파일 편집
vim /Users/codex/data/docker/alpine/data/projects.conf

# 내용 예시:
# my-webapp|Web Application|alice,bob
# my-api|API Server|charlie,dave

# 2. 저장소 생성
docker exec alpine bash -c "
cd /workspace
./create_repos_from_config.sh /workspace/projects.conf
"

# 3. 마이그레이션
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

---

### Case 3: 특수문자 비밀번호

```bash
# 방법 1: repo_list.txt에 작은따옴표 사용
project|svn-url|user|'P@ss#w0rd!'|git-url

# 방법 2: 환경변수 사용 (권장)
docker exec alpine bash -c "
export SVN_ADMIN_PASS='P@ss#w0rd!@#'
cd /workspace
./create_all_repos_secure.sh
./migration_all_secure.sh
"
```

---

### Case 4: 실제 SVN 서버

```bash
# 1. repo_list.txt 작성
cat > /workspace/repo_list.txt << 'EOF'
webapp|https://svn.company.com/repos/webapp/trunk|myuser|mypass|https://gitlab.company.com/team/webapp.git
api|https://svn.company.com/repos/api/trunk|myuser|mypass|https://gitlab.company.com/team/api.git
EOF

# 2. 마이그레이션
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

---

## 🔐 인증 정보 (기본값)

| 계정 | 사용자명 | 비밀번호 |
|------|---------|---------|
| SVN 관리자 | svnadmin | admin123 |
| SVN 개발자 | developer | dev123 |
| 팀원 | alice, bob... | user123 |

**변경 방법:**
```bash
export SVN_ADMIN_PASS='새비밀번호'
./create_all_repos_secure.sh
```

---

## 📊 생성되는 파일

### 자동 생성됨

```
/workspace/
├── svn-repos/              # SVN 저장소들
├── git-repos/              # Git bare 저장소들
├── project-*-git/          # Git 작업 복사본
├── repo_list.txt           # 마이그레이션 설정
├── REPOSITORY_INFO.txt     # 접근 정보
├── Elapsed_Time.txt        # 실행 시간
├── project-*.txt           # 작성자 매핑
└── project-*.log           # 마이그레이션 로그
```

---

## 🛠️ 자주 쓰는 명령어

### 컨테이너 관리
```bash
# 새 컨테이너 시작
docker run -d --name alpine \
  -v /Users/codex/data/docker/alpine/data:/workspace \
  alpine-utils:3.22.2 \
  /bin/bash -c "while true; do sleep 3600; done"

# 컨테이너 접속
docker exec -it alpine bash

# 컨테이너 중지/삭제
docker stop alpine
docker rm alpine
```

### 초기화
```bash
# 전체 삭제
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log
"

# 마이그레이션 결과만 삭제
docker exec alpine bash -c "
cd /workspace
rm -rf project-* Elapsed_Time.txt *.log
"
```

### 검증
```bash
# SVN 데이터 확인
docker exec alpine bash -c "
svn list file:///workspace/svn-repos/project-alpha/trunk \
  --username svnadmin --password admin123
"

# Git 로그 확인
docker exec alpine bash -c "
cd /workspace/project-alpha-git
git log --oneline
"

# 모든 프로젝트 요약
docker exec alpine bash -c "
cd /workspace
for p in project-*-git; do
  echo \"=== \$p ===\"
  cd \$p && git log --oneline | head -3
  cd ..
done
"
```

---

## 🎓 시나리오별 가이드

### 시나리오 1: 첫 테스트
```bash
./create_all_repos.sh
./migration_all.sh
cat REPOSITORY_INFO.txt
```

### 시나리오 2: 설정 변경 후 재실행
```bash
rm -rf svn-repos git-repos project-*
vim projects.conf
./create_repos_from_config.sh projects.conf
./migration_all.sh
```

### 시나리오 3: 실제 운영
```bash
# 1. 환경변수 설정
export SVN_USER='realuser'
export SVN_PASS='real!Pass@2024'

# 2. repo_list.txt 작성
cat > repo_list.txt << EOF
prod-webapp|https://svn.company.com/webapp/trunk|\$SVN_USER|'\$SVN_PASS'|https://gitlab.company.com/webapp.git
EOF

# 3. 마이그레이션
./migration_all_secure.sh
```

---

## ⚡ 빠른 참조

### 한 줄 명령어

```bash
# 전체 프로세스 한번에
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh && ./migration_all.sh && cat Elapsed_Time.txt"

# 특정 프로젝트만 Git 로그
docker exec alpine bash -c "cd /workspace/project-alpha-git && git log --format='%h - %an - %s'"

# 모든 저장소 용량 확인
docker exec alpine bash -c "cd /workspace && du -sh svn-repos git-repos project-*-git"

# 작성자 목록 확인
docker exec alpine bash -c "cat /workspace/project-*.txt"
```

---

## 🔍 문제 해결

### 문제: 권한 오류
```bash
docker exec alpine bash -c "chmod +x /workspace/*.sh"
```

### 문제: 비밀번호에 특수문자
```bash
# repo_list.txt에서 작은따옴표 사용
project|url|user|'P@ss#w0rd!'|git-url
```

### 문제: 마이그레이션 실패
```bash
# 로그 확인
cat /workspace/project-alpha.log

# 수동 테스트
svn checkout file:///workspace/svn-repos/project-alpha/trunk test
cd test
svn log -q
```

---

## 📞 빠른 도움말

| 궁금한 것 | 보는 문서 |
|----------|----------|
| 자주 쓰는 명령어 | QUICK_REFERENCE.md |
| 특수문자 처리 | SPECIAL_CHARS_GUIDE.md |
| 상세 설명 | MIGRATION_MANUAL.md |
| 저장소 생성 | REPO_CREATION_GUIDE.md |

---

## 🎯 핵심 요약

### 할 일은 단 2개

1. **저장소 생성**
   ```bash
   ./create_all_repos.sh
   ```

2. **마이그레이션**
   ```bash
   ./migration_all.sh
   ```

### 확인할 것은 3개

1. `repo_list.txt` - 설정 확인
2. `Elapsed_Time.txt` - 실행 시간
3. `project-*-git/` - Git 저장소

---

## 💾 백업 위치

모든 파일: `/Users/codex/data/docker/alpine/data/`

```bash
# 백업
cp -r /Users/codex/data/docker/alpine/data ~/backup-$(date +%Y%m%d)

# 테스트 결과
ls -la /Users/codex/data/docker/alpine/data/test_migration/
```

---

**마지막 업데이트:** 2025-10-30
**버전:** 1.0
**상태:** ✅ Production Ready
