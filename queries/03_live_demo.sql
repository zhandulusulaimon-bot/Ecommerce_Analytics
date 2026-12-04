-- Бір Query Tool қойындысында орындаңыз. Соңында ROLLBACK.
BEGIN;
CREATE TEMP TABLE case10_demo ON COMMIT DROP AS
WITH new_order AS (
 INSERT INTO ecommerce10.orders(customer_id,address_id,coupon_id,ordered_on,status)
 SELECT c.id,a.id,p.id,DATE '2026-11-28','completed'
 FROM ecommerce10.customers c JOIN ecommerce10.customer_addresses a ON a.customer_id=c.id
 CROSS JOIN ecommerce10.coupons p
 WHERE c.id=1 AND p.code='FALL15' AND DATE '2026-11-28' BETWEEN p.starts_on AND p.ends_on
 RETURNING id,coupon_id
) SELECT * FROM new_order;

INSERT INTO ecommerce10.order_items(order_id,product_id,quantity,unit_price_kzt,discount_pct)
SELECT x.id,p.id,1,p.price_kzt,d.percent
FROM case10_demo x JOIN ecommerce10.coupons c ON c.id=x.coupon_id
JOIN ecommerce10.discounts d ON d.id=c.discount_id CROSS JOIN ecommerce10.products p
WHERE p.name='Пернетақта';

INSERT INTO ecommerce10.payments(order_id,paid_on,amount_kzt)
SELECT x.id,DATE '2026-11-28',SUM(i.line_total_kzt)
FROM case10_demo x JOIN ecommerce10.order_items i ON i.order_id=x.id GROUP BY x.id;

SELECT f.order_id,c.code,f.paid_kzt,f.net_kzt
FROM ecommerce10.order_finance(DATE '2026-12-01') f
JOIN case10_demo x ON x.id=f.order_id JOIN ecommerce10.coupons c ON c.id=f.coupon_id;

SELECT full_name,frequency,monetary_kzt,segment_code
FROM ecommerce10.customer_rfm(DATE '2026-12-01') WHERE customer_id=1;
ROLLBACK;

SELECT full_name,frequency,monetary_kzt,segment_code
FROM ecommerce10.customer_rfm(DATE '2026-12-01') WHERE customer_id=1;
