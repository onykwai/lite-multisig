# Deployment checklist

Use this list before putting the contract on a public network.

## Before deploy

1. Pick the owner addresses.
2. Confirm the threshold is greater than zero and no larger than the owner count.
3. Check that every owner address is a wallet the team controls.
4. Decide who will submit the first proposal.

## Deploy

```sh
solc --bin --abi LiteMultisig.sol
```

Deploy with the constructor arguments:

```text
owners = ["0x...", "0x...", "0x..."]
threshold = 2
```

## After deploy

- Read `ownerCount()` and `threshold()` to confirm the deployment.
- Fund the contract with a small test amount.
- Submit a tiny transfer and confirm it from the required number of owners.
- Export the first page with `getTransactions(0, 10)` and keep it with the deployment notes.
- Record the contract address in the team runbook.

## Operating notes

- Keep owner keys separate.
- Confirm the destination and amount before calling `confirm()`.
- `execute()` reverts when confirmations are below the threshold.
- A failed external call reverts the whole execution, so the proposal stays pending.

## Rollback

There is no upgrade path. If a deployment is wrong, stop using it and deploy a fresh contract with the corrected owner set.
