BEGIN;
SET LOCAL search_path TO ecommerce10,public;
CREATE FUNCTION order_finance(p_as_of date)
RETURNS TABLE(order_id integer, customer_id integer, coupon_id integer, ordered_on date,
              paid_kzt numeric, refund_kzt numeric, net_kzt numeric)
LANGUAGE sql STABLE SET search_path TO ecommerce10,public AS $$
 SELECT o.id,o.customer_id,o.coupon_id,o.ordered_on,p.amount_kzt,
        COALESCE(ref.amount,0),p.amount_kzt-COALESCE(ref.amount,0)
 FROM orders o JOIN payments p ON p.order_id=o.id
 LEFT JOIN (
   SELECT r.order_id,SUM(i.refund_kzt) AS amount
   FROM returns r JOIN return_items i ON i.return_id=r.id
   WHERE r.returned_on<=p_as_of GROUP BY r.order_id
 ) ref ON ref.order_id=o.id
 WHERE o.status='completed' AND o.ordered_on<=p_as_of AND p.paid_on<=p_as_of;
$$;

CREATE FUNCTION customer_rfm(p_as_of date)
RETURNS TABLE(customer_id integer,full_name text,recency_days integer,frequency bigint,
              monetary_kzt numeric,r_score integer,f_score integer,m_score integer,segment_code text)
LANGUAGE sql STABLE SET search_path TO ecommerce10,public AS $$
 WITH base AS (
  SELECT c.id,c.full_name,p_as_of-MAX(o.ordered_on) AS recency,
         COUNT(o.order_id) AS frequency,COALESCE(SUM(o.net_kzt),0) AS monetary
  FROM customers c LEFT JOIN order_finance(p_as_of) o ON o.customer_id=c.id
  WHERE c.registered_on<=p_as_of GROUP BY c.id
 ), scores AS (
  SELECT b.*,
   CASE WHEN frequency=0 THEN 0 WHEN recency<=30 THEN 3 WHEN recency<=90 THEN 2 ELSE 1 END AS rs,
   CASE WHEN frequency=0 THEN 0 WHEN frequency>=5 THEN 3 WHEN frequency>=2 THEN 2 ELSE 1 END AS fs,
   CASE WHEN frequency=0 THEN 0 WHEN monetary>=150000 THEN 3 WHEN monetary>=50000 THEN 2 ELSE 1 END AS ms
  FROM base b
 )
 SELECT id,s.full_name,recency,s.frequency,monetary,rs,fs,ms,
 CASE WHEN s.frequency=0 THEN 'no_purchase'
      WHEN recency>90 THEN 'at_risk'
      WHEN rs=3 AND fs=3 AND ms=3 THEN 'vip'
      WHEN s.frequency>=2 THEN 'repeat' ELSE 'new' END
 FROM scores s;
$$;
COMMIT;
