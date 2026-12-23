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
        data_compra - LAG(data_compra) OVER (PARTITION BY cliente_id ORDER BY data_compra) AS dias_desde_anterior
    FROM dias
),
ritmo AS (
    SELECT
        cliente_id,
        COUNT(*)                                                             AS visitas,
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY dias_desde_anterior)     AS intervalo_tipico,
        DATE '2011-12-10' - MAX(data_compra)                                 AS dias_sem_comprar
    FROM intervalos
    GROUP BY cliente_id
    HAVING COUNT(*) >= 4                         -- menos que isso não dá para falar em ritmo
),
sumidos AS (
    SELECT r.*, v.liquido
    FROM ritmo r
    JOIN varejo.valor_liquido v ON v.cliente_id = r.cliente_id
    WHERE r.dias_sem_comprar > 3 * r.intervalo_tipico
      AND r.dias_sem_comprar >= 60
      AND v.liquido > 0
)
SELECT
    ROW_NUMBER() OVER (ORDER BY liquido DESC)                                     AS prioridade,
    cliente_id,
    visitas,
    ROUND(intervalo_tipico::numeric)                                              AS compra_a_cada_dias,
    dias_sem_comprar,
    ROUND(liquido)                                                                AS valor_no_periodo,
    ROUND(100.0 * SUM(liquido) OVER (ORDER BY liquido DESC ROWS UNBOUNDED PRECEDING)
        / SUM(liquido) OVER (), 1)                                                AS pct_acumulado,
    COUNT(*) OVER ()                                                              AS total_sumidos,
    ROUND(SUM(liquido) OVER ())                                                   AS valor_total
FROM sumidos
ORDER BY prioridade
LIMIT 20;
