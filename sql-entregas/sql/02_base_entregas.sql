-- Granularidade: uma linha = um pedido entregue.
-- "Atrasou" compara DATAS, porque o prazo prometido vem sempre à meia-noite.
-- Comparar com a hora contaria como atraso quem recebeu no próprio dia do prazo.
-- atrasou e postou_tarde valem 1 ou 0: o SQL Server não tem tipo booleano, e assim SUM() já conta os casos.
CREATE OR ALTER VIEW olist.vw_entregas AS
WITH prazo_postagem AS (
    -- Um pedido pode ter vários itens. Agregar ANTES do JOIN evita duplicar pedidos.
    SELECT
        order_id,
        MAX(shipping_limit_date)  AS limite_postagem,
        COUNT(DISTINCT seller_id) AS qtd_vendedores,
        MIN(seller_id)            AS seller_id,      -- só use quando qtd_vendedores = 1
        SUM(price)                AS valor_itens,
        SUM(freight_value)        AS valor_frete
    FROM olist.itens
    GROUP BY order_id
)
SELECT
    p.order_id,
    c.customer_state                             AS uf_cliente,
    p.order_purchase_timestamp                   AS comprado_em,
    p.order_delivered_carrier_date               AS postado_em,
    p.order_delivered_customer_date              AS entregue_em,
    p.order_estimated_delivery_date              AS prazo_cliente,
    i.limite_postagem,
    i.qtd_vendedores,
    i.seller_id,
    i.valor_itens,
    i.valor_frete,
    CASE WHEN CAST(p.order_delivered_customer_date AS date)
            > CAST(p.order_estimated_delivery_date AS date)
         THEN 1 ELSE 0 END                       AS atrasou,
    CASE WHEN p.order_delivered_carrier_date > i.limite_postagem
         THEN 1 ELSE 0 END                       AS postou_tarde
FROM olist.pedidos p
JOIN olist.clientes c   ON c.customer_id = p.customer_id
JOIN prazo_postagem i   ON i.order_id    = p.order_id
WHERE p.order_status = 'delivered'
  AND p.order_delivered_customer_date IS NOT NULL
  AND p.order_delivered_carrier_date  IS NOT NULL;
