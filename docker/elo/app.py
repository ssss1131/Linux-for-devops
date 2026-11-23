from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs
import json
import os

PORT = int(os.environ.get("PORT", "8081"))
K = int(os.environ.get("ELO_K", "32"))


def new_ratings(a, b, winner):
    expected_a = 1 / (1 + 10 ** ((b - a) / 400))
    if winner == "a":
        score_a = 1
    else:
        score_a = 0
    change = round(K * (score_a - expected_a))
    return a + change, b - change


class Handler(BaseHTTPRequestHandler):
    def send_json(self, code, data):
        body = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        url = urlparse(self.path)
        if url.path == "/":
            self.send_json(200, {"service": "nc-ttp-elo", "status": "ok"})
        elif url.path == "/elo":
            q = parse_qs(url.query)
            try:
                a = int(q["a"][0])
                b = int(q["b"][0])
                winner = q["winner"][0]
            except (KeyError, ValueError):
                self.send_json(400, {"error": "use /elo?a=1000&b=1000&winner=a"})
                return
            if winner not in ("a", "b"):
                self.send_json(400, {"error": "winner must be a or b"})
                return
            new_a, new_b = new_ratings(a, b, winner)
            self.send_json(200, {"a": new_a, "b": new_b})
        else:
            self.send_json(404, {"error": "not found"})

    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)


HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
