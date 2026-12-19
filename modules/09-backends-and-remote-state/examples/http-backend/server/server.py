#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Minimal state server for the OpenTofu "http" backend (course demo only).

Endpoints (one state per <name>):
  GET    /state/<name>   return the stored state (404 when there is none)
  POST   /state/<name>   store the request body as the new state
  DELETE /state/<name>   delete the stored state
  LOCK   /state/<name>   take the lock (423 + current lock info if held)
  UNLOCK /state/<name>   release the lock

Every request is logged to stdout so you can watch the protocol.
Not for real use: no TLS, a single optional password, no history.
"""

import base64
import json
import os
import re
import signal
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Lock

DATA_DIR = os.environ.get("DATA_DIR", "/data")
PORT = int(os.environ.get("PORT", "8080"))
USERNAME = os.environ.get("BACKEND_USERNAME", "tofu")
PASSWORD = os.environ.get("BACKEND_PASSWORD", "")  # empty = no authentication
NAME_RE = re.compile(r"^/state/([A-Za-z0-9_.-]+)$")
GUARD = Lock()


class Handler(BaseHTTPRequestHandler):
    server_version = "tofu-http-backend-demo/1.0"

    def log_message(self, fmt, *args):
        print("%s %s" % (self.address_string(), fmt % args), flush=True)

    # ── helpers ───────────────────────────────────────────────────────────
    def _paths(self):
        path = self.path.split("?", 1)[0]
        m = NAME_RE.match(path)
        if not m:
            self._reply(404, b"unknown path\n")
            return None
        name = m.group(1)
        return (os.path.join(DATA_DIR, name + ".tfstate"),
                os.path.join(DATA_DIR, name + ".lock"))

    def _authorized(self):
        if not PASSWORD:
            return True
        expected = "Basic " + base64.b64encode(
            f"{USERNAME}:{PASSWORD}".encode()).decode()
        if self.headers.get("Authorization") == expected:
            return True
        self.send_response(401)
        self.send_header("WWW-Authenticate", 'Basic realm="tofu-state"')
        self.send_header("Content-Length", "0")
        self.end_headers()
        return False

    def _body(self):
        length = int(self.headers.get("Content-Length") or 0)
        return self.rfile.read(length) if length else b""

    def _reply(self, code, body=b"", ctype="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if body:
            self.wfile.write(body)

    def _handle(self, action):
        if not self._authorized():
            return
        paths = self._paths()
        if paths:
            with GUARD:
                action(*paths)

    # ── methods ───────────────────────────────────────────────────────────
    def do_GET(self):
        def action(state, _lock):
            if not os.path.exists(state):
                return self._reply(404)
            with open(state, "rb") as f:
                self._reply(200, f.read())
        self._handle(action)

    def do_POST(self):
        def action(state, _lock):
            with open(state, "wb") as f:
                f.write(self._body())
            self._reply(200)
        self._handle(action)

    def do_DELETE(self):
        def action(state, _lock):
            if os.path.exists(state):
                os.remove(state)
            self._reply(200)
        self._handle(action)

    def do_LOCK(self):
        def action(_state, lock):
            info = self._body()
            if os.path.exists(lock):
                with open(lock, "rb") as f:
                    return self._reply(423, f.read())  # 423 Locked + holder
            with open(lock, "wb") as f:
                f.write(info)
            self._reply(200)
        self._handle(action)

    def do_UNLOCK(self):
        def action(_state, lock):
            info = self._body()
            if not os.path.exists(lock):
                return self._reply(200)
            with open(lock, "rb") as f:
                held = json.loads(f.read() or b"{}")
            try:
                asked = json.loads(info or b"{}")
            except ValueError:
                asked = {}
            if asked.get("ID") and asked["ID"] != held.get("ID"):
                return self._reply(409, json.dumps(held).encode())
            os.remove(lock)
            self._reply(200)
        self._handle(action)


if __name__ == "__main__":
    os.makedirs(DATA_DIR, exist_ok=True)
    print(f"state server listening on :{PORT}, data in {DATA_DIR}, "
          f"auth {'on' if PASSWORD else 'off'}", flush=True)
    # PID 1 in a container ignores SIGTERM unless we handle it.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
