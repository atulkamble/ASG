#!/bin/bash
dnf install -y httpd
systemctl enable --now httpd
cat > /var/www/html/index.html <<HTML
<h1>AWS Auto Scaling Practice</h1>
<h2>Webserver: $(hostname)</h2>
<p>This EC2 instance was launched from an Auto Scaling Group.</p>
HTML
