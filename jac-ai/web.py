#!/usr/bin/env python3
"""Phone-facing web page for the jac-ai assistant.

Serves web/index.html and forwards requests to the Jac API that is started
with `jac start main.jac -n`. Every request must carry the secret access token
in the X-Access-Token header.

Run it on the computer that hosts the assistant, and reach it from your phone
over a private network such as Tailscale. Do not expose the port to the internet.

Environment variables:
  AI_ACCESS_TOKEN  required, at least 16 characters
  JAC_API          default http://127.0.0.1:8000
  PORT             default 8080

Standard library only.
"""

import hmac
import http.server
import json
import os
import pathlib
import sys
import urllib.error
import urllib.request

API = os.environ.get("JAC_API", "http://127.0.0.1:8000").rstrip("/")
PORT = int(os.environ.get("PORT", "8080"))
TOKEN = os.environ.get("AI_ACCESS_TOKEN", "")
WEB_DIR = pathlib.Path(__file__).resolve().parent / "web"
MAX_BODY = 8000  # bytes; a question never needs more
DENIED = "ACCESS_DENIED"  # what the Jac API reports when the token is wrong (see main.jac)

if len(TOKEN) < 16:
    sys.exit("Set AI_ACCESS_TOKEN to a secret of at least 16 characters before starting.")


def _json(status: int, payload: dict) -> tuple[int, bytes, str]:
    return status, json.dumps(payload).encode(), "application/json"


class Handler(http.server.BaseHTTPRequestHandler):
    server_version = "jac-ai-web"

    def _send(self, status: int, body: bytes, ctype: str) -> None:
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def _authorised(self) -> bool:
        given = self.headers.get("X-Access-Token", "")
        return hmac.compare_digest(given.encode(), TOKEN.encode())

    def _call_api(self, walker: str, payload: dict) -> tuple[int, dict]:
        # The Jac API checks the same secret on every call, so forward it.
        body = {**payload, "token": TOKEN}
        req = urllib.request.Request(
            f"{API}/walker/{walker}",
            data=json.dumps(body).encode(),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=300) as resp:
                data = json.loads(resp.read())
        except (urllib.error.URLError, OSError, ValueError):
            return 502, {"error": "The assistant is not reachable. Is `jac start main.jac -n` running?"}
        if not data.get("ok"):
            return 502, {"error": "The assistant returned an error."}
        reports = data.get("data", {}).get("reports", [])
        if reports and reports[0] == DENIED:
            return 502, {"error": "The assistant rejected the access token. Set AI_ACCESS_TOKEN to the same value for web.py and the API."}
        return 200, {"reports": reports}

    def do_GET(self) -> None:
        if self.path in ("/", "/index.html"):
            page = (WEB_DIR / "index.html").read_bytes()
            return self._send(200, page, "text/html; charset=utf-8")
        if self.path == "/api/history":
            if not self._authorised():
                return self._send(*_json(401, {"error": "Wrong or missing access token"}))
            status, result = self._call_api("History", {})
            if status != 200:
                return self._send(*_json(status, result))
            reports = result["reports"]
            messages = reports[0] if reports else []
            if any(m.get("role") == "error" for m in messages):
                return self._send(*_json(502, {"error": "The assistant rejected the access token. Set AI_ACCESS_TOKEN to the same value for web.py and the API."}))
            return self._send(*_json(200, {"messages": messages}))
        return self._send(404, b"Not found", "text/plain")

    def do_POST(self) -> None:
        if self.path != "/api/ask":
            return self._send(*_json(404, {"error": "Not found"}))
        if not self._authorised():
            return self._send(*_json(401, {"error": "Wrong or missing access token"}))
        length = int(self.headers.get("Content-Length", "0") or 0)
        if length <= 0 or length > MAX_BODY:
            return self._send(*_json(400, {"error": "Message is empty or too long"}))
        try:
            question = json.loads(self.rfile.read(length)).get("question", "")
        except (ValueError, AttributeError):
            return self._send(*_json(400, {"error": "Send JSON with a question"}))
        if not isinstance(question, str) or not question.strip():
            return self._send(*_json(400, {"error": "Message is empty"}))
        status, result = self._call_api("Ask", {"question": question.strip()})
        if status != 200:
            return self._send(*_json(status, result))
        reports = result["reports"]
        return self._send(*_json(200, {"answer": reports[0] if reports else ""}))  # DENIED is handled in _call_api

    def log_message(self, fmt: str, *args: object) -> None:
        pass  # keep the terminal quiet; the chat itself is the record


if __name__ == "__main__":
    print(f"Serving on port {PORT}. Open it from your phone over your private network.")
    http.server.ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
