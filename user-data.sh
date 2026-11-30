#!/bin/bash
set -e

dnf install -y httpd
printf '<h1>AWS Auto Scaling Lab</h1>\n<p>Instance hostname: %s</p>\n' \
  "$(hostname)" > /var/www/html/index.html
systemctl enable --now httpd
