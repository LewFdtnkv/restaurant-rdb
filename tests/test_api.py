
from fastapi.testclient import TestClient

from backend.main import app


client = TestClient(app)


def test_root():
    response = client.get("/")
    assert response.status_code == 200
    assert response.json()["brigade"] == 22


def test_health():
    response = client.get("/health")
    assert response.status_code == 200

    data = response.json()
    assert data["status"] == "ok"
    assert len(data["nodes"]) == 3

    for node in data["nodes"].values():
        assert node["status"] == "online"
        assert node["wal_level"] == "logical"


def test_restaurants():
    response = client.get("/restaurants")
    assert response.status_code == 200

    data = response.json()
    assert {r["restaurant_id"] for r in data} == {1, 2}


def test_menu_restaurant1():
    response = client.get("/restaurants/1/menu")
    assert response.status_code == 200

    menu = response.json()
    assert len(menu) >= 3

    prices = {item["dish_id"]: item["price"] for item in menu}
    assert prices[1001] == 450


def test_menu_restaurant2():
    response = client.get("/restaurants/2/menu")
    assert response.status_code == 200

    menu = response.json()
    assert len(menu) >= 3

    prices = {item["dish_id"]: item["price"] for item in menu}
    assert prices[1001] == 470


def test_invalid_restaurant():
    response = client.get("/restaurants/99/menu")
    assert response.status_code == 404


def test_local_orders():
    for restaurant_id in (1, 2):
        response = client.get(
            f"/restaurants/{restaurant_id}/orders"
        )

        assert response.status_code == 200

        for order in response.json():
            assert order["restaurant_id"] == restaurant_id


def test_sales_report():
    response = client.get("/reports/sales")
    assert response.status_code == 200

    data = response.json()
    assert len(data) == 2

    assert all(row["revenue"] >= 0 for row in data)


def test_replicated_order():
    response = client.get("/restaurants/1/orders")
    assert response.status_code == 200

    order = next(
        o for o in response.json()
        if o["order_id"] == 10003
    )

    assert order["total_amount"] == 900
    assert order["status"] == "оплачен"

    report = client.get("/reports/sales")
    assert report.status_code == 200

    restaurant = next(
        r for r in report.json()
        if r["restaurant_id"] == 1
    )

    assert restaurant["revenue"] >= 2490


def test_closed_order_rejects_item():
    response = client.post(
        "/restaurants/1/orders/10003/items",
        json={
            "line_no": 2,
            "dish_id": 1002,
            "quantity": 1,
            "note": None,
        },
    )

    assert response.status_code == 409


def test_invalid_order_data():
    response = client.post(
        "/restaurants/1/orders",
        json={
            "order_id": -1,
            "order_type": "зал",
            "employee_id": 101,
        },
    )

    assert response.status_code == 422
