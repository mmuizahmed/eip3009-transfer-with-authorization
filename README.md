# EIP-3009 Transfer With Authorization

Token holder signs a transfer off-chain, a relayer submits it and pays gas.
Authorization has recipient, amount, valid time window and a one-time nonce.
Expired, not-yet-valid or replayed authorizations revert.

Run tests:
```bash
forge test
```
