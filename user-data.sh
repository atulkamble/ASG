#!/bin/bash
set -e

dnf install -y httpd

cat > /var/www/html/index.html <<HTML
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>AWS Auto Scaling Lab</title>
</head>
<body>
  <h1>AWS Auto Scaling Lab</h1>
  <p>Instance hostname: $(hostname)</p>
</body>
</html>
HTML

systemctl enable --now httpd
