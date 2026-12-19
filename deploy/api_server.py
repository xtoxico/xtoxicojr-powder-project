#!/usr/bin/env python3
"""Mini API HTTP para creaciones (con miniaturas) y estampas 3D de xtoxicojr powder project."""

import json
import os
import re
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

DATA_DIR = Path(os.environ.get("CREATIONS_DIR", "/data/creations"))
STAMPS_DIR = DATA_DIR.parent / "stamps"
DATA_DIR.mkdir(parents=True, exist_ok=True)
STAMPS_DIR.mkdir(parents=True, exist_ok=True)

ID_RE = re.compile(r"^[a-z0-9_-]{1,64}$")
MAX_BODY_BYTES = 2 * 1024 * 1024


def sanitize_id(raw: str) -> str:
    cleaned = re.sub(r"[^a-z0-9_-]+", "_", raw.strip().lower()).strip("_")
    cleaned = re.sub(r"_+", "_", cleaned)[:64]
    return cleaned or f"item_{int(time.time())}"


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

    def _parse_resource(self) -> tuple[str | None, str | None]:
        parts = [p for p in self.path.split("?")[0].split("/") if p]
        if len(parts) >= 2 and parts[0] == "api" and parts[1] in ("creations", "stamps"):
            if len(parts) == 2:
                return parts[1], None
            if len(parts) == 3 and ID_RE.match(parts[2]):
                return parts[1], parts[2]
        return None, None

    def do_GET(self) -> None:
        clean_path = self.path.split("?")[0].rstrip("/")
        if clean_path == "/api/health":
            self._send_json(200, {"ok": True})
            return

        res, cid = self._parse_resource()
        if res == "creations":
            if cid is None:
                items = []
                for p in DATA_DIR.glob("*.json"):
                    try:
                        data = json.loads(p.read_text(encoding="utf-8"))
                        items.append({
                            "id": data.get("id", p.stem),
                            "name": data.get("name", p.stem),
                            "author": str(data.get("author", "xtoxicojr")),
                            "updated_at": data.get("updated_at", ""),
                            "timestamp": int(data.get("timestamp", int(p.stat().st_mtime))),
                            "voxel_count": int(data.get("voxel_count", 0)),
                            "size_x": int(data.get("size_x", 32)),
                            "size_y": int(data.get("size_y", 32)),
                            "size_z": int(data.get("size_z", 32)),
                            "thumbnail": str(data.get("thumbnail", "")),
                        })
                    except Exception:
                        continue
                items.sort(key=lambda x: x["timestamp"], reverse=True)
                self._send_json(200, items)
                return
            target = DATA_DIR / f"{cid}.json"
            if not target.is_file():
                self._send_json(404, {"error": "Not found"})
                return
            self._send_json(200, json.loads(target.read_text(encoding="utf-8")))
            return

        if res == "stamps":
            if cid is None:
                items = []
                for p in STAMPS_DIR.glob("*.json"):
                    try:
                        data = json.loads(p.read_text(encoding="utf-8"))
                        items.append(data)
                    except Exception:
                        continue
                items.sort(key=lambda x: int(x.get("timestamp", 0)), reverse=True)
                self._send_json(200, items)
                return
            target = STAMPS_DIR / f"{cid}.json"
            if not target.is_file():
                self._send_json(404, {"error": "Not found"})
                return
            self._send_json(200, json.loads(target.read_text(encoding="utf-8")))
            return

        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        res, cid = self._parse_resource()
        if res not in ("creations", "stamps") or cid is not None:
            self._send_json(404, {"error": "Not found"})
            return

        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > MAX_BODY_BYTES:
            self._send_json(400, {"error": "Invalid payload size"})
            return

        try:
            data = json.loads(self.rfile.read(length).decode("utf-8"))
            if not isinstance(data, dict):
                self._send_json(400, {"error": "Invalid JSON object"})
                return
        except Exception:
            self._send_json(400, {"error": "Invalid JSON"})
            return

        if res == "creations" and "rle" not in data:
            self._send_json(400, {"error": "Missing rle field"})
            return
        if res == "stamps" and "cells" not in data:
            self._send_json(400, {"error": "Missing cells field"})
            return

        name = str(data.get("name", "Sin nombre")).strip() or "Sin nombre"
        item_id = sanitize_id(str(data.get("id") or name))
        data["id"] = item_id
        data["name"] = name
        data["timestamp"] = int(data.get("timestamp") or time.time())

        base_dir = DATA_DIR if res == "creations" else STAMPS_DIR
        target = base_dir / f"{item_id}.json"
        tmp = base_dir / f".{item_id}.tmp"
        tmp.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
        os.replace(tmp, target)

        self._send_json(200, {"ok": True, "id": item_id, "name": name})

    def do_DELETE(self) -> None:
        res, cid = self._parse_resource()
        if res not in ("creations", "stamps") or not cid:
            self._send_json(404, {"error": "Not found"})
            return
        base_dir = DATA_DIR if res == "creations" else STAMPS_DIR
        target = base_dir / f"{cid}.json"
        if target.is_file():
            target.unlink()
            self._send_json(200, {"ok": True, "id": cid})
            return
        self._send_json(404, {"error": "Not found"})


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    server = ThreadingHTTPServer(("0.0.0.0", port), CreationsHandler)
    print(f"[powder-api] Listening on :{port}, creations={DATA_DIR}, stamps={STAMPS_DIR}", flush=True)
    server.serve_forever()
