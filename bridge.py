#!/usr/bin/env python3
"""
EVREN <-> Claude Desktop Local Gateway Bridge (Zero External Dependencies)

Translates Claude Desktop Third-Party Inference (Gateway) `claude-*` model IDs
to EVREN LLM API model IDs over localhost (127.0.0.1:4318).

Security:
- Listens only on 127.0.0.1 (never exposed to the local network).
- Stores NO API keys on disk; forwards the Authorization header sent by
  Claude Desktop directly to https://evren-llmapi.ssyz.org.tr over TLS.
- Does not modify or patch Claude Desktop application files.
"""

import http.client
import json
import os
import ssl
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOST = os.environ.get("EVREN_BRIDGE_HOST", "127.0.0.1")
PORT = int(os.environ.get("EVREN_BRIDGE_PORT", "4318"))
UPSTREAM = os.environ.get("EVREN_UPSTREAM_HOST", "evren-llmapi.ssyz.org.tr")

MODEL_MAP = {
    "claude-sonnet-5": "deepseek-v4.1-flash",
    "claude-sonnet-4-6": "qwen3.8-flash-next",
    "claude-haiku-4-5": "gemma-4-31b",
    "claude-opus-5": "glm-5.3",
}

ADVERTISED = [
    {
        "id": "claude-sonnet-5",
        "type": "model",
        "display_name": "DeepSeek V4.1 Flash",
        "anthropic_family_tier": "sonnet",
        "is_family_default": True,
    },
    {
        "id": "claude-sonnet-4-6",
        "type": "model",
        "display_name": "Qwen 3.8 Flash Next",
        "anthropic_family_tier": "sonnet",
    },
    {
        "id": "claude-haiku-4-5",
        "type": "model",
        "display_name": "Gemma 4 31B",
        "anthropic_family_tier": "haiku",
        "is_family_default": True,
    },
    {
        "id": "claude-opus-5",
        "type": "model",
        "display_name": "GLM 5.3",
        "anthropic_family_tier": "opus",
        "is_family_default": True,
    },
]

HOP_BY_HOP = {
    "connection",
    "keep-alive",
    "proxy-authenticate",
    "proxy-authorization",
    "te",
    "trailers",
    "transfer-encoding",
    "upgrade",
    "host",
    "content-length",
    "accept-encoding",
}


def map_model(model_id: str) -> str:
    if not model_id:
        return "deepseek-v4.1-flash"
    if model_id in MODEL_MAP:
        return MODEL_MAP[model_id]
    low = model_id.lower()
    if "haiku" in low:
        return "gemma-4-31b"
    if "opus" in low:
        return "glm-5.3"
    if "claude" in low:
        return "deepseek-v4.1-flash"
    return model_id


def sanitize_payload(data):
    """Strip unsupported Claude-only Tool Search fields so EVREN returns 200."""
    if not isinstance(data, dict):
        return data

    if isinstance(data.get("tools"), list):
        cleaned = []
        for tool in data["tools"]:
            if isinstance(tool, dict):
                ttype = str(tool.get("type") or "")
                if ttype.startswith("tool_search_tool"):
                    continue
                if "defer_loading" in tool:
                    tool = {k: v for k, v in tool.items() if k != "defer_loading"}
            cleaned.append(tool)
        data["tools"] = cleaned

    def fix_blocks(obj):
        if isinstance(obj, list):
            return [fix_blocks(x) for x in obj]
        if isinstance(obj, dict):
            if obj.get("type") == "tool_reference":
                name = obj.get("tool_name") or obj.get("name") or "tool"
                return {"type": "text", "text": f"[tool: {name}]"}
            return {k: fix_blocks(v) for k, v in obj.items()}
        return obj

    if "messages" in data:
        data["messages"] = fix_blocks(data["messages"])
    return data


class BridgeHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        pass

    def _send_json(self, code: int, obj: dict):
        raw = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)
        self.wfile.flush()

    def do_GET(self):
        path = urllib.parse.urlsplit(self.path).path
        if path == "/health":
            return self._send_json(200, {"ok": True, "upstream": UPSTREAM})
        if path == "/v1/models":
            return self._send_json(200, {"data": ADVERTISED, "has_more": False})
        self._proxy("GET")

    def do_POST(self):
        self._proxy("POST")

    def _proxy(self, method: str):
        length = int(self.headers.get("Content-Length", "0") or "0")
        body = self.rfile.read(length) if length > 0 else b""
        orig_model = None
        mapped_model = None

        content_type = (self.headers.get("Content-Type") or "").lower()
        if body and "application/json" in content_type:
            try:
                payload = sanitize_payload(json.loads(body.decode("utf-8")))
                if isinstance(payload, dict) and "model" in payload:
                    orig_model = payload["model"]
                    mapped_model = map_model(orig_model)
                    payload["model"] = mapped_model
                body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            except Exception:
                pass

        fwd_headers = {"Host": UPSTREAM, "Accept-Encoding": "identity"}
        for k, v in self.headers.items():
            if k.lower() not in HOP_BY_HOP:
                fwd_headers[k] = v
        if body:
            fwd_headers["Content-Length"] = str(len(body))

        ctx = ssl.create_default_context()
        conn = http.client.HTTPSConnection(UPSTREAM, 443, timeout=300, context=ctx)
        try:
            conn.request(method, self.path, body=body or None, headers=fwd_headers)
            resp = conn.getresponse()
            resp_ct = resp.getheader("Content-Type") or "application/json"

            if "text/event-stream" in resp_ct.lower():
                self.send_response(resp.status)
                for k, v in resp.getheaders():
                    if k.lower() not in HOP_BY_HOP:
                        self.send_header(k, v)
                self.send_header("Transfer-Encoding", "chunked")
                self.end_headers()
                while True:
                    chunk = resp.read1(4096) if hasattr(resp, "read1") else resp.read(4096)
                    if not chunk:
                        break
                    if orig_model and mapped_model:
                        chunk = chunk.replace(
                            f'"model":"{mapped_model}"'.encode("utf-8"),
                            f'"model":"{orig_model}"'.encode("utf-8"),
                        )
                    self.wfile.write(f"{len(chunk):x}\r\n".encode("ascii") + chunk + b"\r\n")
                    self.wfile.flush()
                self.wfile.write(b"0\r\n\r\n")
                self.wfile.flush()
            else:
                data = resp.read()
                if resp.status < 400 and orig_model and mapped_model:
                    data = data.replace(
                        f'"model":"{mapped_model}"'.encode("utf-8"),
                        f'"model":"{orig_model}"'.encode("utf-8"),
                    )
                self.send_response(resp.status)
                for k, v in resp.getheaders():
                    if k.lower() not in HOP_BY_HOP:
                        self.send_header(k, v)
                self.send_header("Content-Length", str(len(data)))
                self.end_headers()
                self.wfile.write(data)
                self.wfile.flush()
        except Exception as exc:
            self._send_json(
                502,
                {"type": "error", "error": {"type": "api_error", "message": str(exc)}},
            )
        finally:
            conn.close()


def main():
    server = ThreadingHTTPServer((HOST, PORT), BridgeHandler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
