-- Run on all three nodes; substitute batch=1 for another generation batch.
-- Expected: zero violations, counts match local vs central after replication.
WITH o AS (SELECT * FROM orders WHERE order_id >= 4000000 + :batch*100000 AND order_id < 4000000 + (:batch+1)*100000),
i AS (SELECT restaurant_id,order_id,count(*) AS n,sum(quantity*price_at_order) AS total FROM orderitems GROUP BY 1,2),
p AS (SELECT restaurant_id,order_id,sum(amount) AS paid FROM payments GROUP BY 1,2)
SELECT o.restaurant_id, count(*) AS orders_count, sum(coalesce(i.n,0)) AS items_count,
       count(*) FILTER (WHERE o.status_id=3) AS paid_orders,
       coalesce(sum(o.total_amount) FILTER (WHERE o.status_id=3),0) AS revenue,
       count(*) FILTER (WHERE coalesce(i.n,0)=0 OR o.total_amount<>coalesce(i.total,0)
          OR (o.status_id=3 AND coalesce(p.paid,0)<>o.total_amount)
          OR (o.status_id<>3 AND coalesce(p.paid,0)<>0)) AS violations
FROM o LEFT JOIN i USING(restaurant_id,order_id) LEFT JOIN p USING(restaurant_id,order_id)
GROUP BY o.restaurant_id ORDER BY o.restaurant_id;
