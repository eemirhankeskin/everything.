"""everything. — build/web için önbelleksiz basit statik sunucu.

Tarayıcı, python'ın varsayılan `http.server`'ında `main.dart.js` dosyasını
sezgisel olarak önbelleğe alır; yeni derlemeden sonra eski sürüm açılabilir.
Bu sunucu her yanıta `Cache-Control: no-store` ekler.

Kullanım:
    flutter build web
    python tool/serve.py            # http://127.0.0.1:8123/
    python tool/serve.py 9000       # farklı port
"""

from __future__ import annotations

import functools
import http.server
import os
import sys

ROOT = os.path.normpath(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build", "web")
)


class NoCacheHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self) -> None:  # noqa: N802 (stdlib adlandırması)
        self.send_header("Cache-Control", "no-store, no-cache, must-revalidate")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        super().end_headers()

    def log_message(self, format: str, *args) -> None:  # noqa: A002
        # Sessiz: konsolu kirletme.
        pass


def main() -> None:
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8123
    if not os.path.isdir(ROOT):
        sys.exit("build/web bulunamadı. Önce `flutter build web` çalıştırın.")
    handler = functools.partial(NoCacheHandler, directory=ROOT)
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler) as httpd:
        print(f"everything. → http://127.0.0.1:{port}/  (önbelleksiz, Ctrl+C ile çık)")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
