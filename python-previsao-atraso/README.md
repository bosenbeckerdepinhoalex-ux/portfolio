# Dá para prever o atraso na hora da compra?

Modelo de machine learning que ordena os pedidos da Olist pelo risco de chegar atrasado. Continua o projeto [sql-entregas](../sql-entregas).

![Resultado do modelo](resultado.png)

## Resposta curta

Dá para prever em parte. **Avisando os 10% de pedidos com maior risco, a loja encontra 26% dos atrasos**, 2,6 vezes mais que sorteando pedidos.

| Modelo | ROC AUC | Precisão média | Atrasos encontrados em 10% dos pedidos |
|---|---|---|---|
| Regra simples (taxa da UF) | 0,518 | 0,048 | 9,6% |
| **Regressão logística** | **0,692** | **0,099** | **26,5%** |
| Gradient boosting | 0,657 | 0,080 | 21,5% |

O modelo mais simples ganhou. Uma explicação provável é que o padrão de atraso mudou: 7,2% no treino e 4,4% no teste. Modelos mais flexíveis tendem a sofrer mais com isso.

O prazo prometido é o que mais pesa. No teste, 11% dos pedidos com prazo de até 10 dias atrasaram, contra 1% dos pedidos com prazo acima de 30 dias.

## Como usar

Entre os pedidos avisados, 12% atrasam de fato, contra 4,4% na média. Serve para uma ação barata, como acompanhar o pedido ou rever o prazo prometido. Não serve para uma ação cara, como dar cupom a todos.

## Cuidados

- **Treina com o passado, testa no futuro.** Treino com compras até abril de 2018 e teste de maio a agosto. Sortear linhas daria um resultado bonito e falso.
- **Só usa o que se sabe na hora da compra.** Data de postagem prevê muito bem, mas ainda não existe nesse momento.
- **Histórico sem vazamento.** A taxa de atraso do vendedor conta só pedidos já entregues antes da compra.
- **Acurácia não serve aqui.** Dizer "nunca atrasa" acertaria 95,6% e não encontraria nenhum atraso.

## Limites

- São dados de 2016 a 2018. Para usar hoje, precisaria treinar de novo.
- A nota do modelo ordena o risco, mas não deve ser lida como probabilidade exata.

## Como rodar

```bash
pip install pandas scikit-learn matplotlib
git clone --depth 1 https://github.com/olist/work-at-olist-data.git
python treinar.py work-at-olist-data/datasets
```
