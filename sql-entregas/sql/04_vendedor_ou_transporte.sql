-- Pergunta: quando a entrega atrasa, o vendedor postou tarde ou o transporte demorou?
-- Granularidade: uma linha = situação da postagem.
SELECT
    CASE WHEN postou_tarde = 1 THEN 'Vendedor postou tarde'
         ELSE 'Vendedor postou no prazo' END                         AS postagem,
    COUNT(*)                                                         AS pedidos,
    SUM(atrasou)                                                     AS atrasos,
    CAST(100.0 * SUM(atrasou) / COUNT(*) AS decimal(5,1))            AS taxa_atraso_pct,
    -- Janela sobre agregação: SUM() OVER () soma as linhas já agrupadas
    CAST(100.0 * SUM(atrasou) / SUM(SUM(atrasou)) OVER ()
        AS decimal(5,1))                                             AS pct_dos_atrasos
FROM olist.vw_entregas
GROUP BY postou_tarde
ORDER BY atrasos DESC;
