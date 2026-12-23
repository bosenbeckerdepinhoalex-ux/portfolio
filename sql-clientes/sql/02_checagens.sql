-- 1. Quanto da base cada filtro retira?
SELECT
    COUNT(*)                                                         AS linhas,
    CAST(100.0 * SUM(CASE WHEN cliente_id IS NULL THEN 1 ELSE 0 END) / COUNT(*)
        AS decimal(5,1))                                             AS pct_sem_cliente,
    SUM(CASE WHEN nota LIKE 'C%' THEN 1 ELSE 0 END)                  AS linhas_canceladas,
    SUM(CASE WHEN produto NOT LIKE '[0-9][0-9][0-9][0-9][0-9]%'
             THEN 1 ELSE 0 END)                                      AS linhas_que_nao_sao_produto
FROM varejo.bruto;

-- 2. Uma nota pertence a um único cliente? (esperado: zero linhas)
SELECT nota, COUNT(*) AS clientes
FROM varejo.compras
GROUP BY nota
HAVING COUNT(*) > 1;

-- 3. O cancelamento muda o ranking? Compare o valor bruto com o líquido.
SELECT TOP (5)
    c.cliente_id,
    CAST(SUM(c.valor)   AS decimal(12,0))  AS bruto,
    CAST(MAX(v.liquido) AS decimal(12,0))  AS liquido
FROM varejo.compras c
JOIN varejo.valor_liquido v ON v.cliente_id = c.cliente_id
GROUP BY c.cliente_id
ORDER BY SUM(c.valor) - MAX(v.liquido) DESC;
