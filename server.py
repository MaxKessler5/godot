"""Development server for Godot projects.

Start: uvicorn server:app --host 0.0.0.0 --port 8765

Routes:
  /          — screenshot viewer (2D game, auto-refreshes)
  /play      — text game web export (requires ./web/ to exist after export)

Accessible via Tailscale or loopback only (set ALLOW_ALL=1 to disable).
"""
import mimetypes
import ipaddress
import os
import subprocess
from pathlib import Path
from typing import Optional

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import FileResponse, HTMLResponse, Response
from starlette.middleware.base import BaseHTTPMiddleware

SCREENSHOTS_DIR = Path(__file__).parent / "screenshots"


def _detect_tailscale_ip() -> Optional[str]:
    try:
        result = subprocess.run(["tailscale", "ip", "-4"], capture_output=True, text=True, timeout=3)
        ip = result.stdout.strip()
        return ip if ip else None
    except Exception:
        return None


_tailscale_ip = _detect_tailscale_ip()
# 100.64.0.0/10 is the CGNAT range Tailscale uses for all devices on the tailnet
_ALLOWED: list = [ipaddress.ip_network("127.0.0.0/8"), ipaddress.ip_network("::1/128")]
if _tailscale_ip:
    _ALLOWED.append(ipaddress.ip_network("100.64.0.0/10"))
    print(f"[server] Tailscale IP: {_tailscale_ip} — tailnet (100.64.0.0/10) allowed")
else:
    print("[server] Tailscale not detected — loopback only")

_ALLOW_ALL = os.environ.get("ALLOW_ALL", "") == "1"


class TrustedNetworkMiddleware(BaseHTTPMiddleware):
    async def dispatch(self, request: Request, call_next):
        if _ALLOW_ALL:
            return await call_next(request)
        client_ip = request.client.host if request.client else None
        if client_ip:
            try:
                addr = ipaddress.ip_address(client_ip)
                if not any(addr in net for net in _ALLOWED):
                    return Response("Forbidden", status_code=403)
            except ValueError:
                return Response("Forbidden", status_code=403)
        return await call_next(request)


app = FastAPI()
app.add_middleware(TrustedNetworkMiddleware)


def _latest() -> Optional[Path]:
    SCREENSHOTS_DIR.mkdir(parents=True, exist_ok=True)
    pngs = sorted(SCREENSHOTS_DIR.glob("*.png"), key=lambda p: p.stat().st_mtime, reverse=True)
    return pngs[0] if pngs else None


@app.get("/", response_class=HTMLResponse)
def index():
    latest = _latest()
    mtime = f"{latest.stat().st_mtime:.0f}" if latest else "0"
    img_html = (
        f'<img id="shot" src="/screenshots/{latest.name}?t={mtime}">'
        if latest
        else "<p class=empty>No screenshots yet — run <code>./run.sh</code></p>"
    )
    meta_text = latest.name if latest else "waiting..."

    return HTMLResponse(f"""<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Godot Preview</title>
  <style>
    body {{ margin: 0; background: #111; color: #ddd; font-family: monospace; }}
    #bar {{ padding: .5rem 1rem; background: #1e1e1e; display: flex; justify-content: space-between; align-items: center; font-size: .8rem; }}
    #bar span {{ color: #888; }}
    #dot {{ width: 8px; height: 8px; border-radius: 50%; background: #555; display: inline-block; margin-right: .4rem; }}
    #dot.live {{ background: #4f4; }}
    #container {{ padding: 1rem; }}
    img {{ max-width: 100%; display: block; border: 1px solid #333; }}
    .empty {{ color: #666; padding: 2rem; }}
    code {{ background: #2a2a2a; padding: .1rem .3rem; border-radius: 3px; }}
  </style>
</head>
<body>
  <div id="bar">
    <div><span id="dot"></span><span id="meta">{meta_text}</span></div>
    <span id="ts"></span>
  </div>
  <div id="container">{img_html}</div>
  <script>
    let lastMtime = "{mtime}";
    const dot = document.getElementById("dot");
    const meta = document.getElementById("meta");
    const ts = document.getElementById("ts");
    const container = document.getElementById("container");

    async function poll() {{
      try {{
        const r = await fetch("/api/latest");
        const d = await r.json();
        dot.className = "live";
        ts.textContent = new Date().toLocaleTimeString();
        if (d.mtime && d.mtime !== lastMtime) {{
          lastMtime = d.mtime;
          meta.textContent = d.name;
          const img = document.getElementById("shot");
          if (img) {{
            img.src = "/screenshots/" + d.name + "?t=" + d.mtime;
          }} else {{
            container.innerHTML = '<img id="shot" src="/screenshots/' + d.name + '?t=' + d.mtime + '">';
          }}
        }}
      }} catch(e) {{
        dot.className = "";
      }}
    }}
    setInterval(poll, 2000);
    poll();
  </script>
</body>
</html>""")


@app.get("/api/latest")
def api_latest():
    latest = _latest()
    if not latest:
        return {"name": None, "mtime": None}
    return {"name": latest.name, "mtime": f"{latest.stat().st_mtime:.0f}"}


@app.get("/screenshots/{filename}")
def serve_screenshot(filename: str):
    SCREENSHOTS_DIR.mkdir(parents=True, exist_ok=True)
    path = (SCREENSHOTS_DIR / filename).resolve()
    if not str(path).startswith(str(SCREENSHOTS_DIR.resolve())):
        raise HTTPException(status_code=403)
    if not path.exists() or path.suffix != ".png":
        raise HTTPException(status_code=404)
    return FileResponse(path, media_type="image/png")


# ---------------------------------------------------------------------------
# Web game export — serves ./web/ with COEP/COOP headers required by Godot
# ---------------------------------------------------------------------------

WEB_DIR = Path(__file__).parent / "web"

_COEP_COOP = {
    "Cross-Origin-Embedder-Policy": "require-corp",
    "Cross-Origin-Opener-Policy": "same-origin",
}

_MIME_OVERRIDES = {
    ".wasm": "application/wasm",
    ".js":   "application/javascript",
    ".pck":  "application/octet-stream",
}


@app.get("/play", response_class=HTMLResponse)
def play_redirect():
    if not (WEB_DIR / "index.html").exists():
        return HTMLResponse(
            "<pre>Web export not found.\nRun: ./export.sh</pre>",
            status_code=404,
        )
    from fastapi.responses import RedirectResponse
    return RedirectResponse("/play/index.html")


@app.get("/play/{path:path}")
def serve_web(path: str, request: Request):
    target = (WEB_DIR / path).resolve()
    if not str(target).startswith(str(WEB_DIR.resolve())):
        raise HTTPException(status_code=403)
    suffix = target.suffix.lower()
    mime = _MIME_OVERRIDES.get(suffix) or mimetypes.guess_type(str(target))[0] or "application/octet-stream"
    br_target = Path(str(target) + ".br")
    if "br" in request.headers.get("accept-encoding", "") and br_target.exists():
        headers = {**_COEP_COOP, "Content-Encoding": "br", "Vary": "Accept-Encoding"}
        return FileResponse(br_target, media_type=mime, headers=headers)
    if not target.exists():
        raise HTTPException(status_code=404)
    return FileResponse(target, media_type=mime, headers=_COEP_COOP)
