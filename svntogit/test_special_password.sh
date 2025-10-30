#!/bin/bash

################################################################################
# 특수문자 비밀번호 테스트 스크립트
################################################################################

echo "========================================="
echo "Special Character Password Test"
echo "========================================="
echo ""

cd /workspace
rm -rf test-special svn-test git-test 2>/dev/null

# 1. SVN 저장소 생성
echo "Step 1: Creating SVN repository..."
svnadmin create svn-test

# 2. 특수문자 비밀번호 설정
SPECIAL_PASS='P@ss#w0rd!$&2024'

cat > svn-test/conf/passwd << 'EOF'
[users]
admin = P@ss#w0rd!$&2024
user1 = Simple123
EOF

cat > svn-test/conf/svnserve.conf << 'EOF'
[general]
anon-access = none
auth-access = write
password-db = passwd
EOF

echo "  Password set: P@ss#w0rd!$&2024"
echo ""

# 3. 초기 데이터 추가
echo "Step 2: Adding initial data..."
svn checkout file:///workspace/svn-test test-special --username admin --password "$SPECIAL_PASS"
cd test-special
mkdir trunk
echo "# Test Project" > trunk/README.md
svn add trunk
svn commit -m "Initial commit" --username admin --password "$SPECIAL_PASS"
cd ..

echo ""

# 4. repo_list.txt 생성 (작은따옴표 사용)
echo "Step 3: Creating repo_list.txt..."
cat > repo_list_test.txt << 'EOF'
test-project|file:///workspace/svn-test/trunk|admin|'P@ss#w0rd!$&2024'|file:///workspace/git-test.git
EOF

echo "  Content:"
cat repo_list_test.txt
echo ""

# 5. Git bare 저장소 생성
echo "Step 4: Creating Git repository..."
git init --bare git-test.git
echo ""

# 6. repo_list.txt 파싱 테스트
echo "Step 5: Testing repo_list.txt parsing..."
while IFS="|" read -r NAME URL USER PASS GIT; do
  echo "  Project: $NAME"
  echo "  User: $USER"
  echo "  Password (raw): $PASS"

  # 작은따옴표 제거
  CLEAN_PASS="${PASS#\'}"
  CLEAN_PASS="${CLEAN_PASS%\'}"
  echo "  Password (clean): $CLEAN_PASS"

  if [ "$CLEAN_PASS" = "P@ss#w0rd!$&2024" ]; then
    echo "  ✓ Password match!"
  else
    echo "  ✗ Password mismatch!"
  fi
done < repo_list_test.txt

echo ""
echo "========================================="
echo "Test Complete!"
echo "========================================="
