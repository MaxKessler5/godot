"""Browser-level tests for the web export.

Checks network-layer behaviour (brotli compression, COEP/COOP headers, transfer time).
Canvas content is not testable — Godot renders to pixels, not DOM.

Usage: python3 tests/test_web_export.py
"""
import asyncio
import json
import sys
import time
from pathlib import Path
from playwright.async_api import async_playwright

BASE = "http://localhost:8765"
BENCHMARKS_PATH = Path(__file__).parent.parent / "benchmarks.json"
PASSED = 0
FAILED = 0


def check(name: str, ok: bool, detail: str = "") -> None:
    global PASSED, FAILED
    if ok:
        print(f"  [PASS] {name}")
        PASSED += 1
    else:
        print(f"  [FAIL] {name}" + (f": {detail}" if detail else ""))
        FAILED += 1


async def run() -> None:
    print("\n=== Web export tests ===\n")

    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True)
        context = await browser.new_context(
            extra_http_headers={"Accept-Encoding": "br, gzip, deflate"}
        )
        page = await context.new_page()

        responses: dict[str, object] = {}
        timings: dict[str, float] = {}

        async def on_response(r):
            name = r.url.split("/")[-1]
            responses[name] = r

        async def on_request_finished(r):
            name = r.url.split("/")[-1]
            if name in ("index.wasm", "index.js", "index.pck"):
                t = r.timing
                duration_ms = t["responseEnd"] - t["requestStart"]
                timings[name] = duration_ms

        page.on("response", on_response)
        page.on("requestfinished", on_request_finished)

        await page.goto(f"{BASE}/play", wait_until="domcontentloaded")
        await asyncio.sleep(4)

        # --- brotli compression ---
        wasm_r = responses.get("index.wasm")
        check(
            "index.wasm served with Content-Encoding: br",
            wasm_r is not None and wasm_r.headers.get("content-encoding") == "br",
            f"got: {wasm_r.headers.get('content-encoding') if wasm_r else 'no response'}",
        )
        js_r = responses.get("index.js")
        check(
            "index.js served with Content-Encoding: br",
            js_r is not None and js_r.headers.get("content-encoding") == "br",
        )

        # --- security headers ---
        html_r = responses.get("index.html")
        check(
            "COEP: require-corp on index.html",
            html_r is not None and html_r.headers.get("cross-origin-embedder-policy") == "require-corp",
        )
        check(
            "COOP: same-origin on index.html",
            html_r is not None and html_r.headers.get("cross-origin-opener-policy") == "same-origin",
        )

        # --- page structure ---
        canvas = await page.query_selector("canvas#canvas")
        check("Godot canvas element present in DOM", canvas is not None)

        await browser.close()

    # --- transfer time report ---
    print("\n  Transfer times (localhost, brotli-compressed):")
    for name, ms in sorted(timings.items()):
        print(f"    {name:20s}  {ms:7.0f} ms")

    # Write to benchmarks.json alongside file sizes (if present)
    if BENCHMARKS_PATH.exists():
        data = json.loads(BENCHMARKS_PATH.read_text())
    else:
        data = {}

    data["transfer_ms"] = {k: round(v) for k, v in timings.items()}
    BENCHMARKS_PATH.write_text(json.dumps(data, indent=2) + "\n")
    print(f"\n  Timings written to {BENCHMARKS_PATH.name}")

    print(f"\n--- {PASSED} passed  {FAILED} failed ---\n")
    sys.exit(1 if FAILED > 0 else 0)


asyncio.run(run())
