BEGIN TRANSACTION;

-- =========================
-- 1. Assets
-- =========================

INSERT INTO assets (asset_id, symbol, name, asset_type, decimals, is_backing_asset, is_issued_token) VALUES
-- Backing assets
(1, 'USD',      'US Dollar (cash)',                    'fiat_cash',     2, 1, 0),
(2, 'USTB',     'US Treasury Bills',                   't_bill',        2, 1, 0),
(3, 'BANKDEP',  'Bank Deposit Liability (internal)',   'deposit_claim', 2, 1, 0),
-- Issued tokens
(10, 'USDX',    'USDX Stablecoin',                     'issued_token',  2, 0, 1),
(11, 'DEPX',    'Deposit Token X',                     'issued_token',  2, 0, 1),
(12, 'TBXP',    'T‑bill Access Token',                 'issued_token',  2, 0, 1);

-- =========================
-- 2. Issuer
-- =========================

INSERT INTO issuers (issuer_id, name, issuer_type, jurisdiction, created_at) VALUES
(1, 'Demo Financial Platform Ltd', 'platform_operator', 'GB', '2026-05-01T09:00:00Z');

-- =========================
-- 3. Products (three generic token types)
-- =========================

INSERT INTO products (
    product_id, product_code, name, issued_token_asset_id,
    issuer_id, product_type, backing_model, redemption_model, status, created_at
) VALUES
-- P1: Fiat-backed stablecoin (USDX)
(1, 'USDX',  'USDX Fiat-backed Stablecoin', 10,
 1, 'stablecoin',        'full_reserve',       'par_redemption',  'active', '2026-05-01T09:05:00Z'),
-- P2: Tokenised deposit (DEPX)
(2, 'DEPX',  'DEPX Tokenised Deposit',      11,
 1, 'tokenized_deposit', 'deposit_liability', 'par_redemption',  'active', '2026-05-01T09:10:00Z'),
-- P3: T‑bill access token (TBXP)
(3, 'TBXP',  'TBXP T‑bill Access Token',    12,
 1, 'reserve_backed_token', 'segregated_assets', 'nav_redemption', 'active', '2026-05-01T09:15:00Z');

-- =========================
-- 4. Backing accounts (shared across products)
-- =========================

INSERT INTO backing_accounts (
    backing_account_id, issuer_id, name, custodian, account_type,
    account_ref, jurisdiction, status, created_at
) VALUES
(1, 1, 'Platform Operating Cash', 'Demo Bank plc',   'bank_cash',   'DB-OP-001', 'GB', 'active', '2026-05-01T09:20:00Z'),
(2, 1, 'Bank Balance Sheet Pool', 'Demo Bank plc',   'omnibus',     'DB-DEPOSIT-POOL', 'GB', 'active', '2026-05-01T09:21:00Z'),
(3, 1, 'T‑bill Custody Account',  'Demo Custody Ltd','custody',     'CUST-TB-001', 'US', 'active', '2026-05-01T09:22:00Z');

-- =========================
-- 5. Backing positions per product
-- =========================

INSERT INTO backing_lots (
    backing_lot_id, product_id, backing_account_id, asset_id,
    quantity, acquisition_price, acquisition_date, external_ref, status
) VALUES
-- P1 USDX: cash + some T‑bills as backing
(1, 1, 1, 1, '750000.00', '1.00', '2026-05-01', 'USDX-CASH-LOT-1', 'open'),
(2, 1, 3, 2, '250000.00', '1.00', '2026-05-01', 'USDX-TBILL-LOT-1','open'),
-- P2 DEPX: bank deposit liability as backing
(3, 2, 2, 3, '500000.00', '1.00', '2026-05-01', 'DEPX-POOL-1',    'open'),
-- P3 TBXP: only T‑bills as backing
(4, 3, 3, 2, '400000.00', '1.00', '2026-05-01', 'TBXP-TBILL-LOT-1','open');

-- =========================
-- 6. Backing movements (funding events)
-- =========================

INSERT INTO backing_movements (
    backing_movement_id, product_id, backing_account_id, asset_id,
    movement_type, quantity_delta, effective_at,
    reference_type, reference_id, notes
) VALUES
-- USDX funding and allocation (P1)
(1, 1, 1, 1, 'deposit',  '1000000.00', '2026-05-01T10:00:00Z', 'subscription', 1, 'Initial USD deposits for USDX'),
(2, 1, 3, 2, 'purchase', '250000.00',  '2026-05-01T11:00:00Z', 'allocation',   1, 'Move portion into T‑bills'),
-- DEPX deposit pool (P2)
(3, 2, 2, 3, 'deposit',  '500000.00',  '2026-05-01T10:30:00Z', 'subscription', 2, 'Bank deposit backing DEPX'),
-- TBXP T‑bill funding (P3)
(4, 3, 3, 2, 'purchase', '400000.00',  '2026-05-01T10:45:00Z', 'subscription', 3, 'T‑bill purchase for TBXP');

-- =========================
-- 7. Backing valuations (end-of-day mark)
-- =========================

INSERT INTO backing_valuations (
    valuation_id, backing_lot_id, valued_at, unit_price, total_value,
    valuation_source, source_ref
) VALUES
-- USDX
(1, 1, '2026-05-01T23:59:59Z', '1.00', '750000.00', 'bank_stmt',      'BANK-STMT-2026-05-01'),
(2, 2, '2026-05-01T23:59:59Z', '1.00', '250000.00', 'custodian_stmt', 'CUST-TB-2026-05-01'),
-- DEPX
(3, 3, '2026-05-01T23:59:59Z', '1.00', '500000.00', 'bank_stmt',      'BANK-DEPOSIT-POOL-2026-05-01'),
-- TBXP (assume slight mark-up in T‑bill value)
(4, 4, '2026-05-01T23:59:59Z', '1.01', '404000.00', 'pricing_feed',   'TBILL-FEED-2026-05-01');

-- =========================
-- 8. Backing evidence & solvency snapshots
-- =========================

INSERT INTO backing_evidence (
    evidence_id, product_id, evidence_type, evidence_hash, evidence_uri, captured_at, notes
) VALUES
(1, 1, 'bank_statement',      'hash_usdx_bank_20260501',  'file://usdx_bank_2026_05_01.pdf',  '2026-05-01T23:59:59Z', 'USDX operating cash'),
(2, 1, 'custodian_statement', 'hash_usdx_cust_20260501',  'file://usdx_tbills_2026_05_01.pdf','2026-05-01T23:59:59Z', 'USDX T‑bill positions'),
(3, 2, 'bank_statement',      'hash_depx_pool_20260501',  'file://depx_pool_2026_05_01.pdf',  '2026-05-01T23:59:59Z', 'Deposit pool backing DEPX'),
(4, 3, 'custodian_statement', 'hash_tbxp_cust_20260501',  'file://tbxp_tbills_2026_05_01.pdf','2026-05-01T23:59:59Z', 'Custody report for TBXP T‑bills');

INSERT INTO solvency_snapshots (
    solvency_snapshot_id, product_id, snapshot_time,
    total_backing_value, total_liabilities, coverage_ratio,
    methodology, signed_assertion, created_at
) VALUES
(1, 1, '2026-05-01T23:59:59Z', '1000000.00', '1000000.00', '1.00',
 'sum(backing) / net_issued_tokens', 'signed_usdx_20260501', '2026-05-02T00:10:00Z'),
(2, 2, '2026-05-01T23:59:59Z', '500000.00',  '500000.00',  '1.00',
 'deposit_pool / net_issued_tokens', 'signed_depx_20260501', '2026-05-02T00:15:00Z'),
(3, 3, '2026-05-01T23:59:59Z', '404000.00',  '400000.00',  '1.01',
 'mark_to_market / net_issued_tokens','signed_tbxp_20260501', '2026-05-02T00:20:00Z');

INSERT INTO solvency_snapshot_evidence (solvency_snapshot_id, evidence_id) VALUES
(1, 1), (1, 2),
(2, 3),
(3, 4);

-- =========================
-- 9. Liability accounts
-- =========================

INSERT INTO liability_accounts (liability_account_id, product_id, name, account_type, created_at) VALUES
-- USDX
(1, 1, 'USDX Treasury Inventory',         'treasury',              '2026-05-01T10:05:00Z'),
(2, 1, 'USDX Circulating Liabilities',    'omnibus_user_liability','2026-05-01T10:05:00Z'),
(3, 1, 'USDX Burn Sink',                  'burn_sink',             '2026-05-01T10:05:00Z'),
(4, 1, 'USDX Privacy Escrow',             'privacy_escrow',        '2026-05-01T10:05:00Z'),
-- DEPX
(5, 2, 'DEPX Treasury Inventory',         'treasury',              '2026-05-01T10:10:00Z'),
(6, 2, 'DEPX Circulating Liabilities',    'omnibus_user_liability','2026-05-01T10:10:00Z'),
-- TBXP
(7, 3, 'TBXP Fund Units Inventory',       'treasury',              '2026-05-01T10:15:00Z'),
(8, 3, 'TBXP Circulating Liabilities',    'omnibus_user_liability','2026-05-01T10:15:00Z');

-- =========================
-- 10. Issuance events (mint & burn)
-- =========================

INSERT INTO issuance_events (
    issuance_event_id, product_id, event_type, amount,
    issued_token_asset_id, backing_movement_id, from_account_id, to_account_id,
    effective_at, external_ref, notes
) VALUES
-- USDX: mint 1,000,000 USDX against backing movements 1 and 2
(1, 1, 'mint', '1000000.00', 10, 1, 1, 2, '2026-05-01T10:05:00Z', 'USDX-MINT-001', 'Initial USDX issuance'),
-- DEPX: mint 500,000 DEPX against bank deposit pool
(2, 2, 'mint', '500000.00',  11, 3, 5, 6, '2026-05-01T10:35:00Z', 'DEPX-MINT-001', 'Initial DEPX issuance'),
-- TBXP: mint 400,000 TBXP against T‑bill lot
(3, 3, 'mint', '400000.00',  12, 4, 7, 8, '2026-05-01T10:50:00Z', 'TBXP-MINT-001', 'Initial TBXP issuance'),
-- USDX: burn 50,000 USDX on redemption
(4, 1, 'burn', '50000.00',   10, NULL, 2, 3, '2026-05-02T14:00:00Z', 'USDX-BURN-001', 'Customer redemption event');

-- =========================
-- 11. Subscriptions & redemptions
-- =========================

INSERT INTO subscriptions (
    subscription_id, product_id, subscriber_ref, funding_asset_id, funding_amount,
    booked_at, backing_movement_id, issuance_event_id, status
) VALUES
(1, 1, 'corp_treasury_A', 1, '1000000.00', '2026-05-01T10:00:00Z', 1, 1, 'booked'),
(2, 2, 'bank_client_pool',1, '500000.00',  '2026-05-01T10:30:00Z', 3, 2, 'booked'),
(3, 3, 'fund_subscriber', 1, '400000.00',  '2026-05-01T10:45:00Z', 4, 3, 'booked');

INSERT INTO redemptions (
    redemption_id, product_id, redeemer_ref, requested_token_amount,
    settled_asset_id, settled_amount, requested_at, settled_at,
    issuance_event_id, backing_movement_id, status
) VALUES
(1, 1, 'corp_treasury_A', '50000.00', 1, '50000.00',
 '2026-05-02T13:30:00Z', '2026-05-02T14:00:00Z', 4, NULL, 'settled');

-- =========================
-- 12. Users, wallets and balances
-- =========================

INSERT INTO users (user_id, external_ref, created_at, status) VALUES
(1, 'corp_treasury_A', '2026-05-01T10:00:00Z', 'active'),
(2, 'bank_client_X',   '2026-05-01T10:30:00Z', 'active'),
(3, 'fund_investor_Y', '2026-05-01T10:45:00Z', 'active');

INSERT INTO user_wallets (wallet_id, user_id, product_id, wallet_type, label, created_at) VALUES
(1, 1, 1, 'account', 'USDX main wallet (Corp A)', '2026-05-01T10:10:00Z'),
(2, 2, 2, 'account', 'DEPX wallet (Bank client X)','2026-05-01T10:40:00Z'),
(3, 3, 3, 'account', 'TBXP wallet (Investor Y)',  '2026-05-01T10:55:00Z'),
(4, 1, 1, 'private', 'USDX private wallet (Corp A)','2026-05-02T09:00:00Z');

INSERT INTO account_balances (wallet_id, asset_id, available_balance, pending_balance) VALUES
(1, 10, '950000.00', '0'),   -- Corp A holds 950k USDX after 50k redemption
(2, 11, '500000.00', '0'),   -- Bank client X holds 500k DEPX
(3, 12, '400000.00', '0'),   -- Investor Y holds 400k TBXP
(4, 10, '0.00',      '0');   -- Private USDX wallet starts empty

-- =========================
-- 13. Simple account transfers
-- =========================

INSERT INTO account_transfers (
    transfer_id, product_id, asset_id, from_wallet_id, to_wallet_id,
    amount, transfer_type, status, created_at, reference_type, reference_id, notes
) VALUES
-- Mint distribution to Corp A (USDX)
(1, 1, 10, NULL, 1, '1000000.00', 'issue_to_user', 'posted',
 '2026-05-01T10:12:00Z', 'issuance_event', 1, 'Distribute USDX to Corp A'),
-- Corp A sends 50k USDX to redemption sink (off-ledger mapping)
(2, 1, 10, 1, NULL, '50000.00', 'redeem', 'posted',
 '2026-05-02T13:30:00Z', 'redemption', 1, 'Corp A redemption');

COMMIT;
