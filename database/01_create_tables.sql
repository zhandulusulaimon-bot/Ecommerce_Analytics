BEGIN;
CREATE SCHEMA ecommerce10;
SET LOCAL search_path TO ecommerce10,public;
CREATE TABLE registration_sources (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text NOT NULL UNIQUE
);
CREATE TABLE customer_segments (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 code text NOT NULL UNIQUE,
 name text NOT NULL
);
CREATE TABLE customers (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 source_id integer NOT NULL REFERENCES registration_sources(id),
 full_name text NOT NULL,
 email text NOT NULL UNIQUE,
 registered_on date NOT NULL
);
CREATE TABLE customer_addresses (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 customer_id integer NOT NULL REFERENCES customers(id),
 city text NOT NULL,
 street text NOT NULL
);
CREATE TABLE categories (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text NOT NULL UNIQUE
);
CREATE TABLE products (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 category_id integer NOT NULL REFERENCES categories(id),
 name text NOT NULL UNIQUE,
 price_kzt numeric(12,2) NOT NULL CHECK(price_kzt>0)
);
CREATE TABLE discounts (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 name text NOT NULL,
 percent numeric(5,2) NOT NULL CHECK(percent>0 AND percent<100)
);
CREATE TABLE coupons (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 discount_id integer NOT NULL REFERENCES discounts(id),
 code text NOT NULL UNIQUE,
 starts_on date NOT NULL,
 ends_on date NOT NULL CHECK(ends_on>=starts_on)
);
CREATE TABLE orders (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 customer_id integer NOT NULL REFERENCES customers(id),
 address_id integer REFERENCES customer_addresses(id),
 coupon_id integer REFERENCES coupons(id),
 ordered_on date NOT NULL,
 status text NOT NULL CHECK(status IN ('completed','cancelled'))
);
CREATE TABLE order_items (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id integer NOT NULL REFERENCES orders(id),
 product_id integer NOT NULL REFERENCES products(id),
 quantity integer NOT NULL CHECK(quantity>0),
 unit_price_kzt numeric(12,2) NOT NULL CHECK(unit_price_kzt>0),
 discount_pct numeric(5,2) NOT NULL DEFAULT 0 CHECK(discount_pct>=0 AND discount_pct<100),
 line_total_kzt numeric(14,2) GENERATED ALWAYS AS (round(quantity*unit_price_kzt*(1-discount_pct/100),2)) STORED,
 UNIQUE(id,order_id), UNIQUE(order_id,product_id)
);
CREATE TABLE payments (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id integer NOT NULL UNIQUE REFERENCES orders(id),
 paid_on date NOT NULL,
 amount_kzt numeric(14,2) NOT NULL CHECK(amount_kzt>0)
);
CREATE TABLE reviews (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_item_id integer NOT NULL UNIQUE REFERENCES order_items(id),
 rating integer NOT NULL CHECK(rating BETWEEN 1 AND 5),
 reviewed_on date NOT NULL
);
CREATE TABLE returns (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id integer NOT NULL UNIQUE REFERENCES orders(id),
 returned_on date NOT NULL,
 UNIQUE(id,order_id)
);
CREATE TABLE return_items (
 return_id integer NOT NULL,
 order_id integer NOT NULL,
 order_item_id integer NOT NULL UNIQUE,
 quantity integer NOT NULL CHECK(quantity>0),
 refund_kzt numeric(14,2) NOT NULL CHECK(refund_kzt>0),
 PRIMARY KEY(return_id,order_item_id),
 FOREIGN KEY(return_id,order_id) REFERENCES returns(id,order_id),
 FOREIGN KEY(order_item_id,order_id) REFERENCES order_items(id,order_id)
);
CREATE TABLE customer_activity (
 id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 customer_id integer NOT NULL REFERENCES customers(id),
 occurred_on date NOT NULL,
 event_type text NOT NULL CHECK(event_type IN ('visit','cart','purchase'))
);
CREATE INDEX orders_customer_date_idx ON orders(customer_id,ordered_on);
CREATE INDEX activity_customer_date_idx ON customer_activity(customer_id,occurred_on);
COMMIT;
