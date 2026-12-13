"""Tiny stand-in for the Supabase REST API, used by supabase_keep_alive_test.sh.

Answers each request with the next status from MOCK_STATUSES (the last one
repeats) and appends one line per request to MOCK_LOG.
"""
import http.server
import json
import os
import sys

statuses = [int(s) for s in os.environ['MOCK_STATUSES'].split(',')]
log_path = os.environ['MOCK_LOG']
count = 0


class Handler(http.server.BaseHTTPRequestHandler):
    def _answer(self):
        global count
        status = statuses[min(count, len(statuses) - 1)]
        count += 1
        length = int(self.headers.get('Content-Length') or 0)
        self.rfile.read(length)
        with open(log_path, 'a', encoding='utf-8') as log:
            log.write(json.dumps({
                'method': self.command,
                'path': self.path,
                'apikey': self.headers.get('apikey'),
                'authorization': self.headers.get('Authorization'),
            }) + '\n')
        body = b'"2026-01-01T00:00:00+00:00"' if status == 200 else b'{"message":"mock failure"}'
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    do_GET = _answer
    do_POST = _answer

    def log_message(self, *args):
        pass


server = http.server.HTTPServer(('127.0.0.1', 0), Handler)
print(server.server_address[1], flush=True)
sys.stdout.close()
server.serve_forever()
