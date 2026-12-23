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
            WHEN NOT e.atrasou                                           THEN '1. No prazo'
            WHEN e.entregue_em::date - e.prazo_cliente::date <= 3        THEN '2. Até 3 dias'
            WHEN e.entregue_em::date - e.prazo_cliente::date <= 7        THEN '3. De 4 a 7 dias'
            ELSE                                                              '4. Mais de 7 dias'
        END AS faixa,
        a.review_score
    FROM olist.vw_entregas e
    JOIN ultima_avaliacao a ON a.order_id = e.order_id AND a.ordem = 1
)
SELECT
    faixa,
    COUNT(*)                                                              AS avaliacoes,
    ROUND(AVG(review_score), 2)                                           AS nota_media,
    ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2) / COUNT(*), 1) AS pct_nota_1_ou_2
FROM faixas
GROUP BY faixa
ORDER BY faixa;
