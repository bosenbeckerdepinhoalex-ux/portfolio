-- Pergunta: o atraso é constante ou vem em picos?
-- Granularidade: uma linha = um mês de compra (só meses com volume relevante).
WITH mensal AS (
    SELECT
        DATE_TRUNC('month', comprado_em)::date  AS mes,
        COUNT(*)                                AS pedidos,
        COUNT(*) FILTER (WHERE atrasou)         AS atrasos
    FROM olist.vw_entregas
    WHERE comprado_em >= '2017-01-01'
      AND comprado_em <  '2018-09-01'           -- intervalo semiaberto
    GROUP BY 1
),
taxas AS (
    SELECT *, 100.0 * atrasos / pedidos AS taxa
    FROM mensal
)
SELECT
    mes,
    pedidos,
    atrasos,
    ROUND(taxa, 1)                                            AS taxa_atraso_pct,
    ROUND(taxa - LAG(taxa) OVER (ORDER BY mes), 1)            AS variacao_pp,
    ROUND(100.0 * SUM(atrasos) OVER (ORDER BY mes ROWS 2 PRECEDING)
        / SUM(pedidos) OVER (ORDER BY mes ROWS 2 PRECEDING), 1) AS media_movel_3m_pct
FROM taxas
ORDER BY mes;
