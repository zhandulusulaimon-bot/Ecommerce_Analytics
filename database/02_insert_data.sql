BEGIN;
SET LOCAL search_path TO ecommerce10,public;
INSERT INTO registration_sources(name) VALUES ('Іздеу'),('Әлеуметтік желі'),('Ұсыным');
INSERT INTO customer_segments(code,name) VALUES ('vip','VIP'),('at_risk','Тәуекел тобы'),('repeat','Қайталама сатып алушы'),('new','Бір рет сатып алған'),('no_purchase','Сатып алуы жоқ');
INSERT INTO customers(source_id,full_name,email,registered_on)
SELECT 1+(i-1)%3,'Клиент '||lpad(i::text,2,'0'),'client'||i||'@example.test',DATE '2026-04-01'+i
FROM generate_series(1,60) g(i) ORDER BY i;
INSERT INTO customer_addresses(customer_id,city,street)
SELECT id,(ARRAY['Алматы','Астана','Шымкент'])[1+(id-1)%3],'Оқу көшесі, '||id
FROM customers ORDER BY id;
INSERT INTO categories(name) VALUES ('Электроника'),('Кеңсе'),('Үйге арналған');
INSERT INTO products(category_id,name,price_kzt) VALUES
(1,'Пернетақта',18000),(1,'Құлаққап',24000),(1,'Тінтуір',11500),(1,'Қуаттау құрылғысы',12500),
(2,'Блокнот',3500),(2,'Планер',5500),(2,'Қалам жинағы',2900),(2,'Құжат қабы',4000),
(3,'Үстел шамы',15000),(3,'Термос',9500),(3,'Сақтау қорабы',6300),(3,'Су бөтелкесі',5200);
INSERT INTO discounts(name,percent) VALUES ('Жазғы жеңілдік',10),('Күзгі жеңілдік',15);
INSERT INTO coupons(discount_id,code,starts_on,ends_on) VALUES
(1,'SUMMER10',DATE '2026-06-01',DATE '2026-08-31'),
(2,'FALL15',DATE '2026-09-01',DATE '2026-11-30');
WITH sample AS (
 SELECT c.id,n,
 CASE
 WHEN c.id<=10 THEN DATE '2026-06-03'+(n-1)*27+c.id+CASE WHEN n=6 AND c.id IN (2,4,6) THEN 20 ELSE 0 END
 WHEN c.id<=20 THEN DATE '2026-06-05'+(n-1)*20+(c.id%10)
 WHEN c.id<=35 THEN DATE '2026-08-05'+(n-1)*39+(c.id%12)
 ELSE DATE '2026-10-10'+(c.id%18)
 END AS day
 FROM customers c CROSS JOIN LATERAL generate_series(1,
 CASE WHEN c.id<=10 THEN 6 WHEN c.id<=20 THEN 3 WHEN c.id<=35 THEN 3 WHEN c.id<=50 THEN 1 ELSE 0 END) g(n)
)
INSERT INTO orders(customer_id,address_id,coupon_id,ordered_on,status)
SELECT s.id,a.id,
 CASE WHEN (s.id+s.n)%3=0 THEN CASE WHEN s.day<DATE '2026-09-01' THEN 1 ELSE 2 END END,
 s.day,CASE WHEN (s.id*7+s.n)%23=0 THEN 'cancelled' ELSE 'completed' END
FROM sample s JOIN customer_addresses a ON a.customer_id=s.id ORDER BY s.id,s.n;
INSERT INTO order_items(order_id,product_id,quantity,unit_price_kzt,discount_pct)
SELECT o.id,p.id,1+(o.id+n)%3,p.price_kzt,COALESCE(d.percent,0)
FROM orders o CROSS JOIN generate_series(1,2) g(n)
JOIN products p ON p.id=1+(o.id*3+n-1)%12
LEFT JOIN coupons c ON c.id=o.coupon_id LEFT JOIN discounts d ON d.id=c.discount_id
ORDER BY o.id,n;
INSERT INTO payments(order_id,paid_on,amount_kzt)
SELECT o.id,o.ordered_on,SUM(i.line_total_kzt)
FROM orders o JOIN order_items i ON i.order_id=o.id
WHERE o.status='completed' GROUP BY o.id ORDER BY o.id;
INSERT INTO reviews(order_item_id,rating,reviewed_on)
SELECT i.id,3+i.id%3,o.ordered_on+5
FROM order_items i JOIN orders o ON o.id=i.order_id
WHERE o.status='completed' AND i.id%5=0;
INSERT INTO returns(order_id,returned_on)
SELECT id,ordered_on+7 FROM orders WHERE status='completed' AND id%11=0 ORDER BY id;
INSERT INTO return_items(return_id,order_id,order_item_id,quantity,refund_kzt)
SELECT r.id,r.order_id,i.id,1,round(i.unit_price_kzt*(1-i.discount_pct/100),2)
FROM returns r JOIN LATERAL (
 SELECT id,unit_price_kzt,discount_pct FROM order_items WHERE order_id=r.order_id ORDER BY id LIMIT 1
) i ON true;
INSERT INTO customer_activity(customer_id,occurred_on,event_type)
SELECT id,DATE '2026-11-01'+id%25,CASE WHEN id%3=0 THEN 'cart' ELSE 'visit' END FROM customers;
INSERT INTO customer_activity(customer_id,occurred_on,event_type)
SELECT customer_id,ordered_on,'purchase' FROM orders WHERE status='completed';
COMMIT;
