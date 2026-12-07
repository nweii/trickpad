#!/bin/zsh
# Exercises a storefront publish against a stub curl, without contacting Polar
# or reading credentials, and holds every Polar request to the pinned API version.
set -euo pipefail

ROOT="${0:A:h:h}"
python3 - "$ROOT" <<'PY'
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

source_root = Path(sys.argv[1])
source = (source_root / "scripts" / "storefront.sh").read_text()
pinned = re.search(r'^POLAR_VERSION="([^"]+)"$', source, re.M)
assert pinned, "storefront.sh does not pin POLAR_VERSION"
version_header = f"Polar-Version: {pinned.group(1)}"

work_root = Path(tempfile.mkdtemp(prefix="trickpad-storefront-check-"))
fixture_root = work_root / "repo"
(fixture_root / "scripts").mkdir(parents=True)
(fixture_root / "build").mkdir()
shutil.copy2(source_root / "scripts" / "storefront.sh", fixture_root / "scripts" / "storefront.sh")
dmg = fixture_root / "build" / "Trickpad-1.0.0.dmg"
dmg.write_bytes(b"storefront-check-dmg\n")
log_file = work_root / "requests.jsonl"

fake_curl = work_root / "curl"
fake_curl.write_text('''#!/usr/bin/env python3
# Records each request and answers as Polar and its storage would.
import json
import os
from pathlib import Path
import sys

args = sys.argv[1:]
with Path(os.environ["STOREFRONT_TEST_LOG"]).open("a") as output:
    output.write(json.dumps(args) + "\\n")
method = args[args.index("-X") + 1]
url = next(arg for arg in args if arg.startswith("https://"))
size = int(os.environ["STOREFRONT_TEST_SIZE"])
api = "https://api.polar.sh"
if url == "https://storage.invalid/part":
    print('etag: "part-etag"\\r')
elif method == "GET" and url.startswith(api + "/v1/benefits/?"):
    print(json.dumps({"items": [{"id": "benefit", "description": "DMG",
                                 "properties": {"files": ["old-file"]}}]}))
elif method == "POST" and url == api + "/v1/files/":
    print(json.dumps({"id": "new-file", "upload": {"id": "upload", "path": "path",
                      "parts": [{"url": "https://storage.invalid/part", "headers": {}}]}}))
elif method == "POST" and url == api + "/v1/files/new-file/uploaded":
    print(json.dumps({"is_uploaded": True}))
elif method == "PATCH" and url == api + "/v1/benefits/benefit":
    print("{}")
elif method == "GET" and url == api + "/v1/benefits/benefit":
    print(json.dumps({"properties": {"files": ["new-file"]}}))
elif method == "GET" and url == api + "/v1/files/?ids=new-file":
    print(json.dumps({"items": [{"size": size}]}))
elif method == "DELETE" and url == api + "/v1/files/old-file":
    print("204", end="")
else:
    print(f"unexpected request: {method} {url}", file=sys.stderr)
    sys.exit(22)
''')
fake_curl.chmod(0o755)

env = {key: value for key, value in os.environ.items() if key != "POLAR_ACCESS_TOKEN"}
env.update(
    POLAR_ACCESS_TOKEN="test-polar",
    TRICKPAD_STOREFRONT_CURL=str(fake_curl),
    STOREFRONT_TEST_LOG=str(log_file),
    STOREFRONT_TEST_SIZE=str(dmg.stat().st_size),
)
result = subprocess.run([str(fixture_root / "scripts" / "storefront.sh"),
                         "--publish", "1.0.0", "--yes"],
                        env=env, text=True, capture_output=True, timeout=10)
if result.returncode != 0 or "verified the read-back" not in result.stdout:
    raise AssertionError(f"stub publish failed\nexit={result.returncode}\n"
                         f"{result.stdout}{result.stderr}")

requests = [json.loads(line) for line in log_file.read_text().splitlines()]
polar = [args for args in requests
         if any(arg.startswith("https://api.polar.sh/") for arg in args)]
if len(polar) != 7:
    raise AssertionError(f"expected 7 Polar requests, saw {len(polar)}: {polar}")
for args in polar:
    headers = [args[i + 1] for i, arg in enumerate(args[:-1]) if arg == "-H"]
    if version_header not in headers:
        raise AssertionError(f"Polar request without {version_header}: {args}")
storage = [args for args in requests if "https://storage.invalid/part" in args]
if len(storage) != 1 or any(arg.startswith("Polar-Version") for arg in storage[0]):
    raise AssertionError(f"storage upload should carry no Polar headers: {storage}")

shutil.rmtree(work_root)
print("storefront check passed")
PY
