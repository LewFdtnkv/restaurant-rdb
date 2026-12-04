-- Execute on central. Each named SELECT is also used by export_reports.py.
-- report: Продажи по ресторанам
SELECT r.restaurant_id AS "Ресторан", r.name AS "Название",
       count(o.order_id) AS "Оплачено заказов",
       coalesce(sum(o.total_amount),0) AS "Выручка, руб.",
       coalesce(round(avg(o.total_amount),2),0) AS "Средний чек, руб."
FROM restaurants r LEFT JOIN orders o ON o.restaurant_id=r.restaurant_id AND o.status_id=3
GROUP BY r.restaurant_id,r.name ORDER BY r.restaurant_id;
-- report: Продажи по дням
SELECT o.restaurant_id AS "Ресторан", (o.order_time AT TIME ZONE c.timezone)::date AS "Дата",
       count(*) AS "Оплачено заказов", sum(o.total_amount) AS "Выручка, руб."
FROM orders o JOIN restaurants r USING(restaurant_id) JOIN cities c USING(city_id)
WHERE o.status_id=3 GROUP BY 1,2 ORDER BY 2,1;
-- report: Популярность блюд
SELECT o.restaurant_id AS "Ресторан", d.name AS "Блюдо", sum(i.quantity) AS "Порций",
       sum(i.quantity*i.price_at_order) AS "Продажи, руб."
FROM orders o JOIN orderitems i USING(restaurant_id,order_id) JOIN dishes d USING(dish_id)
WHERE o.status_id=3 GROUP BY 1,2 ORDER BY 1,3 DESC,2;
-- report: Способы оплаты
SELECT p.restaurant_id AS "Ресторан", m.name AS "Способ оплаты", count(*) AS "Платежей", sum(p.amount) AS "Сумма, руб."
FROM payments p JOIN paymentmethods m USING(method_id) JOIN orders o USING(restaurant_id,order_id)
WHERE o.status_id=3 GROUP BY 1,2 ORDER BY 1,2;
-- report: Состояние заказов
SELECT o.restaurant_id AS "Ресторан", s.name AS "Статус", count(*) AS "Заказов"
FROM orders o JOIN orderstatuses s USING(status_id) GROUP BY 1,2 ORDER BY 1,2;
