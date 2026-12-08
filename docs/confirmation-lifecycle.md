# Confirmation lifecycle

A proposal moves through three owner actions.

## submit

`submit(to, value, data)` stores a new `Transaction` and emits `Submitted`. The proposer is recorded in the event, not in the struct. The proposal starts with zero confirmations.

## confirm

`confirm(txId)` checks four things:

1. The caller is an owner.
2. The proposal exists.
3. The proposal has not executed.
4. The caller has not already confirmed.

A successful confirmation writes one boolean and increments `confirmations`.

## execute

`execute(txId)` is allowed when `confirmations >= threshold`. It marks the proposal executed before making the external call, so a reentrant call cannot run the same proposal twice.

If the external call fails, the whole transaction reverts and the proposal stays pending.

## Common reverts

- `NotOwner`: caller is not in the owner set.
- `UnknownTransaction`: id has not been submitted.
- `AlreadyConfirmed`: owner confirmed twice.
- `AlreadyExecuted`: proposal already ran.
- `InsufficientConfirmations`: threshold not reached yet.
