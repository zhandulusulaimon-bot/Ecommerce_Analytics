SELECT (SELECT COUNT(*) FROM ecommerce10.customers) AS customers,
       (SELECT COUNT(*) FROM ecommerce10.products) AS products,
       (SELECT COUNT(*) FROM ecommerce10.orders) AS orders,
       (SELECT COUNT(*) FROM ecommerce10.payments) AS payments,
       (SELECT COUNT(*) FROM ecommerce10.returns) AS returns;

SELECT o.id,c.full_name,o.ordered_on,o.status,COALESCE(cp.code,'—') AS promo,
       f.paid_kzt,f.refund_kzt,f.net_kzt
FROM ecommerce10.orders o
JOIN ecommerce10.customers c ON c.id=o.customer_id
LEFT JOIN ecommerce10.coupons cp ON cp.id=o.coupon_id
LEFT JOIN ecommerce10.order_finance(DATE '2026-12-01') f ON f.order_id=o.id
ORDER BY o.id DESC LIMIT 20;
