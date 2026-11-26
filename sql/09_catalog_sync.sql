
BEGIN;

INSERT INTO cities
SELECT * FROM center_feed.cities;

INSERT INTO positions
SELECT * FROM center_feed.positions;

INSERT INTO units
SELECT * FROM center_feed.units;

INSERT INTO orderstatuses
SELECT * FROM center_feed.orderstatuses;

INSERT INTO paymentmethods
SELECT * FROM center_feed.paymentmethods;

INSERT INTO restaurants
SELECT * FROM center_feed.restaurants;

INSERT INTO categories
SELECT * FROM center_feed.categories;

INSERT INTO dishes
SELECT * FROM center_feed.dishes;

INSERT INTO ingredients
SELECT * FROM center_feed.ingredients;

INSERT INTO dishingredients
SELECT * FROM center_feed.dishingredients;

INSERT INTO customers
SELECT * FROM center_feed.customers;

INSERT INTO bonusaccounts
SELECT * FROM center_feed.bonusaccounts;

-- Горизонтальная фрагментация меню
INSERT INTO menus
SELECT *
FROM center_feed.menus
WHERE restaurant_id = :restaurant_id;

-- Производная фрагментация позиций меню
INSERT INTO menuitems
SELECT mi.*
FROM center_feed.menuitems mi
JOIN center_feed.menus m
    ON m.menu_id = mi.menu_id
WHERE m.restaurant_id = :restaurant_id;

COMMIT;
