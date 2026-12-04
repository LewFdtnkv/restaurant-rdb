"""t-4: reproducible synthetic sales on the initialized restaurant-rdb stand."""
import argparse
from datetime import datetime, timedelta, timezone
from pathlib import Path
import random
from uuid import NAMESPACE_URL, uuid5

ROOT = Path(__file__).resolve().parents[1]
BASE = 4_000_000
STRIDE = 100_000
MSK = timezone(timedelta(hours=3))
FIRST = ('Александр', 'Дмитрий', 'Иван', 'Анна', 'Мария', 'Елена', 'Ольга', 'Павел')
LAST = ('Смирнов', 'Иванов', 'Петров', 'Соколов', 'Кузнецов', 'Попов', 'Орлов', 'Волков')
DISHES = [('Куриный суп', 280, 290), ('Рис с овощами', 260, 310),
          ('Картофель запечённый', 220, 250), ('Котлета куриная', 180, 360),
          ('Гречка с грибами', 280, 340), ('Чай чёрный', 250, 110),
          ('Компот яблочный', 250, 130), ('Кофе американо', 200, 160),
          ('Какао', 250, 190)]


def bounds(batch):
    start = BASE + batch * STRIDE
    return start, start + STRIDE


def customer_id(i):
    return uuid5(NAMESPACE_URL, f'restaurant-rdb/t4/customer/{i}')


def person(rng):
    first = rng.choice(FIRST)
    last = rng.choice(LAST) + ('а' if first in ('Анна', 'Мария', 'Елена', 'Ольга') else '')
    return last, first


def one(cur, sql, args=()):
    cur.execute(sql, args)
    return cur.fetchone()


def preflight(get_connection, start, end):
    for node in (0, 1, 2):
        with get_connection(node) as conn, conn.cursor() as cur:
            for table, key in [('orders', 'order_id'), ('payments', 'payment_id')]:
                row = one(cur, f'SELECT count(*) AS n FROM {table} WHERE {key} >= %s AND {key} < %s', (start, end))
                if row['n']:
                    raise RuntimeError(f'Node {node}: batch range already occupied in {table}; choose another --batch')
            if node:
                one(cur, 'SELECT count(*) AS n FROM center_feed.customers')
            else:
                row = one(cur, "SELECT count(*) AS n FROM pg_subscription WHERE subenabled AND subname IN ('sub_sales_r1','sub_sales_r2')")
                if row['n'] != 2:
                    raise RuntimeError('Both t-2 subscriptions must be enabled')


def prepare_catalog(get_connection, n):
    rng = random.Random(42)
    with get_connection(0) as conn, conn.cursor() as cur:
        for i in range(1, n + 1):
            last, first = person(rng)
            cur.execute('''INSERT INTO customers(customer_id,last_name,first_name,phone,email,registered_at)
                VALUES (%s,%s,%s,%s,%s,%s) ON CONFLICT (customer_id) DO NOTHING''',
                (customer_id(i), last, first, f'+7998{i:07d}', f't4-{i}@example.org', datetime(2026,1,1,tzinfo=MSK)))
        for i, (name, weight, price) in enumerate(DISHES, 1):
            dish_id = BASE + i
            cur.execute('''INSERT INTO dishes(dish_id,category_id,name,weight_g,valid_from)
                VALUES (%s,%s,%s,%s,%s) ON CONFLICT (dish_id) DO NOTHING''',
                (dish_id, 10 if i <= 5 else 20, name, weight, '2026-01-01'))
            for menu_id, markup in [(101, 0), (201, 20)]:
                cur.execute('''INSERT INTO menuitems(menu_id,dish_id,price) VALUES (%s,%s,%s)
                    ON CONFLICT (menu_id,dish_id) DO NOTHING''', (menu_id,dish_id,price+markup))
    print(f'Central catalog ready: {n} synthetic customers, {len(DISHES)} extra dishes')


def sync_catalog(get_connection, node):
    # The file uses a psql variable, substituted only with a fixed integer (1/2).
    sql = (ROOT / 'sql/13_catalog_sync.sql').read_text(encoding='utf-8')
    # psycopg connection context owns transaction; strip explicit SQL boundaries.
    sql = sql.replace('BEGIN;', '').replace('COMMIT;', '').replace(':restaurant_id', str(node))
    with get_connection(node) as conn, conn.cursor() as cur:
        cur.execute(sql)


def local_sales(get_connection, node, count, ncustomers, seed, start, days):
    rng = random.Random(seed + node)
    with get_connection(node) as conn, conn.cursor() as cur:
        for i in range(1, 31):
            cur.execute('''INSERT INTO tables(restaurant_id,table_id,table_number,capacity)
                VALUES (%s,%s,%s,%s) ON CONFLICT (restaurant_id,table_id) DO NOTHING''',
                (node, BASE+i, 100+i, rng.choice((2,4,4,6))))
        for i in range(1,21):
            last, first = person(rng)
            cur.execute('''INSERT INTO staff(restaurant_id,employee_id,last_name,first_name,position_id,phone,login,hire_date)
                VALUES (%s,%s,%s,%s,%s,%s,%s,%s) ON CONFLICT (restaurant_id,employee_id) DO NOTHING''',
                (node,BASE+i,last,first,2 if i<=16 else 3,f'+7997{node}{i:06d}',f't4_r{node}_{i}','2025-01-01'))
        # Read actual table/staff IDs and menu prices, honoring the local catalog.
        cur.execute('SELECT table_id FROM tables WHERE restaurant_id=%s AND is_active ORDER BY table_id',(node,))
        tables = [x['table_id'] for x in cur.fetchall()]
        cur.execute('SELECT employee_id FROM staff WHERE restaurant_id=%s AND is_active AND position_id IN (2,3) ORDER BY employee_id',(node,))
        staff = [x['employee_id'] for x in cur.fetchall()]
        menu_by_day = {}
        rows = paid = items = 0
        revenue = 0
        for i in range(count):
            day = datetime(2026,11,1,tzinfo=MSK) + timedelta(days=rng.randrange(days))
            stamp = day + timedelta(hours=rng.choice([11,12,12,13,13,14,15,17,18,19,19,20,21]), minutes=rng.randrange(60))
            if day not in menu_by_day:
                cur.execute('''SELECT DISTINCT mi.dish_id FROM menus m JOIN menuitems mi USING(menu_id)
                    WHERE m.restaurant_id=%s AND m.valid_from<=%s AND (m.valid_to IS NULL OR m.valid_to>=%s)
                    ORDER BY mi.dish_id''',(node,day.date(),day.date()))
                menu_by_day[day] = [x['dish_id'] for x in cur.fetchall()]
            dishes = menu_by_day[day]
            if not dishes or not staff or not tables:
                raise RuntimeError(f'Node {node}: missing active menu, staff or tables')
            oid = start + i
            dine_in = rng.random() < .75
            cust = customer_id(rng.randint(1,ncustomers)) if rng.random() < .60 else None
            cur.execute('''INSERT INTO orders(restaurant_id,order_id,order_type,table_id,employee_id,customer_id,order_time,status_id)
                VALUES (%s,%s,%s,%s,%s,%s,%s,1)''', (node,oid,'зал' if dine_in else 'навынос',rng.choice(tables) if dine_in else None,rng.choice(staff),cust,stamp))
            selection = rng.sample(dishes, min(len(dishes),rng.randint(1,5)))
            for line, dish in enumerate(selection,1):
                cur.execute('''INSERT INTO orderitems(restaurant_id,order_id,line_no,dish_id,quantity)
                    VALUES (%s,%s,%s,%s,%s)''',(node,oid,line,dish,rng.choices([1,2,3],[75,20,5])[0]))
            items += len(selection)
            total = one(cur,'SELECT total_amount FROM orders WHERE restaurant_id=%s AND order_id=%s',(node,oid))['total_amount']
            # Paid majority, some served/open/cancelled orders; triggers set status 3.
            state = rng.choices([3,2,1,4],[90,4,4,2])[0]
            if state == 3:
                method = rng.choices([1,2,3],[15,65,20])[0]
                cur.execute('''INSERT INTO payments(restaurant_id,payment_id,order_id,method_id,amount,paid_at,transaction_id)
                    VALUES (%s,%s,%s,%s,%s,%s,%s)''', (node,oid,oid,method,total,stamp+timedelta(minutes=rng.randint(5,45)),None if method==1 else f'T4-{node}-{oid}'))
                paid += 1
                revenue += total
            elif state != 1:
                cur.execute('UPDATE orders SET status_id=%s WHERE restaurant_id=%s AND order_id=%s',(state,node,oid))
            rows += 1
    print(f'R{node}: orders={rows}, items={items}, payments={paid}, paid revenue={revenue}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--orders-per-node', type=int, default=5000)
    parser.add_argument('--customers', type=int, default=1000)
    parser.add_argument('--seed', type=int, default=42)
    parser.add_argument('--batch', type=int, default=1)
    parser.add_argument('--days', type=int, default=30, help='Days starting 2026-11-01 (1..30)')
    a = parser.parse_args()
    if not (1 <= a.orders_per_node <= STRIDE and 1 <= a.customers <= 100000 and 1 <= a.batch <= 10000 and 1 <= a.days <= 30):
        parser.error('Invalid counts, batch or days')
    from backend.database import get_connection
    start,end = bounds(a.batch)
    preflight(get_connection,start,end)
    prepare_catalog(get_connection,a.customers)
    for node in (1,2):
        sync_catalog(get_connection,node)
    for node in (1,2):
        local_sales(get_connection,node,a.orders_per_node,a.customers,a.seed,start,a.days)
    print(f'Batch {a.batch}: order IDs [{start}, {end}); run verify_replication next')


if __name__ == '__main__':
    main()
