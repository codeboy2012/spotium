#!/usr/bin/env python3
"""Extract the JSON build report from build_vitrine_9190.py stdout.

The upstream builder may print ::warning:: lines before its final JSON object; this finds the
last decodable JSON object in the log and writes it to --output, or fails if none exists.
"""
import argparse
import json
import sys
from pathlib import Path


def extract(text):
    decoder = json.JSONDecoder()
    found = None
    index = 0
    while True:
        start = text.find("{", index)
        if start < 0:
            break
        try:
            value, end = decoder.raw_decode(text, start)
        except ValueError:
            index = start + 1
            continue
        if isinstance(value, dict) and "output" in value and "pixie_version" in value:
            found = value
        index = max(end, start + 1)
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("log", type=Path)
    parser.add_argument("-o", "--output", type=Path, required=True)
    parser.add_argument("--input-sha256", dest="input_sha256", default=None,
                        help="record the input IPA sha256 in the extracted report")
    args = parser.parse_args()
    try:
        text = args.log.read_text(errors="replace")
    except OSError as error:
        print(f"pixie-report: {error}", file=sys.stderr)
        return 1
    report = extract(text)
    if report is None:
        print("pixie-report: no JSON build report in builder output", file=sys.stderr)
        print(text[-2000:], file=sys.stderr)
        return 1
    if args.input_sha256:
        if len(args.input_sha256) != 64 or any(c not in "0123456789abcdef" for c in args.input_sha256.lower()):
            print("pixie-report: --input-sha256 must be a 64-character hex sha256", file=sys.stderr)
            return 1
        report["input_sha256"] = args.input_sha256.lower()
    try:
        args.output.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    except OSError as error:
        print(f"pixie-report: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
