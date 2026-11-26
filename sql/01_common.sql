
BEGIN;

CREATE TABLE cities (
    city_id INTEGER PRIMARY KEY,
    name VARCHAR(60) NOT NULL,
    timezone VARCHAR(40) NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE positions (
    position_id SMALLINT PRIMARY KEY,
    name VARCHAR(40) NOT NULL UNIQUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE units (
    unit_id SMALLINT PRIMARY KEY,
    symbol CHAR(3) NOT NULL UNIQUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE orderstatuses (
    status_id SMALLINT PRIMARY KEY,
    name VARCHAR(20) NOT NULL UNIQUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE paymentmethods (
    method_id SMALLINT PRIMARY KEY,
    name VARCHAR(20) NOT NULL UNIQUE,
    requires_transaction_id BOOLEAN NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE restaurants (
    restaurant_id SMALLINT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    city_id INTEGER NOT NULL REFERENCES cities(city_id),
    address VARCHAR(200) NOT NULL,
    phone VARCHAR(20) NOT NULL
        CHECK (phone ~ '^\+7[0-9]{10}$'),
    opened_on DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE categories (
    category_id INTEGER PRIMARY KEY,
    name VARCHAR(80) NOT NULL UNIQUE,
    description TEXT,
    valid_from DATE NOT NULL,
    valid_to DATE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT categories_dates
        CHECK (valid_to IS NULL OR valid_to >= valid_from)
);

CREATE TABLE dishes (
    dish_id INTEGER PRIMARY KEY,
    category_id INTEGER NOT NULL REFERENCES categories(category_id),
    name VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    weight_g SMALLINT NOT NULL CHECK (weight_g > 0),
    valid_from DATE NOT NULL,
    valid_to DATE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (valid_to IS NULL OR valid_to >= valid_from)
);

CREATE TABLE ingredients (
    ingredient_id INTEGER PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    unit_id SMALLINT NOT NULL REFERENCES units(unit_id),
    is_allergen BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE dishingredients (
    dish_id INTEGER NOT NULL REFERENCES dishes(dish_id),
    ingredient_id INTEGER NOT NULL REFERENCES ingredients(ingredient_id),
    quantity NUMERIC(10,3) NOT NULL CHECK (quantity > 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (dish_id, ingredient_id)
);

CREATE TABLE menus (
    menu_id INTEGER PRIMARY KEY,
    restaurant_id SMALLINT NOT NULL REFERENCES restaurants(restaurant_id),
    name VARCHAR(60) NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (restaurant_id, name, valid_from),
    CHECK (valid_to IS NULL OR valid_to >= valid_from)
);

CREATE TABLE menuitems (
    menu_id INTEGER NOT NULL REFERENCES menus(menu_id),
    dish_id INTEGER NOT NULL REFERENCES dishes(dish_id),
    price NUMERIC(10,2) NOT NULL CHECK (price > 0),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (menu_id, dish_id)
);

CREATE TABLE customers (
    customer_id UUID PRIMARY KEY,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(60) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    email VARCHAR(100),
    registered_at TIMESTAMPTZ NOT NULL,
    merged_into UUID REFERENCES customers(customer_id),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (merged_into IS NULL OR merged_into <> customer_id)
);

CREATE UNIQUE INDEX uq_customers_active_phone
    ON customers(phone) WHERE is_active;

CREATE TABLE bonusaccounts (
    account_id UUID PRIMARY KEY,
    customer_id UUID NOT NULL UNIQUE REFERENCES customers(customer_id),
    balance NUMERIC(12,2) NOT NULL DEFAULT 0,
    opened_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
        NEW.updated_at := clock_timestamp();
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_dishes_updated
    BEFORE UPDATE ON dishes
    FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TRIGGER trg_dishingredients_updated
    BEFORE UPDATE ON dishingredients
    FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TRIGGER trg_menus_updated
    BEFORE UPDATE ON menus
    FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

CREATE TRIGGER trg_menuitems_updated
    BEFORE UPDATE ON menuitems
    FOR EACH ROW EXECUTE FUNCTION touch_updated_at();

COMMIT;
