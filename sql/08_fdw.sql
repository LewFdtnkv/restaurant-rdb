
BEGIN;

CREATE EXTENSION IF NOT EXISTS postgres_fdw;

CREATE SCHEMA IF NOT EXISTS center_feed;

CREATE SERVER center_link
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (
        host 'central',
        port '5432',
        dbname 'restaurant'
    );

CREATE USER MAPPING FOR CURRENT_USER
    SERVER center_link
    OPTIONS (
        user 'rbd_reader',
        password :'reader_password'
    );

IMPORT FOREIGN SCHEMA public
LIMIT TO (
    cities,
    positions,
    units,
    orderstatuses,
    paymentmethods,
    restaurants,
    categories,
    dishes,
    ingredients,
    dishingredients,
    menus,
    menuitems,
    customers,
    bonusaccounts
)
FROM SERVER center_link
INTO center_feed;

COMMIT;

