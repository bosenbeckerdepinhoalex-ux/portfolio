-- Pergunta: quais bons clientes sumiram e merecem o primeiro contato?
-- Granularidade: uma linha = um cliente em atraso com o próprio ritmo de compra.
-- "Sumiu" é relativo: 60 dias sem comprar é normal para um e alarme para outro.
WITH dias AS (
    SELECT DISTINCT cliente_id, data_compra      -- duas notas no mesmo dia contam como uma visita
    FROM varejo.compras
),
intervalos AS (
    SELECT
        cliente_id,
        data_compra,
        DATEDIFF(day, LAG(data_compra) OVER (PARTITION BY cliente_id ORDER BY data_compra),
                 data_compra) AS dias_desde_anterior
    FROM dias
),
mediana AS (
    -- No SQL Server a mediana só existe como função de janela: repete o valor em cada linha do cliente
    SELECT
        cliente_id,
        data_compra,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY dias_desde_anterior)
            OVER (PARTITION BY cliente_id)  AS intervalo_tipico
    FROM intervalos
),
ritmo AS (
    SELECT
        cliente_id,
        COUNT(*)                                      AS visitas,
        MAX(intervalo_tipico)                         AS intervalo_tipico,   -- valor igual em todas as linhas
        DATEDIFF(day, MAX(data_compra), '20111210')   AS dias_sem_comprar
    FROM mediana
    GROUP BY cliente_id
    HAVING COUNT(*) >= 4                         -- menos que isso não dá para falar em ritmo
),
sumidos AS (
    SELECT r.cliente_id, r.visitas, r.intervalo_tipico, r.dias_sem_comprar, v.liquido
    FROM ritmo r
    JOIN varejo.valor_liquido v ON v.cliente_id = r.cliente_id
    WHERE r.dias_sem_comprar > 3 * r.intervalo_tipico
      AND r.dias_sem_comprar >= 60
      AND v.liquido > 0
)
SELECT TOP (20)
    ROW_NUMBER() OVER (ORDER BY liquido DESC)            AS prioridade,
    cliente_id,
    visitas,
    CAST(ROUND(intervalo_tipico, 0) AS int)              AS compra_a_cada_dias,
    dias_sem_comprar,
    CAST(liquido AS decimal(12,0))                       AS valor_no_periodo,
    CAST(100.0 * SUM(liquido) OVER (ORDER BY liquido DESC ROWS UNBOUNDED PRECEDING)
        / SUM(liquido) OVER () AS decimal(5,1))          AS pct_acumulado,
    COUNT(*) OVER ()                                     AS total_sumidos,
    CAST(SUM(liquido) OVER () AS decimal(12,0))          AS valor_total
FROM sumidos
ORDER BY prioridade;
