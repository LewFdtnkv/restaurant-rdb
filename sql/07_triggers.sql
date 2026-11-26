
BEGIN;

CREATE OR REPLACE FUNCTION check_order_item_menu()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_price NUMERIC(10,2);
BEGIN
    SELECT mi.price INTO v_price
    FROM orders o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    JOIN cities c
        ON c.city_id = r.city_id
    JOIN menus m
        ON m.restaurant_id = o.restaurant_id
    JOIN menuitems mi
        ON mi.menu_id = m.menu_id
    WHERE o.restaurant_id = NEW.restaurant_id
      AND o.order_id = NEW.order_id
      AND mi.dish_id = NEW.dish_id
      AND (o.order_time AT TIME ZONE c.timezone)::date
          >= m.valid_from
      AND (
          m.valid_to IS NULL
          OR (o.order_time AT TIME ZONE c.timezone)::date
              <= m.valid_to
      )
    ORDER BY m.valid_from DESC
    LIMIT 1;

    IF v_price IS NULL THEN
        RAISE EXCEPTION
            'Блюдо % отсутствует в меню ресторана %',
            NEW.dish_id, NEW.restaurant_id;
    END IF;

    NEW.price_at_order := v_price;

    RETURN NEW;
END $$;

CREATE TRIGGER trg_orderitem_from_menu
BEFORE INSERT ON orderitems
FOR EACH ROW
EXECUTE FUNCTION check_order_item_menu();


CREATE OR REPLACE FUNCTION recalc_order_total()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_rest SMALLINT;
    v_order BIGINT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_rest := OLD.restaurant_id;
        v_order := OLD.order_id;
    ELSE
        v_rest := NEW.restaurant_id;
        v_order := NEW.order_id;
    END IF;

    UPDATE orders
    SET total_amount = (
        SELECT COALESCE(SUM(quantity * price_at_order), 0)
        FROM orderitems
        WHERE restaurant_id = v_rest
          AND order_id = v_order
    ),
    updated_at = now()
    WHERE restaurant_id = v_rest
      AND order_id = v_order;

    RETURN NULL;
END $$;

CREATE TRIGGER trg_order_total
AFTER INSERT OR UPDATE OR DELETE ON orderitems
FOR EACH ROW
EXECUTE FUNCTION recalc_order_total();


CREATE OR REPLACE FUNCTION check_payment_txid()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_required BOOLEAN;
BEGIN
    SELECT requires_transaction_id
    INTO v_required
    FROM paymentmethods
    WHERE method_id = NEW.method_id;

    IF v_required
       AND NULLIF(BTRIM(NEW.transaction_id), '') IS NULL
    THEN
        RAISE EXCEPTION
            'Для безналичной оплаты требуется номер транзакции';
    END IF;

    RETURN NEW;
END $$;

CREATE TRIGGER trg_payment_txid
BEFORE INSERT OR UPDATE ON payments
FOR EACH ROW
EXECUTE FUNCTION check_payment_txid();


CREATE OR REPLACE FUNCTION confirm_payment()
RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE
    v_total NUMERIC(12,2);
    v_paid NUMERIC(12,2);
BEGIN
    SELECT total_amount INTO v_total
    FROM orders
    WHERE restaurant_id = NEW.restaurant_id
      AND order_id = NEW.order_id
    FOR UPDATE;

    IF v_total IS NULL OR v_total <= 0 THEN
        RAISE EXCEPTION
            'Нельзя оплатить пустой или отсутствующий заказ';
    END IF;

    SELECT COALESCE(SUM(amount), 0)
    INTO v_paid
    FROM payments
    WHERE restaurant_id = NEW.restaurant_id
      AND order_id = NEW.order_id;

    IF v_paid >= v_total THEN
        UPDATE orders
        SET status_id = 3,
            updated_at = now()
        WHERE restaurant_id = NEW.restaurant_id
          AND order_id = NEW.order_id;
    END IF;

    RETURN NULL;
END $$;

CREATE TRIGGER trg_payment_confirm
AFTER INSERT ON payments
FOR EACH ROW
EXECUTE FUNCTION confirm_payment();

COMMIT;
