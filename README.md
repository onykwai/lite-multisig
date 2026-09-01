# lite-multisig

Lite Multisig is a small M-of-N confirmation wallet for teams that want to review transfers before they execute. Owners are fixed when the contract is deployed, and a proposal runs only after enough owners call `confirm()`.

This repository keeps the contract in one file so it can be compiled with plain `solc` and read from top to bottom.

## Quick start

Compile the contract and write the ABI:

```sh
python3 scripts/compile_abi.py --source LiteMultisig.sol --out build/LiteMultisig.abi.json
```

Run a compile-only check:

```sh
python3 scripts/compile_abi.py --check
```

## Command flags

| Flag | Default | What it does |
| --- | --- | --- |
| `--source` | `LiteMultisig.sol` | Contract file passed to `solc`. |
| `--out` | `build/LiteMultisig.abi.json` | Where the ABI JSON is written. |
| `--check` | off | Compile and report, but do not write the ABI. |
| `--help` | off | Print the argparse help text. |

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Compile finished. |
| `1` | `solc` was missing or the compile failed. |

## Sample run

```text
$ python3 scripts/compile_abi.py --source LiteMultisig.sol --out build/LiteMultisig.abi.json
wrote build/LiteMultisig.abi.json
```

The output file is a JSON array of ABI entries. It is ignored by the contract build and is only there for scripts or deployment tools that need the interface.

## Contract flow

1. Deploy with the owner list and threshold.
2. An owner calls `submit(to, value, data)`.
3. Other owners call `confirm(txId)`.
4. Once confirmations reach the threshold, an owner calls `execute(txId)`.

`getTransactions(start, limit)` returns a page of proposals, which is handy when you want to export pending items to CSV for a review meeting.

## Checks

```sh
solc --bin --abi LiteMultisig.sol
python3 -m py_compile scripts/compile_abi.py
```

The contract has no imports and targets `^0.8.20`. There is no package manager step.
