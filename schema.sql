-- CampusEats database schema sketch (PostgreSQL)
-- Design rule: each schema is owned by one service. Cross-service references are
-- stored as external identifiers and intentionally have NO foreign-key constraints.
-- Each service should ideally have separate database credentials and write access
-- only to its own schema.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ============================================================
-- IDENTITY & PROFILE SERVICE
-- Owns: users, addresses
-- ============================================================
CREATE SCHEMA IF NOT EXISTS identity;

CREATE TABLE identity.users (
    user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(25),
    password_hash TEXT NOT NULL,
    role VARCHAR(24) NOT NULL CHECK (role IN ('STUDENT', 'VENDOR_STAFF', 'ADMIN')),
    account_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
        CHECK (account_status IN ('ACTIVE', 'SUSPENDED', 'CLOSED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE identity.addresses (
    address_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES identity.users(user_id) ON DELETE CASCADE,
    label VARCHAR(60) NOT NULL,
    building VARCHAR(120) NOT NULL,
    room_or_unit VARCHAR(40),
    campus VARCHAR(100) NOT NULL,
    delivery_notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_addresses_user_id ON identity.addresses(user_id);

-- ============================================================
-- CATALOGUE SERVICE
-- Owns: vendors, menu_items, reservations, reservation_items
-- owner_user_ref and customer_ref are external Identity references (no FK).
-- ============================================================
CREATE SCHEMA IF NOT EXISTS catalogue;

CREATE TABLE catalogue.vendors (
    vendor_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_user_ref UUID NOT NULL,
    vendor_name VARCHAR(140) NOT NULL,
    description TEXT,
    phone VARCHAR(25),
    campus_location VARCHAR(160) NOT NULL,
    is_open BOOLEAN NOT NULL DEFAULT FALSE,
    accepts_pickup BOOLEAN NOT NULL DEFAULT TRUE,
    accepts_delivery BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE catalogue.menu_items (
    item_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    vendor_id UUID NOT NULL REFERENCES catalogue.vendors(vendor_id) ON DELETE CASCADE,
    item_name VARCHAR(140) NOT NULL,
    description TEXT,
    category VARCHAR(80),
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    is_available BOOLEAN NOT NULL DEFAULT TRUE,
    stock_quantity INTEGER CHECK (stock_quantity IS NULL OR stock_quantity >= 0),
    prep_time_minutes INTEGER NOT NULL DEFAULT 10 CHECK (prep_time_minutes >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE catalogue.reservations (
    reservation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_ref UUID NOT NULL,
    vendor_id UUID NOT NULL REFERENCES catalogue.vendors(vendor_id),
    status VARCHAR(20) NOT NULL CHECK (status IN ('HELD', 'COMMITTED', 'RELEASED', 'EXPIRED')),
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE catalogue.reservation_items (
    reservation_id UUID NOT NULL REFERENCES catalogue.reservations(reservation_id) ON DELETE CASCADE,
    item_id UUID NOT NULL REFERENCES catalogue.menu_items(item_id),
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price_snapshot NUMERIC(10,2) NOT NULL CHECK (unit_price_snapshot >= 0),
    PRIMARY KEY (reservation_id, item_id)
);

CREATE INDEX idx_menu_items_vendor_id ON catalogue.menu_items(vendor_id);
CREATE INDEX idx_reservations_customer_ref ON catalogue.reservations(customer_ref);

-- ============================================================
-- ORDERING SERVICE
-- Owns: orders, order_items, order_status_history
-- customer_ref, vendor_ref, reservation_ref, payment_ref, fulfilment_ref,
-- address_ref and item_ref are external references (no cross-service FK).
-- ============================================================
CREATE SCHEMA IF NOT EXISTS ordering;

CREATE TABLE ordering.orders (
    order_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_ref UUID NOT NULL,
    vendor_ref UUID NOT NULL,
    reservation_ref UUID NOT NULL,
    payment_ref UUID,
    fulfilment_ref UUID,
    fulfilment_mode VARCHAR(24) NOT NULL
        CHECK (fulfilment_mode IN ('PICKUP', 'CAMPUS_DELIVERY')),
    address_ref UUID,
    address_snapshot JSONB,
    order_status VARCHAR(24) NOT NULL
        CHECK (order_status IN ('PENDING_PAYMENT', 'CONFIRMED', 'PAYMENT_FAILED', 'CANCELLED', 'COMPENSATION_PENDING', 'COMPLETED')),
    subtotal NUMERIC(10,2) NOT NULL CHECK (subtotal >= 0),
    tax_amount NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
    total_amount NUMERIC(10,2) NOT NULL CHECK (total_amount >= 0),
    currency CHAR(3) NOT NULL DEFAULT 'INR',
    special_instructions TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (fulfilment_mode <> 'CAMPUS_DELIVERY' OR address_ref IS NOT NULL)
);

CREATE TABLE ordering.order_items (
    order_id UUID NOT NULL REFERENCES ordering.orders(order_id) ON DELETE CASCADE,
    line_no INTEGER NOT NULL CHECK (line_no > 0),
    item_ref UUID NOT NULL,
    item_name_snapshot VARCHAR(140) NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0),
    line_total NUMERIC(10,2) NOT NULL CHECK (line_total >= 0),
    special_request TEXT,
    PRIMARY KEY (order_id, line_no)
);

CREATE TABLE ordering.order_status_history (
    event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES ordering.orders(order_id) ON DELETE CASCADE,
    from_status VARCHAR(24),
    to_status VARCHAR(24) NOT NULL,
    changed_by_ref UUID,
    note TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_orders_customer_created ON ordering.orders(customer_ref, created_at DESC);
CREATE INDEX idx_order_status_history_order ON ordering.order_status_history(order_id, created_at);

-- ============================================================
-- PAYMENT SERVICE
-- Owns: payment_attempts, payment_events
-- order_ref and payment_method_ref are external references (no FK).
-- ============================================================
CREATE SCHEMA IF NOT EXISTS payments;

CREATE TABLE payments.payment_attempts (
    payment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_ref UUID NOT NULL,
    amount NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
    currency CHAR(3) NOT NULL DEFAULT 'INR',
    payment_method_ref VARCHAR(180) NOT NULL,
    payment_status VARCHAR(24) NOT NULL
        CHECK (payment_status IN ('INITIATED', 'AUTHORIZED', 'CAPTURED', 'DECLINED', 'VOIDED', 'PARTIALLY_REFUNDED', 'REFUNDED', 'FAILED')),
    provider_reference VARCHAR(180),
    idempotency_key VARCHAR(120) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE payments.payment_events (
    event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id UUID NOT NULL REFERENCES payments.payment_attempts(payment_id) ON DELETE CASCADE,
    event_type VARCHAR(40) NOT NULL,
    provider_event_ref VARCHAR(180),
    event_details JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_payment_attempts_order_ref ON payments.payment_attempts(order_ref);
CREATE INDEX idx_payment_events_payment_id ON payments.payment_events(payment_id);

-- ============================================================
-- FULFILMENT SERVICE
-- Owns: fulfilments, fulfilment_events
-- order_ref, vendor_ref and actor_user_ref are external references (no FK).
-- ============================================================
CREATE SCHEMA IF NOT EXISTS fulfilment;

CREATE TABLE fulfilment.fulfilments (
    fulfilment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_ref UUID NOT NULL UNIQUE,
    vendor_ref UUID NOT NULL,
    fulfilment_mode VARCHAR(24) NOT NULL
        CHECK (fulfilment_mode IN ('PICKUP', 'CAMPUS_DELIVERY')),
    fulfilment_status VARCHAR(24) NOT NULL
        CHECK (fulfilment_status IN ('QUEUED', 'ACCEPTED', 'PREPARING', 'READY', 'COLLECTED', 'DELIVERED', 'CANCELLED')),
    customer_name_snapshot VARCHAR(120) NOT NULL,
    customer_contact_snapshot VARCHAR(80) NOT NULL,
    delivery_address_snapshot JSONB,
    pickup_code VARCHAR(20),
    estimated_ready_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (fulfilment_mode <> 'CAMPUS_DELIVERY' OR delivery_address_snapshot IS NOT NULL)
);

CREATE TABLE fulfilment.fulfilment_events (
    event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    fulfilment_id UUID NOT NULL REFERENCES fulfilment.fulfilments(fulfilment_id) ON DELETE CASCADE,
    status VARCHAR(24) NOT NULL,
    actor_user_ref UUID,
    note TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_fulfilment_events_ref ON fulfilment.fulfilment_events(fulfilment_id, created_at);

-- Notes:
-- 1. Prices and names in order_items are checkout-time snapshots; later menu edits
--    must not change the historical order.
-- 2. Payment provider tokens are references only. Never store raw card numbers/CVV.
-- 3. Cross-service IDs are validated through contracts, not cross-database joins.
-- 4. In production, isolate credentials so each service can write only its schema.
