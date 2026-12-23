-- Pergunta: quando a entrega atrasa, o vendedor postou tarde ou o transporte demorou?
-- Granularidade: uma linha = situação da postagem.
SELECT
    CASE WHEN postou_tarde THEN 'Vendedor postou tarde'
         ELSE 'Vendedor postou no prazo' END                       AS postagem,
    COUNT(*)                                                       AS pedidos,
    COUNT(*) FILTER (WHERE atrasou)                                AS atrasos,
    ROUND(100.0 * COUNT(*) FILTER (WHERE atrasou) / COUNT(*), 1)   AS taxa_atraso_pct,
    -- Janela sobre agregação: SUM() OVER () soma as linhas já agrupadas
    ROUND(100.0 * COUNT(*) FILTER (WHERE atrasou)
        / SUM(COUNT(*) FILTER (WHERE atrasou)) OVER (), 1)         AS pct_dos_atrasos
FROM olist.vw_entregas
GROUP BY postou_tarde
ORDER BY atrasos DESC;
