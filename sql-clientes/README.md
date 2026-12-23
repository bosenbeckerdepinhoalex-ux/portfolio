# Reativar quem sumiu ou fazer o cliente novo voltar?

Análise em SQL Server (T-SQL) de 18.402 compras de 4.334 clientes de uma loja online britânica, de dezembro de 2010 a dezembro de 2011.

## Resposta curta

- **Só 19,7% dos clientes novos voltam a comprar no mês seguinte** (coortes de janeiro a outubro de 2011).
- **10% dos clientes trazem 60% do valor.**
- **74 bons clientes sumiram**, mas somam £ 157 mil, 1,9% do valor total.

## O que eu recomendo

1. Colocar o esforço maior na segunda compra do cliente novo. É onde a loja perde mais gente.
2. Ligar para os 16 primeiros da lista de sumidos. Eles somam metade do valor da lista.
3. Acompanhar de perto os 432 maiores clientes, já que a receita depende deles.

## Consultas

| Arquivo | Pergunta | Recursos de SQL |
|---|---|---|
| `01_carga_e_limpeza.sql` | O que é uma compra válida? | LIKE com padrão, views, CASE |
| `02_checagens.sql` | Os filtros mudam o ranking? | HAVING, bruto x líquido |
| `03_retencao_por_coorte.sql` | Quantos voltam? | coorte, CASE para mês que não aconteceu |
| `04_concentracao.sql` | De quantos clientes a receita depende? | NTILE, janela sobre agregação |
| `05_quem_reativar.sql` | Quem chamar primeiro? | LAG, mediana, acumulado |

## Decisões

- **Valor sempre líquido de cancelamento.** O 4º maior cliente pelo valor bruto comprou £ 168 mil e ficou com £ 3 depois do cancelamento.
- **"Sumiu" depende do ritmo de cada um.** Entra na lista quem está há mais de 3 vezes o próprio intervalo típico sem comprar, com mínimo de 60 dias.
- **Mês que ainda não aconteceu fica vazio, não zero.**

## Limites da análise

- 24,9% das linhas não têm cliente identificado e ficaram de fora.
- A coorte de dezembro de 2010 mistura clientes novos e antigos, porque a base começa ali. Por isso não entra na taxa de 19,7%.
- Parte dos clientes é atacadista, que compra em ritmo diferente do consumidor final.

## Como rodar

Precisa de SQL Server 2017 ou mais novo (a edição Developer é gratuita) e do SSMS.

1. Baixe a planilha em [Online Retail, UCI](https://archive.ics.uci.edu/dataset/352/online+retail) (Chen, 2015, CC BY 4.0).
2. Converta para CSV com vírgula e data no formato `aaaa-mm-dd`. Em Python (pandas e openpyxl):

   ```python
   import pandas as pd
   df = pd.read_excel("Online Retail.xlsx", dtype={"InvoiceNo": str, "StockCode": str})
   df["CustomerID"] = df["CustomerID"].astype("Int64")
   df.to_csv(r"C:\dados\varejo\online_retail.csv", index=False, lineterminator="\n")
   ```

3. No SSMS, crie o banco com `CREATE DATABASE Varejo;`, selecione-o e execute os arquivos da pasta `sql/` em ordem, de 01 a 05.
