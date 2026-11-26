
BEGIN;

CREATE TABLE tables (
    restaurant_id SMALLINT NOT NULL
        REFERENCES restaurants(restaurant_id),
    table_id INTEGER NOT NULL,
    table_number SMALLINT NOT NULL CHECK (table_number > 0),
    capacity SMALLINT NOT NULL CHECK (capacity BETWEEN 1 AND 20),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, table_id),
    UNIQUE (restaurant_id, table_number),
    CHECK (restaurant_id = 2)
);

CREATE TABLE staff (
    restaurant_id SMALLINT NOT NULL
        REFERENCES restaurants(restaurant_id),
    employee_id INTEGER NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(60) NOT NULL,
    position_id SMALLINT NOT NULL
        REFERENCES positions(position_id),
    phone VARCHAR(20) NOT NULL,
    login VARCHAR(30) NOT NULL UNIQUE,
    hire_date DATE NOT NULL CHECK (hire_date <= CURRENT_DATE),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, employee_id),
    CHECK (restaurant_id = 2)
);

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
    FOREIGN KEY (restaurant_id, table_id)
        REFERENCES tables(restaurant_id, table_id),
    FOREIGN KEY (restaurant_id, employee_id)
        REFERENCES staff(restaurant_id, employee_id),
    CHECK (restaurant_id = 2),
    CHECK (order_type <> 'зал' OR table_id IS NOT NULL)
);

CREATE TABLE orderitems (
    restaurant_id SMALLINT NOT NULL,
    order_id BIGINT NOT NULL,
    line_no SMALLINT NOT NULL CHECK (line_no > 0),
    dish_id INTEGER NOT NULL REFERENCES dishes(dish_id),
    quantity SMALLINT NOT NULL CHECK (quantity > 0),
    price_at_order NUMERIC(10,2) NOT NULL DEFAULT 0
        CHECK (price_at_order >= 0),
    note VARCHAR(200),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, order_id, line_no),
    FOREIGN KEY (restaurant_id, order_id)
        REFERENCES orders(restaurant_id, order_id),
    CHECK (restaurant_id = 2)
);

CREATE TABLE payments (
    restaurant_id SMALLINT NOT NULL,
    payment_id BIGINT NOT NULL,
    order_id BIGINT NOT NULL,
    method_id SMALLINT NOT NULL
        REFERENCES paymentmethods(method_id),
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    paid_at TIMESTAMPTZ NOT NULL,
    transaction_id VARCHAR(64) UNIQUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (restaurant_id, payment_id),
    FOREIGN KEY (restaurant_id, order_id)
        REFERENCES orders(restaurant_id, order_id),
    CHECK (restaurant_id = 2)
);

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
        REFERENCES orders(restaurant_id, order_id),
    CHECK (restaurant_id = 2)
);

COMMIT;

