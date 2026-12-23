-- Pergunta: de cada 100 clientes novos, quantos voltam a comprar nos meses seguintes?
-- Granularidade: uma linha = mês da primeira compra (coorte).
WITH primeira AS (
    SELECT cliente_id, DATE_TRUNC('month', MIN(data_compra))::date AS coorte
    FROM varejo.compras
    GROUP BY cliente_id
),
atividade AS (
    -- DISTINCT de propósito: interessa se comprou no mês, não quantas vezes
    SELECT DISTINCT
        c.cliente_id,
        p.coorte,
        (EXTRACT(YEAR  FROM c.data_compra) - EXTRACT(YEAR  FROM p.coorte)) * 12
      + (EXTRACT(MONTH FROM c.data_compra) - EXTRACT(MONTH FROM p.coorte)) AS meses_depois
    FROM varejo.compras c
    JOIN primeira p ON p.cliente_id = c.cliente_id
    WHERE c.data_compra < '2011-12-01'       -- dezembro/2011 só tem 9 dias
),
contagem AS (
    SELECT
        coorte,
        COUNT(*) FILTER (WHERE meses_depois = 0) AS clientes,
        COUNT(*) FILTER (WHERE meses_depois = 1) AS m1,
        COUNT(*) FILTER (WHERE meses_depois = 2) AS m2,
        COUNT(*) FILTER (WHERE meses_depois = 3) AS m3,
        COUNT(*) FILTER (WHERE meses_depois = 6) AS m6
    FROM atividade
    GROUP BY coorte
)
SELECT
    TO_CHAR(coorte, 'YYYY-MM')  AS coorte,
    clientes,
    -- Mês que ainda não aconteceu fica vazio. Mostrar 0% diria que ninguém voltou.
    CASE WHEN coorte + INTERVAL '1 month'  < DATE '2011-12-01' THEN ROUND(100.0 * m1 / clientes, 1) END AS mes_1,
    CASE WHEN coorte + INTERVAL '2 months' < DATE '2011-12-01' THEN ROUND(100.0 * m2 / clientes, 1) END AS mes_2,
    CASE WHEN coorte + INTERVAL '3 months' < DATE '2011-12-01' THEN ROUND(100.0 * m3 / clientes, 1) END AS mes_3,
    CASE WHEN coorte + INTERVAL '6 months' < DATE '2011-12-01' THEN ROUND(100.0 * m6 / clientes, 1) END AS mes_6
FROM contagem
ORDER BY coorte;
