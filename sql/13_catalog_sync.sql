-- Run on each restaurant after central catalog changes (initialized FDW).
-- Add new rows and refresh menu prices; no destructive changes.
BEGIN;
INSERT INTO categories SELECT * FROM center_feed.categories WHERE TRUE
ON CONFLICT (category_id) DO NOTHING;
INSERT INTO dishes SELECT * FROM center_feed.dishes WHERE TRUE
ON CONFLICT (dish_id) DO NOTHING;
INSERT INTO ingredients SELECT * FROM center_feed.ingredients WHERE TRUE
ON CONFLICT (ingredient_id) DO NOTHING;
INSERT INTO dishingredients SELECT * FROM center_feed.dishingredients WHERE TRUE
ON CONFLICT (dish_id, ingredient_id) DO NOTHING;
INSERT INTO customers SELECT * FROM center_feed.customers WHERE TRUE
ON CONFLICT (customer_id) DO NOTHING;
INSERT INTO bonusaccounts SELECT * FROM center_feed.bonusaccounts WHERE TRUE
ON CONFLICT (account_id) DO NOTHING;
-- The initial deployment already contains only this restaurant's menu.
INSERT INTO menus SELECT m.* FROM center_feed.menus m
WHERE m.restaurant_id = :restaurant_id
ON CONFLICT (menu_id) DO NOTHING;
INSERT INTO menuitems SELECT mi.* FROM center_feed.menuitems mi
JOIN center_feed.menus m USING (menu_id)
WHERE m.restaurant_id = :restaurant_id
ON CONFLICT (menu_id, dish_id) DO UPDATE
SET price = EXCLUDED.price, updated_at = EXCLUDED.updated_at
WHERE menuitems.price IS DISTINCT FROM EXCLUDED.price;
COMMIT;
