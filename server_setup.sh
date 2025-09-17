#!/bin/bash

echo "🚀 탄생 스마트팜 - 완전 자동 서버 설치"
echo "GitHub: https://github.com/dolkim85/tansaeng-web"
echo "=========================================="

# 권한 확인
if [ "$EUID" -ne 0 ]; then
    echo "❌ root 권한이 필요합니다. sudo를 사용해주세요."
    exit 1
fi

# 시스템 업데이트
echo "📦 시스템 패키지 업데이트 중..."
apt update -y
apt upgrade -y

# 필수 패키지 설치
echo "🔧 웹서버 스택 설치 중..."
apt install -y apache2 mysql-server php libapache2-mod-php php-mysql php-gd php-mbstring php-xml php-curl php-zip
apt install -y git curl wget unzip software-properties-common

# Apache 모듈 활성화
echo "⚙️ Apache 모듈 설정 중..."
a2enmod rewrite
a2enmod ssl
a2enmod headers

# MySQL 설정
echo "🗄️ MySQL 데이터베이스 설정 중..."
systemctl start mysql
systemctl enable mysql

# 데이터베이스 생성
mysql -e "CREATE DATABASE IF NOT EXISTS tansaeng_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
mysql -e "FLUSH PRIVILEGES;"

# 기존 웹 디렉토리 백업 및 삭제
echo "📁 웹 디렉토리 준비 중..."
if [ -d "/var/www/html" ]; then
    rm -rf /var/www/html.backup 2>/dev/null
    mv /var/www/html /var/www/html.backup
fi

# GitHub에서 소스코드 클론
echo "📥 GitHub에서 최신 소스코드 다운로드 중..."
cd /var/www/
git clone https://github.com/dolkim85/tansaeng-web.git html

# 파일 권한 설정
echo "🔐 파일 권한 설정 중..."
chown -R www-data:www-data /var/www/html/
chmod -R 755 /var/www/html/
find /var/www/html -type f -name "*.php" -exec chmod 644 {} \;

# 업로드 디렉토리 권한
mkdir -p /var/www/html/uploads
chmod -R 777 /var/www/html/uploads/

# Apache 가상호스트 설정
echo "🌐 Apache 가상호스트 설정 중..."
cat > /etc/apache2/sites-available/tansaeng.conf << 'EOF'
# HTTP Virtual Host
<VirtualHost *:80>
    ServerName tansaeng.com
    ServerAlias www.tansaeng.com
    DocumentRoot /var/www/html

    <Directory /var/www/html>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog ${APACHE_LOG_DIR}/tansaeng_error.log
    CustomLog ${APACHE_LOG_DIR}/tansaeng_access.log combined
</VirtualHost>
EOF

# 기본 사이트 비활성화 및 새 사이트 활성화
a2dissite 000-default.conf 2>/dev/null
a2ensite tansaeng.conf

# Apache 재시작
echo "🔄 Apache 웹서버 재시작 중..."
systemctl restart apache2
systemctl enable apache2

# 방화벽 설정
echo "🛡️ 방화벽 설정 중..."
ufw allow 'Apache Full'
ufw allow OpenSSH
echo "y" | ufw enable

# Git 자동 배포 스크립트 생성
echo "🔄 자동 배포 시스템 설정 중..."
cat > /var/www/html/auto_deploy.sh << 'EOF'
#!/bin/bash
echo "🔄 자동 배포 시작..."
cd /var/www/html
git pull origin main
chown -R www-data:www-data /var/www/html/
chmod -R 755 /var/www/html/
systemctl reload apache2
echo "✅ 배포 완료!"
EOF

chmod +x /var/www/html/auto_deploy.sh

# 서비스 상태 확인
echo "📊 서비스 상태 확인 중..."
systemctl is-active apache2 && echo "✅ Apache: 실행 중" || echo "❌ Apache: 실행 실패"
systemctl is-active mysql && echo "✅ MySQL: 실행 중" || echo "❌ MySQL: 실행 실패"

# 최종 설정 확인
echo "🔍 설정 확인 중..."
apache2ctl configtest

echo ""
echo "🎉 서버 설치 완료!"
echo "================================="
echo "🌐 웹사이트: http://tansaeng.com"
echo "📁 프로젝트: /var/www/html"
echo "🔄 자동배포: /var/www/html/auto_deploy.sh"
echo "📝 로그: /var/log/apache2/tansaeng_error.log"
echo ""
echo "다음 단계:"
echo "1. 도메인 DNS를 새 서버 IP로 변경"
echo "2. SSL 인증서 설치 (Let's Encrypt 권장)"
echo "3. 웹사이트 접속 테스트"
echo ""
echo "✨ 설치가 성공적으로 완료되었습니다!"