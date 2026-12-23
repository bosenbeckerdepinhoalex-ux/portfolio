# Entregas atrasadas: vendedor ou transporte?

Análise em SQL Server (T-SQL) de 96.469 pedidos entregues da Olist, marketplace brasileiro, de 2016 a 2018.

## Resposta curta

- **6,8% dos pedidos atrasaram** (6.533).
- **72,2% dos atrasos foram de pedidos que o vendedor postou no prazo.** O problema apareceu depois da postagem.
- **Postar tarde ainda pesa:** a taxa de atraso vai de 5,4% para 20,8%.
- **Três meses somam 48% dos atrasos:** novembro de 2017, fevereiro e março de 2018.
- **O Rio de Janeiro tem 12,8% dos pedidos e 22,9% dos atrasos.**
- **A nota média cai de 4,29 para 1,70** quando o atraso passa de 7 dias.

## O que eu recomendo

1. Rever transporte e prazo prometido para o Rio de Janeiro. É o maior excesso de atrasos: 659 a mais do que teria com a taxa média do país.
2. Reforçar a capacidade de transporte antes de picos como o de novembro.
3. Cobrar prazo de postagem de 69 vendedores (2,3% do total). Eles concentram metade dos atrasos que vieram depois de postagem tardia.

## Consultas

| Arquivo | Pergunta | Recursos de SQL |
|---|---|---|
| `01_criar_tabelas.sql` | Carga dos dados | chaves, tipos, índices |
| `02_base_entregas.sql` | O que conta como atraso? | CTE, agregação antes do JOIN, view |
| `03_checagens.sql` | Dá para confiar na base? | HAVING, CASE, CROSS APPLY |
| `04_vendedor_ou_transporte.sql` | Onde nasce o atraso? | CASE, janela sobre agregação |
| `05_evolucao_mensal.sql` | É constante ou vem em picos? | LAG, média móvel ponderada |
| `06_onde_atrasa.sql` | Quais estados pesam mais? | CROSS JOIN, participação no total |
| `07_efeito_na_avaliacao.sql` | O atraso anda junto com nota ruim? | ROW_NUMBER para deduplicar |
| `08_vendedores_prioritarios.sql` | Com quem falar primeiro? | acumulado (Pareto) |

## Limites da análise

- Os dados mostram relação, não causa. Quem recebe atrasado dá nota pior, mas outros fatores também contam.
- "Postou no prazo" não prova falha da transportadora. O prazo prometido ao cliente pode ter sido curto demais.
- 188 registros têm datas fora de ordem (0,2%). Foram mantidos.
- A data de postagem é do pedido, não do item. Por isso a consulta de vendedores usa só pedidos com um vendedor.

## Como rodar

Precisa de SQL Server 2017 ou mais novo (a edição Developer é gratuita) e do SSMS. Os dados são da [Olist](https://github.com/olist/work-at-olist-data) (licença MIT) e não estão neste repositório.

1. Na página da Olist, use Code > Download ZIP e copie os arquivos `.csv` da pasta `datasets` para `C:\dados\olist\`.
2. No SSMS, crie o banco com `CREATE DATABASE Olist;` e selecione-o na lista de bancos.
3. Abra e execute os arquivos da pasta `sql/` em ordem, de 01 a 08.
