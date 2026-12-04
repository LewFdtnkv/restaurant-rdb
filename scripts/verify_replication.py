"""Compare all columns for generated orders/items/payments on sources and central."""
import argparse
import time
from scripts.generate_data import bounds


def read(get_connection, node, restaurant, start, end):
    result = {}
    with get_connection(node) as conn, conn.cursor() as cur:
        cur.execute('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY')
        for table, keys in [('orders','order_id'),('orderitems','order_id,line_no'),('payments','payment_id')]:
            cur.execute(f'''SELECT * FROM {table} WHERE restaurant_id=%s AND order_id >= %s AND order_id < %s ORDER BY {keys}''', (restaurant,start,end))
            result[table] = cur.fetchall()
    return result


def validate(data, expected):
    orders = data['orders']
    if len(orders) != expected:
        raise ValueError(f'Expected {expected} orders; found {len(orders)}')
    items, payments = {}, {}
    for i in data['orderitems']:
        items[i['order_id']] = items.get(i['order_id'],0) + i['quantity']*i['price_at_order']
    for p in data['payments']:
        payments[p['order_id']] = payments.get(p['order_id'],0) + p['amount']
        if p['method_id'] in (2,3) and not p['transaction_id']:
            raise ValueError('Missing transaction ID')
    for o in orders:
        oid = o['order_id']
        total = items.get(oid,0)
        paid = payments.get(oid,0)
        if total <= 0 or total != o['total_amount'] or paid != (total if o['status_id']==3 else 0):
            raise ValueError(f'Invalid order {oid}')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--batch',type=int,default=1)
    p.add_argument('--orders-per-node',type=int,default=5000)
    p.add_argument('--timeout',type=float,default=120)
    a = p.parse_args()
    if a.orders_per_node <= 0 or a.timeout <= 0:
        p.error('Positive order count and timeout required')
    from backend.database import get_connection
    start,end = bounds(a.batch)
    local = {n:read(get_connection,n,n,start,end) for n in (1,2)}
    for n,data in local.items():
        validate(data,a.orders_per_node)
    t0 = time.monotonic()
    while True:
        central = {n:read(get_connection,0,n,start,end) for n in (1,2)}
        if central == local:
            break
        if time.monotonic()-t0 >= a.timeout:
            for n in (1,2):
                for table in local[n]:
                    if central[n][table] != local[n][table]:
                        print(f'R{n} {table}: local={len(local[n][table])}, central={len(central[n][table])}; rows differ')
            raise SystemExit('FAIL: replication mismatch or timeout')
        time.sleep(1)
    for n,data in local.items():
        print(f'PASS R{n}: ' + ', '.join(f'{t}={len(v)}' for t,v in data.items()) + '; all column values identical')
    print(f'PASS: local integrity and central equality; verification wait {time.monotonic()-t0:.2f} s (not end-to-end replication latency)')


if __name__ == '__main__':
    main()
