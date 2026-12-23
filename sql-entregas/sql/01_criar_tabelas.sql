-- PostgreSQL 14+. Rode a partir da pasta do projeto:
--   psql -d olist -v ON_ERROR_STOP=1 -f sql/01_criar_tabelas.sql
-- Os CSVs da Olist devem estar em dados/ (o README diz onde baixar).

DROP SCHEMA IF EXISTS olist CASCADE;
CREATE SCHEMA olist;

CREATE TABLE olist.clientes (
    customer_id              text PRIMARY KEY,   -- muda a cada pedido
    customer_unique_id       text NOT NULL,      -- identifica a pessoa
    customer_zip_code_prefix text,
    customer_city            text,
    customer_state           char(2)
);

CREATE TABLE olist.vendedores (
    seller_id              text PRIMARY KEY,
    seller_zip_code_prefix text,
    seller_city            text,
    seller_state           char(2)
);

CREATE TABLE olist.pedidos (
    order_id                      text PRIMARY KEY,
    customer_id                   text NOT NULL REFERENCES olist.clientes,
    order_status                  text NOT NULL,
    order_purchase_timestamp      timestamp NOT NULL,
    order_approved_at             timestamp,
    order_delivered_carrier_date  timestamp,     -- entregue à transportadora
    order_delivered_customer_date timestamp,     -- entregue ao cliente
    order_estimated_delivery_date timestamp      -- prazo prometido
);

CREATE TABLE olist.itens (
    order_id            text NOT NULL REFERENCES olist.pedidos,
    order_item_id       int  NOT NULL,
    product_id          text NOT NULL,
    seller_id           text NOT NULL REFERENCES olist.vendedores,
    shipping_limit_date timestamp,               -- limite do vendedor para postar
    price               numeric(10,2),
    freight_value       numeric(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

-- Sem chave primária: há review_id repetido e pedido com mais de uma avaliação.
CREATE TABLE olist.avaliacoes (
    review_id               text,
    order_id                text REFERENCES olist.pedidos,
    review_score            int,
    review_comment_title    text,
    review_comment_message  text,
    review_creation_date    timestamp,
    review_answer_timestamp timestamp
);

\copy olist.clientes   FROM 'dados/olist_customers_dataset.csv'     CSV HEADER
\copy olist.vendedores FROM 'dados/olist_sellers_dataset.csv'       CSV HEADER
\copy olist.pedidos    FROM 'dados/olist_orders_dataset.csv'        CSV HEADER
\copy olist.itens      FROM 'dados/olist_order_items_dataset.csv'   CSV HEADER
\copy olist.avaliacoes FROM 'dados/olist_order_reviews_dataset.csv' CSV HEADER

CREATE INDEX ON olist.itens (seller_id);
CREATE INDEX ON olist.avaliacoes (order_id);
ANALYZE;
