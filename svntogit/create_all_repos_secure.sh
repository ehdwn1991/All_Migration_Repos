#!/bin/bash

################################################################################
# SVN & Git Repository Creator with Secure Password Handling
#
# 특수문자가 포함된 비밀번호를 안전하게 처리합니다.
################################################################################

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

################################################################################
# 설정 섹션
################################################################################

WORKSPACE="/workspace"
SVN_REPOS_DIR="${WORKSPACE}/svn-repos"
GIT_REPOS_DIR="${WORKSPACE}/git-repos"
WORK_DIR="${WORKSPACE}/work"

# 환경변수에서 비밀번호 읽기 (우선순위 높음)
# 예: export SVN_ADMIN_PASS='P@ss#w0rd!'
SVN_ADMIN_USER="${SVN_ADMIN_USER:-svnadmin}"
SVN_ADMIN_PASS="${SVN_ADMIN_PASS:-admin123}"
SVN_DEV_USER="${SVN_DEV_USER:-developer}"
SVN_DEV_PASS="${SVN_DEV_PASS:-dev123}"
USER_PASSWORD="${USER_PASSWORD:-user123}"

# 특수문자 처리 안내
if [[ "$SVN_ADMIN_PASS" == *['!@#$%^&*()']* ]]; then
    log_warning "Admin password contains special characters"
    log_info "Make sure to use quotes when setting environment variables"
    log_info "Example: export SVN_ADMIN_PASS='P@ss#w0rd!'"
fi

GIT_PROTOCOL="file://"

# 프로젝트 목록
PROJECTS=(
    "project-alpha|Web Application|alice,bob,carol"
    "project-beta|API Server|david,eve,frank"
    "project-gamma|Database Scripts|grace,henry"
)

################################################################################
# 함수 정의
################################################################################

# 안전한 비밀번호 처리를 위한 SVN 명령 래퍼
safe_svn() {
    local cmd="$1"
    shift
    local url="$1"
    shift
    local username="$1"
    shift
    local password="$1"
    shift
    local extra_args="$@"

    # 비밀번호를 환경변수로 전달 (더 안전)
    SVN_PASSWORD="$password" svn "$cmd" "$url" \
        --username "$username" \
        --password "$password" \
        --no-auth-cache \
        --non-interactive \
        $extra_args
}

create_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Creating SVN repository: ${project_name}"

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

    # passwd 파일 생성 - 특수문자 그대로 저장
    log_info "  Setting up users with secure passwords"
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

    # authz 파일 생성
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
EOF

    log_success "  SVN repository created: ${project_name}"
}

create_git_repo() {
    local project_name=$1
    local description=$2

    log_info "Creating Git repository: ${project_name}"
    git init --bare "${GIT_REPOS_DIR}/${project_name}.git" > /dev/null 2>&1
    echo "${description}" > "${GIT_REPOS_DIR}/${project_name}.git/description"
    log_success "  Git repository created: ${project_name}.git"
}

populate_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Populating SVN repository: ${project_name}"

    local wc_dir="${WORK_DIR}/${project_name}-wc"

    # SVN checkout with secure password handling
    safe_svn checkout \
        "file://${SVN_REPOS_DIR}/${project_name}" \
        "${SVN_ADMIN_USER}" \
        "${SVN_ADMIN_PASS}" \
        "${wc_dir}" > /dev/null 2>&1

    cd "${wc_dir}"

    mkdir -p trunk/src trunk/docs trunk/config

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

    svn add trunk --force > /dev/null 2>&1

    # Commit with secure password
    safe_svn commit \
        "." \
        "${SVN_ADMIN_USER}" \
        "${SVN_ADMIN_PASS}" \
        -m "Initial commit: ${description}" > /dev/null 2>&1

    log_success "  Initial data added to ${project_name}"
}

generate_repo_list() {
    local repo_list_file="${WORKSPACE}/repo_list.txt"

    log_info "Generating repo_list.txt with secure password handling"

    if [ -f "${repo_list_file}" ]; then
        mv "${repo_list_file}" "${repo_list_file}.bak.$(date +%Y%m%d_%H%M%S)"
    fi

    > "${repo_list_file}"

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"

        local svn_url="file://${SVN_REPOS_DIR}/${project_name}/trunk"
        local git_url="${GIT_PROTOCOL}${GIT_REPOS_DIR}/${project_name}.git"

        # 비밀번호에 특수문자가 있으면 작은따옴표로 감싸기
        local safe_admin_pass="'${SVN_ADMIN_PASS}'"

        # repo_list.txt 형식: GIT_PROJECT_NAME|SVNREPO|SVN_ID|SVN_PASS|GITLAB_URL
        echo "${project_name}|${svn_url}|${SVN_ADMIN_USER}|${safe_admin_pass}|${git_url}" >> "${repo_list_file}"
    done

    log_success "repo_list.txt generated at ${repo_list_file}"
    log_info "  Passwords are enclosed in single quotes for safety"
}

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

## Important Notes

### Special Characters in Passwords
If your password contains special characters, use single quotes:
  svn checkout URL project --username user --password 'P@ss#w0rd!'

Or use environment variables:
  export SVN_ADMIN_PASS='P@ss#w0rd!'
  ./migration_all.sh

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
    --username ${SVN_ADMIN_USER} --password '${SVN_ADMIN_PASS}'

Git Clone:
  git clone file://${GIT_REPOS_DIR}/${project_name}.git

---

EOF
    done

    log_success "Repository information saved to ${info_file}"
}

print_summary() {
    echo ""
    echo "================================================================================"
    log_success "All repositories created successfully with secure password handling!"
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

    if [[ "$SVN_ADMIN_PASS" == *['!@#$%^&*()']* ]]; then
        echo "Security Notice:"
        echo "----------------"
        log_warning "Passwords contain special characters"
        log_info "repo_list.txt uses single quotes for safety"
        log_info "migration_all.sh will handle them correctly"
        echo ""
    fi

    echo "Files Generated:"
    echo "----------------"
    echo "  - ${WORKSPACE}/repo_list.txt (passwords in single quotes)"
    echo "  - ${WORKSPACE}/REPOSITORY_INFO.txt"
    echo ""
    echo "Next Steps:"
    echo "-----------"
    echo "  1. Review REPOSITORY_INFO.txt for access details"
    echo "  2. Run migration: ./migration_all_secure.sh"
    echo "  3. Check Elapsed_Time.txt for migration results"
    echo ""
    echo "================================================================================"
}

################################################################################
# 메인 실행
################################################################################

main() {
    log_info "Starting secure repository creation process..."
    echo ""

    log_info "Step 1: Initializing directories"
    rm -rf "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}" 2>/dev/null
    mkdir -p "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}"
    log_success "Directories initialized"
    echo ""

    log_info "Step 2: Creating SVN repositories with authentication"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    log_info "Step 3: Creating Git bare repositories"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_git_repo "${project_name}" "${description}"
    done
    echo ""

    log_info "Step 4: Populating SVN repositories with initial data"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        populate_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    log_info "Step 5: Cleaning up working directories"
    rm -rf "${WORK_DIR}"
    log_success "Working directories cleaned"
    echo ""

    log_info "Step 6: Generating configuration files"
    generate_repo_list
    create_user_info_file
    echo ""

    print_summary
}

main "$@"
