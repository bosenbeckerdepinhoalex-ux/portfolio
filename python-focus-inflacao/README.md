# O mercado acerta a inflação?

Compara a projeção do Boletim Focus para o IPCA em 12 meses com o que aconteceu 12 meses depois. São 287 meses, de janeiro de 2003 a novembro de 2026.

![Projetado e realizado](resultado.png)

## Resposta curta

- **O erro médio é de 1,84 ponto percentual.** A projeção fica a até 1 ponto do resultado em 45% dos meses.
- **Ainda assim, é melhor que repetir o passado.** Supor que a inflação será igual à dos últimos 12 meses erra 2,43 pontos.
- **O erro tem lado.** Em 63% dos meses a inflação veio acima do previsto.
- **O mercado não antecipou as altas** de 2003, 2015 e 2021.

## O que isso muda em um orçamento

A projeção de dezembro de 2026 é de 5,52% para os 12 meses seguintes. Aplicando os erros passados, a faixa que cobriria 80% dos casos vai de **4,0% a 9,4%**. Um orçamento com reajuste atrelado ao IPCA deveria testar o topo dessa faixa, e não só o número central.

## Cuidados

- **Os meses não são independentes.** Janelas de 12 meses se sobrepõem, então 287 meses equivalem a bem menos observações.
- **O choque de 2002 e 2003 pesa.** Sem ele, o erro médio cai para 1,51, contra 1,97 da regra de repetir o passado. A conclusão é a mesma.
- **A faixa supõe que os erros futuros se parecem com os passados.** Não é uma previsão oficial.

## Como rodar

```bash
pip install pandas matplotlib requests
python analisar.py               # usa os CSVs de dados/
python analisar.py --atualizar   # baixa as séries de novo no Banco Central
```

Fontes: Banco Central do Brasil, Expectativas de Mercado (mediana suavizada, última de cada mês) e série 13522 do SGS.
