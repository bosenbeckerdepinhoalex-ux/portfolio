-- Pergunta: quais estados concentram os atrasos além do que o volume explica?
-- Granularidade: uma linha = um estado de destino.
WITH uf AS (
    SELECT
        uf_cliente,
        COUNT(*)                         AS pedidos,
        COUNT(*) FILTER (WHERE atrasou)  AS atrasos
    FROM olist.vw_entregas
    GROUP BY uf_cliente
),
geral AS (
    SELECT SUM(atrasos)::numeric / SUM(pedidos) AS taxa_media FROM uf
)
SELECT
    u.uf_cliente,
    u.pedidos,
    u.atrasos,
    ROUND(100.0 * u.atrasos / u.pedidos, 1)                         AS taxa_atraso_pct,
    ROUND(100.0 * u.pedidos / SUM(u.pedidos) OVER (), 1)            AS pct_dos_pedidos,
    ROUND(100.0 * u.atrasos / SUM(u.atrasos) OVER (), 1)            AS pct_dos_atrasos,
    -- Atrasos que sumiriam se o estado tivesse a taxa média do país
    ROUND(u.atrasos - u.pedidos * g.taxa_media)                     AS atrasos_em_excesso
FROM uf u
CROSS JOIN geral g
ORDER BY atrasos_em_excesso DESC;
