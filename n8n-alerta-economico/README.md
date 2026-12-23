# Alerta de indicadores econômicos (n8n)

Fluxo que consulta o Banco Central em dias úteis às 8h e só manda e-mail quando algo relevante muda.

| Indicador | Série no Banco Central | Quando avisa |
|---|---|---|
| IPCA em 12 meses | 13522 | dado novo acima de 4,50% |
| Meta da Selic | 432 | qualquer mudança |
| Dólar (venda) | 1 | variação de 2% ou mais desde a última execução |

## Como o fluxo funciona

![Fluxo no editor do n8n](../n8n-1.jpg)

Agenda → lista de séries → API do Banco Central → regras → precisa avisar? → e-mail → salva o estado

## Decisões

- **Compara com o último valor guardado, não com o ponto anterior da API.** A série da Selic vem preenchida com datas futuras, até a próxima reunião do Copom. Os dois últimos pontos são sempre iguais, e a mudança passaria batida.
- **O estado só é salvo depois do e-mail.** Se o envio falhar, o alerta sai de novo na execução seguinte.
- **Falha na coleta também avisa.** Sem isso, API fora do ar pareceria "nada mudou".
- **Até três tentativas por indicador.** A falha de um não derruba os outros.

## Como usar

1. No n8n, crie um workflow e escolha **Import from File** com o `workflow.json`.
2. No nó **Enviar e-mail**, conecte seu Gmail e troque o destinatário. Para testar sem e-mail, desative o nó.
3. Rode pelo gatilho **Teste manual**. A API do Banco Central é pública e não pede chave.
4. Ative o workflow. O n8n só guarda o estado entre execuções com ele ativo; no teste manual, toda execução parece a primeira.
