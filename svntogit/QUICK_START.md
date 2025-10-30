# SVN to Git Migration - Quick Start Guide

이 문서는 빠르게 테스트 환경을 구축하고 마이그레이션을 실행하는 단축 가이드입니다.

## 원스텝 실행 스크립트

### 전체 테스트 환경 구축 및 마이그레이션 (복사해서 한번에 실행)

```bash
docker exec alpine bash << 'SCRIPT'
cd /workspace

# 1. 환경 초기화
rm -rf svn-repos git-repos work project-* *.txt *.log 2>/dev/null
mkdir -p svn-repos git-repos work

# 2. SVN 저장소 생성
cd svn-repos
svnadmin create project-alpha
svnadmin create project-beta
svnadmin create project-gamma
cd ..

# 3. Project Alpha 데이터 추가
cd work
svn checkout file:///workspace/svn-repos/project-alpha alpha-wc
cd alpha-wc
mkdir -p trunk/src trunk/docs
echo '# Project Alpha - Web Application' > trunk/README.md
echo 'console.log("Hello Alpha");' > trunk/src/app.js
echo '<h1>Alpha Documentation</h1>' > trunk/docs/index.html
svn add trunk
svn commit -m 'Initial commit of Project Alpha' --username alice
echo 'function greet() { console.log("Hello World"); }' >> trunk/src/app.js
svn commit -m 'Add greet function' --username alice
echo '<p>Documentation for Alpha project</p>' >> trunk/docs/index.html
svn commit -m 'Update documentation' --username bob
echo '## Features' >> trunk/README.md
echo '- Web interface' >> trunk/README.md
echo '- REST API' >> trunk/README.md
svn commit -m 'Add features to README' --username carol
cd ../..

# 4. Project Beta 데이터 추가
cd work
svn checkout file:///workspace/svn-repos/project-beta beta-wc
cd beta-wc
mkdir -p trunk/api trunk/config
echo '# Project Beta - API Server' > trunk/README.md
echo 'from flask import Flask
app = Flask(__name__)' > trunk/api/server.py
echo 'PORT=8080
HOST=0.0.0.0' > trunk/config/settings.conf
svn add trunk
svn commit -m 'Initial API server setup' --username david
echo '@app.route("/health")
def health():
    return {"status": "ok"}' >> trunk/api/server.py
svn commit -m 'Add health check endpoint' --username david
echo 'DATABASE_URL=sqlite:///db.sqlite3' >> trunk/config/settings.conf
svn commit -m 'Add database configuration' --username eve
echo '## API Endpoints' >> trunk/README.md
echo '- GET /health - Health check' >> trunk/README.md
svn commit -m 'Document API endpoints' --username frank
cd ../..

# 5. Project Gamma 데이터 추가
cd work
svn checkout file:///workspace/svn-repos/project-gamma gamma-wc
cd gamma-wc
mkdir -p trunk/migrations trunk/scripts
echo '# Project Gamma - Database Scripts' > trunk/README.md
echo 'CREATE TABLE users (id INT PRIMARY KEY, name VARCHAR(100));' > trunk/migrations/001_create_users.sql
echo '#!/bin/bash
echo "Running migrations..."' > trunk/scripts/migrate.sh
chmod +x trunk/scripts/migrate.sh
svn add trunk
svn commit -m 'Initial database scripts' --username grace
echo 'CREATE TABLE products (id INT PRIMARY KEY, name VARCHAR(100), price DECIMAL(10,2));' > trunk/migrations/002_create_products.sql
svn add trunk/migrations/002_create_products.sql
svn commit -m 'Add products table migration' --username grace
echo 'INSERT INTO users (id, name) VALUES (1, "Admin");' > trunk/migrations/003_seed_users.sql
svn add trunk/migrations/003_seed_users.sql
svn commit -m 'Add user seed data' --username henry
cd ../..

# 6. Git bare 저장소 생성
cd git-repos
git init --bare project-alpha.git
git init --bare project-beta.git
git init --bare project-gamma.git
cd ..

# 7. Work 디렉토리 정리
rm -rf work

# 8. repo_list.txt 생성
cat > repo_list.txt << 'EOF'
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|||file:///workspace/git-repos/project-alpha.git
project-beta|file:///workspace/svn-repos/project-beta/trunk|||file:///workspace/git-repos/project-beta.git
project-gamma|file:///workspace/svn-repos/project-gamma/trunk|||file:///workspace/git-repos/project-gamma.git
EOF

# 9. 마이그레이션 실행
echo "======================================"
echo "Starting SVN to Git Migration..."
echo "======================================"
./migration_all.sh

# 10. 결과 출력
echo ""
echo "======================================"
echo "Migration Complete!"
echo "======================================"
echo ""
cat Elapsed_Time.txt
echo ""
echo "=== Migration Summary ==="
for project in project-alpha project-beta project-gamma; do
  commits=$(cd ${project}-git && git rev-list --all --count)
  authors=$(wc -l < ${project}.txt)
  echo "$project: $commits commits, $authors authors"
done
SCRIPT
```

---

## 단계별 실행 (문제 발생 시 디버깅용)

### Step 1: 환경 설정
```bash
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log 2>/dev/null
mkdir -p svn-repos git-repos work
"
```

### Step 2: SVN 저장소 생성
```bash
docker exec alpine bash -c "
cd /workspace/svn-repos
svnadmin create project-alpha
svnadmin create project-beta
svnadmin create project-gamma
"
```

### Step 3: SVN 데이터 추가 (Project Alpha)
```bash
docker exec alpine bash << 'EOF'
cd /workspace/work
svn checkout file:///workspace/svn-repos/project-alpha alpha-wc
cd alpha-wc
mkdir -p trunk/src trunk/docs
echo '# Project Alpha - Web Application' > trunk/README.md
echo 'console.log("Hello Alpha");' > trunk/src/app.js
echo '<h1>Alpha Documentation</h1>' > trunk/docs/index.html
svn add trunk
svn commit -m 'Initial commit of Project Alpha' --username alice
echo 'function greet() { console.log("Hello World"); }' >> trunk/src/app.js
svn commit -m 'Add greet function' --username alice
echo '<p>Documentation for Alpha project</p>' >> trunk/docs/index.html
svn commit -m 'Update documentation' --username bob
echo '## Features
- Web interface
- REST API' >> trunk/README.md
svn commit -m 'Add features to README' --username carol
EOF
```

### Step 4: SVN 데이터 추가 (Project Beta)
```bash
docker exec alpine bash << 'EOF'
cd /workspace/work
svn checkout file:///workspace/svn-repos/project-beta beta-wc
cd beta-wc
mkdir -p trunk/api trunk/config
echo '# Project Beta - API Server' > trunk/README.md
echo 'from flask import Flask
app = Flask(__name__)' > trunk/api/server.py
echo 'PORT=8080
HOST=0.0.0.0' > trunk/config/settings.conf
svn add trunk
svn commit -m 'Initial API server setup' --username david
echo '@app.route("/health")
def health():
    return {"status": "ok"}' >> trunk/api/server.py
svn commit -m 'Add health check endpoint' --username david
echo 'DATABASE_URL=sqlite:///db.sqlite3' >> trunk/config/settings.conf
svn commit -m 'Add database configuration' --username eve
echo '## API Endpoints
- GET /health - Health check' >> trunk/README.md
svn commit -m 'Document API endpoints' --username frank
EOF
```

### Step 5: SVN 데이터 추가 (Project Gamma)
```bash
docker exec alpine bash << 'EOF'
cd /workspace/work
svn checkout file:///workspace/svn-repos/project-gamma gamma-wc
cd gamma-wc
mkdir -p trunk/migrations trunk/scripts
echo '# Project Gamma - Database Scripts' > trunk/README.md
echo 'CREATE TABLE users (id INT PRIMARY KEY, name VARCHAR(100));' > trunk/migrations/001_create_users.sql
echo '#!/bin/bash
echo "Running migrations..."' > trunk/scripts/migrate.sh
chmod +x trunk/scripts/migrate.sh
svn add trunk
svn commit -m 'Initial database scripts' --username grace
echo 'CREATE TABLE products (id INT PRIMARY KEY, name VARCHAR(100), price DECIMAL(10,2));' > trunk/migrations/002_create_products.sql
svn add trunk/migrations/002_create_products.sql
svn commit -m 'Add products table migration' --username grace
echo 'INSERT INTO users (id, name) VALUES (1, "Admin");' > trunk/migrations/003_seed_users.sql
svn add trunk/migrations/003_seed_users.sql
svn commit -m 'Add user seed data' --username henry
EOF
```

### Step 6: Git 저장소 생성
```bash
docker exec alpine bash -c "
cd /workspace/git-repos
git init --bare project-alpha.git
git init --bare project-beta.git
git init --bare project-gamma.git
"
```

### Step 7: 정리 및 설정
```bash
docker exec alpine bash -c "
cd /workspace
rm -rf work
cat > repo_list.txt << 'EOF'
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|||file:///workspace/git-repos/project-alpha.git
project-beta|file:///workspace/svn-repos/project-beta/trunk|||file:///workspace/git-repos/project-beta.git
project-gamma|file:///workspace/svn-repos/project-gamma/trunk|||file:///workspace/git-repos/project-gamma.git
EOF
"
```

### Step 8: 마이그레이션 실행
```bash
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

### Step 9: 결과 확인
```bash
docker exec alpine bash -c "
cd /workspace
echo '=== Elapsed Time ==='
cat Elapsed_Time.txt
echo ''
echo '=== Migration Summary ==='
for project in project-alpha project-beta project-gamma; do
  commits=\$(cd \${project}-git && git rev-list --all --count)
  authors=\$(wc -l < \${project}.txt)
  echo \"\$project: \$commits commits, \$authors authors\"
done
echo ''
echo '=== Project Alpha Git Log ==='
cd project-alpha-git && git log --format='%h - %an - %s'
"
```

---

## 검증 명령어 모음

### 모든 프로젝트 Git 로그 확인
```bash
docker exec alpine bash -c "
for project in project-alpha project-beta project-gamma; do
  echo \"=== \$project ===\"
  cd /workspace/\${project}-git
  git log --format='%h - %an <%ae> - %s'
  echo ''
done
"
```

### 모든 Authors 파일 확인
```bash
docker exec alpine bash -c "
for project in project-alpha project-beta project-gamma; do
  echo \"=== \$project.txt ===\"
  cat /workspace/\${project}.txt
  echo ''
done
"
```

### Bare 저장소 상태 확인
```bash
docker exec alpine bash -c "
for repo in project-alpha project-beta project-gamma; do
  echo \"=== \$repo.git ===\"
  cd /workspace/git-repos/\$repo.git
  git log --format='%h - %an - %s' --all | head -5
  echo ''
done
"
```

### 파일 구조 확인
```bash
docker exec alpine bash -c "
cd /workspace
tree -L 2 -d  # tree가 없으면: find . -type d -maxdepth 2 | sort
"
```

---

## 빠른 재시작

### 전체 초기화 후 재실행
```bash
# 1. 초기화
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log 2>/dev/null
mkdir -p svn-repos git-repos work
"

# 2. 위의 "원스텝 실행 스크립트" 다시 실행
```

### 마이그레이션 결과만 삭제하고 재실행
```bash
# Git 변환 결과만 삭제 (SVN 저장소는 유지)
docker exec alpine bash -c "
cd /workspace
rm -rf project-* git-repos *.txt *.log
mkdir -p git-repos
cd git-repos
git init --bare project-alpha.git
git init --bare project-beta.git
git init --bare project-gamma.git
cd /workspace
./migration_all.sh
"
```

---

## 실제 운영 환경 적용

### 1. repo_list.txt 실제 환경으로 수정

```bash
docker exec alpine bash -c "cat > /workspace/repo_list.txt << 'EOF'
my-webapp|https://svn.company.com/repos/webapp/trunk|svnuser|svnpass|https://gitlab.company.com/team/webapp.git
my-api|https://svn.company.com/repos/api/trunk|svnuser|svnpass|https://gitlab.company.com/team/api.git
EOF
"
```

### 2. GitLab에서 빈 저장소 미리 생성
- GitLab 웹 UI에서 프로젝트 생성
- "Initialize repository with a README" 체크 해제

### 3. 마이그레이션 실행
```bash
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

### 4. 결과 확인
```bash
# GitLab에서 확인
# https://gitlab.company.com/team/webapp/-/commits/master
```

---

## 트러블슈팅 빠른 참조

### 권한 오류
```bash
docker exec alpine bash -c "chmod +x /workspace/migration_all.sh"
```

### SVN 인증 실패
```bash
# SVN 저장소 접근 테스트
docker exec alpine bash -c "svn info https://svn.company.com/repos/webapp/trunk --username=user --password=pass"
```

### Git push 실패
```bash
# GitLab 토큰 테스트
docker exec alpine bash -c "git ls-remote https://oauth2:YOUR_TOKEN@gitlab.company.com/team/webapp.git"
```

### 특정 프로젝트만 재실행
```bash
docker exec alpine bash -c "
cd /workspace
rm -rf project-alpha project-alpha-git project-alpha.txt project-alpha.log

# repo_list.txt를 project-alpha만 남기고 수정
cat > repo_list.txt << 'EOF'
project-alpha|file:///workspace/svn-repos/project-alpha/trunk|||file:///workspace/git-repos/project-alpha.git
EOF

./migration_all.sh
"
```

---

**참고:** 자세한 설명은 MIGRATION_MANUAL.md를 참조하세요.
