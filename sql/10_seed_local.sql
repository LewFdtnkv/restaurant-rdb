
BEGIN;

SELECT :restaurant_id = 1 AS is_r1 \gset

\if :is_r1

-- Ресторан № 1

INSERT INTO tables
    (restaurant_id,table_id,table_number,capacity)
VALUES
    (1,1,1,4),
    (1,2,2,2);

INSERT INTO staff
    (restaurant_id,employee_id,last_name,first_name,
     position_id,phone,login,hire_date)
VALUES
    (1,101,'Смирнов','Павел',2,
     '+79001111111','r1_waiter','2025-04-02'),
    (1,102,'Орлова','Мария',3,
     '+79001111112','r1_cashier','2025-05-02');

INSERT INTO orders
    (restaurant_id,order_id,order_type,table_id,
     employee_id,customer_id,order_time,status_id)
VALUES
    (1,10001,'зал',1,101,NULL,'2026-11-19 12:00+03',1),
    (1,10002,'навынос',NULL,102,NULL,'2026-11-19 12:10+03',1);

INSERT INTO orderitems
    (restaurant_id,order_id,line_no,dish_id,quantity)
VALUES
    (1,10001,1,1001,2),
    (1,10001,2,1002,1),
    (1,10002,1,2001,2);

INSERT INTO payments
    (restaurant_id,payment_id,order_id,method_id,
     amount,paid_at,transaction_id)
VALUES
    (1,501,10001,1,500.00,'2026-11-19 12:20+03',NULL),
    (1,502,10001,2,790.00,'2026-11-19 12:22+03','TX-R1-10001'),
    (1,503,10002,3,300.00,'2026-11-19 12:24+03','SBP-R1-10002');

\else

-- Ресторан № 2

INSERT INTO tables
    (restaurant_id,table_id,table_number,capacity)
VALUES
    (2,1,1,2),
    (2,2,2,6);

INSERT INTO staff
    (restaurant_id,employee_id,last_name,first_name,
     position_id,phone,login,hire_date)
VALUES
    (2,201,'Кузнецов','Андрей',2,
     '+79002222221','r2_waiter','2025-06-02'),
    (2,202,'Федорова','Ольга',3,
     '+79002222222','r2_cashier','2025-06-03');

INSERT INTO orders
    (restaurant_id,order_id,order_type,table_id,
     employee_id,customer_id,order_time,status_id)
VALUES
    (2,20001,'зал',1,201,NULL,'2026-11-19 12:00+03',1),
    (2,20002,'навынос',NULL,202,NULL,'2026-11-19 12:10+03',1);

INSERT INTO orderitems
    (restaurant_id,order_id,line_no,dish_id,quantity)
VALUES
    (2,20001,1,1001,1),
    (2,20001,2,2001,1),
    (2,20002,1,1002,1);

INSERT INTO payments
    (restaurant_id,payment_id,order_id,method_id,
     amount,paid_at,transaction_id)
VALUES
    (2,601,20001,2,640.00,'2026-11-19 12:20+03','TX-R2-20001'),
    (2,602,20002,1,420.00,'2026-11-19 12:25+03',NULL);

\endif

COMMIT;
