PRAGMA foreign_keys = ON;

-- =========================
-- 1. Core reference tables
-- =========================

CREATE TABLE assets (
    asset_id                INTEGER PRIMARY KEY,
    symbol                  TEXT NOT NULL UNIQUE,      -- e.g. USD, USTB, TOKUSD, TDEPOSIT
    asset_type              TEXT NOT NULL,             -- fiat_cash, t_bill, mmf, issued_token, deposit_claim, equity, commodity
    decimals                INTEGER NOT NULL DEFAULT 2,
    is_backing_asset        INTEGER NOT NULL DEFAULT 0 CHECK (is_backing_asset IN (0,1)),
    is_issued_token         INTEGER NOT NULL DEFAULT 0 CHECK (is_issued_token IN (0,1))
);

CREATE TABLE system_config (
    key                     TEXT PRIMARY KEY,
    value                   TEXT NOT NULL
);

CREATE TABLE issuers (
    issuer_id               INTEGER PRIMARY KEY,
    name                    TEXT NOT NULL,
    issuer_type             TEXT NOT NULL,             -- bank, emoney_issuer, spv, fund_manager, platform_operator
    jurisdiction            TEXT,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE products (
    product_id              INTEGER PRIMARY KEY,
    product_code            TEXT NOT NULL UNIQUE,
    name                    TEXT NOT NULL,
    issued_token_asset_id   INTEGER NOT NULL REFERENCES assets(asset_id),
    issuer_id               INTEGER NOT NULL REFERENCES issuers(issuer_id),
    product_type            TEXT NOT NULL,             -- stablecoin, tokenized_deposit, reserve_backed_token, fund_share_token
    backing_model           TEXT NOT NULL,             -- full_reserve, deposit_liability, segregated_assets, pooled_assets
    redemption_model        TEXT NOT NULL,             -- par_redemption, nav_redemption, restricted_redemption
    status                  TEXT NOT NULL DEFAULT 'draft',
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- =========================
-- 2. Backing side
-- =========================

CREATE TABLE backing_accounts (
    backing_account_id      INTEGER PRIMARY KEY,
    issuer_id               INTEGER REFERENCES issuers(issuer_id),
    name                    TEXT NOT NULL,
    custodian               TEXT NOT NULL,
    account_type            TEXT NOT NULL,             -- bank_cash, custody, broker, escrow, central_bank, omnibus
    account_ref             TEXT,
    jurisdiction            TEXT,
    status                  TEXT NOT NULL DEFAULT 'active',
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE backing_lots (
    backing_lot_id          INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    backing_account_id      INTEGER NOT NULL REFERENCES backing_accounts(backing_account_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    quantity                TEXT NOT NULL,
    acquisition_price       TEXT,
    acquisition_date        TEXT,
    external_ref            TEXT,
    status                  TEXT NOT NULL DEFAULT 'open'
);

CREATE TABLE backing_movements (
    backing_movement_id     INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    backing_account_id      INTEGER NOT NULL REFERENCES backing_accounts(backing_account_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    movement_type           TEXT NOT NULL,             -- deposit, withdrawal, interest, sale, purchase, fee, transfer_in, transfer_out
    quantity_delta          TEXT NOT NULL,
    effective_at            TEXT NOT NULL,
    reference_type          TEXT,                      -- issuance_event, subscription, redemption, manual_adjustment, valuation
    reference_id            INTEGER,
    notes                   TEXT
);

CREATE TABLE backing_valuations (
    valuation_id            INTEGER PRIMARY KEY,
    backing_lot_id          INTEGER NOT NULL REFERENCES backing_lots(backing_lot_id),
    valued_at               TEXT NOT NULL,
    unit_price              TEXT NOT NULL,
    total_value             TEXT NOT NULL,
    valuation_source        TEXT NOT NULL,             -- bank_stmt, custodian_stmt, pricing_feed, manual, auditor
    source_ref              TEXT
);

CREATE TABLE backing_evidence (
    evidence_id             INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    evidence_type           TEXT NOT NULL,             -- bank_statement, custodian_letter, audit_letter, api_snapshot, legal_attestation
    evidence_hash           TEXT NOT NULL,
    evidence_uri            TEXT,
    captured_at             TEXT NOT NULL,
    notes                   TEXT
);

CREATE TABLE solvency_snapshots (
    solvency_snapshot_id    INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    snapshot_time           TEXT NOT NULL,
    total_backing_value     TEXT NOT NULL,
    total_liabilities       TEXT NOT NULL,
    coverage_ratio          TEXT NOT NULL,             -- total_backing_value / total_liabilities
    methodology             TEXT,
    signed_assertion        TEXT,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(product_id, snapshot_time)
);

CREATE TABLE solvency_snapshot_evidence (
    solvency_snapshot_id    INTEGER NOT NULL REFERENCES solvency_snapshots(solvency_snapshot_id),
    evidence_id             INTEGER NOT NULL REFERENCES backing_evidence(evidence_id),
    PRIMARY KEY (solvency_snapshot_id, evidence_id)
);

-- =========================
-- 3. Issuance / liability side
-- =========================

CREATE TABLE liability_accounts (
    liability_account_id    INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    name                    TEXT NOT NULL,
    account_type            TEXT NOT NULL,             -- treasury, omnibus_user_liability, burn_sink, privacy_escrow, pending_redemption
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE issuance_events (
    issuance_event_id       INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    event_type              TEXT NOT NULL,             -- mint, burn
    amount                  TEXT NOT NULL,
    issued_token_asset_id   INTEGER NOT NULL REFERENCES assets(asset_id),
    backing_movement_id     INTEGER REFERENCES backing_movements(backing_movement_id),
    from_account_id         INTEGER REFERENCES liability_accounts(liability_account_id),
    to_account_id           INTEGER REFERENCES liability_accounts(liability_account_id),
    effective_at            TEXT NOT NULL,
    external_ref            TEXT,
    notes                   TEXT
);

CREATE TABLE subscriptions (
    subscription_id         INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    subscriber_ref          TEXT,
    funding_asset_id        INTEGER REFERENCES assets(asset_id),
    funding_amount          TEXT NOT NULL,
    booked_at               TEXT NOT NULL,
    backing_movement_id     INTEGER REFERENCES backing_movements(backing_movement_id),
    issuance_event_id       INTEGER REFERENCES issuance_events(issuance_event_id),
    status                  TEXT NOT NULL DEFAULT 'booked'
);

CREATE TABLE redemptions (
    redemption_id           INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    redeemer_ref            TEXT,
    requested_token_amount  TEXT NOT NULL,
    settled_asset_id        INTEGER REFERENCES assets(asset_id),
    settled_amount          TEXT,
    requested_at            TEXT NOT NULL,
    settled_at              TEXT,
    issuance_event_id       INTEGER REFERENCES issuance_events(issuance_event_id),
    backing_movement_id     INTEGER REFERENCES backing_movements(backing_movement_id),
    status                  TEXT NOT NULL DEFAULT 'requested'
);

-- =========================
-- 4. User account model
-- =========================

CREATE TABLE users (
    user_id                 INTEGER PRIMARY KEY,
    external_ref            TEXT UNIQUE,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status                  TEXT NOT NULL DEFAULT 'active'
);

CREATE TABLE user_wallets (
    wallet_id               INTEGER PRIMARY KEY,
    user_id                 INTEGER NOT NULL REFERENCES users(user_id),
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    wallet_type             TEXT NOT NULL,             -- account, transition, private
    label                   TEXT,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE account_balances (
    wallet_id               INTEGER NOT NULL REFERENCES user_wallets(wallet_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    available_balance       TEXT NOT NULL DEFAULT '0',
    pending_balance         TEXT NOT NULL DEFAULT '0',
    PRIMARY KEY (wallet_id, asset_id)
);

CREATE TABLE account_transfers (
    transfer_id             INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    from_wallet_id          INTEGER REFERENCES user_wallets(wallet_id),
    to_wallet_id            INTEGER REFERENCES user_wallets(wallet_id),
    amount                  TEXT NOT NULL,
    transfer_type           TEXT NOT NULL,             -- issue_to_user, user_to_user, redeem, to_privacy_pool, from_privacy_pool
    status                  TEXT NOT NULL DEFAULT 'posted',
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    reference_type          TEXT,
    reference_id            INTEGER,
    notes                   TEXT
);

-- =========================
-- 5. Privacy / Miden transition layer
-- =========================

CREATE TABLE note_roots (
    note_root_id            INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    root_hash               TEXT NOT NULL UNIQUE,
    root_index              INTEGER NOT NULL UNIQUE,
    created_at              TEXT NOT NULL
);

CREATE TABLE privacy_notes (
    note_id                 INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    note_hash               TEXT NOT NULL UNIQUE,
    owner_hint              TEXT,
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    amount_commitment       TEXT NOT NULL,
    note_type               TEXT NOT NULL,             -- deposit_note, transfer_note, change_note, withdrawal_note
    status                  TEXT NOT NULL,             -- created, spendable, spent, cancelled
    created_at              TEXT NOT NULL,
    created_in_root_id      INTEGER REFERENCES note_roots(note_root_id),
    source_wallet_id        INTEGER REFERENCES user_wallets(wallet_id),
    deposit_transfer_id     INTEGER REFERENCES account_transfers(transfer_id),
    script_hash             TEXT,
    metadata_hash           TEXT
);

CREATE TABLE note_nullifiers (
    nullifier_id            INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    nullifier_hash          TEXT NOT NULL UNIQUE,
    consumed_note_id        INTEGER REFERENCES privacy_notes(note_id),
    spent_at                TEXT NOT NULL,
    spend_tx_ref            TEXT
);

CREATE TABLE privacy_txs (
    privacy_tx_id           INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    tx_ref                  TEXT NOT NULL UNIQUE,
    tx_type                 TEXT NOT NULL,             -- shield, private_transfer, unshield
    root_in_id              INTEGER REFERENCES note_roots(note_root_id),
    root_out_id             INTEGER REFERENCES note_roots(note_root_id),
    proof_ref               TEXT,
    status                  TEXT NOT NULL DEFAULT 'proved',
    created_at              TEXT NOT NULL
);

CREATE TABLE privacy_tx_inputs (
    privacy_tx_id           INTEGER NOT NULL REFERENCES privacy_txs(privacy_tx_id),
    note_id                 INTEGER NOT NULL REFERENCES privacy_notes(note_id),
    PRIMARY KEY (privacy_tx_id, note_id)
);

CREATE TABLE privacy_tx_outputs (
    privacy_tx_id           INTEGER NOT NULL REFERENCES privacy_txs(privacy_tx_id),
    note_id                 INTEGER NOT NULL REFERENCES privacy_notes(note_id),
    PRIMARY KEY (privacy_tx_id, note_id)
);

-- =========================
-- 6. Bridging account -> privacy
-- =========================

CREATE TABLE shield_operations (
    shield_op_id            INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    wallet_id               INTEGER NOT NULL REFERENCES user_wallets(wallet_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    clear_amount            TEXT NOT NULL,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    account_transfer_id     INTEGER NOT NULL REFERENCES account_transfers(transfer_id),
    privacy_tx_id           INTEGER REFERENCES privacy_txs(privacy_tx_id),
    resulting_note_id       INTEGER REFERENCES privacy_notes(note_id),
    status                  TEXT NOT NULL DEFAULT 'pending'
);

CREATE TABLE unshield_operations (
    unshield_op_id          INTEGER PRIMARY KEY,
    product_id              INTEGER NOT NULL REFERENCES products(product_id),
    wallet_id               INTEGER NOT NULL REFERENCES user_wallets(wallet_id),
    asset_id                INTEGER NOT NULL REFERENCES assets(asset_id),
    clear_amount            TEXT NOT NULL,
    created_at              TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    privacy_tx_id           INTEGER REFERENCES privacy_txs(privacy_tx_id),
    account_transfer_id     INTEGER REFERENCES account_transfers(transfer_id),
    consumed_note_id        INTEGER REFERENCES privacy_notes(note_id),
    status                  TEXT NOT NULL DEFAULT 'pending'
);

-- =========================
-- 7. Useful views
-- =========================

CREATE VIEW v_outstanding_supply AS
SELECT
    ie.product_id,
    ie.issued_token_asset_id AS asset_id,
    COALESCE(SUM(
        CASE
            WHEN ie.event_type = 'mint' THEN CAST(ie.amount AS REAL)
            WHEN ie.event_type = 'burn' THEN -CAST(ie.amount AS REAL)
            ELSE 0
        END
    ), 0.0) AS outstanding_supply
FROM issuance_events ie
GROUP BY ie.product_id, ie.issued_token_asset_id;

CREATE VIEW v_latest_backing_value AS
SELECT
    bl.product_id,
    SUM(CAST(bv.total_value AS REAL)) AS total_backing_value
FROM backing_lots bl
JOIN (
    SELECT backing_lot_id, MAX(valued_at) AS max_valued_at
    FROM backing_valuations
    GROUP BY backing_lot_id
) latest
    ON latest.backing_lot_id = bl.backing_lot_id
JOIN backing_valuations bv
    ON bv.backing_lot_id = latest.backing_lot_id
   AND bv.valued_at = latest.max_valued_at
GROUP BY bl.product_id;

CREATE VIEW v_note_pool_stats AS
SELECT
    product_id,
    asset_id,
    COUNT(*) AS total_notes,
    COUNT(CASE WHEN status = 'spendable' THEN 1 END) AS spendable_notes,
    COUNT(CASE WHEN status = 'spent' THEN 1 END) AS spent_notes
FROM privacy_notes
GROUP BY product_id, asset_id;
