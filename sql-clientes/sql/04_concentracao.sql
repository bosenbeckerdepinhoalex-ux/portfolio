-- Pergunta: quanto do faturamento depende de poucos clientes?
-- Granularidade: uma linha = um décimo dos clientes, do maior para o menor.
WITH decis AS (
    SELECT
        liquido,
        NTILE(10) OVER (ORDER BY liquido DESC) AS decil
    FROM varejo.valor_liquido
    WHERE liquido > 0
)
SELECT
    decil,
    COUNT(*)                                                                     AS clientes,
    ROUND(SUM(liquido))                                                          AS valor,
    ROUND(100.0 * SUM(liquido) / SUM(SUM(liquido)) OVER (), 1)                   AS pct_do_total,
    ROUND(100.0 * SUM(SUM(liquido)) OVER (ORDER BY decil) / SUM(SUM(liquido)) OVER (), 1) AS pct_acumulado
FROM decis
GROUP BY decil
ORDER BY decil;
