"""Prevê, no momento da compra, se um pedido vai chegar atrasado.

Uso: python treinar.py dados/      (pasta com os CSVs da Olist)
"""
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.compose import make_column_transformer
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.impute import SimpleImputer
from sklearn.inspection import permutation_importance
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score, roc_auc_score
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

CORTE = pd.Timestamp("2018-05-01")   # treina com o passado, testa no futuro
FIM = pd.Timestamp("2018-09-01")
AQUI = Path(__file__).parent


def carregar(pasta: Path) -> pd.DataFrame:
    """Uma linha por pedido entregue, só com o que já se sabe na hora da compra."""
    ler = lambda nome, **k: pd.read_csv(pasta / f"olist_{nome}_dataset.csv", **k)
    datas = ["order_purchase_timestamp", "order_delivered_customer_date", "order_estimated_delivery_date"]
    pedidos = ler("orders", parse_dates=datas)
    pedidos = pedidos[(pedidos.order_status == "delivered") & pedidos.order_delivered_customer_date.notna()]

    # Agrega antes de juntar: um pedido pode ter vários itens
    itens = ler("order_items").merge(
        ler("products")[["product_id", "product_weight_g"]], on="product_id", how="left"
    ).merge(ler("sellers")[["seller_id", "seller_state", "seller_zip_code_prefix"]], on="seller_id")
    itens = itens.groupby("order_id").agg(
        valor=("price", "sum"), frete=("freight_value", "sum"), itens=("order_item_id", "size"),
        peso_g=("product_weight_g", "sum"), seller_id=("seller_id", "first"),
        uf_vendedor=("seller_state", "first"), cep_vendedor=("seller_zip_code_prefix", "first"),
    ).reset_index()

    d = pedidos.merge(itens, on="order_id").merge(ler("customers"), on="customer_id")
    d = d.rename(columns={
        "order_purchase_timestamp": "compra", "order_delivered_customer_date": "entrega",
        "order_estimated_delivery_date": "prazo", "customer_state": "uf_cliente"})
    d["atrasou"] = (d.entrega.dt.normalize() > d.prazo.dt.normalize()).astype(int)

    # Distância em linha reta entre os CEPs
    geo = ler("geolocation").groupby("geolocation_zip_code_prefix")[["geolocation_lat", "geolocation_lng"]].median()
    a = geo.reindex(d.customer_zip_code_prefix).to_numpy()
    b = geo.reindex(d.cep_vendedor).to_numpy()
    lat1, lng1, lat2, lng2 = map(np.radians, (a[:, 0], a[:, 1], b[:, 0], b[:, 1]))
    h = np.sin((lat2 - lat1) / 2) ** 2 + np.cos(lat1) * np.cos(lat2) * np.sin((lng2 - lng1) / 2) ** 2
    d["distancia_km"] = 6371 * 2 * np.arcsin(np.sqrt(h))

    d["prazo_dias"] = (d.prazo.dt.normalize() - d.compra.dt.normalize()).dt.days
    d["km_por_dia"] = d.distancia_km / d.prazo_dias.clip(lower=1)
    d["dia_semana"] = d.compra.dt.dayofweek
    d["mesma_uf"] = (d.uf_cliente == d.uf_vendedor).astype(int)
    return d.sort_values("compra").reset_index(drop=True)


def historico(d: pd.DataFrame, chave: str | None, dias: int | None, peso: int = 20) -> np.ndarray:
    """Taxa de atraso conhecida ATÉ a hora da compra.

    Só conta pedidos já entregues naquele momento. Usar a taxa do período
    inteiro deixaria o futuro vazar para dentro do treino.
    """
    saida = np.full(len(d), np.nan)
    grupos = d.groupby(chave).indices.values() if chave else [np.arange(len(d))]
    for idx in grupos:
        g = d.iloc[idx].sort_values("entrega")
        entregas = g.entrega.to_numpy()
        acum = np.r_[0, g.atrasou.cumsum().to_numpy()]
        compras = d.compra.to_numpy()[idx]
        ate = np.searchsorted(entregas, compras)
        de = np.searchsorted(entregas, compras - np.timedelta64(dias, "D")) if dias else 0
        n = ate - de
        # Suaviza: vendedor com 1 pedido não vira 0% ou 100%
        saida[idx] = (acum[ate] - acum[de] + peso * 0.07) / (n + peso)
    return saida


def main(pasta: Path) -> None:
    d = carregar(pasta)
    d["hist_vendedor"] = historico(d, "seller_id", None)
    d["hist_uf_30d"] = historico(d, "uf_cliente", 30)
    d["hist_geral_14d"] = historico(d, None, 14)

    num = ["valor", "frete", "itens", "peso_g", "distancia_km", "prazo_dias", "km_por_dia", "dia_semana",
           "mesma_uf", "hist_vendedor", "hist_uf_30d", "hist_geral_14d"]
    cat = ["uf_cliente", "uf_vendedor"]

    # No treino, só entra pedido cujo desfecho já era conhecido na data do corte
    treino = d[(d.compra < CORTE) & (d.entrega < CORTE)]
    teste = d[(d.compra >= CORTE) & (d.compra < FIM)]
    y = teste.atrasou.to_numpy()

    modelos = {
        "Regressão logística": make_pipeline(
            make_column_transformer(
                (make_pipeline(SimpleImputer(strategy="median"), StandardScaler()), num),
                (OneHotEncoder(handle_unknown="ignore"), cat)),
            LogisticRegression(max_iter=2000)),
        "Gradient boosting": make_pipeline(
            make_column_transformer(
                ("passthrough", num),
                (OneHotEncoder(handle_unknown="ignore", sparse_output=False), cat)),
            HistGradientBoostingClassifier(max_iter=200, learning_rate=0.05, max_leaf_nodes=15,
                                           min_samples_leaf=100, l2_regularization=1.0, random_state=0)),
    }
    notas = {"Regra simples (taxa da UF)": teste.uf_cliente.map(treino.groupby("uf_cliente").atrasou.mean()).to_numpy()}
    for nome, m in modelos.items():
        m.fit(treino[num + cat], treino.atrasou)
        notas[nome] = m.predict_proba(teste[num + cat])[:, 1]

    k = len(y) // 10
    linhas = []
    for nome, p in notas.items():
        top = np.argsort(-p, kind="stable")[:k]
        linhas.append({"modelo": nome, "roc_auc": roc_auc_score(y, p), "precisao_media": average_precision_score(y, p),
                       "atrasos_no_top10_pct": 100 * y[top].sum() / y.sum(), "acerto_no_top10_pct": 100 * y[top].mean()})
    res = pd.DataFrame(linhas).round(3)
    print(f"treino: {len(treino)} pedidos, {100 * treino.atrasou.mean():.1f}% atrasados")
    print(f"teste:  {len(teste)} pedidos, {100 * y.mean():.1f}% atrasados ({y.sum()})")
    print(res.to_string(index=False))
    res.to_csv(AQUI / "resultado.csv", index=False)
    graficos(res, notas, modelos["Regressão logística"], teste[num + cat], y)


def graficos(res, notas, modelo, x, y) -> None:
    plt.rcParams.update({"font.size": 11, "axes.spines.top": False, "axes.spines.right": False})
    fig, (e, r) = plt.subplots(1, 2, figsize=(13, 5))

    eixo = np.arange(1, len(y) + 1) / len(y) * 100
    cores = {"Regressão logística": "#1d4e89", "Gradient boosting": "#8fabc9", "Regra simples (taxa da UF)": "#9aa39f"}
    for nome, p in notas.items():
        ganho = y[np.argsort(-p, kind="stable")].cumsum() / y.sum() * 100
        e.plot(eixo, ganho, color=cores[nome], lw=2.6 if nome == "Regressão logística" else 1.6, label=nome)
    e.plot([0, 100], [0, 100], "--", color="#c3cbc7", lw=1, label="Sorteio")
    v = res.set_index("modelo").atrasos_no_top10_pct["Regressão logística"]
    e.plot(10, v, "o", color="#b8322a")
    e.annotate(f"10% dos pedidos\n{v:.0f}% dos atrasos".replace(".", ","), (10, v), (13, v - 14), color="#b8322a", weight="bold",
               bbox=dict(fc="white", ec="none", pad=1))
    e.set(xlabel="% dos pedidos avisados, do maior risco ao menor", ylabel="% dos atrasos encontrados", xlim=(0, 100), ylim=(0, 101))
    e.set_title("Quantos atrasos o modelo encontra", loc="left", weight="bold")
    e.legend(frameon=False, loc="upper left", bbox_to_anchor=(0.42, 0.4))

    # Quanto o modelo piora quando cada informação é embaralhada
    imp = permutation_importance(modelo, x, y, scoring="roc_auc", n_repeats=10, random_state=0)
    nomes = {"hist_geral_14d": "Atrasos gerais, últimos 14 dias", "hist_uf_30d": "Atrasos na UF, últimos 30 dias",
             "hist_vendedor": "Histórico do vendedor", "prazo_dias": "Prazo prometido", "distancia_km": "Distância",
             "km_por_dia": "Km por dia de prazo", "uf_cliente": "UF do cliente", "uf_vendedor": "UF do vendedor",
             "mesma_uf": "Mesma UF", "peso_g": "Peso", "frete": "Frete", "valor": "Valor", "itens": "Nº de itens",
             "dia_semana": "Dia da semana"}
    s = pd.Series(imp.importances_mean, index=[nomes[c] for c in x.columns]).nlargest(7)[::-1]
    print(s[::-1].round(4).to_string())
    r.barh(s.index, s, color="#1d4e89")
    r.set_title("O que mais pesa na previsão", loc="left", weight="bold")
    r.set_xlabel("Perda de ROC AUC ao embaralhar a informação")
    fig.tight_layout(w_pad=4)
    fig.savefig(AQUI / "resultado.png", dpi=130)


if __name__ == "__main__":
    main(Path(sys.argv[1] if len(sys.argv) > 1 else "dados"))
