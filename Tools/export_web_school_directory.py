#!/usr/bin/env python3
"""Export the bundled campus and high-school lists for the static web game."""

import base64
import json
import re
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def unpack(source: Path, declaration: str) -> list[list[str]]:
    text = source.read_text(encoding="utf-8")
    match = re.search(
        rf"static let {declaration} = unpack\((\d+), \"\"\"(.*?)\"\"\"\)",
        text,
        re.DOTALL,
    )
    if not match:
        raise ValueError(f"Could not find packed {declaration} data in {source}")
    expected_size = int(match.group(1))
    payload = zlib.decompress(base64.b64decode(match.group(2)), -zlib.MAX_WBITS)
    if len(payload) != expected_size:
        raise ValueError(f"Unexpected {declaration} size: {len(payload)} != {expected_size}")
    return [line.split("\t") for line in payload.decode("utf-8").splitlines()]


def main() -> None:
    colleges = [
        {"name": row[1], "level": row[4], "state": row[5]}
        for row in unpack(ROOT / "Sources/CollegeData.swift", "colleges")
    ]
    high_schools = [
        {"name": row[1], "level": "HS", "state": row[2]}
        for row in unpack(ROOT / "Sources/SchoolData.swift", "highSchools")
    ]
    output = ROOT / "site/data"
    output.mkdir(parents=True, exist_ok=True)
    for filename, rows in (("colleges.json", colleges), ("high-schools.json", high_schools)):
        (output / filename).write_text(
            json.dumps(rows, ensure_ascii=False, separators=(",", ":")) + "\n",
            encoding="utf-8",
        )
    print(f"Exported {len(colleges)} colleges and {len(high_schools)} high schools.")


if __name__ == "__main__":
    main()
