-- Pergunta: o atraso é constante ou vem em picos?
-- Granularidade: uma linha = um mês de compra (só meses com volume relevante).
WITH mensal AS (
    SELECT
        m.mes,
        COUNT(*)        AS pedidos,
        SUM(e.atrasou)  AS atrasos
    FROM olist.vw_entregas e
    -- CROSS APPLY dá nome ao cálculo, para não repetir a expressão no GROUP BY
    CROSS APPLY (SELECT DATEFROMPARTS(YEAR(e.comprado_em), MONTH(e.comprado_em), 1) AS mes) m
    WHERE e.comprado_em >= '20170101'
      AND e.comprado_em <  '20180901'           -- intervalo semiaberto
    GROUP BY m.mes
),
taxas AS (
    SELECT mes, pedidos, atrasos, 100.0 * atrasos / pedidos AS taxa
    FROM mensal
)
SELECT
    mes,
    pedidos,
    atrasos,
    CAST(taxa AS decimal(5,1))                                       AS taxa_atraso_pct,
    CAST(taxa - LAG(taxa) OVER (ORDER BY mes) AS decimal(5,1))       AS variacao_pp,
    CAST(100.0 * SUM(atrasos) OVER (ORDER BY mes ROWS 2 PRECEDING)
        / SUM(pedidos) OVER (ORDER BY mes ROWS 2 PRECEDING)
        AS decimal(5,1))                                             AS media_movel_3m_pct
FROM taxas
ORDER BY mes;
