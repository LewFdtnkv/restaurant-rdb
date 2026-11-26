
BEGIN;

INSERT INTO cities(city_id,name,timezone) VALUES
 (1,'Москва','Europe/Moscow'),
 (2,'Санкт-Петербург','Europe/Moscow');

INSERT INTO positions(position_id,name) VALUES
 (1,'Менеджер'),
 (2,'Официант'),
 (3,'Кассир');

INSERT INTO units(unit_id,symbol) VALUES
 (1,'г'),
 (2,'мл'),
 (3,'шт');

INSERT INTO orderstatuses(status_id,name) VALUES
 (1,'открыт'),
 (2,'подан'),
 (3,'оплачен'),
 (4,'отменён');

INSERT INTO paymentmethods
 (method_id,name,requires_transaction_id) VALUES
 (1,'наличные',FALSE),
 (2,'карта',TRUE),
 (3,'СБП',TRUE);

INSERT INTO restaurants
 (restaurant_id,name,city_id,address,phone,opened_on) VALUES
 (1,'Ресторан № 1',1,'ул. Тверская, д. 10',
 '+74951234561','2024-04-01'),
 (2,'Ресторан № 2',2,'Невский пр., д. 25',
 '+78121234562','2024-06-01');

INSERT INTO categories
 (category_id,name,description,valid_from) VALUES
 (10,'Горячие блюда','Основные блюда','2026-01-01'),
 (20,'Напитки','Напитки и соки','2026-01-01');

INSERT INTO dishes
 (dish_id,category_id,name,description,weight_g,valid_from) VALUES
 (1001,10,'Паста с курицей','Паста с соусом',320,'2026-01-01'),
 (1002,10,'Борщ','Борщ со сметаной',350,'2026-01-01'),
 (2001,20,'Морс','Ягодный морс',250,'2026-01-01');

INSERT INTO ingredients
 (ingredient_id,name,unit_id,is_allergen) VALUES
 (501,'Паста',1,TRUE),
 (502,'Куриное филе',1,FALSE),
 (503,'Ягоды',1,FALSE);

INSERT INTO dishingredients
 (dish_id,ingredient_id,quantity) VALUES
 (1001,501,150.000),
 (1001,502,120.000),
 (2001,503,50.000);

INSERT INTO menus
 (menu_id,restaurant_id,name,valid_from) VALUES
 (101,1,'Основное','2026-01-01'),
 (201,2,'Основное','2026-01-01');

INSERT INTO menuitems(menu_id,dish_id,price) VALUES
 (101,1001,450.00),
 (101,1002,390.00),
 (101,2001,150.00),
 (201,1001,470.00),
 (201,1002,420.00),
 (201,2001,170.00);

INSERT INTO customers
 (customer_id,last_name,first_name,phone,email,registered_at)
VALUES
 ('11111111-1111-4111-8111-111111111111',
 'Иванов','Иван Иванович','+79000000001',
 'ivanov@example.org','2026-11-01 12:00+03');

INSERT INTO bonusaccounts
 (account_id,customer_id,balance,opened_at)
VALUES
 ('22222222-2222-4222-8222-222222222222',
 '11111111-1111-4111-8111-111111111111',
 0,'2026-11-01 12:00+03');

COMMIT;
