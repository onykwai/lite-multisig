#!/usr/bin/env python3
"""Compile LiteMultisig.sol and write its ABI JSON.

Requires solc on PATH. Uses only the Python standard library.
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "LiteMultisig.sol"
DEFAULT_OUT = ROOT / "build" / "LiteMultisig.abi.json"


def parse_args(argv):
    parser = argparse.ArgumentParser(description="Compile the multisig contract and save its ABI.")
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    parser.add_argument("--check", action="store_true", help="Compile only and skip writing the ABI.")
    return parser.parse_args(argv)


def find_solc():
    solc = shutil.which("solc")
    if solc is None:
        raise SystemExit("solc was not found on PATH")
    return solc


def compile_source(solc, source):
    command = [solc, "--combined-json", "abi", str(source)]
    result = subprocess.run(command, capture_output=True, text=True, check=False)
    if result.returncode != 0:
        raise SystemExit(result.stderr.strip() or "solc failed")
    payload = json.loads(result.stdout)
    contracts = payload.get("contracts", {})
    if not contracts:
        raise SystemExit("solc produced no contracts")
    key = next(iter(contracts))
    return contracts[key]["abi"]


def main(argv=None):
    args = parse_args(argv)
    solc = find_solc()
    abi = compile_source(solc, args.source)
    if args.check:
        print(f"compiled {args.source.name}: {len(abi)} ABI entries")
        return 0
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(json.dumps(abi, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {args.out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
