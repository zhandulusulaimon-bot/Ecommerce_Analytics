-- A01. RFM және VIP. 3 балл — жоғары, 0 — сатып алу жоқ.
SELECT r.*,s.name AS segment
FROM ecommerce10.customer_rfm(DATE '2026-12-01') r
JOIN ecommerce10.customer_segments s ON s.code=r.segment_code
ORDER BY r.monetary_kzt DESC,r.customer_id;

-- Тек VIP клиенттер.
SELECT customer_id,full_name,frequency,recency_days,monetary_kzt
FROM ecommerce10.customer_rfm(DATE '2026-12-01')
WHERE segment_code='vip'
ORDER BY monetary_kzt DESC,customer_id;

-- A02. Екі немесе одан көп төленген тапсырысы бар клиенттер.
SELECT customer_id,full_name,frequency,monetary_kzt
FROM ecommerce10.customer_rfm(DATE '2026-12-01')
WHERE frequency>=2 ORDER BY frequency DESC,customer_id;

-- A03. Тарихи CLV: төлемдер сомасынан есеп күніне дейінгі қайтарымдарды шегеру.
SELECT customer_id,full_name,monetary_kzt AS historical_clv_kzt
FROM ecommerce10.customer_rfm(DATE '2026-12-01')
WHERE frequency>0 ORDER BY historical_clv_kzt DESC,customer_id LIMIT 10;

-- A04. Тапсырыс айы бойынша орташа таза чек.
SELECT date_trunc('month',ordered_on)::date AS month,COUNT(*) AS paid_orders,
       round(AVG(net_kzt),2) AS avg_net_check_kzt
FROM ecommerce10.order_finance(DATE '2026-12-01')
GROUP BY 1 ORDER BY 1;

-- A05. Churn proxy: 90 күннен астам сатып алмаған клиенттердің сатып алушылардағы үлесі.
SELECT COUNT(*) FILTER(WHERE recency_days>90) AS inactive_buyers,COUNT(*) AS buyers,
       round(100.0*COUNT(*) FILTER(WHERE recency_days>90)/NULLIF(COUNT(*),0),2) AS churn_proxy_pct
FROM ecommerce10.customer_rfm(DATE '2026-12-01') WHERE frequency>0;

-- A06. Сегменттер бойынша таза түсім және бір клиентке шаққандағы түсім.
SELECT s.name AS segment,COUNT(*) AS clients,SUM(r.monetary_kzt) AS net_revenue_kzt,
       round(AVG(r.monetary_kzt),2) AS per_customer_kzt
FROM ecommerce10.customer_rfm(DATE '2026-12-01') r
JOIN ecommerce10.customer_segments s ON s.code=r.segment_code
GROUP BY s.id ORDER BY net_revenue_kzt DESC,s.id;

-- A07. Промокод бойынша сипаттамалық салыстыру, соның ішінде промокодсыз тапсырыстар.
WITH discounts_by_order AS (
 SELECT order_id,SUM(quantity*unit_price_kzt-line_total_kzt) AS discount_kzt
 FROM ecommerce10.order_items GROUP BY order_id
)
SELECT COALESCE(c.code,'Промокодсыз') AS promo,COUNT(*) AS paid_orders,
       COUNT(DISTINCT f.customer_id) AS buyers,SUM(d.discount_kzt) AS discount_kzt,
       SUM(f.net_kzt) AS net_revenue_kzt,round(AVG(f.net_kzt),2) AS avg_net_check_kzt
FROM ecommerce10.order_finance(DATE '2026-12-01') f
LEFT JOIN ecommerce10.coupons c ON c.id=f.coupon_id
JOIN discounts_by_order d ON d.order_id=f.order_id
GROUP BY c.code ORDER BY paid_orders DESC,promo;
