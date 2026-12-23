-- SQL Server 2017 ou mais novo. Abra no SSMS, no banco Olist, e execute.
-- Os CSVs devem estar em C:\dados\olist\. Se usar outra pasta, troque o caminho nos BULK INSERT.
-- Quem lê os arquivos é o serviço do SQL Server, então a pasta precisa estar na máquina dele.

DROP VIEW  IF EXISTS olist.vw_entregas;
DROP TABLE IF EXISTS olist.avaliacoes;
DROP TABLE IF EXISTS olist.itens;
DROP TABLE IF EXISTS olist.pedidos;
DROP TABLE IF EXISTS olist.vendedores;
DROP TABLE IF EXISTS olist.clientes;
IF SCHEMA_ID('olist') IS NULL EXEC('CREATE SCHEMA olist');
GO

CREATE TABLE olist.clientes (
    customer_id              varchar(32) NOT NULL PRIMARY KEY,  -- muda a cada pedido
    customer_unique_id       varchar(32) NOT NULL,              -- identifica a pessoa
    customer_zip_code_prefix varchar(10),
    customer_city            nvarchar(100),
    customer_state           char(2)
);

CREATE TABLE olist.vendedores (
    seller_id              varchar(32) NOT NULL PRIMARY KEY,
    seller_zip_code_prefix varchar(10),
    seller_city            nvarchar(100),
    seller_state           char(2)
);

CREATE TABLE olist.pedidos (
    order_id                      varchar(32) NOT NULL PRIMARY KEY,
    customer_id                   varchar(32) NOT NULL REFERENCES olist.clientes (customer_id),
    order_status                  varchar(20) NOT NULL,
    order_purchase_timestamp      datetime2(0) NOT NULL,
    order_approved_at             datetime2(0),
    order_delivered_carrier_date  datetime2(0),     -- entregue à transportadora
    order_delivered_customer_date datetime2(0),     -- entregue ao cliente
    order_estimated_delivery_date datetime2(0)      -- prazo prometido
);

CREATE TABLE olist.itens (
    order_id            varchar(32) NOT NULL REFERENCES olist.pedidos (order_id),
    order_item_id       int         NOT NULL,
    product_id          varchar(32) NOT NULL,
    seller_id           varchar(32) NOT NULL REFERENCES olist.vendedores (seller_id),
    shipping_limit_date datetime2(0),               -- limite do vendedor para postar
    price               decimal(10,2),
    freight_value       decimal(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

-- Sem chave primária: há review_id repetido e pedido com mais de uma avaliação.
CREATE TABLE olist.avaliacoes (
    review_id               varchar(32),
    order_id                varchar(32) REFERENCES olist.pedidos (order_id),
    review_score            int,
    review_comment_title    nvarchar(200),
    review_comment_message  nvarchar(max),
    review_creation_date    datetime2(0),
    review_answer_timestamp datetime2(0)
);
GO

-- FORMAT = 'CSV' respeita aspas; CODEPAGE 65001 é UTF-8, para não quebrar acentos.
BULK INSERT olist.clientes FROM 'C:\dados\olist\olist_customers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', CHECK_CONSTRAINTS, TABLOCK);
BULK INSERT olist.vendedores FROM 'C:\dados\olist\olist_sellers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', CHECK_CONSTRAINTS, TABLOCK);
BULK INSERT olist.pedidos FROM 'C:\dados\olist\olist_orders_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', CHECK_CONSTRAINTS, TABLOCK);
BULK INSERT olist.itens FROM 'C:\dados\olist\olist_order_items_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', CHECK_CONSTRAINTS, TABLOCK);
BULK INSERT olist.avaliacoes FROM 'C:\dados\olist\olist_order_reviews_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0d0a', CHECK_CONSTRAINTS, TABLOCK);
GO

CREATE INDEX ix_itens_seller     ON olist.itens (seller_id);
CREATE INDEX ix_avaliacoes_order ON olist.avaliacoes (order_id);
