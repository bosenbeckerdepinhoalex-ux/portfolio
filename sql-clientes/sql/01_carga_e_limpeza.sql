-- SQL Server 2017 ou mais novo. Abra no SSMS, no banco Varejo, e execute.
-- O CSV deve estar em C:\dados\varejo\. Se usar outra pasta, troque o caminho no BULK INSERT.
DROP VIEW  IF EXISTS varejo.compras;
DROP VIEW  IF EXISTS varejo.valor_liquido;
DROP TABLE IF EXISTS varejo.bruto;
IF SCHEMA_ID('varejo') IS NULL EXEC('CREATE SCHEMA varejo');
GO

CREATE TABLE varejo.bruto (
    nota        varchar(20),
    produto     varchar(50),
    descricao   nvarchar(200),
    quantidade  int,
    data_hora   datetime2(0),
    preco       decimal(12,3),
    cliente_id  int,            -- vazio em 1 de cada 4 linhas
    pais        nvarchar(60)
);
GO

BULK INSERT varejo.bruto FROM 'C:\dados\varejo\online_retail.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001', ROWTERMINATOR = '0x0a', TABLOCK);
GO

-- Granularidade: uma linha = uma compra (nota) de um cliente identificado.
CREATE OR ALTER VIEW varejo.compras AS
SELECT
    nota,
    cliente_id,
    CAST(MIN(data_hora) AS date)  AS data_compra,
    SUM(quantidade * preco)       AS valor
FROM varejo.bruto
WHERE cliente_id IS NOT NULL
  AND nota NOT LIKE 'C%'                          -- C = cancelamento
  AND quantidade > 0
  AND preco > 0
  AND produto LIKE '[0-9][0-9][0-9][0-9][0-9]%'   -- tira frete, taxa bancária e ajuste manual
GROUP BY nota, cliente_id;
GO

-- Granularidade: uma linha = um cliente. Aqui o valor desconta os cancelamentos.
-- Sem isso, quem comprou £ 77 mil e devolveu tudo apareceria entre os melhores clientes.
CREATE OR ALTER VIEW varejo.valor_liquido AS
SELECT
    cliente_id,
    SUM(quantidade * preco)                                         AS liquido,
    SUM(CASE WHEN nota LIKE 'C%' THEN quantidade * preco END)       AS cancelado
FROM varejo.bruto
WHERE cliente_id IS NOT NULL
  AND preco > 0
  AND produto LIKE '[0-9][0-9][0-9][0-9][0-9]%'
GROUP BY cliente_id;
GO
