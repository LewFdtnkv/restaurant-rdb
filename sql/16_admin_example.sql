-- Run on central AFTER generator. Demonstrate administrator edit on a synthetic dish.
-- Example changes its price in restaurant 1 only. Re-run 13_catalog_sync.sql on R1.
-- Repeated execution sets the same value; existing order prices are historical.
BEGIN;
UPDATE menuitems SET price = 320, updated_at = now()
WHERE menu_id = 101 AND dish_id = 4000001 AND price <> 320;
SELECT menu_id,dish_id,price FROM menuitems WHERE dish_id=4000001 ORDER BY menu_id;
COMMIT;
