#!/bin/bash

################################################################################
# SVN & Git Repository Batch Creator with Authentication
#
# 이 스크립트는 여러 개의 SVN과 Git 저장소를 한번에 생성하고
# 인증 설정을 자동으로 구성합니다.
################################################################################

set -e  # 에러 발생 시 스크립트 중단

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 로그 함수
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

################################################################################
# 설정 섹션 - 여기를 수정하세요
################################################################################

# 작업 디렉토리
WORKSPACE="/workspace"
SVN_REPOS_DIR="${WORKSPACE}/svn-repos"
GIT_REPOS_DIR="${WORKSPACE}/git-repos"
WORK_DIR="${WORKSPACE}/work"

# SVN 인증 정보
SVN_ADMIN_USER="svnadmin"
SVN_ADMIN_PASS="admin123"

# 일반 사용자 정보 (프로젝트별 접근용)
SVN_DEV_USER="developer"
SVN_DEV_PASS="dev123"

# Git 저장소 접근 정보 (repo_list.txt에 사용)
GIT_PROTOCOL="file://"  # 로컬: file://, 원격: https:// 또는 git@

# 프로젝트 목록 정의
# 형식: "프로젝트명|설명|담당자"
PROJECTS=(
    "project-alpha|Web Application|alice,bob,carol"
    "project-beta|API Server|david,eve,frank"
    "project-gamma|Database Scripts|grace,henry"
)

# 각 프로젝트별 사용자 비밀번호 (간단하게 동일 비밀번호 사용)
USER_PASSWORD="user123"

################################################################################
# 함수 정의
################################################################################

# SVN 저장소 생성 및 인증 설정
create_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Creating SVN repository: ${project_name}"

    # SVN 저장소 생성
    svnadmin create "${SVN_REPOS_DIR}/${project_name}"

    # svnserve.conf 설정
    cat > "${SVN_REPOS_DIR}/${project_name}/conf/svnserve.conf" << EOF
[general]
anon-access = none
auth-access = write
password-db = passwd
authz-db = authz
realm = ${project_name} Repository

[sasl]
use-sasl = false
EOF

    # passwd 파일 생성 (사용자 인증 정보)
    log_info "  Setting up users for ${project_name}"
    cat > "${SVN_REPOS_DIR}/${project_name}/conf/passwd" << EOF
[users]
${SVN_ADMIN_USER} = ${SVN_ADMIN_PASS}
${SVN_DEV_USER} = ${SVN_DEV_PASS}
EOF

    # 프로젝트별 사용자 추가
    IFS=',' read -ra USER_ARRAY <<< "$users"
    for user in "${USER_ARRAY[@]}"; do
        echo "${user} = ${USER_PASSWORD}" >> "${SVN_REPOS_DIR}/${project_name}/conf/passwd"
    done

    # authz 파일 생성 (권한 설정)
    cat > "${SVN_REPOS_DIR}/${project_name}/conf/authz" << EOF
[groups]
admins = ${SVN_ADMIN_USER}
developers = ${SVN_DEV_USER}
team = $(echo $users | tr ',' ' ')

[/]
@admins = rw
@developers = rw
@team = rw
* =

[${project_name}:/]
@admins = rw
@developers = rw
@team = rw
* =
EOF

    log_success "  SVN repository created: ${project_name}"
}

# Git bare 저장소 생성
create_git_repo() {
    local project_name=$1
    local description=$2

    log_info "Creating Git repository: ${project_name}"

    # Git bare 저장소 생성
    git init --bare "${GIT_REPOS_DIR}/${project_name}.git" > /dev/null 2>&1

    # 설명 추가
    echo "${description}" > "${GIT_REPOS_DIR}/${project_name}.git/description"

    # Git 설정
    cd "${GIT_REPOS_DIR}/${project_name}.git"
    git config --local receive.denyNonFastForwards false
    git config --local receive.denyDeletes false

    log_success "  Git repository created: ${project_name}.git"
}

# 초기 SVN 데이터 추가
populate_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Populating SVN repository: ${project_name}"

    # 작업 디렉토리 생성
    local wc_dir="${WORK_DIR}/${project_name}-wc"

    # SVN checkout
    svn checkout "file://${SVN_REPOS_DIR}/${project_name}" "${wc_dir}" \
        --username "${SVN_ADMIN_USER}" --password "${SVN_ADMIN_PASS}" \
        --no-auth-cache --non-interactive > /dev/null 2>&1

    cd "${wc_dir}"

    # trunk 구조 생성
    mkdir -p trunk/src trunk/docs trunk/config

    # README 생성
    cat > trunk/README.md << EOF
# ${project_name}

${description}

## Project Information
- Repository: ${project_name}
- Type: SVN
- Team: ${users}

## Directory Structure
- src/: Source code
- docs/: Documentation
- config/: Configuration files
EOF

    # 소스 파일 생성 (프로젝트 타입에 따라)
    case "${project_name}" in
        *alpha*)
            echo 'console.log("Hello from Alpha");' > trunk/src/app.js
            echo '<h1>Alpha Documentation</h1>' > trunk/docs/index.html
            ;;
        *beta*)
            echo 'from flask import Flask
app = Flask(__name__)

@app.route("/")
def home():
    return {"message": "Beta API Server"}
' > trunk/src/server.py
            echo 'PORT=8080
HOST=0.0.0.0
DEBUG=true' > trunk/config/settings.conf
            ;;
        *gamma*)
            echo 'CREATE TABLE users (
    id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);' > trunk/src/schema.sql
            echo '#!/bin/bash
echo "Running database migrations..."
' > trunk/src/migrate.sh
            chmod +x trunk/src/migrate.sh
            ;;
        *)
            echo "// ${description}" > trunk/src/main.c
            echo "# ${project_name} Documentation" > trunk/docs/README.md
            ;;
    esac

    # SVN에 추가
    svn add trunk --force > /dev/null 2>&1

    # 커밋
    svn commit -m "Initial commit: ${description}" \
        --username "${SVN_ADMIN_USER}" --password "${SVN_ADMIN_PASS}" \
        --no-auth-cache --non-interactive > /dev/null 2>&1

    log_success "  Initial data added to ${project_name}"
}

# repo_list.txt 생성
generate_repo_list() {
    local repo_list_file="${WORKSPACE}/repo_list.txt"

    log_info "Generating repo_list.txt"

    # 기존 파일 백업
    if [ -f "${repo_list_file}" ]; then
        mv "${repo_list_file}" "${repo_list_file}.bak.$(date +%Y%m%d_%H%M%S)"
    fi

    # 새 파일 생성
    > "${repo_list_file}"

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"

        local svn_url="file://${SVN_REPOS_DIR}/${project_name}/trunk"
        local git_url="${GIT_PROTOCOL}${GIT_REPOS_DIR}/${project_name}.git"

        # repo_list.txt 형식: GIT_PROJECT_NAME|SVNREPO|SVN_ID|SVN_PASS|GITLAB_URL
        echo "${project_name}|${svn_url}|${SVN_ADMIN_USER}|${SVN_ADMIN_PASS}|${git_url}" >> "${repo_list_file}"
    done

    log_success "repo_list.txt generated at ${repo_list_file}"
}

# 사용자 정보 파일 생성
create_user_info_file() {
    local info_file="${WORKSPACE}/REPOSITORY_INFO.txt"

    log_info "Creating repository information file"

    cat > "${info_file}" << EOF
################################################################################
# Repository Access Information
# Generated: $(date '+%Y-%m-%d %H:%M:%S')
################################################################################

## SVN Repositories Location
${SVN_REPOS_DIR}/

## Git Repositories Location
${GIT_REPOS_DIR}/

## SVN Authentication

### Admin User (Full Access)
Username: ${SVN_ADMIN_USER}
Password: ${SVN_ADMIN_PASS}

### Developer User (Read/Write Access)
Username: ${SVN_DEV_USER}
Password: ${SVN_DEV_PASS}

### Project-specific Users
Password: ${USER_PASSWORD}

## Projects

EOF

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"

        cat >> "${info_file}" << EOF
### ${project_name}
Description: ${description}
Team: ${users}
SVN URL: file://${SVN_REPOS_DIR}/${project_name}/trunk
Git URL: file://${GIT_REPOS_DIR}/${project_name}.git

SVN Checkout:
  svn checkout file://${SVN_REPOS_DIR}/${project_name}/trunk ${project_name} \\
    --username ${SVN_ADMIN_USER} --password ${SVN_ADMIN_PASS}

Git Clone:
  git clone file://${GIT_REPOS_DIR}/${project_name}.git

---

EOF
    done

    log_success "Repository information saved to ${info_file}"
}

# SVN 저장소 테스트
test_svn_access() {
    local project_name=$1

    log_info "Testing SVN access for ${project_name}"

    # 인증 없이 접근 시도 (실패해야 함)
    if svn info "file://${SVN_REPOS_DIR}/${project_name}/trunk" --non-interactive > /dev/null 2>&1; then
        log_warning "  Anonymous access is allowed (not secured!)"
    else
        log_success "  Anonymous access denied (secured)"
    fi

    # 관리자 계정으로 접근 시도 (성공해야 함)
    if svn info "file://${SVN_REPOS_DIR}/${project_name}/trunk" \
        --username "${SVN_ADMIN_USER}" --password "${SVN_ADMIN_PASS}" \
        --no-auth-cache --non-interactive > /dev/null 2>&1; then
        log_success "  Admin access works"
    else
        log_error "  Admin access failed"
    fi
}

# 요약 정보 출력
print_summary() {
    echo ""
    echo "================================================================================"
    log_success "All repositories created successfully!"
    echo "================================================================================"
    echo ""
    echo "Summary:"
    echo "--------"
    echo "Total Projects: ${#PROJECTS[@]}"
    echo ""

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        echo "  ✓ ${project_name}"
        echo "    - Description: ${description}"
        echo "    - Team: ${users}"
        echo "    - SVN: ${SVN_REPOS_DIR}/${project_name}"
        echo "    - Git: ${GIT_REPOS_DIR}/${project_name}.git"
        echo ""
    done

    echo "Authentication:"
    echo "---------------"
    echo "  SVN Admin: ${SVN_ADMIN_USER} / ${SVN_ADMIN_PASS}"
    echo "  SVN Developer: ${SVN_DEV_USER} / ${SVN_DEV_PASS}"
    echo "  Team Members: <username> / ${USER_PASSWORD}"
    echo ""
    echo "Files Generated:"
    echo "----------------"
    echo "  - ${WORKSPACE}/repo_list.txt"
    echo "  - ${WORKSPACE}/REPOSITORY_INFO.txt"
    echo ""
    echo "Next Steps:"
    echo "-----------"
    echo "  1. Review REPOSITORY_INFO.txt for access details"
    echo "  2. Run migration: ./migration_all.sh"
    echo "  3. Check Elapsed_Time.txt for migration results"
    echo ""
    echo "================================================================================"
}

################################################################################
# 메인 실행 로직
################################################################################

main() {
    log_info "Starting repository creation process..."
    echo ""

    # 1. 디렉토리 초기화
    log_info "Step 1: Initializing directories"
    rm -rf "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}" 2>/dev/null
    mkdir -p "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}"
    log_success "Directories initialized"
    echo ""

    # 2. SVN 저장소 생성
    log_info "Step 2: Creating SVN repositories with authentication"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    # 3. Git 저장소 생성
    log_info "Step 3: Creating Git bare repositories"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_git_repo "${project_name}" "${description}"
    done
    echo ""

    # 4. SVN 초기 데이터 추가
    log_info "Step 4: Populating SVN repositories with initial data"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        populate_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    # 5. 작업 디렉토리 정리
    log_info "Step 5: Cleaning up working directories"
    rm -rf "${WORK_DIR}"
    log_success "Working directories cleaned"
    echo ""

    # 6. repo_list.txt 생성
    log_info "Step 6: Generating configuration files"
    generate_repo_list
    create_user_info_file
    echo ""

    # 7. 접근 테스트
    log_info "Step 7: Testing repository access"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        test_svn_access "${project_name}"
    done
    echo ""

    # 8. 요약 출력
    print_summary
}

# 스크립트 실행
main "$@"
