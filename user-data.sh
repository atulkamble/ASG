#!/bin/bash
# Stop if a command fails.
set -e

# 1. Install Apache.
dnf install -y httpd
# 2. Create a page that shows this instance's hostname.
printf '<h1>AWS Auto Scaling Lab</h1>\n<p>Instance hostname: %s</p>\n' \
  "$(hostname)" > /var/www/html/index.html
# 3. Start Apache now and enable it at boot.
systemctl enable --now httpd
