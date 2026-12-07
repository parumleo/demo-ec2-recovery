#!/bin/bash
set -euo pipefail
cat >/opt/recovery-app.py <<'PY'
from http.server import BaseHTTPRequestHandler, HTTPServer
class Health(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != '/health':
            self.send_error(404)
            return
        body = b'{"status":"ok","service":"recovery-app"}\n'
        self.send_response(200)
        self.send_header('Content-Type','application/json')
        self.send_header('Content-Length',str(len(body)))
        self.end_headers()
        self.wfile.write(body)
HTTPServer(('127.0.0.1', 8080),Health).serve_forever()
PY
cat >/etc/systemd/system/recovery-app.service <<'UNIT'
[Unit]
Description=Recovery lab application health endpoint
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=/usr/bin/python3 /opt/recovery-app.py
Restart=always
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now recovery-app.service
