# SVN to Git Migration 완전 가이드

이 매뉴얼은 alpine 컨테이너에서 SVN 저장소를 Git으로 마이그레이션하는 전체 과정을 단계별로 설명합니다.

## 목차
1. [환경 준비](#1-환경-준비)
2. [테스트 환경 구축](#2-테스트-환경-구축)
3. [SVN 저장소 생성](#3-svn-저장소-생성)
4. [프로젝트별 데이터 추가](#4-프로젝트별-데이터-추가)
5. [Git 저장소 생성](#5-git-저장소-생성)
6. [마이그레이션 설정](#6-마이그레이션-설정)
7. [마이그레이션 실행](#7-마이그레이션-실행)
8. [결과 검증](#8-결과-검증)
9. [문제 해결](#9-문제-해결)

---

## 1. 환경 준비

### 1.1 컨테이너 상태 확인

```bash
docker ps -a --filter "name=alpine"
```

**예상 출력:**
```
CONTAINER ID   IMAGE                 COMMAND       CREATED         STATUS         PORTS     NAMES
b7d125515755   alpine-utils:3.22.2   "/bin/bash"   2 minutes ago   Up 2 minutes             alpine
```

### 1.2 필수 도구 확인

```bash
docker exec alpine bash -c "which bash && which svn && which git && which awk && which sed"
```

**예상 출력:**
```
/bin/bash
/usr/bin/svn
/usr/bin/git
/usr/bin/awk
/bin/sed
```

### 1.3 git-svn 확인

```bash
docker exec alpine bash -c "git svn --version"
```

**예상 출력:**
```
git-svn version 2.49.1 (svn 1.14.5)
```

---

## 2. 테스트 환경 구축

### 2.1 디렉토리 구조 생성

```bash
docker exec alpine bash -c "cd /workspace && mkdir -p svn-repos git-repos work && ls -la"
```

**예상 출력:**
```
drwxr-xr-x    7 root     root           224 Oct 30 13:26 .
drwxr-xr-x    1 root     root          4096 Oct 30 13:16 ..
drwxr-xr-x    2 root     root            64 Oct 30 13:26 git-repos
-rwxr-xr-x    1 root     root          1614 Oct 30 13:17 migration_all.sh
-rw-r--r--    1 root     root             0 Oct 30 13:21 repo_list.txt
drwxr-xr-x    2 root     root            64 Oct 30 13:26 svn-repos
drwxr-xr-x    2 root     root            64 Oct 30 13:26 work
```

**설명:**
- `svn-repos/`: SVN 저장소들이 위치할 디렉토리
- `git-repos/`: Git bare 저장소들이 위치할 디렉토리
- `work/`: SVN checkout 작업 공간

---

## 3. SVN 저장소 생성

### 3.1 3개의 SVN 저장소 생성

```bash
docker exec alpine bash -c "
cd /workspace/svn-repos
svnadmin create project-alpha
svnadmin create project-beta
svnadmin create project-gamma
ls -la
"
```

**예상 출력:**
```
total 0
drwxr-xr-x    5 root     root           160 Oct 30 13:26 .
drwxr-xr-x    7 root     root           224 Oct 30 13:26 ..
drwxr-xr-x    8 root     root           256 Oct 30 13:26 project-alpha
drwxr-xr-x    8 root     root           256 Oct 30 13:26 project-beta
drwxr-xr-x    8 root     root           256 Oct 30 13:26 project-gamma
```

**설명:**
- `svnadmin create`: SVN 저장소를 생성하는 명령어
- 각 프로젝트는 독립적인 SVN 저장소로 관리됨

---

## 4. 프로젝트별 데이터 추가

### 4.1 Project Alpha (Web Application) 초기화

```bash
docker exec alpine bash -c "
cd /workspace/work

# SVN 체크아웃
svn checkout file:///workspace/svn-repos/project-alpha alpha-wc
cd alpha-wc

# 디렉토리 구조 생성
mkdir -p trunk/src trunk/docs

# 파일 생성
echo '# Project Alpha - Web Application' > trunk/README.md
echo 'console.log(\"Hello Alpha\");' > trunk/src/app.js
echo '<h1>Alpha Documentation</h1>' > trunk/docs/index.html

# SVN에 추가 및 커밋
svn add trunk
svn commit -m 'Initial commit of Project Alpha' --username alice
"
```

**예상 출력:**
```
Checked out revision 0.
A         trunk
A         trunk/src
A         trunk/src/app.js
A         trunk/docs
A         trunk/docs/index.html
A         trunk/README.md
Adding         trunk
Adding         trunk/README.md
Adding         trunk/docs
Adding         trunk/docs/index.html
Adding         trunk/src
Adding         trunk/src/app.js
Transmitting file data ...done
Committing transaction...
Committed revision 1.
```

### 4.2 Project Alpha 추가 커밋

```bash
docker exec alpine bash -c "
cd /workspace/work/alpha-wc/trunk

# Alice의 두 번째 커밋
echo 'function greet() { console.log(\"Hello World\"); }' >> src/app.js
svn commit -m 'Add greet function' --username alice

# Bob의 커밋
echo '<p>Documentation for Alpha project</p>' >> docs/index.html
svn commit -m 'Update documentation' --username bob

# Carol의 커밋
echo '## Features' >> README.md
echo '- Web interface' >> README.md
echo '- REST API' >> README.md
svn commit -m 'Add features to README' --username carol

echo 'Project Alpha 완료'
"
```

**예상 출력:**
```
Sending        src/app.js
Transmitting file data .done
Committing transaction...
Committed revision 2.
Sending        docs/index.html
Transmitting file data .done
Committing transaction...
Committed revision 3.
Sending        README.md
Transmitting file data .done
Committing transaction...
Committed revision 4.
Project Alpha 완료
```

### 4.3 Project Beta (API Server) 초기화 및 커밋

```bash
docker exec alpine bash -c "
cd /workspace/work

# SVN 체크아웃
svn checkout file:///workspace/svn-repos/project-beta beta-wc
cd beta-wc

# 초기 구조 생성
mkdir -p trunk/api trunk/config
echo '# Project Beta - API Server' > trunk/README.md
echo 'from flask import Flask\napp = Flask(__name__)' > trunk/api/server.py
echo 'PORT=8080\nHOST=0.0.0.0' > trunk/config/settings.conf

# 초기 커밋
svn add trunk
svn commit -m 'Initial API server setup' --username david

# David의 추가 커밋
echo '@app.route(\"/health\")\ndef health():\n    return {\"status\": \"ok\"}' >> trunk/api/server.py
svn commit -m 'Add health check endpoint' --username david

# Eve의 커밋
echo 'DATABASE_URL=sqlite:///db.sqlite3' >> trunk/config/settings.conf
svn commit -m 'Add database configuration' --username eve

# Frank의 커밋
echo '## API Endpoints' >> trunk/README.md
echo '- GET /health - Health check' >> trunk/README.md
svn commit -m 'Document API endpoints' --username frank

echo 'Project Beta 완료'
"
```

**예상 출력:**
```
Checked out revision 0.
[... SVN 작업 출력 ...]
Committed revision 1.
Committed revision 2.
Committed revision 3.
Committed revision 4.
Project Beta 완료
```

### 4.4 Project Gamma (Database Scripts) 초기화 및 커밋

```bash
docker exec alpine bash -c "
cd /workspace/work

# SVN 체크아웃
svn checkout file:///workspace/svn-repos/project-gamma gamma-wc
cd gamma-wc

# 초기 구조 생성
mkdir -p trunk/migrations trunk/scripts
echo '# Project Gamma - Database Scripts' > trunk/README.md
echo 'CREATE TABLE users (id INT PRIMARY KEY, name VARCHAR(100));' > trunk/migrations/001_create_users.sql
echo '#!/bin/bash\necho \"Running migrations...\"' > trunk/scripts/migrate.sh
chmod +x trunk/scripts/migrate.sh

# 초기 커밋
svn add trunk
svn commit -m 'Initial database scripts' --username grace

# Grace의 추가 커밋
echo 'CREATE TABLE products (id INT PRIMARY KEY, name VARCHAR(100), price DECIMAL(10,2));' > trunk/migrations/002_create_products.sql
svn add trunk/migrations/002_create_products.sql
svn commit -m 'Add products table migration' --username grace

# Henry의 커밋
echo 'INSERT INTO users (id, name) VALUES (1, \"Admin\");' > trunk/migrations/003_seed_users.sql
svn add trunk/migrations/003_seed_users.sql
svn commit -m 'Add user seed data' --username henry

echo 'Project Gamma 완료'
"
```

**예상 출력:**
```
Checked out revision 0.
[... SVN 작업 출력 ...]
Committed revision 1.
Committed revision 2.
Committed revision 3.
Project Gamma 완료
```

---

## 5. Git 저장소 생성

### 5.1 Bare Git 저장소 3개 생성

```bash
docker exec alpine bash -c "
cd /workspace/git-repos
git init --bare project-alpha.git
git init --bare project-beta.git
git init --bare project-gamma.git
ls -la
"
```

**예상 출력:**
```
Initialized empty Git repository in /workspace/git-repos/project-alpha.git/
Initialized empty Git repository in /workspace/git-repos/project-beta.git/
Initialized empty Git repository in /workspace/git-repos/project-gamma.git/
total 0
drwxr-xr-x    5 root     root           160 Oct 30 13:27 .
drwxr-xr-x    7 root     root           224 Oct 30 13:26 ..
drwxr-xr-x    9 root     root           288 Oct 30 13:27 project-alpha.git
drwxr-xr-x    9 root     root           288 Oct 30 13:27 project-beta.git
drwxr-xr-x    9 root     root           288 Oct 30 13:27 project-gamma.git
```

**설명:**
- `--bare`: 작업 디렉토리 없이 Git 메타데이터만 저장하는 저장소
- 일반적으로 중앙 저장소(GitLab, GitHub)에서 사용하는 형식

---

## 6. 마이그레이션 설정

### 6.1 작업 디렉토리 정리

```bash
docker exec alpine bash -c "
cd /workspace
rm -rf work
ls -la
"
```

### 6.2 repo_list.txt 작성

```bash
docker exec alpine bash -c "cat > /workspace/repo_list.txt << 'EOF'
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|||file:///workspace/git-repos/project-alpha.git
project-beta|file:///workspace/svn-repos/project-beta/trunk|||file:///workspace/git-repos/project-beta.git
project-gamma|file:///workspace/svn-repos/project-gamma/trunk|||file:///workspace/git-repos/project-gamma.git
EOF
"
```

### 6.3 repo_list.txt 확인

```bash
docker exec alpine bash -c "cat /workspace/repo_list.txt"
```

**예상 출력:**
```
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|||file:///workspace/git-repos/project-alpha.git
project-beta|file:///workspace/svn-repos/project-beta/trunk|||file:///workspace/git-repos/project-beta.git
project-gamma|file:///workspace/svn-repos/project-gamma/trunk|||file:///workspace/git-repos/project-gamma.git
```

**파일 형식 설명:**
```
<GIT_PROJECT_NAME>|<SVNREPO>|<SVN_ID>|<SVN_PASS>|<GITLAB_URL>
```
- `GIT_PROJECT_NAME`: Git 프로젝트 이름
- `SVNREPO`: SVN 저장소 URL
- `SVN_ID`: SVN 인증 ID (비어있으면 인증 없음)
- `SVN_PASS`: SVN 인증 비밀번호
- `GITLAB_URL`: Git 원격 저장소 URL

---

## 7. 마이그레이션 실행

### 7.1 migration_all.sh 스크립트 확인

```bash
docker exec alpine bash -c "cat /workspace/migration_all.sh"
```

### 7.2 마이그레이션 실행

```bash
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

**예상 출력 (요약):**
```
A    project-alpha/README.md
A    project-alpha/docs/index.html
A    project-alpha/src/app.js
Checked out revision 4.

[... 여러 프로젝트 병렬 처리 ...]

Initialized empty Git repository in /workspace/project-alpha-git/.git/
r1 = aeb541649282fdace9c2fd5f8367b73d66f72ee7 (refs/remotes/origingit-svn)
r2 = 546cf8d491a8fdd55935d15b0e14e5bcf7d70f1c (refs/remotes/origingit-svn)
r3 = d751563d460080773f49e6951e30a9c3035ce7e3 (refs/remotes/origingit-svn)
r4 = afc1a3298610ea7f0bb510e3c66193dc7e637f14 (refs/remotes/origingit-svn)

To file:///workspace/git-repos/project-alpha.git
 * [new branch]      master -> master

Done, All jobs
```

**설명:**
- 3개 프로젝트가 병렬로 처리됨
- 각 프로젝트별로 SVN checkout → authors.txt 생성 → git svn clone → push 수행

### 7.3 실행 시간 확인

```bash
docker exec alpine bash -c "cat /workspace/Elapsed_Time.txt"
```

**예상 출력:**
```
project-gamma Elapsed Time 00:00:03

project-beta Elapsed Time 00:00:03

project-alpha Elapsed Time 00:00:03
```

---

## 8. 결과 검증

### 8.1 생성된 파일 확인

```bash
docker exec alpine bash -c "
cd /workspace
echo '=== Generated Files ==='
ls -lh | grep -E '(txt|log)$'
"
```

**예상 출력:**
```
=== Generated Files ===
-rw-r--r--    1 root     root         110 Oct 30 13:28 Elapsed_Time.txt
-rw-r--r--    1 root     root         463 Oct 30 13:28 project-alpha.log
-rw-r--r--    1 root     root          81 Oct 30 13:28 project-alpha.txt
-rw-r--r--    1 root     root         478 Oct 30 13:28 project-beta.log
-rw-r--r--    1 root     root          81 Oct 30 13:28 project-beta.txt
-rw-r--r--    1 root     root         437 Oct 30 13:28 project-gamma.log
-rw-r--r--    1 root     root          58 Oct 30 13:28 project-gamma.txt
-rw-r--r--    1 root     root         327 Oct 30 13:27 repo_list.txt
```

### 8.2 Authors 파일 확인

```bash
docker exec alpine bash -c "
echo '=== Project Alpha Authors ==='
cat /workspace/project-alpha.txt
echo ''
echo '=== Project Beta Authors ==='
cat /workspace/project-beta.txt
echo ''
echo '=== Project Gamma Authors ==='
cat /workspace/project-gamma.txt
"
```

**예상 출력:**
```
=== Project Alpha Authors ===
alice = alice <alice@cj.net>
bob = bob <bob@cj.net>
carol = carol <carol@cj.net>

=== Project Beta Authors ===
david = david <david@cj.net>
eve = eve <eve@cj.net>
frank = frank <frank@cj.net>

=== Project Gamma Authors ===
grace = grace <grace@cj.net>
henry = henry <henry@cj.net>
```

### 8.3 Git 히스토리 확인 - Project Alpha

```bash
docker exec alpine bash -c "
cd /workspace/project-alpha-git
echo '=== Git Log ==='
git log --format='%h - %an <%ae> - %s'
"
```

**예상 출력:**
```
=== Git Log ===
afc1a32 - carol <carol@cj.net> - Add features to README
d751563 - bob <bob@cj.net> - Update documentation
546cf8d - alice <alice@cj.net> - Add greet function
aeb5416 - alice <alice@cj.net> - Initial commit of Project Alpha
```

### 8.4 Git 히스토리 확인 - Project Beta

```bash
docker exec alpine bash -c "
cd /workspace/project-beta-git
git log --format='%h - %an <%ae> - %s'
"
```

**예상 출력:**
```
c8bae8d - frank <frank@cj.net> - Document API endpoints
5b002f0 - eve <eve@cj.net> - Add database configuration
f0b58bb - david <david@cj.net> - Add health check endpoint
d847c4d - david <david@cj.net> - Initial API server setup
```

### 8.5 Git 히스토리 확인 - Project Gamma

```bash
docker exec alpine bash -c "
cd /workspace/project-gamma-git
git log --format='%h - %an <%ae> - %s'
"
```

**예상 출력:**
```
f332e8b - henry <henry@cj.net> - Add user seed data
6f86ab2 - grace <grace@cj.net> - Add products table migration
af982da - grace <grace@cj.net> - Initial database scripts
```

### 8.6 Bare Git 저장소 확인

```bash
docker exec alpine bash -c "
echo '=== Checking Bare Git Repositories ==='
for repo in project-alpha project-beta project-gamma; do
  echo ''
  echo \"=== \$repo.git ===\"
  cd /workspace/git-repos/\$repo.git
  git log --format='%h - %an - %s' --all | head -5
done
"
```

**예상 출력:**
```
=== Checking Bare Git Repositories ===

=== project-alpha.git ===
afc1a32 - carol - Add features to README
d751563 - bob - Update documentation
546cf8d - alice - Add greet function
aeb5416 - alice - Initial commit of Project Alpha

=== project-beta.git ===
c8bae8d - frank - Document API endpoints
5b002f0 - eve - Add database configuration
f0b58bb - david - Add health check endpoint
d847c4d - david - Initial API server setup

=== project-gamma.git ===
f332e8b - henry - Add user seed data
6f86ab2 - grace - Add products table migration
af982da - grace - Initial database scripts
```

### 8.7 파일 내용 검증

```bash
docker exec alpine bash -c "
cd /workspace/project-alpha-git
echo '=== README.md ==='
cat README.md
echo ''
echo '=== app.js ==='
cat src/app.js
"
```

**예상 출력:**
```
=== README.md ===
# Project Alpha - Web Application
## Features
- Web interface
- REST API

=== app.js ===
console.log("Hello Alpha");
function greet() { console.log("Hello World"); }
```

### 8.8 마이그레이션 통계

```bash
docker exec alpine bash -c "
cd /workspace
echo '=== Migration Summary ==='
echo 'Total projects migrated: 3'
echo ''
for project in project-alpha project-beta project-gamma; do
  commits=\$(cd \${project}-git && git rev-list --all --count)
  authors=\$(wc -l < \${project}.txt)
  echo \"\$project: \$commits commits, \$authors authors\"
done
"
```

**예상 출력:**
```
=== Migration Summary ===
Total projects migrated: 3

project-alpha: 4 commits, 3 authors
project-beta: 4 commits, 3 authors
project-gamma: 3 commits, 2 authors
```

---

## 9. 문제 해결

### 9.1 "permission denied" 오류

**증상:**
```
bash: ./migration_all.sh: Permission denied
```

**해결 방법:**
```bash
docker exec alpine bash -c "chmod +x /workspace/migration_all.sh"
```

### 9.2 SVN 저장소 접근 오류

**증상:**
```
svn: E170000: URL 'file:///...' non-existent in revision X
```

**해결 방법:**
- SVN 저장소 경로가 올바른지 확인
- trunk 디렉토리가 존재하는지 확인
```bash
docker exec alpine bash -c "svn ls file:///workspace/svn-repos/project-alpha/"
```

### 9.3 Git push 실패

**증상:**
```
fatal: Could not read from remote repository
```

**해결 방법:**
- Git bare 저장소 경로 확인
- 저장소가 제대로 초기화되었는지 확인
```bash
docker exec alpine bash -c "ls -la /workspace/git-repos/project-alpha.git/"
```

### 9.4 Authors 매핑 오류

**증상:**
```
Author: (no author) not defined in authors file
```

**해결 방법:**
- authors.txt 파일에 모든 SVN 작성자가 포함되어 있는지 확인
- SVN 로그에서 작성자 목록 재확인
```bash
docker exec alpine bash -c "
cd /workspace/project-alpha
svn log -q | awk -F '|' '{print \$2}' | sort -u
"
```

### 9.5 병렬 처리 중 오류

**문제:** 여러 프로젝트가 동시에 처리되어 로그가 섞임

**해결 방법:** 순차 처리하려면 스크립트 수정
```bash
# migration_all.sh 의 49번째 줄에서 & 제거
migrate_repo "$GIT_PROJECT_NAME" "$SVNREPO" "$SVN_ID" "$SVN_PASS" "$GITLAB_URL"
# 대신:
# migrate_repo "$GIT_PROJECT_NAME" "$SVNREPO" "$SVN_ID" "$SVN_PASS" "$GITLAB_URL" &
```

---

## 10. 실제 환경 적용 가이드

### 10.1 실제 SVN 저장소 사용

repo_list.txt 수정:
```bash
cat > /workspace/repo_list.txt << 'EOF'
my-project|https://svn.example.com/repos/my-project/trunk|myuser|mypassword|https://gitlab.example.com/team/my-project.git
another-project|https://svn.example.com/repos/another/trunk|myuser|mypassword|https://gitlab.example.com/team/another.git
EOF
```

### 10.2 GitLab Personal Access Token 사용

```bash
# HTTPS로 GitLab에 푸시할 때
cat > /workspace/repo_list.txt << 'EOF'
my-project|https://svn.example.com/repos/my-project/trunk|svnuser|svnpass|https://oauth2:YOUR_TOKEN@gitlab.example.com/team/my-project.git
EOF
```

### 10.3 SSH 키 사용 (추천)

```bash
# SSH 키를 컨테이너에 마운트
docker cp ~/.ssh/id_rsa alpine:/root/.ssh/

# repo_list.txt에 SSH URL 사용
cat > /workspace/repo_list.txt << 'EOF'
my-project|https://svn.example.com/repos/my-project/trunk|svnuser|svnpass|git@gitlab.example.com:team/my-project.git
EOF
```

### 10.4 대용량 저장소 처리

리비전 수가 많은 경우 git svn clone 시 시간 제한:
```bash
# migration_all.sh 30번째 줄 수정
timeout 3600 git svn clone "$SVNREPO" --username="$SVN_ID" --authors-file="$GIT_PROJECT_NAME.txt" --no-metadata --prefix=origin "$GIT_PROJECT_NAME-git" | tee "$GIT_PROJECT_NAME.log"
```

---

## 11. 정리 및 재실행

### 11.1 마이그레이션 결과물 정리

```bash
docker exec alpine bash -c "
cd /workspace
rm -rf project-* *.txt *.log
ls -la
"
```

### 11.2 모든 것 초기화하고 다시 시작

```bash
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log
mkdir -p svn-repos git-repos work
ls -la
"
```

---

## 12. 체크리스트

마이그레이션 전 확인사항:

- [ ] alpine 컨테이너가 실행 중인가?
- [ ] 필수 도구(bash, svn, git, git-svn)가 설치되어 있는가?
- [ ] SVN 저장소 접근 권한이 있는가?
- [ ] GitLab/GitHub 저장소가 생성되어 있는가?
- [ ] Git push 권한(토큰 또는 SSH 키)이 설정되어 있는가?
- [ ] repo_list.txt가 올바른 형식으로 작성되어 있는가?
- [ ] migration_all.sh에 실행 권한이 있는가?

마이그레이션 후 확인사항:

- [ ] Elapsed_Time.txt에 모든 프로젝트의 실행 시간이 기록되었는가?
- [ ] 각 프로젝트별 .log 파일이 생성되었는가?
- [ ] 각 프로젝트별 .txt (authors) 파일이 생성되었는가?
- [ ] git log로 커밋 히스토리가 올바르게 변환되었는가?
- [ ] 작성자 정보가 정확하게 매핑되었는가?
- [ ] 모든 파일이 Git 저장소에 존재하는가?
- [ ] Git 원격 저장소에 푸시가 완료되었는가?

---

## 부록 A: 유용한 명령어

### SVN 관련

```bash
# SVN 저장소 정보 확인
svn info file:///workspace/svn-repos/project-alpha/trunk

# SVN 로그 확인
svn log -l 10 file:///workspace/svn-repos/project-alpha/trunk

# SVN 작성자 목록 확인
svn log -q file:///workspace/svn-repos/project-alpha/trunk | awk -F '|' '{print $2}' | sort -u
```

### Git 관련

```bash
# Git 커밋 개수 확인
git rev-list --all --count

# Git 작성자 목록 확인
git log --format='%an' | sort -u

# Git 브랜치 확인
git branch -a

# Git 원격 저장소 확인
git remote -v

# Git 태그 확인
git tag -l
```

### 디버깅

```bash
# 스크립트 디버그 모드 실행
bash -x /workspace/migration_all.sh

# 특정 프로젝트만 수동 실행
cd /workspace
GIT_PROJECT_NAME="project-alpha"
SVNREPO="file:///workspace/svn-repos/project-alpha/trunk"
SVN_ID=""
SVN_PASS=""
GITLAB_URL="file:///workspace/git-repos/project-alpha.git"

# 단계별 실행
svn co "$SVNREPO" "$GIT_PROJECT_NAME" --username="$SVN_ID" --password="$SVN_PASS"
cd "$GIT_PROJECT_NAME"
svn log -q | awk -F '|' '{print $2}' | sort -u | sed 's/^[ \t]*//' | sed 's/[ \t]*$//' | while read author; do if [ ! -z "$author" ]; then echo "$author = $author <$author@cj.net>"; fi; done > "../$GIT_PROJECT_NAME.txt"
cd ..
git svn clone "$SVNREPO" --username="$SVN_ID" --authors-file="$GIT_PROJECT_NAME.txt" --no-metadata --prefix=origin "$GIT_PROJECT_NAME-git"
cd "$GIT_PROJECT_NAME-git"
git remote add origin "$GITLAB_URL"
git push --all origin
git push --tags origin
```

---

## 부록 B: 스크립트 커스터마이징

### 작성자 이메일 도메인 변경

migration_all.sh의 24번째 줄 수정:
```bash
# 기존
echo "$author = $author <$author@cj.net>"

# 변경
echo "$author = $author <$author@yourcompany.com>"
```

### 브랜치 구조 유지

SVN의 표준 레이아웃(trunk, branches, tags) 사용 시:
```bash
# 30번째 줄 수정
git svn clone "$SVNREPO" --username="$SVN_ID" --authors-file="$GIT_PROJECT_NAME.txt" --stdlayout --prefix=origin "$GIT_PROJECT_NAME-git"
```

---

**작성일:** 2025-10-30
**버전:** 1.0
**테스트 환경:** alpine-utils:3.22.2, git 2.49.1, svn 1.14.5
