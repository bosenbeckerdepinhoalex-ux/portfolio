-- Pergunta: com quais vendedores falar primeiro sobre prazo de postagem?
-- Granularidade: uma linha = um vendedor. Só pedidos com um único vendedor,
-- porque a data de postagem é do pedido, não do item.
WITH por_vendedor AS (
    SELECT
        seller_id,
        COUNT(*)                                          AS pedidos,
        COUNT(*) FILTER (WHERE postou_tarde)              AS postagens_tardias,
        COUNT(*) FILTER (WHERE postou_tarde AND atrasou)  AS atrasos_apos_postagem_tardia
    FROM olist.vw_entregas
    WHERE qtd_vendedores = 1
    GROUP BY seller_id
),
acumulado AS (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY atrasos_apos_postagem_tardia DESC, seller_id)      AS posicao,
        COUNT(*)     OVER ()                                                           AS total_vendedores,
        SUM(atrasos_apos_postagem_tardia) OVER (
            ORDER BY atrasos_apos_postagem_tardia DESC, seller_id
            ROWS UNBOUNDED PRECEDING)                                                  AS atrasos_acum,
        SUM(atrasos_apos_postagem_tardia) OVER ()                                      AS atrasos_total
    FROM por_vendedor
)
SELECT
    posicao,
    LEFT(seller_id, 8)                                       AS vendedor,
    pedidos,
    ROUND(100.0 * postagens_tardias / pedidos, 1)            AS postagem_tardia_pct,
    atrasos_apos_postagem_tardia                             AS atrasos,
    ROUND(100.0 * atrasos_acum / atrasos_total, 1)           AS pct_acumulado,
    total_vendedores
FROM acumulado
WHERE atrasos_acum - atrasos_apos_postagem_tardia < 0.5 * atrasos_total  -- até somar metade
ORDER BY posicao;
