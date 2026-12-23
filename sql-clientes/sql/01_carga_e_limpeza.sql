-- PostgreSQL 14+. Rode a partir da pasta do projeto, com dados/online_retail.csv no lugar.
DROP SCHEMA IF EXISTS varejo CASCADE;
CREATE SCHEMA varejo;

CREATE TABLE varejo.bruto (
    nota        text,
    produto     text,
    descricao   text,
    quantidade  int,
    data_hora   timestamp,
    preco       numeric(12,3),
    cliente_id  int,            -- vazio em 1 de cada 4 linhas
    pais        text
);
\copy varejo.bruto FROM 'dados/online_retail.csv' CSV HEADER

-- Granularidade: uma linha = uma compra (nota) de um cliente identificado.
CREATE VIEW varejo.compras AS
SELECT
    nota,
    cliente_id,
    MIN(data_hora)::date      AS data_compra,
    SUM(quantidade * preco)   AS valor
FROM varejo.bruto
WHERE cliente_id IS NOT NULL
  AND nota NOT LIKE 'C%'                     -- C = cancelamento
  AND quantidade > 0
  AND preco > 0
  AND produto ~ '^[0-9]{5}'                  -- tira frete, taxa bancária e ajuste manual
GROUP BY nota, cliente_id;

-- Granularidade: uma linha = um cliente. Aqui o valor desconta os cancelamentos.
-- Sem isso, quem comprou £ 77 mil e devolveu tudo apareceria entre os melhores clientes.
CREATE VIEW varejo.valor_liquido AS
SELECT
    cliente_id,
    SUM(quantidade * preco)                                     AS liquido,
    SUM(quantidade * preco) FILTER (WHERE nota LIKE 'C%')       AS cancelado
FROM varejo.bruto
WHERE cliente_id IS NOT NULL
  AND preco > 0
  AND produto ~ '^[0-9]{5}'
GROUP BY cliente_id;
