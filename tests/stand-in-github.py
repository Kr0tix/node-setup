#!/usr/bin/env python3
"""For vm.sh, in place of GitHub: hands out the files of a folder.

    stand-in-github.py <port> <folder>

If "<file>.slow" stands beside a file, only its first half comes. Then "<file>.half" appears, and nothing more follows.
"""
import http.server
import os
import sys
import time


class Files(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        path = sys.argv[2] + self.path
        try:
            with open(path, "rb") as file:
                data = file.read()
        except OSError:
            self.send_error(404)
            return
        self.send_response(200)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if os.path.exists(path + ".slow"):
            self.wfile.write(data[: len(data) // 2])
            open(path + ".half", "w").close()
            time.sleep(600)
        self.wfile.write(data)


http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Files).serve_forever()
