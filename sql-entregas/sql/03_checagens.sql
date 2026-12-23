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
    SUM(CASE WHEN postado_em > entregue_em THEN 1 ELSE 0 END) AS postado_depois_de_entregue,
    SUM(CASE WHEN postado_em < comprado_em THEN 1 ELSE 0 END) AS postado_antes_da_compra
FROM olist.vw_entregas;

-- 4. Pedidos com mais de um vendedor distorcem a conclusão?
SELECT
    v.um_vendedor,
    SUM(e.atrasou)                                                AS atrasos,
    CAST(100.0 * SUM(CASE WHEN e.atrasou = 1 AND e.postou_tarde = 0 THEN 1 ELSE 0 END)
        / NULLIF(SUM(e.atrasou), 0) AS decimal(5,1))              AS pct_atrasos_postados_no_prazo
FROM olist.vw_entregas e
CROSS APPLY (SELECT CASE WHEN e.qtd_vendedores = 1 THEN 1 ELSE 0 END AS um_vendedor) v
GROUP BY v.um_vendedor;
