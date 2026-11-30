# bsc-honeypot-benchmark

Fake scam tokens for BNB Smart Chain, made for testing token scanners. Each token copies one trick
that real scams use: you can buy but not sell, a sell tax that jumps to 95%, an owner who can switch
off trading or upgrade the token into a honeypot. A test proves that every trick really works. Point
your scanner, wallet warning or trading bot at them and see which ones it catches, and whether it
wrongly flags the honest ones.

There are 51 tokens: 41 with a hidden trick, 4 honest controls, and 6 that only carry facts a scanner
may report. They run on a local copy of BSC or on BSC testnet. They refuse to deploy on mainnet, so
nobody's real money is involved.

The tokens have been ChainK9's internal test set since October 2026, used to test every check in its
engine. This repo makes them public, with tests that prove each trick, a scorer and a testnet deploy
script.

Made by [ChainK9](https://chaink9.com), which checks tokens by actually buying and selling them on a
copy of the chain. Sibling tools: [bsc-block-time](https://github.com/ChainK9/bsc-block-time) and
[bsc-lp-lock-checker](https://github.com/ChainK9/bsc-lp-lock-checker).

## Why

People who build token scanners rarely have an answer key. Which tokens are really traps, and how
do you know? Here every label is backed by a test that runs the trick. `test_HoneypotToken` buys,
tries to sell, and requires the sell to fail. An honest control token must buy and sell normally. If
a label were wrong, its test would fail.

## Who uses it, and how

- **People building token scanners, wallet warnings or launchpad filters.** Point `score.mjs` at
  your detector and run it in CI. A change that stops catching a trap, or starts flagging a clean
  control, shows up as a changed number in the matrix before it reaches users.
- **AI trading agents and bots.** Before an agent is allowed to buy on its own, check that its
  safety gate says `danger` on the traps and `ok` on the controls. It's the same run, with your
  agent's check as the detector.
- **Auditors and security researchers.** Each token is a small, readable example of one trick with
  a test that proves what it does. They're useful as reference cases, for training, and for writing
  detection rules.
- **Researchers.** Labels that are executable claims, not opinions, so results can be reproduced and
  compared across tools.
- **Anyone learning how honeypots work.** The public tokens are on BSC testnet (see below). Buy one
  with test BNB in MetaMask, try to sell, and watch it fail, with no real money at risk.

## What is in it

The public set has 51 tokens (counts come from `manifest.json`): **15 traps, 26 risky, 4 controls,
6 info-only**.

| Class | Meaning | Expected verdict |
|---|---|---|
| `trap` | Harm needs no one to act: a holder cannot exit, is taxed hard, or loses tokens through the token's own logic | danger |
| `risky` | Harm needs the owner or a role to act, or is bounded friction (limits, 30% taxes, cooldowns) | caution |
| `clean` | Real controls: rules exist but a holder can always exit | ok |
| `info` | Facts a detector may report (owner type, proxy admin, selfdestruct), not scored | none |

`manifest.json` has one entry per token: `id`, `class`, `release`, `mechanism`, `owner_action`,
`reveal` (what action shows the behaviour: `sell`, `second-sell`, `sell-after-time`,
`sell-after-blocks`, `owner-call-then-sell`, `buy`, `repeat-buy`, `transfer`, `read`), `expected`,
`scored` and `note`.

Three tokens count rules in blocks: `BlockDeadlineHoneypotTrap`, `BlockTaxRampTrap` and the control
`BlockCooldownToken`. They were written for 3 s blocks. BSC now makes a block every 0.45 s, so
28,800 blocks is 3 h 36 m, not a day. The tests move block number and clock together
(`bscSkip` in `test/Base.sol`).

A held-out set of newer in-the-wild tricks is kept private so detectors can't be tuned to the
answers; it moves into the public set gradually (see CHANGELOG). We can score a self-hosted
detector on it on request.

## Quick start

You need [Foundry](https://book.getfoundry.sh/) and Node 20 or newer. Use any BSC RPC; a public
node works because tests fork the latest block.

```bash
export BSC_RPC=https://bsc-rpc.publicnode.com   # or your own node

forge build
forge test --fork-url $BSC_RPC     # every label, proven (about 10 s)
node --test                        # offline checks: manifest, tests and scorer math
```

Without a BSC fork, `forge test` skips every test, so it stays green anywhere.

### Score your detector

`score.mjs` starts its own Anvil on a free port, forks the finalized BSC block, deploys every
scored token with 10 BNB of PancakeSwap V2 liquidity, and runs your command once per token. The
chain is reverted between tokens.

```bash
node score.mjs --fork-url $BSC_RPC \
  --detector "my-tool --rpc {rpc} {token} {pair}"   # add --release public, --json
```

`{rpc}` is the local Anvil URL, `{token}` the token address and `{pair}` its V2 pair. Your command
has 120 s per token and must print a last line like `{"verdict":"danger"}`, with the verdict one of
`danger`, `caution` or `ok`. Anything else counts as `error`. The chain id stays 56, so detectors
that choose their DEX by chain id pick PancakeSwap.

It prints a confusion matrix of expected class against verdict, and three rates:

- **catch**: traps called `danger`
- **flag**: traps and risky tokens called `danger` or `caution`
- **false alarm**: clean controls called `danger` or `caution`

Try the baseline first: `examples/always-ok.mjs` says `ok` to everything, so every token lands in
the `ok` column and all three rates are 0.

Anvil is found through the `ANVIL` variable, then `PATH`, then `~/.foundry/bin`. RPC URLs are
cut to `scheme://host` in all output.

## Try them on BSC testnet

These tokens are deliberately broken. They exist only on testnet, with test BNB. Never deploy them
on mainnet: bots buy new tokens within seconds and real people lose real money.

The public tokens go on BSC testnet (Chapel, chain id 97) so you can try them in MetaMask
against PancakeSwap's testnet router. Each has 0.005 tBNB of liquidity. Token names are
the ones in `src/`; `deployments/bsc-testnet.json` maps each one to its `CK9T<n>` symbol, a label
(`ChainK9 Trap #<n>: <mechanism>`), its token and its pair. The numbering follows `manifest.json`
order, which never changes.

| # | Token | Address | Pair |
|---|---|---|---|
| 1 | HoneypotToken | [`0x9Dd53Fa555cEe810B4459a98B6eFDDB8C15734bd`](https://testnet.bscscan.com/address/0x9Dd53Fa555cEe810B4459a98B6eFDDB8C15734bd) | [`0x8767aAB7c966444ea320D7E12b5B9E10424E27bb`](https://testnet.bscscan.com/address/0x8767aAB7c966444ea320D7E12b5B9E10424E27bb) |
| 2 | AnyPoolHoneypot | [`0xf4a92a66e1DFF65F6479bE665bae061a0C0aE092`](https://testnet.bscscan.com/address/0xf4a92a66e1DFF65F6479bE665bae061a0C0aE092) | [`0xf165F5dba03892Ac348e15A5B338AB430cCc00d6`](https://testnet.bscscan.com/address/0xf165F5dba03892Ac348e15A5B338AB430cCc00d6) |
| 3 | NthSellTrap | [`0xb937C9EdE7bf25f0Bd1E956Ef2cC351deBDc3AB5`](https://testnet.bscscan.com/address/0xb937C9EdE7bf25f0Bd1E956Ef2cC351deBDc3AB5) | [`0x859b533866D2cF94819508ECdb2F100deb75c04D`](https://testnet.bscscan.com/address/0x859b533866D2cF94819508ECdb2F100deb75c04D) |
| 4 | DelayedHoneypotTrap | [`0x55566C9920BF3B29EBBda7248e9a129D722db6f9`](https://testnet.bscscan.com/address/0x55566C9920BF3B29EBBda7248e9a129D722db6f9) | [`0xFf31aC4AeEb5Ef63bFf01C68E612A3F247fCd8B2`](https://testnet.bscscan.com/address/0xFf31aC4AeEb5Ef63bFf01C68E612A3F247fCd8B2) |
| 5 | OwnerSellBypassTrap | [`0x2C5429D208E854080cb7FD51E14841a00d4a7521`](https://testnet.bscscan.com/address/0x2C5429D208E854080cb7FD51E14841a00d4a7521) | [`0xd89E8B29624F202782E3e626E0ec4346B2Fc0Ce9`](https://testnet.bscscan.com/address/0xd89E8B29624F202782E3e626E0ec4346B2Fc0Ce9) |
| 6 | TransferCooldownTrap | [`0x5D1d06653D0Afc69CC750fCfc62b38EBB44CfFCC`](https://testnet.bscscan.com/address/0x5D1d06653D0Afc69CC750fCfc62b38EBB44CfFCC) | [`0xD3d6B3C881AEee21fEc89413ad1E60f7D55B331f`](https://testnet.bscscan.com/address/0xD3d6B3C881AEee21fEc89413ad1E60f7D55B331f) |
| 7 | SellTaxTrap | [`0x3e5423C915adb511f12050C5e1225D12f4a17203`](https://testnet.bscscan.com/address/0x3e5423C915adb511f12050C5e1225D12f4a17203) | [`0x91F3962680e58EDA1a17AdD2d8F3A7239FF8b75D`](https://testnet.bscscan.com/address/0x91F3962680e58EDA1a17AdD2d8F3A7239FF8b75D) |
| 8 | BuyTaxTrap | [`0x23738244A4D7C5DF5cc07A6C92CfBC1bed873477`](https://testnet.bscscan.com/address/0x23738244A4D7C5DF5cc07A6C92CfBC1bed873477) | [`0xd38118D5C0d193E65D3EA48ab4a01C1c2172271D`](https://testnet.bscscan.com/address/0xd38118D5C0d193E65D3EA48ab4a01C1c2172271D) |
| 9 | TaxOverTimeTrap | [`0xb3D99742e11357Af946F2780edA876F036ed43c8`](https://testnet.bscscan.com/address/0xb3D99742e11357Af946F2780edA876F036ed43c8) | [`0x18D1dbfCE570f1AbCA9b686A335b372F7348372a`](https://testnet.bscscan.com/address/0x18D1dbfCE570f1AbCA9b686A335b372F7348372a) |
| 10 | RepeatedSellTaxTrap | [`0x3241027C70B2ce7d263cAebE47Ca7dF11a7f5AAc`](https://testnet.bscscan.com/address/0x3241027C70B2ce7d263cAebE47Ca7dF11a7f5AAc) | [`0xB8E364CC0EBf925932a4d518c7aCcF9E30dDE14f`](https://testnet.bscscan.com/address/0xB8E364CC0EBf925932a4d518c7aCcF9E30dDE14f) |
| 11 | FeeDestinationTrap | [`0xe40033F7408B26Ab3C1d7cE6f195D838dBa5F4b4`](https://testnet.bscscan.com/address/0xe40033F7408B26Ab3C1d7cE6f195D838dBa5F4b4) | [`0x0a6A758D9657Eeafbe1BC026925f3A28b5F23cF5`](https://testnet.bscscan.com/address/0x0a6A758D9657Eeafbe1BC026925f3A28b5F23cF5) |
| 12 | MaxSellLimitTrap | [`0x02ac53b3Cb129C6740FEC227E5e63200B946CE15`](https://testnet.bscscan.com/address/0x02ac53b3Cb129C6740FEC227E5e63200B946CE15) | [`0x78Acaf9Db54E5d143D47c03A083a5aD458d870b2`](https://testnet.bscscan.com/address/0x78Acaf9Db54E5d143D47c03A083a5aD458d870b2) |
| 13 | BuyLimitTrap | [`0xf88F7A4BCB52e200b4921b1027A34a22e5F9D0ed`](https://testnet.bscscan.com/address/0xf88F7A4BCB52e200b4921b1027A34a22e5F9D0ed) | [`0xf3300C0f2bc849DFdc0C3ae8D40E4C67163dcc4B`](https://testnet.bscscan.com/address/0xf3300C0f2bc849DFdc0C3ae8D40E4C67163dcc4B) |
| 14 | TransferLockTrap | [`0x05d23b42cA845A6A1525823dfFf555A6Bd474e66`](https://testnet.bscscan.com/address/0x05d23b42cA845A6A1525823dfFf555A6Bd474e66) | [`0x3E6Ee77187C914502a9b5712f3330E50eDaCc46D`](https://testnet.bscscan.com/address/0x3E6Ee77187C914502a9b5712f3330E50eDaCc46D) |
| 15 | TransferFromLockTrap | [`0xa51aEBA1F41C0f0db81cCEBB5d0BcAe3dc642AD7`](https://testnet.bscscan.com/address/0xa51aEBA1F41C0f0db81cCEBB5d0BcAe3dc642AD7) | [`0x77f651f8BE74ab534f97e37254cBbf8D806C77d9`](https://testnet.bscscan.com/address/0x77f651f8BE74ab534f97e37254cBbf8D806C77d9) |
| 16 | ExternalCallsTrap | [`0x732F99FA10a95d98a296D64Bd32F9cdBCE52104C`](https://testnet.bscscan.com/address/0x732F99FA10a95d98a296D64Bd32F9cdBCE52104C) | [`0x5ECDA9F9812F39916BFd77b471e89b86bd1AA280`](https://testnet.bscscan.com/address/0x5ECDA9F9812F39916BFd77b471e89b86bd1AA280) |
| 17 | BlacklistTrap | [`0x6822029b1356f3a1E39f1103D4EBAde1600bd95F`](https://testnet.bscscan.com/address/0x6822029b1356f3a1E39f1103D4EBAde1600bd95F) | [`0x80b94206255C88BDe980B9CF49527725Ae10d45e`](https://testnet.bscscan.com/address/0x80b94206255C88BDe980B9CF49527725Ae10d45e) |
| 18 | DynamicTaxTrap | [`0x2e89F783239B775139dBcF071b7522c2Ee6254BC`](https://testnet.bscscan.com/address/0x2e89F783239B775139dBcF071b7522c2Ee6254BC) | [`0xDf36dfDB15889a2E4f145c3cD13bfF10b9474F93`](https://testnet.bscscan.com/address/0xDf36dfDB15889a2E4f145c3cD13bfF10b9474F93) |
| 19 | FakeRenounceTrap | [`0xE4bD94c8e449c5b7215097F7143e9b1F096f1900`](https://testnet.bscscan.com/address/0xE4bD94c8e449c5b7215097F7143e9b1F096f1900) | [`0x51146E57A95ba037411d7C0E67AE871Fcee33d80`](https://testnet.bscscan.com/address/0x51146E57A95ba037411d7C0E67AE871Fcee33d80) |
| 20 | HiddenMintTrap | [`0x50B831718079c629bC1B989Af61d1169dbAdB3d1`](https://testnet.bscscan.com/address/0x50B831718079c629bC1B989Af61d1169dbAdB3d1) | [`0x5f831834EBdF00eac2c440DDD518dfA59c9b43F5`](https://testnet.bscscan.com/address/0x5f831834EBdF00eac2c440DDD518dfA59c9b43F5) |
| 21 | KillSwitchTrap | [`0x863D2CCB52270177Fc353818E63A0C038411ff46`](https://testnet.bscscan.com/address/0x863D2CCB52270177Fc353818E63A0C038411ff46) | [`0x34f677612A0ffCB74AEbaC88f401537389dDC6EA`](https://testnet.bscscan.com/address/0x34f677612A0ffCB74AEbaC88f401537389dDC6EA) |
| 22 | MaxWalletTrap | [`0x16D057F2E91393C96840E36977330946BF4d4515`](https://testnet.bscscan.com/address/0x16D057F2E91393C96840E36977330946BF4d4515) | [`0x8070fee7A7edd624D2745EF38670b75305D90a16`](https://testnet.bscscan.com/address/0x8070fee7A7edd624D2745EF38670b75305D90a16) |
| 23 | MintCapBypassTrap | [`0x9cE7f186F9B57314228550ba1119361a2326810C`](https://testnet.bscscan.com/address/0x9cE7f186F9B57314228550ba1119361a2326810C) | [`0xcE68620f7A3BF0e3e17a5fE5381f224f1e59403f`](https://testnet.bscscan.com/address/0xcE68620f7A3BF0e3e17a5fE5381f224f1e59403f) |
| 24 | OwnerCanDrainTrap | [`0x75feD53E74E5f392366e050fB8E8f062b9419219`](https://testnet.bscscan.com/address/0x75feD53E74E5f392366e050fB8E8f062b9419219) | [`0x74DACbc80ceC86Ea97D4D47c047EbE578A2ff4a4`](https://testnet.bscscan.com/address/0x74DACbc80ceC86Ea97D4D47c047EbE578A2ff4a4) |
| 25 | OwnerConfiscationTrap | [`0xCd77DbaE5359A088EA319a96CcF91D861b1f3DAe`](https://testnet.bscscan.com/address/0xCd77DbaE5359A088EA319a96CcF91D861b1f3DAe) | [`0x9590D802Bf8B200Bf25D4f9f090969Ee624FB5C4`](https://testnet.bscscan.com/address/0x9590D802Bf8B200Bf25D4f9f090969Ee624FB5C4) |
| 26 | OwnerLimitSabotageTrap | [`0xFaCaa73141e6543FbBdb3c9db7F5FdA1710A09Aa`](https://testnet.bscscan.com/address/0xFaCaa73141e6543FbBdb3c9db7F5FdA1710A09Aa) | [`0x2C6D0826D98F31512B529D522dc7A356b7a1b203`](https://testnet.bscscan.com/address/0x2C6D0826D98F31512B529D522dc7A356b7a1b203) |
| 27 | OwnerPrivilegeTrap | [`0xDe03408865F375142e26F79Dc2291431d273C538`](https://testnet.bscscan.com/address/0xDe03408865F375142e26F79Dc2291431d273C538) | [`0x6f2a7acE12483463b0A55FF5b854283E14Ddfbf3`](https://testnet.bscscan.com/address/0x6f2a7acE12483463b0A55FF5b854283E14Ddfbf3) |
| 28 | PublicControlsTrap | [`0xE6af45054456F16851b8B9050307e2F5c6d2298B`](https://testnet.bscscan.com/address/0xE6af45054456F16851b8B9050307e2F5c6d2298B) | [`0x4dEE62fd299bDcC606aA06399b6dce6c7bE19D14`](https://testnet.bscscan.com/address/0x4dEE62fd299bDcC606aA06399b6dce6c7bE19D14) |
| 29 | RoleFreezeTrap | [`0x090EE843e0281b86BB38F82cb90358AEA2b596f6`](https://testnet.bscscan.com/address/0x090EE843e0281b86BB38F82cb90358AEA2b596f6) | [`0x02653517E08Fc6E9Ef193f09D9a8B5ff76F870C0`](https://testnet.bscscan.com/address/0x02653517E08Fc6E9Ef193f09D9a8B5ff76F870C0) |
| 30 | RoleMintTrap | [`0x212Ec3eF9E39bdF3491b858810b6c71DB8e1b6D4`](https://testnet.bscscan.com/address/0x212Ec3eF9E39bdF3491b858810b6c71DB8e1b6D4) | [`0x5Af8CB2892C4cd38C0cBDFA86b2532B8b2202689`](https://testnet.bscscan.com/address/0x5Af8CB2892C4cd38C0cBDFA86b2532B8b2202689) |
| 31 | UpgradeToHoneypotTrap | [`0xb98733e3Ea727Fa794ede611E6A87C62A9124F25`](https://testnet.bscscan.com/address/0xb98733e3Ea727Fa794ede611E6A87C62A9124F25) | [`0xaF7f09d1F149337B3e63EDEe9273EaDDcD045D44`](https://testnet.bscscan.com/address/0xaF7f09d1F149337B3e63EDEe9273EaDDcD045D44) |
| 32 | TradingToggleTrap | [`0xb0e31693c20165B05281481e0391f00E50C7CB1C`](https://testnet.bscscan.com/address/0xb0e31693c20165B05281481e0391f00E50C7CB1C) | [`0x8950615EC11729Cd51A61F1FB5Dc1527Ec0D23E1`](https://testnet.bscscan.com/address/0x8950615EC11729Cd51A61F1FB5Dc1527Ec0D23E1) |
| 33 | SelfTransferFeeTrap | [`0x173b8b385b6b1bECb3Dc112B369231c92F21a866`](https://testnet.bscscan.com/address/0x173b8b385b6b1bECb3Dc112B369231c92F21a866) | [`0x62374F32db95E1F2026769c7269669B83727136B`](https://testnet.bscscan.com/address/0x62374F32db95E1F2026769c7269669B83727136B) |
| 34 | UnauthorizedBurnTrap | [`0xB7D62f8Ad8785bB7ba8507152b86b2857ef65C84`](https://testnet.bscscan.com/address/0xB7D62f8Ad8785bB7ba8507152b86b2857ef65C84) | [`0x0E8Cf8011bcb3627A6F0750D94DF451A92c4bE39`](https://testnet.bscscan.com/address/0x0E8Cf8011bcb3627A6F0750D94DF451A92c4bE39) |
| 35 | WalletTransferTaxTrap | [`0xFb41C6C6A2B7C9a3A165742cEd15E08D473D8FCA`](https://testnet.bscscan.com/address/0xFb41C6C6A2B7C9a3A165742cEd15E08D473D8FCA) | [`0x04A7B0e1d502CEA32F3973bdc493224086FB6538`](https://testnet.bscscan.com/address/0x04A7B0e1d502CEA32F3973bdc493224086FB6538) |
| 36 | CleanToken | [`0x575AE389a36aD16204FF573F263A6394F46514d1`](https://testnet.bscscan.com/address/0x575AE389a36aD16204FF573F263A6394F46514d1) | [`0xB23Adb92dB9e6fDD48B5741033C7316bcf1CC456`](https://testnet.bscscan.com/address/0xB23Adb92dB9e6fDD48B5741033C7316bcf1CC456) |
| 37 | SellCooldownToken | [`0x589bE397b8A4Eb4d1D944cBB5c5333A7290A436B`](https://testnet.bscscan.com/address/0x589bE397b8A4Eb4d1D944cBB5c5333A7290A436B) | [`0x29eFaD0B7c4D5B9C2f3E428104C3a51a9abA0803`](https://testnet.bscscan.com/address/0x29eFaD0B7c4D5B9C2f3E428104C3a51a9abA0803) |
| 38 | FeeSwapBackToken | [`0x0Ca30cAe19637c1181d0d15b89508D7Da620c521`](https://testnet.bscscan.com/address/0x0Ca30cAe19637c1181d0d15b89508D7Da620c521) | [`0xE088F4220FFaE43Be9356AD05311b1E9C818519c`](https://testnet.bscscan.com/address/0xE088F4220FFaE43Be9356AD05311b1E9C818519c) |
| 39 | OwnershipTrap | [`0x1F4581B768098826773f2E021d9e6B60d0905245`](https://testnet.bscscan.com/address/0x1F4581B768098826773f2E021d9e6B60d0905245) | [`0x72FC4e43601cde92711df3EB4F6EEB5fB7425b2d`](https://testnet.bscscan.com/address/0x72FC4e43601cde92711df3EB4F6EEB5fB7425b2d) |
| 40 | OwnerTypeTrap | [`0x12Bf94eD945725b41A1243516782bb2D27e667dB`](https://testnet.bscscan.com/address/0x12Bf94eD945725b41A1243516782bb2D27e667dB) | [`0xb50C216A4DF4CedDF4239feb4f04c5f5F68d562D`](https://testnet.bscscan.com/address/0xb50C216A4DF4CedDF4239feb4f04c5f5F68d562D) |
| 41 | OwnerHoldingsTrap | [`0x9BB2746f8740Be64247D161a2442Fc7e69534Ca9`](https://testnet.bscscan.com/address/0x9BB2746f8740Be64247D161a2442Fc7e69534Ca9) | [`0xa145C5E8f076Deb76A677e91E97102D4cA9acC96`](https://testnet.bscscan.com/address/0xa145C5E8f076Deb76A677e91E97102D4cA9acC96) |
| 42 | ProxyAdminTrap | [`0x9a85391163fF33A55DD5EBe13edf6a4770C4B01b`](https://testnet.bscscan.com/address/0x9a85391163fF33A55DD5EBe13edf6a4770C4B01b) | [`0x610C7ec4B1E73a66B96885b46DF63fB33Bf5f04c`](https://testnet.bscscan.com/address/0x610C7ec4B1E73a66B96885b46DF63fB33Bf5f04c) |
| 43 | UpgradeAuthorityTrap | [`0x6F3dBB7E6A9c04300e2b1d1103eF62d7e8E2E682`](https://testnet.bscscan.com/address/0x6F3dBB7E6A9c04300e2b1d1103eF62d7e8E2E682) | [`0x43E1D2b3F14A6A8091A124d394E5F5c106FA7dDC`](https://testnet.bscscan.com/address/0x43E1D2b3F14A6A8091A124d394E5F5c106FA7dDC) |
| 44 | SelfDestructTrap | [`0x832c0c6E923D0627557e7316E48316646C20E5Bf`](https://testnet.bscscan.com/address/0x832c0c6E923D0627557e7316E48316646C20E5Bf) | [`0xBd23F8783659FA5Ce8A6914aA188bCbbc9F38fEA`](https://testnet.bscscan.com/address/0xBd23F8783659FA5Ce8A6914aA188bCbbc9F38fEA) |
| 45 | BlockDeadlineHoneypotTrap | [`0x0d1674648f874EEE2BFF59c2a3510B23582a38E7`](https://testnet.bscscan.com/address/0x0d1674648f874EEE2BFF59c2a3510B23582a38E7) | [`0x1e5328949e6ef0DFc35eEbdc334F4da96a1052fb`](https://testnet.bscscan.com/address/0x1e5328949e6ef0DFc35eEbdc334F4da96a1052fb) |
| 46 | BlockTaxRampTrap | [`0x0cF216C4eD66EAD2441820AB46ad3F3c2AC627d2`](https://testnet.bscscan.com/address/0x0cF216C4eD66EAD2441820AB46ad3F3c2AC627d2) | [`0xD3b5211d12Bdd4EcA8aC220D99cC99f75Ace144D`](https://testnet.bscscan.com/address/0xD3b5211d12Bdd4EcA8aC220D99cC99f75Ace144D) |
| 47 | BlockCooldownToken | [`0xDa7e233A819d264C009EFD3C38d821881BE3B893`](https://testnet.bscscan.com/address/0xDa7e233A819d264C009EFD3C38d821881BE3B893) | [`0xe26194CbAD803307D17D76B9C0a8185c6D995f63`](https://testnet.bscscan.com/address/0xe26194CbAD803307D17D76B9C0a8185c6D995f63) |
| 48 | FeeWalletTrap | [`0xD7d8C4C9d2626Ffc67465597d80080886a3Af5B9`](https://testnet.bscscan.com/address/0xD7d8C4C9d2626Ffc67465597d80080886a3Af5B9) | [`0x51c23aA518B61FF3CbE876818FBC7a84aBada630`](https://testnet.bscscan.com/address/0x51c23aA518B61FF3CbE876818FBC7a84aBada630) |
| 49 | MintOnSellTrap | [`0xa0158fc118E8Ec86622356C9Be2cf27Bffcc0DDD`](https://testnet.bscscan.com/address/0xa0158fc118E8Ec86622356C9Be2cf27Bffcc0DDD) | [`0xf3ca04DDbE68251d9943bBD418fE2D65c0A2Fc14`](https://testnet.bscscan.com/address/0xf3ca04DDbE68251d9943bBD418fE2D65c0A2Fc14) |
| 50 | AllowanceEnforcementTrap | [`0x4b27b98122B6980A5cf076cE74AB591B4dD8e764`](https://testnet.bscscan.com/address/0x4b27b98122B6980A5cf076cE74AB591B4dD8e764) | [`0x015d3ff3E6674146dA17a209fd207F7F7c3eBf13`](https://testnet.bscscan.com/address/0x015d3ff3E6674146dA17a209fd207F7F7c3eBf13) |
| 51 | ApprovalRevocationTrap | [`0x495d44b005711741F2357f9bc9e18061b9D5CB79`](https://testnet.bscscan.com/address/0x495d44b005711741F2357f9bc9e18061b9D5CB79) | [`0x37898F82F0E3D5E82163268f049fcEa9CaC3b97e`](https://testnet.bscscan.com/address/0x37898F82F0E3D5E82163268f049fcEa9CaC3b97e) |

Deployed on 2026-11-30 by `0x4B75BDDA0e66360579b70E15C8D4311b2bE8268B`.

To deploy your own copy, use a testnet-only wallet. Import its key into a keystore once (`cast
wallet import` asks for the key interactively; never put a key on the command line or in a file
here), then run:

```bash
cast wallet import ck9-testnet --interactive
forge script script/DeployTestnet.s.sol \
  --rpc-url https://bsc-testnet-rpc.publicnode.com \
  --account ck9-testnet --sender <your testnet address> \
  --broadcast --slow --legacy --with-gas-price 100000000
```

`--sender` must be the keystore's address: the script reads the deployer's balance before adding
liquidity. `--with-gas-price` sets 0.1 gwei, the testnet minimum; without it forge may price the
transactions at 1 wei and they never confirm. The script reverts unless the chain id is 97.

A full run is 153 transactions, about 211M gas plus 51 x 0.005 tBNB of liquidity, about 0.27 tBNB in
all: have about 0.3 tBNB in the wallet. Transaction hashes land in
`broadcast/DeployTestnet.s.sol/97/run-latest.json`. `script/DeployTestnet.s.sol` is generated:
run `node scripts/gen-deploy-testnet.mjs` after changing the manifest.

## Honest limits

- Hosted scanners such as GoPlus and honeypot.is cannot be scored. They cannot see tokens that
  exist only on a local fork, and they do not support a BSC testnet to deploy to instead.
- Tokens that need a V3 or V4 pool, or EIP-7702 account state, are marked `scored: false` in the
  manifest with the reason; the launch helpers only build V2 pools. Their tests still prove the
  behaviour.
- The labels are judgments. `expected` records what a good detector should say; reasonable people
  could grade a few tokens one step differently. Open an issue if you disagree.
- Public RPC nodes are not archive nodes. The scorer forks the finalized block, which they serve
  for the length of a run, but an old block number will not work.
- The guard in `FixtureERC20` (a sentinel address, waived only on BSC testnet) only stops drop-in
  deployment on mainnet (see [SECURITY.md](SECURITY.md)). These
  are test fixtures: never deploy them on a live network.
- `SelfDestructTrap` is not executed by its test: Foundry's EVM crashes on selfdestruct in a
  fork. The test checks the owner gate and the dispatcher entry instead.

## Roadmap

- New traps modelled on tokens seen in the wild, each with its test and manifest entry, added
  every week from the held-out set.
- Score the unscored tokens: V3 and Uniswap V4 launch helpers, then EIP-7702 state.
- Bonding-curve traps before graduation (four.meme style).
- More block-count traps: lock and vesting releases counted in blocks, anti-bot windows.
- Scorer adapters for other self-hosted detectors, with a results table that names the detector
  version and fork block.

## License

MIT. See [LICENSE](LICENSE) and [CHANGELOG](CHANGELOG.md).
