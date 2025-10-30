# SVN to Git Migration - Quick Reference Card

## 🚀 원스텝 실행 (가장 빠름)

```bash
# 전체 프로세스 자동화
docker exec alpine bash << 'SCRIPT'
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log 2>/dev/null
./create_all_repos.sh
./migration_all.sh
cat Elapsed_Time.txt
SCRIPT
```

---

## 📦 저장소 생성

### 방법 1: 기본 스크립트 (빠름)
```bash
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"
```

### 방법 2: 설정 파일 사용 (권장)
```bash
# 1. 설정 파일 편집
vim /Users/codex/data/docker/alpine/data/projects.conf

# 2. 저장소 생성
docker exec alpine bash -c "cd /workspace && ./create_repos_from_config.sh /workspace/projects.conf"
```

---

## 🔄 마이그레이션 실행

```bash
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

---

## 🔍 검증 명령어

### 생성된 저장소 확인
```bash
docker exec alpine bash -c "ls -la /workspace/svn-repos/ && ls -la /workspace/git-repos/"
```

### SVN 인증 정보 확인
```bash
docker exec alpine bash -c "cat /workspace/svn-repos/project-alpha/conf/passwd"
```

### repo_list.txt 확인
```bash
docker exec alpine bash -c "cat /workspace/repo_list.txt"
```

### Git 마이그레이션 결과 확인
```bash
docker exec alpine bash -c "
cd /workspace/project-alpha-git
git log --format='%h - %an - %s'
"
```

### 모든 프로젝트 Git 로그 확인
```bash
docker exec alpine bash -c "
for project in project-alpha project-beta project-gamma; do
  echo \"=== \$project ===\"
  cd /workspace/\${project}-git
  git log --format='%h - %an - %s'
  echo ''
done
"
```

---

## 🔐 기본 인증 정보

| 계정 | 사용자명 | 비밀번호 |
|-----|---------|---------|
| 관리자 | svnadmin | admin123 |
| 개발자 | developer | dev123 |
| 팀원 | alice, bob, carol... | user123 |

---

## 📝 파일 위치

```
/workspace/
├── create_all_repos.sh              # 저장소 생성 (코드 내장)
├── create_repos_from_config.sh      # 저장소 생성 (설정 파일)
├── migration_all.sh                 # SVN → Git 마이그레이션
├── projects.conf                    # 프로젝트 설정
├── repo_list.txt                    # 마이그레이션 설정 (자동 생성)
├── REPOSITORY_INFO.txt              # 저장소 정보 (자동 생성)
├── Elapsed_Time.txt                 # 마이그레이션 시간 (자동 생성)
└── project-*.log                    # 마이그레이션 로그 (자동 생성)
```

---

## 🛠️ 문제 해결

### 권한 오류
```bash
docker exec alpine bash -c "chmod +x /workspace/*.sh"
```

### 전체 초기화
```bash
docker exec alpine bash -c "
cd /workspace
rm -rf svn-repos git-repos work project-* *.txt *.log
"
```

### 마이그레이션만 재실행
```bash
docker exec alpine bash -c "
cd /workspace
rm -rf project-* Elapsed_Time.txt *.log
./migration_all.sh
"
```

---

## 📚 프로젝트 추가 (projects.conf)

```ini
# 기존 프로젝트
project-alpha|Web Application|alice,bob,carol
project-beta|API Server|david,eve,frank

# 새 프로젝트 추가 (이 형식으로 추가)
project-delta|Mobile App|john,jane,jack
project-epsilon|Data Pipeline|emma,oliver
```

---

## 🎯 일반적인 워크플로우

### 1. 첫 실행
```bash
# 1. 저장소 생성
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"

# 2. 정보 확인
docker exec alpine bash -c "cat /workspace/REPOSITORY_INFO.txt"

# 3. 마이그레이션
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"

# 4. 결과 확인
docker exec alpine bash -c "cat /workspace/Elapsed_Time.txt"
```

### 2. 프로젝트 추가 시
```bash
# 1. projects.conf 편집
vim /Users/codex/data/docker/alpine/data/projects.conf

# 2. 저장소 재생성
docker exec alpine bash -c "cd /workspace && ./create_repos_from_config.sh /workspace/projects.conf"

# 3. 마이그레이션
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

### 3. 테스트/재실행
```bash
# 1. 전체 삭제
docker exec alpine bash -c "cd /workspace && rm -rf svn-repos git-repos work project-* *.txt *.log"

# 2. 재생성
docker exec alpine bash -c "cd /workspace && ./create_all_repos.sh"

# 3. 마이그레이션
docker exec alpine bash -c "cd /workspace && ./migration_all.sh"
```

---

## 📊 상태 확인

### 전체 요약
```bash
docker exec alpine bash -c "
echo '=== SVN Repositories ==='
ls -1 /workspace/svn-repos/
echo ''
echo '=== Git Repositories ==='
ls -1 /workspace/git-repos/
echo ''
echo '=== Migration Results ==='
cat /workspace/Elapsed_Time.txt
"
```

### 특정 프로젝트 상세 정보
```bash
PROJECT=project-alpha

docker exec alpine bash -c "
echo '=== SVN Users ==='
grep '^[^#\[]' /workspace/svn-repos/${PROJECT}/conf/passwd | tail -n +2
echo ''
echo '=== SVN Files ==='
svn list file:///workspace/svn-repos/${PROJECT}/trunk --username svnadmin --password admin123
echo ''
echo '=== Git Commits ==='
cd /workspace/${PROJECT}-git && git log --oneline
"
```

---

## 🔗 유용한 링크

- MIGRATION_MANUAL.md - 상세 마이그레이션 가이드
- REPO_CREATION_GUIDE.md - 저장소 생성 상세 가이드
- QUICK_START.md - 빠른 시작 가이드
- REPOSITORY_INFO.txt - 생성된 저장소 정보 (자동 생성)

---

## 💡 팁

### SVN 데이터 확인
```bash
svn cat file:///workspace/svn-repos/PROJECT/trunk/README.md \
  --username svnadmin --password admin123
```

### Git 원격 저장소 확인
```bash
cd /workspace/project-alpha-git && git remote -v
```

### 작성자 매핑 확인
```bash
cat /workspace/project-alpha.txt
```

### 병렬 처리 비활성화 (순차 실행)
migration_all.sh의 49번째 줄에서 `&` 제거

---

**마지막 업데이트:** 2025-10-30
