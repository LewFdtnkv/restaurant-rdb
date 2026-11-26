
BEGIN;

SELECT :restaurant_id = 1 AS is_r1 \gset

\if :is_r1

CREATE ROLE repl_sales_1
    WITH LOGIN REPLICATION PASSWORD :'repl_password';

GRANT CONNECT ON DATABASE restaurant TO repl_sales_1;
GRANT USAGE ON SCHEMA public TO repl_sales_1;
GRANT SELECT ON orders, orderitems, payments TO repl_sales_1;

CREATE PUBLICATION pub_sales_r1
    FOR TABLE orders, orderitems, payments
    WITH (publish = 'insert,update,delete');

\else

CREATE ROLE repl_sales_2
    WITH LOGIN REPLICATION PASSWORD :'repl_password';

GRANT CONNECT ON DATABASE restaurant TO repl_sales_2;
GRANT USAGE ON SCHEMA public TO repl_sales_2;
GRANT SELECT ON orders, orderitems, payments TO repl_sales_2;

CREATE PUBLICATION pub_sales_r2
    FOR TABLE orders, orderitems, payments
    WITH (publish = 'insert,update,delete');

\endif

COMMIT;


