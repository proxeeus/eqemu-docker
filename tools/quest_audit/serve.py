#!/usr/bin/env python3
"""Opens the dashboard in the browser so that findings can be ticked off there. Stop it with Ctrl-C.

    serve.py [--port 8765] [--no-open]

Every tick is saved in audit/fixes_done.json and rebuilds the reports, as "report.py fixed" and "report.py kept" do. The server
only listens on this computer, only serves audit/, and only takes changes from its own page.
"""
import argparse
import functools
import http.server
import json
import re
import threading
import urllib.request
import webbrowser

import report
from build_manifest import AUDIT

LOCK = threading.Lock()


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = dict(http.server.SimpleHTTPRequestHandler.extensions_map, **{
        ".md": "text/plain; charset=utf-8", ".json": "application/json; charset=utf-8"})

    def own_page(self):
        """Other websites open in the browser must not reach this server."""
        hosts = {"%s:%d" % (h, self.server.server_port) for h in ("localhost", "127.0.0.1")}
        origin = self.headers.get("Origin")
        return self.headers.get("Host") in hosts and (origin is None or origin in {"http://" + h for h in hosts})

    def answer(self, code, data):
        body = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self):
        if not self.own_page():
            return self.answer(403, {"error": "not allowed"})
        if self.path == "/api/ping":
            return self.answer(200, {"app": "quest-audit"})
        if self.path.split("?")[0] == "/":
            self.path = "/dashboard.html"
        super().do_GET()

    def do_POST(self):
        if not self.own_page() or self.headers.get("Content-Type") != "application/json":
            return self.answer(403, {"error": "not allowed"})
        try:
            size = int(self.headers.get("Content-Length") or 0)
            if self.path != "/api/mark" or not 0 < size < 100000:
                return self.answer(404, {"error": "unknown request"})
            ask = json.loads(self.rfile.read(size))
            fids, kind, on, note = ask["fids"], ask["kind"], ask["on"], str(ask.get("note") or "")[:500]
            if kind not in ("fixed", "kept") or not isinstance(on, bool):
                raise ValueError("bad mark")
            if not fids or not all(re.match(r"^[a-z0-9]+-[0-9a-f]{6}$", f) for f in fids):
                raise ValueError("bad finding ids")
            with LOCK:
                self.answer(200, report.change(fids, kind, on, note))
        except (KeyError, TypeError, ValueError) as e:
            self.answer(400, {"error": str(e)})

    def log_message(self, *args):
        pass


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--no-open", action="store_true")
    a = ap.parse_args()
    url = "http://localhost:%d/" % a.port
    try:
        server = http.server.ThreadingHTTPServer(("127.0.0.1", a.port), functools.partial(Handler, directory=AUDIT))
    except OSError:
        try:
            with urllib.request.urlopen(url + "api/ping", timeout=2) as r:
                ours = json.load(r).get("app") == "quest-audit"
        except (OSError, ValueError):
            ours = False
        if not ours:
            raise SystemExit("Port %d is used by another program. Try: serve.py --port %d" % (a.port, a.port + 1))
        print("The dashboard is already running at " + url)
        if not a.no_open:
            webbrowser.open(url)
        return
    report.render()
    print("Quest audit dashboard: %s\nLeave this window open while you use it. Ctrl-C stops it; everything is saved as you tick." % url)
    if not a.no_open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print()


if __name__ == "__main__":
    main()
