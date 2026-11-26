
import psycopg
from fastapi import FastAPI

from backend.database import check_connection
from fastapi import HTTPException
from backend.database import get_connection
from backend.schemas import (
    OrderCreate,
    OrderItemCreate,
    PaymentCreate,
)

app = FastAPI(
    title="Restaurant Distributed Database API",
    description="Backend API распределенной БД сети ресторанов",
    version="1.0.0",
)


@app.get("/")
def root():
    return {
        "project": "Сеть ресторанов",
        "brigade": 22,
        "status": "running",
    }


@app.get("/health")
def health():
    nodes = {}

    for node_id, name in {
        0: "central",
        1: "restaurant1",
        2: "restaurant2",
    }.items():
        try:
            nodes[name] = {
                "status": "online",
                **check_connection(node_id),
            }
        except psycopg.Error:
            nodes[name] = {
                "status": "offline",
            }

    return {
        "status": (
            "ok"
            if all(n["status"] == "online" for n in nodes.values())
            else "degraded"
        ),
        "nodes": nodes,
    }

def validate_restaurant(restaurant_id: int):
    if restaurant_id not in (1, 2):
        raise HTTPException(
            status_code=404,
            detail="Ресторан не найден",
        )


def query_all(node_id, sql, params=()):
    with get_connection(node_id) as conn:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()

@app.get("/restaurants", tags=["Restaurants"])
def get_restaurants():
    return query_all(0, """
        SELECT restaurant_id, name, address, phone
        FROM restaurants
        WHERE is_active = TRUE
        ORDER BY restaurant_id
    """)

@app.get(
    "/restaurants/{restaurant_id}/menu",
    tags=["Menu"],
)
def get_menu(restaurant_id: int):
    validate_restaurant(restaurant_id)

    return query_all(restaurant_id, """
        SELECT
            d.dish_id,
            d.name,
            d.description,
            d.weight_g,
            mi.price
        FROM menuitems mi
        JOIN menus m USING (menu_id)
        JOIN dishes d USING (dish_id)
        JOIN restaurants r USING (restaurant_id)
        JOIN cities c USING (city_id)
        WHERE m.restaurant_id = %s
          AND (now() AT TIME ZONE c.timezone)::date
              >= m.valid_from
          AND (
              m.valid_to IS NULL
              OR (now() AT TIME ZONE c.timezone)::date
                 <= m.valid_to
          )
        ORDER BY d.dish_id
    """, (restaurant_id,))

@app.get(
    "/restaurants/{restaurant_id}/staff",
    tags=["Restaurants"],
)
def get_staff(restaurant_id: int):
    validate_restaurant(restaurant_id)

    return query_all(restaurant_id, """
        SELECT
            employee_id,
            last_name,
            first_name,
            position_id
        FROM staff
        WHERE restaurant_id = %s
          AND is_active = TRUE
        ORDER BY employee_id
    """, (restaurant_id,))

@app.get(
    "/restaurants/{restaurant_id}/tables",
    tags=["Restaurants"],
)
def get_tables(restaurant_id: int):
    validate_restaurant(restaurant_id)

    return query_all(restaurant_id, """
        SELECT table_id, table_number, capacity
        FROM tables
        WHERE restaurant_id = %s
          AND is_active = TRUE
        ORDER BY table_number
    """, (restaurant_id,))

@app.get(
    "/restaurants/{restaurant_id}/orders",
    tags=["Orders"],
)
def get_orders(restaurant_id: int):
    validate_restaurant(restaurant_id)

    return query_all(restaurant_id, """
        SELECT
            o.restaurant_id,
            o.order_id,
            o.order_type,
            o.order_time,
            s.name AS status,
            o.total_amount
        FROM orders o
        JOIN orderstatuses s USING (status_id)
        WHERE o.restaurant_id = %s
        ORDER BY o.order_id
    """, (restaurant_id,))

@app.get("/reports/sales", tags=["Reports"])
def get_sales_report():
    return query_all(0, """
        SELECT
            r.restaurant_id,
            r.name AS restaurant,
            COUNT(o.order_id) AS orders_count,
            COALESCE(SUM(o.total_amount), 0) AS revenue
        FROM restaurants r
        LEFT JOIN orders o
            ON o.restaurant_id = r.restaurant_id
            AND o.status_id = 3
        GROUP BY r.restaurant_id, r.name
        ORDER BY r.restaurant_id
    """)


@app.post(
    "/restaurants/{restaurant_id}/orders",
    tags=["Orders"],
    status_code=201,
)
def create_order(restaurant_id: int, data: OrderCreate):
    validate_restaurant(restaurant_id)

    try:
        with get_connection(restaurant_id) as conn:
            with conn.cursor() as cur:
                cur.execute("""
                    INSERT INTO orders (
                        restaurant_id,
                        order_id,
                        order_type,
                        table_id,
                        employee_id,
                        customer_id,
                        order_time,
                        status_id
                    )
                    VALUES (%s, %s, %s, %s, %s, %s, now(), 1)
                    RETURNING *
                """, (
                    restaurant_id,
                    data.order_id,
                    data.order_type,
                    data.table_id,
                    data.employee_id,
                    data.customer_id,
                ))

                return cur.fetchone()

    except psycopg.IntegrityError as exc:
        raise HTTPException(
            status_code=409,
            detail=exc.diag.message_primary,
        ) from exc


def lock_open_order(cur, restaurant_id, order_id):
    cur.execute("""
        SELECT status_id, total_amount
        FROM orders
        WHERE restaurant_id = %s AND order_id = %s
        FOR UPDATE
    """, (restaurant_id, order_id))

    order = cur.fetchone()

    if order is None:
        raise HTTPException(404, "Заказ не найден")

    if order["status_id"] not in (1, 2):
        raise HTTPException(409, "Заказ уже закрыт")

    return order


@app.post(
    "/restaurants/{restaurant_id}/orders/{order_id}/items",
    tags=["Orders"],
    status_code=201,
)
def add_order_item(
    restaurant_id: int,
    order_id: int,
    data: OrderItemCreate,
):
    validate_restaurant(restaurant_id)

    try:
        with get_connection(restaurant_id) as conn:
            with conn.cursor() as cur:
                lock_open_order(cur, restaurant_id, order_id)

                cur.execute("""
                    INSERT INTO orderitems (
                        restaurant_id,
                        order_id,
                        line_no,
                        dish_id,
                        quantity,
                        note
                    )
                    VALUES (%s, %s, %s, %s, %s, %s)
                    RETURNING *
                """, (
                    restaurant_id,
                    order_id,
                    data.line_no,
                    data.dish_id,
                    data.quantity,
                    data.note,
                ))

                return cur.fetchone()

    except psycopg.IntegrityError as exc:
        raise HTTPException(
            409, exc.diag.message_primary
        ) from exc

    except psycopg.errors.RaiseException as exc:
        raise HTTPException(
            400, exc.diag.message_primary
        ) from exc


@app.post(
    "/restaurants/{restaurant_id}/orders/{order_id}/payments",
    tags=["Payments"],
    status_code=201,
)
def create_payment(
    restaurant_id: int,
    order_id: int,
    data: PaymentCreate,
):
    validate_restaurant(restaurant_id)

    try:
        with get_connection(restaurant_id) as conn:
            with conn.cursor() as cur:
                order = lock_open_order(
                    cur, restaurant_id, order_id
                )

                cur.execute("""
                    SELECT COALESCE(SUM(amount), 0) AS paid
                    FROM payments
                    WHERE restaurant_id = %s
                      AND order_id = %s
                """, (restaurant_id, order_id))

                paid = cur.fetchone()["paid"]

                if paid + data.amount > order["total_amount"]:
                    raise HTTPException(
                        400, "Сумма оплаты превышает остаток"
                    )

                cur.execute("""
                    INSERT INTO payments (
                        restaurant_id,
                        payment_id,
                        order_id,
                        method_id,
                        amount,
                        paid_at,
                        transaction_id
                    )
                    VALUES (%s, %s, %s, %s, %s, now(), %s)
                    RETURNING *
                """, (
                    restaurant_id,
                    data.payment_id,
                    order_id,
                    data.method_id,
                    data.amount,
                    data.transaction_id,
                ))

                return cur.fetchone()

    except psycopg.IntegrityError as exc:
        raise HTTPException(
            409, exc.diag.message_primary
        ) from exc

    except psycopg.errors.RaiseException as exc:
        raise HTTPException(
            400, exc.diag.message_primary
        ) from exc
