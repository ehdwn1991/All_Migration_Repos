#!/bin/bash

################################################################################
# SVN to Git Migration Script with Secure Password Handling
#
# repo_list.txt 형식 (작은따옴표로 감싼 비밀번호 지원):
# <GIT_PROJECT_NAME>|<SVNREPO>|<SVN_ID>|'<SVN_PASS>'|<GITLAB_URL>
################################################################################

ELAPSED_LOG="Elapsed_Time.txt"
> "$ELAPSED_LOG"

# 비밀번호에서 작은따옴표 제거 함수
clean_password() {
    local pass="$1"
    # 앞뒤 작은따옴표 제거
    pass="${pass#\'}"  # 앞의 ' 제거
    pass="${pass%\'}"  # 뒤의 ' 제거
    echo "$pass"
}

migrate_repo() {
  local GIT_PROJECT_NAME="$1"
  local SVNREPO="$2"
  local SVN_ID="$3"
  local SVN_PASS="$4"
  local GITLAB_URL="$5"

  # 비밀번호 클리닝 (작은따옴표 제거)
  SVN_PASS=$(clean_password "$SVN_PASS")

  start=$(date +%s)

  # SVN checkout - 비밀번호를 큰따옴표로 감싸서 안전하게 전달
  svn co "$SVNREPO" "$GIT_PROJECT_NAME" \
    --username="$SVN_ID" \
    --password="$SVN_PASS" \
    --no-auth-cache --non-interactive

  cd "$GIT_PROJECT_NAME"

  # 저자 추출 및 authors.txt 생성
  svn log -q --username="$SVN_ID" --password="$SVN_PASS" --no-auth-cache --non-interactive | \
  awk -F '|' '{print $2}' | \
  sort -u | \
  sed 's/^[ \t]*//' | \
  sed 's/[ \t]*$//' | \
  while read author; do
    if [ ! -z "$author" ]; then
      echo "$author = $author <$author@cj.net>"
    fi
  done > "../$GIT_PROJECT_NAME.txt"

  cd -

  # SVN -> Git 변환 - 비밀번호 안전하게 전달
  git svn clone "$SVNREPO" \
    --username="$SVN_ID" \
    --authors-file="$GIT_PROJECT_NAME.txt" \
    --no-metadata \
    --prefix=origin \
    "$GIT_PROJECT_NAME-git" | tee "$GIT_PROJECT_NAME.log"

  cd "$GIT_PROJECT_NAME-git"
  git remote add origin "$GITLAB_URL"
  git push --all origin
  git push --tags origin
  cd -

  end=$(date +%s)
  elapsed=$((end - start))
  hour=$((elapsed / 3600))
  min=$(((elapsed % 3600) / 60))
  sec=$((elapsed % 60))
  printf -v elapsed_hms "%02d:%02d:%02d\n" $hour $min $sec
  echo "$GIT_PROJECT_NAME Elapsed Time $elapsed_hms" >> "$ELAPSED_LOG"
}

i=0
pids=()

# repo_list.txt 읽기 - 작은따옴표가 포함된 비밀번호 처리
while IFS="|" read -r GIT_PROJECT_NAME SVNREPO SVN_ID SVN_PASS GITLAB_URL; do
  # 빈 줄이나 주석 무시
  [[ -z "$GIT_PROJECT_NAME" || "$GIT_PROJECT_NAME" =~ ^#.*$ ]] && continue

  migrate_repo "$GIT_PROJECT_NAME" "$SVNREPO" "$SVN_ID" "$SVN_PASS" "$GITLAB_URL" &
  pids[$i]=$!
  ((i++))
done < repo_list.txt

# 모든 백그라운드 작업 대기
for pid in "${pids[@]}"; do
  wait $pid
done

echo "Done, All jobs"
