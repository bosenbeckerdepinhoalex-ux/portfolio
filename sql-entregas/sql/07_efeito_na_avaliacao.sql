-- Pergunta: quanto o atraso está ligado a nota ruim?
-- Granularidade: uma linha = faixa de atraso.
WITH ultima_avaliacao AS (
    -- Alguns pedidos têm mais de uma avaliação: fica a mais recente.
    SELECT
        order_id,
        review_score,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY review_answer_timestamp DESC, review_id
        ) AS ordem
    FROM olist.avaliacoes
),
faixas AS (
    SELECT
        CASE
            WHEN e.atrasou = 0                                        THEN N'1. No prazo'
            WHEN DATEDIFF(day, e.prazo_cliente, e.entregue_em) <= 3   THEN N'2. Até 3 dias'
            WHEN DATEDIFF(day, e.prazo_cliente, e.entregue_em) <= 7   THEN N'3. De 4 a 7 dias'
            ELSE                                                           N'4. Mais de 7 dias'
        END AS faixa,
        a.review_score
    FROM olist.vw_entregas e
    JOIN ultima_avaliacao a ON a.order_id = e.order_id AND a.ordem = 1
)
SELECT
    faixa,
    COUNT(*)                                                 AS avaliacoes,
    -- AVG de inteiro devolve inteiro no SQL Server: sem o 1.0, 4,29 viraria 4
    CAST(AVG(1.0 * review_score) AS decimal(4,2))            AS nota_media,
    CAST(100.0 * SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END) / COUNT(*)
        AS decimal(5,1))                                     AS pct_nota_1_ou_2
FROM faixas
GROUP BY faixa
ORDER BY faixa;
