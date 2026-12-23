-- 1. Quanto da base cada filtro retira?
SELECT
    COUNT(*)                                                              AS linhas,
    ROUND(100.0 * COUNT(*) FILTER (WHERE cliente_id IS NULL) / COUNT(*), 1) AS pct_sem_cliente,
    COUNT(*) FILTER (WHERE nota LIKE 'C%')                                AS linhas_canceladas,
    COUNT(*) FILTER (WHERE produto !~ '^[0-9]{5}')                        AS linhas_que_nao_sao_produto
FROM varejo.bruto;

-- 2. Uma nota pertence a um único cliente? (esperado: zero linhas)
SELECT nota, COUNT(*) AS clientes
FROM varejo.compras
GROUP BY nota
HAVING COUNT(*) > 1;

-- 3. O cancelamento muda o ranking? Compare o valor bruto com o líquido.
SELECT
    c.cliente_id,
    ROUND(SUM(c.valor))        AS bruto,
    ROUND(MAX(v.liquido))      AS liquido
FROM varejo.compras c
JOIN varejo.valor_liquido v ON v.cliente_id = c.cliente_id
GROUP BY c.cliente_id
ORDER BY SUM(c.valor) - MAX(v.liquido) DESC
LIMIT 5;
