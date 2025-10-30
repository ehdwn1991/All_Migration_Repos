#!/bin/bash

# repo_list.txt 파일 포맷(각 줄):
# <GIT_PROJECT_NAME>|<SVNREPO>|<SVN_ID>|<SVN_PASS>|<GITLAB_URL>

ELAPSED_LOG="Elapsed_Time.txt"
> "$ELAPSED_LOG" # 기존 로그 초기화

migrate_repo() {
  local GIT_PROJECT_NAME="$1"
  local SVNREPO="$2"
  local SVN_ID="$3"
  local SVN_PASS="$4"
  local GITLAB_URL="$5"

  start=$(date +%s)
  svn co "$SVNREPO" "$GIT_PROJECT_NAME" --username="$SVN_ID" --password="$SVN_PASS"
  cd "$GIT_PROJECT_NAME"

  # 저자 추출 및 authors.txt 생성
  svn log -q | awk -F '|' '{print $2}' | sort -u | sed 's/^[ \t]*//' | sed 's/[ \t]*$//' | \
  while read author; do
    if [ ! -z "$author" ]; then
      echo "$author = $author <$author@cj.net>"
    fi
  done > "../$GIT_PROJECT_NAME.txt"
  cd -

  # SVN -> Git 변환
  git svn clone "$SVNREPO" --username="$SVN_ID" --authors-file="$GIT_PROJECT_NAME.txt" --no-metadata --prefix=origin "$GIT_PROJECT_NAME-git" | tee "$GIT_PROJECT_NAME.log"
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
while IFS="|" read -r GIT_PROJECT_NAME SVNREPO SVN_ID SVN_PASS GITLAB_URL; do
  migrate_repo "$GIT_PROJECT_NAME" "$SVNREPO" "$SVN_ID" "$SVN_PASS" "$GITLAB_URL" &
  pids[$i]=$!
  ((i++))
done < repo_list.txt

for pid in "${pids[@]}"; do
  wait $pid
done
echo "Done, All jobs"

