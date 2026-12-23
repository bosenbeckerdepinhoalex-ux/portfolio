-- Pergunta: de cada 100 clientes novos, quantos voltam a comprar nos meses seguintes?
-- Granularidade: uma linha = mês da primeira compra (coorte).
WITH primeira AS (
    SELECT cliente_id, DATEFROMPARTS(YEAR(MIN(data_compra)), MONTH(MIN(data_compra)), 1) AS coorte
    FROM varejo.compras
    GROUP BY cliente_id
),
atividade AS (
    -- DISTINCT de propósito: interessa se comprou no mês, não quantas vezes
    SELECT DISTINCT
        c.cliente_id,
        p.coorte,
        DATEDIFF(month, p.coorte, c.data_compra) AS meses_depois   -- conta viradas de mês
    FROM varejo.compras c
    JOIN primeira p ON p.cliente_id = c.cliente_id
    WHERE c.data_compra < '20111201'         -- dezembro/2011 só tem 9 dias
),
contagem AS (
    SELECT
        coorte,
        SUM(CASE WHEN meses_depois = 0 THEN 1 ELSE 0 END) AS clientes,
        SUM(CASE WHEN meses_depois = 1 THEN 1 ELSE 0 END) AS m1,
        SUM(CASE WHEN meses_depois = 2 THEN 1 ELSE 0 END) AS m2,
        SUM(CASE WHEN meses_depois = 3 THEN 1 ELSE 0 END) AS m3,
        SUM(CASE WHEN meses_depois = 6 THEN 1 ELSE 0 END) AS m6,
        DATEDIFF(month, coorte, '20111201')               AS meses_completos  -- inclui o da 1ª compra
    FROM atividade
    GROUP BY coorte
)
SELECT
    CONVERT(char(7), coorte, 23)  AS mes_da_primeira_compra,
    clientes,
    -- Mês que ainda não aconteceu fica vazio. Mostrar 0% diria que ninguém voltou.
    CASE WHEN meses_completos > 1 THEN CAST(100.0 * m1 / clientes AS decimal(5,1)) END AS mes_1,
    CASE WHEN meses_completos > 2 THEN CAST(100.0 * m2 / clientes AS decimal(5,1)) END AS mes_2,
    CASE WHEN meses_completos > 3 THEN CAST(100.0 * m3 / clientes AS decimal(5,1)) END AS mes_3,
    CASE WHEN meses_completos > 6 THEN CAST(100.0 * m6 / clientes AS decimal(5,1)) END AS mes_6
FROM contagem
ORDER BY coorte;
