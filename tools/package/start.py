#!/usr/bin/env python3
"""Starts Bullet Belles on this computer only. Needs Python 3, nothing else.
   python3 start.py [port] [--quiet]     then open the address it prints"""
import functools, http.server, os, sys, threading, webbrowser
port = next((int(a) for a in sys.argv[1:] if a.isdigit()), 8000)
class Game(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, '.js': 'text/javascript', '.wasm': 'application/wasm', '.mp4': 'video/mp4', '.bin': 'application/octet-stream'}
    def log_message(self, *a): pass
where = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'game')
for port in range(port, port + 20):         # the next free one, if this one is taken
    try: server = http.server.ThreadingHTTPServer(('127.0.0.1', port), functools.partial(Game, directory=where)); break
    except OSError: pass
else: sys.exit('No free port found. Try: python3 start.py 9000')
print('Bullet Belles runs at http://127.0.0.1:%d  (Ctrl+C stops it)' % port, flush=True)
if '--quiet' not in sys.argv: threading.Timer(1, lambda: webbrowser.open('http://127.0.0.1:%d' % port)).start()
try: server.serve_forever()
except KeyboardInterrupt: pass
