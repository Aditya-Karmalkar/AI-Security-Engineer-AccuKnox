"""Serve sample student scores at /api/students/scores using Python's standard library."""

from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


STUDENTS = {
    "students": [
        {"name": "Asha", "scores": [82, 91, 87]},
        {"name": "Ravi", "scores": [74, 80, 78]},
        {"name": "Meera", "scores": [93, 89, 96]},
        {"name": "Kabir", "scores": [68, 75, 72]},
    ]
}


class ScoresApiHandler(BaseHTTPRequestHandler):
    def do_GET(self) -> None:
        if self.path != "/api/students/scores":
            self.send_error(404, "Endpoint not found")
            return

        response_body = json.dumps(STUDENTS).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(response_body)))
        self.end_headers()
        self.wfile.write(response_body)

    def log_message(self, format: str, *args: object) -> None:
        # Keep the sample server's console output quiet and readable.
        return


if __name__ == "__main__":
    address = ("127.0.0.1", 8000)
    print(f"Sample scores API is running at http://{address[0]}:{address[1]}/api/students/scores")
    print("Press Ctrl+C to stop it.")
    ThreadingHTTPServer(address, ScoresApiHandler).serve_forever()
