# Lead com CNPJ para o HubSpot (n8n)

Fluxo que recebe o lead do formulário, confere o CNPJ, busca os dados da empresa, define a prioridade e grava no CRM.

![Fluxo no editor do n8n](../n8n-2.jpg)

## Como a prioridade é definida

| Critério | Pontos |
|---|---|
| Porte: demais / pequeno porte / microempresa | 3 / 2 / 1 |
| Setor: transporte e armazenagem | 3 |
| Região: SC, PR ou RS | 2 |
| Pelo menos 2 anos de atividade | 1 |

**A:** 7 pontos ou mais. **B:** de 4 a 6. **C:** até 3. Empresa que não está ativa vai para **Descartar**. As regras ficam em um bloco só, no começo do nó **Classificar lead**.

## Decisões

- **Falha na consulta não perde o lead.** Ele entra no CRM como **Revisar**.
- **Não duplica empresa.** A gravação usa o CNPJ como chave: se já existe, atualiza.
- **Aceita o CNPJ com letras**, além do formato só com números.
- **Dado pessoal fica de fora.** A consulta devolve nome e faixa etária dos sócios. O fluxo não leva isso para o CRM.

## Como usar

1. No HubSpot, crie na empresa as propriedades `cnpj` (com valor único), `prioridade_lead` e `motivo_prioridade`.
2. No n8n, importe o `workflow.json` e conecte o HubSpot (token de app privado) e o Gmail.
3. No nó **Formulário do site**, ative uma autenticação antes de publicar o endereço. Sem ela, qualquer pessoa pode enviar leads.
4. Teste com um POST: `{ "cnpj": "33.000.167/0001-01", "nome": "Teste", "email": "teste@exemplo.com" }`
