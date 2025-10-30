#!/bin/bash

################################################################################
# SVN & Git Repository Creator (Config File Version)
#
# projects.conf 파일에서 프로젝트 목록을 읽어서 저장소를 생성합니다.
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

# 설정 파일 경로
CONFIG_FILE="${1:-/workspace/projects.conf}"

if [ ! -f "${CONFIG_FILE}" ]; then
    log_error "Configuration file not found: ${CONFIG_FILE}"
    echo ""
    echo "Usage: $0 [config_file]"
    echo ""
    echo "Example:"
    echo "  $0 /workspace/projects.conf"
    echo ""
    exit 1
fi

log_info "Loading configuration from: ${CONFIG_FILE}"

# 설정 파일 읽기
WORKSPACE="/workspace"
SVN_REPOS_DIR="${WORKSPACE}/svn-repos"
GIT_REPOS_DIR="${WORKSPACE}/git-repos"
WORK_DIR="${WORKSPACE}/work"

# 설정 파일에서 변수 읽기
while IFS='=' read -r key value; do
    # 주석과 빈 줄 무시
    [[ $key =~ ^#.*$ ]] && continue
    [[ -z $key ]] && continue

    # 공백 제거
    key=$(echo "$key" | tr -d '[:space:]')
    value=$(echo "$value" | tr -d '[:space:]')

    case "$key" in
        SVN_ADMIN_USER) SVN_ADMIN_USER="$value" ;;
        SVN_ADMIN_PASS) SVN_ADMIN_PASS="$value" ;;
        SVN_DEV_USER) SVN_DEV_USER="$value" ;;
        SVN_DEV_PASS) SVN_DEV_PASS="$value" ;;
        USER_PASSWORD) USER_PASSWORD="$value" ;;
    esac
done < "${CONFIG_FILE}"

# 프로젝트 목록 읽기
PROJECTS=()
while IFS='|' read -r project_name description users; do
    # 주석과 빈 줄 무시
    [[ $project_name =~ ^#.*$ ]] && continue
    [[ -z $project_name ]] && continue

    # 설정 변수 줄 무시
    [[ $project_name =~ ^[A-Z_]+=.*$ ]] && continue

    PROJECTS+=("${project_name}|${description}|${users}")
done < "${CONFIG_FILE}"

log_success "Loaded ${#PROJECTS[@]} projects from config"
echo ""

################################################################################
# 함수 정의
################################################################################

create_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Creating SVN repository: ${project_name}"

    svnadmin create "${SVN_REPOS_DIR}/${project_name}"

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

    cat > "${SVN_REPOS_DIR}/${project_name}/conf/passwd" << EOF
[users]
${SVN_ADMIN_USER} = ${SVN_ADMIN_PASS}
${SVN_DEV_USER} = ${SVN_DEV_PASS}
EOF

    IFS=',' read -ra USER_ARRAY <<< "$users"
    for user in "${USER_ARRAY[@]}"; do
        echo "${user} = ${USER_PASSWORD}" >> "${SVN_REPOS_DIR}/${project_name}/conf/passwd"
    done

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

    log_success "  SVN repository created with authentication"
}

create_git_repo() {
    local project_name=$1
    local description=$2

    log_info "Creating Git repository: ${project_name}"
    git init --bare "${GIT_REPOS_DIR}/${project_name}.git" > /dev/null 2>&1
    echo "${description}" > "${GIT_REPOS_DIR}/${project_name}.git/description"
    log_success "  Git repository created"
}

populate_svn_repo() {
    local project_name=$1
    local description=$2
    local users=$3

    log_info "Adding initial data to: ${project_name}"

    local wc_dir="${WORK_DIR}/${project_name}-wc"

    svn checkout "file://${SVN_REPOS_DIR}/${project_name}" "${wc_dir}" \
        --username "${SVN_ADMIN_USER}" --password "${SVN_ADMIN_PASS}" \
        --no-auth-cache --non-interactive > /dev/null 2>&1

    cd "${wc_dir}"
    mkdir -p trunk/src trunk/docs trunk/config

    cat > trunk/README.md << EOF
# ${project_name}

${description}

## Project Information
- Repository: ${project_name}
- Team: ${users}

## Directory Structure
- src/: Source code
- docs/: Documentation
- config/: Configuration files
EOF

    echo "// ${description}" > trunk/src/main.txt
    echo "# Documentation" > trunk/docs/index.md

    svn add trunk --force > /dev/null 2>&1
    svn commit -m "Initial commit: ${description}" \
        --username "${SVN_ADMIN_USER}" --password "${SVN_ADMIN_PASS}" \
        --no-auth-cache --non-interactive > /dev/null 2>&1

    log_success "  Initial data committed"
}

generate_repo_list() {
    local repo_list_file="${WORKSPACE}/repo_list.txt"
    log_info "Generating repo_list.txt"

    if [ -f "${repo_list_file}" ]; then
        mv "${repo_list_file}" "${repo_list_file}.bak.$(date +%Y%m%d_%H%M%S)"
    fi

    > "${repo_list_file}"

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        local svn_url="file://${SVN_REPOS_DIR}/${project_name}/trunk"
        local git_url="file://${GIT_REPOS_DIR}/${project_name}.git"
        echo "${project_name}|${svn_url}|${SVN_ADMIN_USER}|${SVN_ADMIN_PASS}|${git_url}" >> "${repo_list_file}"
    done

    log_success "repo_list.txt generated"
}

create_user_info_file() {
    local info_file="${WORKSPACE}/REPOSITORY_INFO.txt"
    log_info "Creating repository information file"

    cat > "${info_file}" << EOF
################################################################################
# Repository Access Information
# Generated: $(date '+%Y-%m-%d %H:%M:%S')
# Config: ${CONFIG_FILE}
################################################################################

## Authentication

SVN Admin: ${SVN_ADMIN_USER} / ${SVN_ADMIN_PASS}
SVN Developer: ${SVN_DEV_USER} / ${SVN_DEV_PASS}
Team Members: <username> / ${USER_PASSWORD}

## Projects

EOF

    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        cat >> "${info_file}" << EOF
### ${project_name}
Description: ${description}
Team: ${users}
SVN: file://${SVN_REPOS_DIR}/${project_name}/trunk
Git: file://${GIT_REPOS_DIR}/${project_name}.git

Checkout:
  svn checkout file://${SVN_REPOS_DIR}/${project_name}/trunk ${project_name} \\
    --username ${SVN_ADMIN_USER} --password ${SVN_ADMIN_PASS}

---

EOF
    done

    log_success "Repository info saved"
}

print_summary() {
    echo ""
    echo "================================================================================"
    log_success "All repositories created successfully!"
    echo "================================================================================"
    echo ""
    echo "Projects: ${#PROJECTS[@]}"
    echo ""
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        echo "  ✓ ${project_name} - ${description}"
    done
    echo ""
    echo "Files:"
    echo "  - ${WORKSPACE}/repo_list.txt"
    echo "  - ${WORKSPACE}/REPOSITORY_INFO.txt"
    echo ""
    echo "Next: ./migration_all.sh"
    echo "================================================================================"
}

################################################################################
# 메인 실행
################################################################################

main() {
    log_info "Starting repository creation from config..."
    echo ""

    log_info "Step 1: Initializing directories"
    rm -rf "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}" 2>/dev/null
    mkdir -p "${SVN_REPOS_DIR}" "${GIT_REPOS_DIR}" "${WORK_DIR}"
    log_success "Directories ready"
    echo ""

    log_info "Step 2: Creating SVN repositories"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    log_info "Step 3: Creating Git repositories"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        create_git_repo "${project_name}" "${description}"
    done
    echo ""

    log_info "Step 4: Adding initial data"
    for project_info in "${PROJECTS[@]}"; do
        IFS='|' read -r project_name description users <<< "$project_info"
        populate_svn_repo "${project_name}" "${description}" "${users}"
    done
    echo ""

    log_info "Step 5: Cleaning up"
    rm -rf "${WORK_DIR}"
    log_success "Cleanup complete"
    echo ""

    log_info "Step 6: Generating configuration files"
    generate_repo_list
    create_user_info_file
    echo ""

    print_summary
}

main "$@"
