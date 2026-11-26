
BEGIN;

CREATE TABLE orders (
    restaurant_id SMALLINT NOT NULL
        REFERENCES restaurants(restaurant_id),
    order_id BIGINT NOT NULL,
    order_type VARCHAR(10) NOT NULL
        CHECK (order_type IN ('зал', 'навынос')),
    table_id INTEGER,
    employee_id INTEGER NOT NULL,
    customer_id UUID REFERENCES customers(customer_id),
    order_time TIMESTAMPTZ NOT NULL,
    status_id SMALLINT NOT NULL
        REFERENCES orderstatuses(status_id),
    total_amount NUMERIC(12,2) NOT NULL DEFAULT 0
        CHECK (total_amount >= 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, order_id),
    CHECK (order_type <> 'зал' OR table_id IS NOT NULL)
) PARTITION BY LIST (restaurant_id);

CREATE TABLE orders_r1
    PARTITION OF orders FOR VALUES IN (1);

CREATE TABLE orders_r2
    PARTITION OF orders FOR VALUES IN (2);

CREATE TABLE orderitems (
    restaurant_id SMALLINT NOT NULL,
    order_id BIGINT NOT NULL,
    line_no SMALLINT NOT NULL CHECK (line_no > 0),
    dish_id INTEGER NOT NULL REFERENCES dishes(dish_id),
    quantity SMALLINT NOT NULL CHECK (quantity > 0),
    price_at_order NUMERIC(10,2) NOT NULL
        CHECK (price_at_order >= 0),
    note VARCHAR(200),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, order_id, line_no),
    FOREIGN KEY (restaurant_id, order_id)
        REFERENCES orders(restaurant_id, order_id)
) PARTITION BY LIST (restaurant_id);

CREATE TABLE orderitems_r1
    PARTITION OF orderitems FOR VALUES IN (1);

CREATE TABLE orderitems_r2
    PARTITION OF orderitems FOR VALUES IN (2);

CREATE TABLE payments (
    restaurant_id SMALLINT NOT NULL,
    payment_id BIGINT NOT NULL,
    order_id BIGINT NOT NULL,
    method_id SMALLINT NOT NULL
        REFERENCES paymentmethods(method_id),
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    paid_at TIMESTAMPTZ NOT NULL,
    transaction_id VARCHAR(64),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, payment_id),
    UNIQUE (restaurant_id, transaction_id),
    FOREIGN KEY (restaurant_id, order_id)
        REFERENCES orders(restaurant_id, order_id)
) PARTITION BY LIST (restaurant_id);

CREATE TABLE payments_r1
    PARTITION OF payments FOR VALUES IN (1);

CREATE TABLE payments_r2
    PARTITION OF payments FOR VALUES IN (2);

CREATE TABLE bonusoperations (
    restaurant_id SMALLINT NOT NULL,
    operation_id BIGINT NOT NULL,
    account_id UUID NOT NULL
        REFERENCES bonusaccounts(account_id),
    order_id BIGINT,
    op_type VARCHAR(10) NOT NULL
        CHECK (op_type IN ('начисление', 'списание')),
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    created_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, operation_id),
    FOREIGN KEY (restaurant_id, order_id)
        REFERENCES orders(restaurant_id, order_id)
) PARTITION BY LIST (restaurant_id);

CREATE TABLE bonusoperations_center
    PARTITION OF bonusoperations FOR VALUES IN (0);

CREATE TABLE bonusoperations_r1
    PARTITION OF bonusoperations FOR VALUES IN (1);

CREATE TABLE bonusoperations_r2
    PARTITION OF bonusoperations FOR VALUES IN (2);

COMMIT;
