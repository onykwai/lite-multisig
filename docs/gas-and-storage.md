# Gas and storage notes

This contract keeps all proposal data in mappings. That choice keeps lookup simple and avoids moving arrays when a proposal is added.

## Storage layout

| Slot area | Value | Notes |
| --- | --- | --- |
| `_isOwner` | `mapping(address => bool)` | One slot per owner. |
| `_transactions` | `mapping(uint256 => Transaction)` | Main proposal record. |
| `_confirmations` | `mapping(uint256 => mapping(address => bool))` | One slot per owner and proposal. |
| `_owners` | `address[]` | Read-only after deployment. |
| `threshold` | `uint256 immutable` | Inlined into bytecode. |
| `transactionCount` | `uint256` | Next proposal id. |

A `Transaction` stores `to`, `value`, `data`, `confirmations`, and `executed`. The `data` field is dynamic, so empty calldata is cheaper than a short selector.

## Rough costs

- `submit` writes a new proposal and emits `Submitted`.
- `confirm` writes one boolean and bumps the confirmation counter.
- `execute` flips `executed` before the external call, then emits `Executed`.

The first confirmation for a proposal is usually the most expensive because it touches a fresh storage slot.

## Exporting proposals

`getTransactions(start, limit)` returns parallel arrays. A small script can turn those arrays into CSV columns without reading storage one proposal at a time.

Keep the page size modest. A limit of 25 to 50 is easy to review and keeps the RPC response small.

## Limits

There is no owner rotation and no cancellation path. Deploy a new contract if the owner set or threshold needs to change.
