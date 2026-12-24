#!/usr/bin/env python3
"""Minimal non-PHP static file server for the Inception bonus website."""

import functools
import http.server
import signal
import sys

HOST = "0.0.0.0"
PORT = 8080
DIRECTORY = "/var/www/website"


def handle_sigterm(_signum, _frame):
    sys.exit(0)


def main():
    signal.signal(signal.SIGTERM, handle_sigterm)
    handler = functools.partial(
        http.server.SimpleHTTPRequestHandler,
        directory=DIRECTORY,
    )
    server = http.server.ThreadingHTTPServer((HOST, PORT), handler)
    print(f"Static website server listening on http://{HOST}:{PORT}", flush=True)
    try:
        server.serve_forever()
    except (KeyboardInterrupt, SystemExit):
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
