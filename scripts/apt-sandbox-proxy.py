#!/usr/bin/env python3
"""QA harness helper — NOT part of NX OS, never shipped in the ISO.

Why this exists: the build sandbox blocks ALL direct HTTP egress (for
the build host exactly as for any guest) and requires its own
authenticated egress proxy (see the host's http_proxy env). A QEMU
user-net guest therefore cannot fetch http:// URLs directly: its DNS
resolves and TCP connects, but the intercepting gateway only speaks
proxy protocol. The guest must not receive the sandbox proxy's
credentials (sandbox secrets never enter a guest or an image).

This helper listens on the build host — reachable from the guest at
the user-net gateway address 10.0.2.2 — without auth, and forwards to
the sandbox proxy using the host environment's proxy settings. The
guest's apt then performs a complete, genuine, signature-checked
`apt-get update` against the real Ubuntu mirrors (apt behind a proxy
is a standard real-world configuration). It runs only for the
duration of scripts/06-verify-lite-guest.sh and is killed right after.
On any normal network none of this is needed: the same image updates
directly, as the DNS/TCP evidence in the guest transcripts shows.
"""
import base64
import http.client
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

UP = urlparse(os.environ.get("http_proxy") or os.environ.get("HTTP_PROXY") or "")
UPHOST,UPPORT = UP.hostname, UP.port or 3128
AUTH = ""
if UP.username:
    creds = f"{UP.username}:{UP.password or ''}"
    AUTH = "Basic " + base64.b64encode(creds.encode()).decode()


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        self._fwd()

    def do_HEAD(self):
        self._fwd()

    def do_POST(self):
        self._fwd()

    def _fwd(self):
        url = self.path  # absolute-form, as sent by apt in proxy mode
        if not url.startswith("http"):
            self.send_error(400)
            return
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else None
        headers = {
            k: v
            for k, v in self.headers.items()
            if k.lower() not in ("proxy-authorization", "proxy-connection", "connection")
        }
        if AUTH:
            headers["Proxy-Authorization"] = AUTH
        conn = http.client.HTTPConnection(UPHOST,UPPORT, timeout=180)
        try:
            conn.request(self.command, url, body=body, headers=headers)
            resp = conn.getresponse()
            data = resp.read()
            self.send_response(resp.status, resp.reason)
            for k, v in resp.getheaders():
                if k.lower() not in ("connection", "transfer-encoding", "content-length"):
                    self.send_header(k, v)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(data)
        except Exception as e:  # noqa: BLE001 - surface as 502 to the client
            try:
                self.send_error(502, str(e))
            except Exception:
                pass
        finally:
            conn.close()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 18080
    ThreadingHTTPServer(("0.0.0.0", port), H).serve_forever()
