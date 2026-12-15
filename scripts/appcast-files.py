"""Verify the files a Sparkle feed names and list their local paths or HTTP URL segments."""

import argparse
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from urllib.parse import unquote


def appcast_files(appcast, public_base):
    prefix = public_base + "/"
    for element in ET.parse(appcast).iter():
        url = element.get("url")
        if url is None:
            continue
        if not url.startswith(prefix):
            raise ValueError(f"The appcast references a file outside the fixed Trickpad feed: {url}")

        url_name = url[len(prefix):]
        if re.search(r"[\s?#]|%(?![0-9A-Fa-f]{2})", url_name):
            raise ValueError(f"The appcast has an unsupported update URL: {url}")
        # A decoded URL segment must still name one file in the updates directory.
        name = unquote(url_name, errors="strict")
        if name in ("", ".", "..") or "/" in name or "\0" in name:
            raise ValueError(f"The appcast has an unsupported update URL: {url}")
        path = appcast.parent / name
        if not path.is_file():
            raise ValueError(f"The appcast names {name}, which is missing from {appcast.parent}.")
        size = path.stat().st_size
        declared = element.get("length")
        if str(size) != declared:
            raise ValueError(f"{name} is {size} bytes, but the appcast declares {declared}.")
        yield url_name, path, size


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("appcast", type=Path)
    parser.add_argument("public_base")
    parser.add_argument("--manifest", action="store_true",
                        help="emit NUL-terminated URL segment, local path, and byte length fields")
    args = parser.parse_args()
    try:
        files = list(appcast_files(args.appcast, args.public_base))
    except (ET.ParseError, OSError, ValueError) as error:
        raise SystemExit(str(error))
    if not files:
        raise SystemExit("The appcast names no update archives or deltas.")
    for url_name, path, size in files:
        if args.manifest:
            print(url_name, path, size, sep="\0", end="\0")
        else:
            print(path)
