#!/usr/bin/env python3
"""Mini API HTTP para guardar y compartir creaciones de xtoxicojr powder project."""

import json
import os
import re
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

DATA_DIR = Path(os.environ.get("CREATIONS_DIR", "/data/creations"))
DATA_DIR.mkdir(parents=True, exist_ok=True)

ID_RE = re.compile(r"^[a-z0-9_-]{1,64}$")
MAX_BODY_BYTES = 2 * 1024 * 1024


def sanitize_id(raw: str) -> str:
    cleaned = re.sub(r"[^a-z0-9_-]+", "_", raw.strip().lower()).strip("_")
    cleaned = re.sub(r"_+", "_", cleaned)[:64]
    return cleaned or f"creacion_{int(time.time())}"


class CreationsHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args) -> None:
        print(f"[powder-api] {self.address_string()} - {fmt % args}", flush=True)

    def _send_json(self, status: int, payload) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _parse_id_from_path(self) -> str | None:
        parts = [p for p in self.path.split("?")[0].split("/") if p]
        if len(parts) == 3 and parts[0] == "api" and parts[1] == "creations":
            cid = parts[2]
            if ID_RE.match(cid):
                return cid
        return None

    def do_GET(self) -> None:
        clean_path = self.path.split("?")[0].rstrip("/")
        if clean_path == "/api/health":
            self._send_json(200, {"ok": True})
            return

        if clean_path == "/api/creations":
            items = []
            for p in DATA_DIR.glob("*.json"):
                try:
                    data = json.loads(p.read_text(encoding="utf-8"))
                    items.append({
                        "id": data.get("id", p.stem),
                        "name": data.get("name", p.stem),
                        "updated_at": data.get("updated_at", ""),
                        "timestamp": int(data.get("timestamp", int(p.stat().st_mtime))),
                        "voxel_count": int(data.get("voxel_count", 0)),
                        "size_x": int(data.get("size_x", 32)),
                        "size_y": int(data.get("size_y", 32)),
                        "size_z": int(data.get("size_z", 32)),
                    })
                except Exception:
                    continue
            items.sort(key=lambda x: x["timestamp"], reverse=True)
            self._send_json(200, items)
            return

        cid = self._parse_id_from_path()
        if cid:
            target = DATA_DIR / f"{cid}.json"
            if not target.is_file():
                self._send_json(404, {"error": "Not found"})
                return
            try:
                data = json.loads(target.read_text(encoding="utf-8"))
                self._send_json(200, data)
            except Exception:
                self._send_json(500, {"error": "Corrupted file"})
            return

        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        clean_path = self.path.split("?")[0].rstrip("/")
        if clean_path != "/api/creations":
            self._send_json(404, {"error": "Not found"})
            return

        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > MAX_BODY_BYTES:
            self._send_json(400, {"error": "Invalid payload size"})
            return

        try:
            raw = self.rfile.read(length)
            data = json.loads(raw.decode("utf-8"))
            if not isinstance(data, dict) or "rle" not in data:
                self._send_json(400, {"error": "Missing rle field"})
                return
        except Exception:
            self._send_json(400, {"error": "Invalid JSON"})
            return

        name = str(data.get("name", "Mi creación")).strip() or "Mi creación"
        cid = sanitize_id(str(data.get("id") or name))
        data["id"] = cid
        data["name"] = name
        data["timestamp"] = int(data.get("timestamp") or time.time())

        target = DATA_DIR / f"{cid}.json"
        tmp = DATA_DIR / f".{cid}.tmp"
        tmp.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        os.replace(tmp, target)

        self._send_json(200, {
            "ok": True,
            "id": cid,
            "name": name,
            "voxel_count": int(data.get("voxel_count", 0)),
        })

    def do_DELETE(self) -> None:
        cid = self._parse_id_from_path()
        if not cid:
            self._send_json(404, {"error": "Not found"})
            return
        target = DATA_DIR / f"{cid}.json"
        if target.is_file():
            target.unlink()
            self._send_json(200, {"ok": True, "id": cid})
            return
        self._send_json(404, {"error": "Not found"})


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    server = ThreadingHTTPServer(("0.0.0.0", port), CreationsHandler)
    print(f"[powder-api] Listening on :{port}, storing creations in {DATA_DIR}", flush=True)
    server.serve_forever()
