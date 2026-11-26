
-- Выполнять только на центральном узле.

BEGIN;

CREATE ROLE rbd_reader
    LOGIN PASSWORD :'reader_password';

GRANT CONNECT ON DATABASE restaurant TO rbd_reader;

GRANT USAGE ON SCHEMA public TO rbd_reader;

GRANT SELECT ON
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
TO rbd_reader;

COMMIT;

