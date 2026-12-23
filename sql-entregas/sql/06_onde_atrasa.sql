-- Pergunta: quais estados concentram os atrasos além do que o volume explica?
-- Granularidade: uma linha = um estado de destino.
WITH uf AS (
    SELECT
        uf_cliente,
        COUNT(*)      AS pedidos,
        SUM(atrasou)  AS atrasos
    FROM olist.vw_entregas
    GROUP BY uf_cliente
),
geral AS (
    SELECT 1.0 * SUM(atrasos) / SUM(pedidos) AS taxa_media FROM uf   -- 1.0 evita divisão inteira
)
SELECT
    u.uf_cliente,
    u.pedidos,
    u.atrasos,
    CAST(100.0 * u.atrasos / u.pedidos AS decimal(5,1))              AS taxa_atraso_pct,
    CAST(100.0 * u.pedidos / SUM(u.pedidos) OVER () AS decimal(5,1)) AS pct_dos_pedidos,
    CAST(100.0 * u.atrasos / SUM(u.atrasos) OVER () AS decimal(5,1)) AS pct_dos_atrasos,
    -- Atrasos que sumiriam se o estado tivesse a taxa média do país
    CAST(u.atrasos - u.pedidos * g.taxa_media AS decimal(10,0))      AS atrasos_em_excesso
FROM uf u
CROSS JOIN geral g
ORDER BY atrasos_em_excesso DESC;
