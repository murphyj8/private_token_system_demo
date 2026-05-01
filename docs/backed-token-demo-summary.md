# Issuer-Backed Token Prototype

This repository contains a simple SQLite3 prototype for an issuer-backed token platform that can model more than a conventional fiat-pegged stablecoin. The same structure can be used to demonstrate stablecoins, tokenised deposits, reserve-backed payment tokens, and some tokenised treasury-style products where token issuance depends on offchain backing such as cash, T-bills, or user money.[cite:31][cite:32][cite:36][cite:39][cite:41][cite:44]

## Purpose

The goal of the demo is to show that a token product can be designed as a database-backed financial system first, and only later mapped into blockchain rails and privacy-preserving transfer mechanisms.[cite:31][cite:36][cite:41] This is useful for derisking product design because it makes the asset backing, liability creation, transfer logic, and solvency reporting explicit before introducing more complex cryptographic infrastructure.[cite:16][cite:20][cite:28]

## What the model represents

The prototype is designed around four linked layers:

- **Backing layer**: records cash, T-bills, deposit balances, custody locations, movements, valuations, and evidence supporting those valuations.[cite:20][cite:28][cite:39]
- **Liability and issuance layer**: records the minting and burning of issued tokens against the backing side, including subscriptions and redemptions.[cite:31][cite:32][cite:41][cite:44]
- **Transfer layer**: starts with ordinary account-based wallet balances and transfers so the commercial flow is easy to understand and demo.[cite:31][cite:32]
- **Privacy layer**: adds note-style private transfers that can later map to systems such as Miden, allowing a migration from visible balances to private transactions without changing the reserve and issuance core.[cite:27][cite:30]
- **Assertion layer**: stores solvency or proof-of-reserve style snapshots showing assets, liabilities, coverage ratio, and supporting evidence.[cite:16][cite:18][cite:20][cite:28]

## Why this matters commercially

This architecture is commercially interesting because it is a platform pattern rather than a single product pattern.[cite:31][cite:32][cite:41][cite:44] A single core system can support multiple products with different commercial packaging, including a fiat-backed stablecoin, a bank deposit token, or a tokenised treasury access product, as long as issuance is tied to identifiable offchain backing and redemption rules.[cite:31][cite:32][cite:36][cite:39][cite:41]

That makes it easier to frame product conversations with banks, fintechs, payment firms, and treasury operators in language they already understand: deposits in, balances issued, transfers between holders, proof of backing, and redemption out.[cite:31][cite:41][cite:44] It also creates a path to differentiated premium offerings such as confidential transfer rails for B2B payments or treasury movement, while retaining a clear assets-versus-liabilities model underneath.[cite:27][cite:30]

## Product types the prototype can demonstrate

The schema can be used to model several classes of issuer-backed token products:

| Product type | Backing basis | Core commercial story |
|---|---|---|
| Fiat-backed stablecoin | Customer fiat, cash equivalents, short-dated government paper [cite:32][cite:44] | Digital cash rail with redemption at or near par [cite:32][cite:44] |
| Tokenised deposit | Bank deposit liability funded by customer money [cite:31][cite:41] | Bank-issued programmable deposit balance [cite:31][cite:41] |
| Reserve-backed payment token | Regulated reserve assets or equivalent backing [cite:36] | Payment token with explicit asset coverage controls [cite:36][cite:42] |
| Tokenised treasury or fund-style token | Custodied T-bills or money-market style assets [cite:39] | Transferable access to yield-bearing or treasury-backed exposure [cite:39] |

The prototype is strongest for money-like or cash-backed assets where the operator must maintain reserve accounting, issuance discipline, and solvency reporting.[cite:31][cite:36][cite:39][cite:41] It is less suited to complex securities that need corporate actions, voting, coupon waterfalls, or bespoke legal rights.[cite:39][cite:44]

## Proof of reserves and solvency

The demo uses a practical view of proof of reserves: reserves are not enough on their own unless liabilities are also clearly tracked.[cite:16][cite:20][cite:28] For that reason, the schema includes both backing records and issuance records, then combines them into solvency snapshots that record total backing value, total liabilities, coverage ratio, methodology, and linked evidence.[cite:16][cite:18][cite:20][cite:28]

This is a useful commercial feature because customers and partners usually want a transparent answer to a simple question: what assets support the issued tokens, and how often is that claim evidenced or attested.[cite:16][cite:18][cite:28] The database prototype makes that answer inspectable even before a full auditor, oracle, or onchain attestation pipeline is built.[cite:18][cite:20]

## Migration to privacy-preserving transfers

The transfer model begins with simple account balances because that is the easiest format for early demos, internal reconciliation, and business discussion.[cite:31][cite:32] It then introduces shield and unshield operations that move value between visible account balances and private note objects, creating a staged migration path toward privacy-preserving transfers.[cite:27][cite:30]

This matters because the backing and issuance model does not need to change when the transfer layer becomes private.[cite:27][cite:30] The same product can start as a transparent account-based system and later support note-based settlement for confidential payment flows, which is relevant for commercial use cases such as sensitive supplier payments, treasury movements, or institution-to-institution transfers.[cite:27][cite:30]

## Included files

- `backed-token-schema.sql`: generic SQLite3 schema for issuer-backed token products.
- `backed-token-demo-summary.md`: this summary document for internal discussion and source control.

## Suggested next steps

- Add sample data for one concrete product, such as a USD stablecoin backed by cash and T-bills.
- Add triggers or application-side checks for key invariants, such as minting only against booked backing and conserving value during shield and unshield operations.
- Add one short scenario walkthrough for commercial demos: subscribe, mint, transfer, shield, unshield, redeem.
- Decide which customer segment the first narrative should target, for example fintech treasury, bank-issued deposit tokens, or B2B payment rails.[cite:31][cite:41][cite:44]
