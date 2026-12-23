-- Rode antes de confiar em qualquer número.

-- 1. O funil de linhas fecha? (cada etapa só pode diminuir)
SELECT
    (SELECT COUNT(*) FROM olist.pedidos)                                    AS pedidos,
    (SELECT COUNT(*) FROM olist.pedidos WHERE order_status = 'delivered')   AS entregues,
    (SELECT COUNT(*) FROM olist.vw_entregas)                                AS na_analise;

-- 2. A chave é única? (esperado: zero linhas)
SELECT order_id, COUNT(*) AS repeticoes
FROM olist.vw_entregas
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 3. Datas fora de ordem: quantas são e se mudam o resultado
SELECT
    COUNT(*) FILTER (WHERE postado_em > entregue_em) AS postado_depois_de_entregue,
    COUNT(*) FILTER (WHERE postado_em < comprado_em) AS postado_antes_da_compra
FROM olist.vw_entregas;

-- 4. Pedidos com mais de um vendedor distorcem a conclusão?
SELECT
    qtd_vendedores = 1                                         AS um_vendedor,
    COUNT(*) FILTER (WHERE atrasou)                            AS atrasos,
    ROUND(100.0 * COUNT(*) FILTER (WHERE atrasou AND NOT postou_tarde)
        / NULLIF(COUNT(*) FILTER (WHERE atrasou), 0), 1)       AS pct_atrasos_postados_no_prazo
FROM olist.vw_entregas
GROUP BY qtd_vendedores = 1;
