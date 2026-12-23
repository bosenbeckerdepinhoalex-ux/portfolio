"""O mercado acerta a inflação? Compara a projeção do Focus com o IPCA que veio 12 meses depois.

Uso: python analisar.py              usa os CSVs da pasta dados/
     python analisar.py --atualizar  baixa as séries de novo no Banco Central
"""
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

AQUI = Path(__file__).parent
DADOS = AQUI / "dados"


def atualizar() -> None:
    from urllib.parse import quote

    import requests

    filtro = quote("Indicador eq 'IPCA' and Suavizada eq 'S' and baseCalculo eq 0")
    focus = requests.get(
        "https://olinda.bcb.gov.br/olinda/servico/Expectativas/versao/v1/odata/ExpectativasMercadoInflacao12Meses"
        f"?$filter={filtro}&$select=Data,Mediana&$orderby=Data&$format=json&$top=20000", timeout=60)
    focus.raise_for_status()
    f = pd.DataFrame(focus.json()["value"])
    f["mes"] = f.Data.str[:7]
    # Última projeção de cada mês
    f.groupby("mes", as_index=False).Mediana.last().rename(columns={"Mediana": "projecao_12m"}).to_csv(
        DADOS / "focus_12m.csv", index=False)

    ipca = requests.get("https://api.bcb.gov.br/dados/serie/bcdata.sgs.13522/dados",
                        params={"formato": "json", "dataInicial": "01/01/2002", "dataFinal": pd.Timestamp.today().strftime("%d/%m/%Y")}, timeout=60)
    ipca.raise_for_status()
    i = pd.DataFrame(ipca.json())
    i["mes"] = i.data.str[6:] + "-" + i.data.str[3:5]
    i.rename(columns={"valor": "ipca_12m"})[["mes", "ipca_12m"]].to_csv(DADOS / "ipca_12m.csv", index=False)


def montar() -> tuple[pd.DataFrame, pd.DataFrame]:
    focus = pd.read_csv(DADOS / "focus_12m.csv")
    ipca = pd.read_csv(DADOS / "ipca_12m.csv")
    for t in (focus, ipca):
        t["mes"] = pd.PeriodIndex(t.mes, freq="M")

    # A projeção feita em um mês só pode ser julgada 12 meses depois
    focus["alvo"] = focus.mes + 12
    d = focus.merge(ipca.rename(columns={"mes": "alvo", "ipca_12m": "realizado"}), on="alvo")
    # Régua de comparação: "a inflação dos próximos 12 meses será igual à dos últimos 12"
    d = d.merge(ipca.rename(columns={"ipca_12m": "repetir_passado"}), on="mes")
    d["erro"] = d.realizado - d.projecao_12m          # positivo = veio mais inflação que o previsto
    d["erro_repetir"] = d.realizado - d.repetir_passado
    return d, focus


def main() -> None:
    if "--atualizar" in sys.argv:
        atualizar()
    d, focus = montar()

    def resumo(x):
        return pd.Series({
            "meses": len(x), "erro_medio_focus": x.erro.abs().mean(), "erro_medio_repetir": x.erro_repetir.abs().mean(),
            "pct_acima_do_previsto": 100 * (x.erro > 0).mean(), "pct_erro_ate_1pp": 100 * (x.erro.abs() <= 1).mean()})

    print(resumo(d).round(2).to_string(), "\n")
    alta = d.realizado > 6
    tab = pd.DataFrame({"IPCA até 6%": resumo(d[~alta]), "IPCA acima de 6%": resumo(d[alta])}).round(2)
    print(tab.to_string(), "\n")
    sem_choque = d[d.alvo >= "2005-01"]
    print("Sem o choque de 2002-2003:", resumo(sem_choque).round(2).to_dict(), "\n")

    ultima = focus.iloc[-1]
    q = d.erro.quantile([0.1, 0.9])
    print(f"Projeção de {ultima.mes} para {ultima.alvo}: {ultima.projecao_12m:.2f}%")
    print(f"Faixa pelos erros passados (80%): {ultima.projecao_12m + q[0.1]:.1f}% a {ultima.projecao_12m + q[0.9]:.1f}%")
    d.round({"erro": 4, "erro_repetir": 4}).to_csv(AQUI / "resultado.csv", index=False)

    plt.rcParams.update({"font.size": 11, "axes.spines.top": False, "axes.spines.right": False})
    fig, ax = plt.subplots(figsize=(13, 5))
    t = d.alvo.dt.to_timestamp()
    ax.fill_between(t, d.projecao_12m, d.realizado, where=d.erro > 0, color="#c8234a", alpha=.18, lw=0, interpolate=True, label="Veio mais que o previsto")
    ax.fill_between(t, d.projecao_12m, d.realizado, where=d.erro <= 0, color="#2438c9", alpha=.12, lw=0, interpolate=True, label="Veio menos que o previsto")
    ax.plot(t, d.realizado, color="#c8234a", lw=2.2, label="IPCA em 12 meses, realizado")
    ax.plot(t, d.projecao_12m, color="#2438c9", lw=2.2, label="Focus, projetado 12 meses antes")
    ax.set_title("O que o mercado previa e o que aconteceu", loc="left", weight="bold")
    ax.yaxis.set_major_formatter(lambda v, _: f"{v:.0f}%")
    ax.set_yticks(range(0, 19, 3))
    ax.set_ylim(0, 18)
    ax.margins(x=0.01)
    ax.legend(frameon=False, ncol=2)
    fig.tight_layout()
    fig.savefig(AQUI / "resultado.png", dpi=130)


if __name__ == "__main__":
    main()
