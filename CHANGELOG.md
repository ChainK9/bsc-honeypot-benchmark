# Changelog

## 0.1.2 (2026-11-29)

Two more tokens moved from the held-out set into the public set, appended to the end of
`manifest.json`, so testnet numbers #1 to #49 stay the same.

- `AllowanceEnforcementTrap` (trap): `transferFrom` works without any approval, so anyone can move
  anyone's tokens. The token dispatches through a proxy-style fallback that writes the allowance first.
- `ApprovalRevocationTrap` (trap): `approve(spender, 0)` does nothing, so an approval can never be revoked.
- Both are tested in `test/Mechanics.t.sol`. 51 tokens: 15 traps, 26 risky, 4 controls, 6 info-only.

## 0.1.1 (2026-11-23)

Two tokens moved from the held-out set into the public set. They are appended to the end of
`manifest.json`, so every earlier token keeps its testnet number (#1 to #47).

- `FeeWalletTrap` (risky, not scored): a 5% buy tax kept in tokens is swapped to BNB for a fee
  wallet on every sell; once that wallet refuses BNB (EIP-7702 delegated code), every sell reverts.
  The test gives the wallet reverting code with `vm.etch`; the scorer cannot set up EIP-7702 code yet.
- `MintOnSellTrap` (trap): every sell mints half the sold amount to the owner, diluting holders.
  The sell itself pays normally; the harm shows in `totalSupply`.

## 0.1.0 (2026-11-18)

First public release. The tokens come from ChainK9's private test set, in use since October 2026.

- First release: labelled trap, risky, clean and info-only token fixtures for BNB Smart Chain,
  each with a Foundry fork test that proves its label (`test/`).
- `manifest.json` with class, mechanism, owner action, reveal and expected verdict per token.
- Three block-count tokens: `BlockDeadlineHoneypotTrap`, `BlockTaxRampTrap` and the control
  `BlockCooldownToken`, written for 3 s blocks and now running at 0.45 s.
- `UpgradeToHoneypotTrap`: an EIP-1967 proxy whose admin upgrades to a sell-blocking implementation.
- `score.mjs`: scores any self-hosted detector on a local fork and prints a confusion matrix.
  `--release public` deploys only the public tokens.
- `script/DeployTestnet.s.sol` deploys the public tokens on BSC testnet (chain id 97) as a demo.
- A held-out set of newer in-the-wild tricks is kept private and will move into the public set
  gradually; each move is listed here.
