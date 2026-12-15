"""Collect raw frame intervals and JS heap samples without allowing network egress."""
import json
import os
import threading
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

from playwright.sync_api import sync_playwright


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, *_):
        pass


def main():
    build = Path(__file__).resolve().parents[2] / "build/chart_bench/build/web"
    os.chdir(build)
    assert Path("main.dart.js").is_file()
    with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server, sync_playwright() as pw:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        url = f"http://127.0.0.1:{server.server_port}"
        browser = pw.chromium.launch(
            executable_path=os.getenv("CHROME_EXECUTABLE", "/usr/bin/chromium"),
            args=["--enable-unsafe-swiftshader"],
        )
        context = browser.new_context(
            viewport={"width": 1440, "height": 960}, service_workers="block"
        )
        blocked = set()

        def route(req):
            if req.request.url.startswith(url + "/"):
                req.continue_()
            else:
                blocked.add(urlsplit(req.request.url).hostname)
                req.abort()

        context.route("**/*", route)
        page = context.new_page()
        cdp = context.new_cdp_session(page)
        errors, pending = [], []
        page.on("pageerror", lambda err: errors.append(str(err)))
        page.on("console", lambda msg: pending.append(msg.text))
        page.add_init_script("""
            const previous = console.log;
            let last = null, active = false;
            window.framesMs = [];
            console.log = function (...args) {
              const message = String(args[0]);
              if (message.startsWith('CNT002_START ')) {
                active = true;
                last = performance.now();
                window.framesMs = [];
              }
              if (message.startsWith('CNT002 ')) active = false;
              previous.apply(this, args);
            };
            function frame() {
              if (active) {
                const now = performance.now();
                window.framesMs.push(Math.round((now - last) * 10) / 10);
                last = now;
              }
              requestAnimationFrame(frame);
            }
            requestAnimationFrame(frame);
        """)
        page.goto(url)
        print("Chromium", browser.version, "main.dart.js", Path("main.dart.js").stat().st_size,
              "total", sum(p.stat().st_size for p in Path().rglob("*") if p.is_file()), flush=True)
        deadline = time.monotonic() + 600
        records = []
        while time.monotonic() < deadline:
            page.wait_for_timeout(25)
            if errors:
                raise RuntimeError(errors)
            while pending:
                text = pending.pop(0)
                if text == "CNT002_DONE":
                    if len(records) != 18:
                        raise RuntimeError("Incomplete matrix")
                    print("Blocked hosts", blocked)
                    browser.close()
                    server.shutdown()
                    return
                if not text.startswith("CNT002 "):
                    continue
                row = json.loads(text[7:])
                row["raf_ms"] = page.evaluate("window.framesMs")
                if not row["raf_ms"]:
                    raise RuntimeError("No RAF samples")
                row["heap_before_gc"] = cdp.send("Runtime.getHeapUsage")["usedSize"]
                cdp.send("HeapProfiler.collectGarbage")
                row["heap_after_gc"] = cdp.send("Runtime.getHeapUsage")["usedSize"]
                records.append(row)
                print(json.dumps(row, separators=(",", ":")), flush=True)
        raise TimeoutError("No CNT002_DONE marker")


if __name__ == "__main__":
    main()
