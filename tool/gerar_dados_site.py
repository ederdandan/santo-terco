#!/usr/bin/env python3
"""Gera docs/dados.js (site) a partir dos assets do app.

Fonte única: assets/data/misterios.json, montfort.json e imagens.json.
Rode de novo sempre que esses arquivos mudarem:
    python3 tool/gerar_dados_site.py
"""
import json
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CURTO = {"gozosos": "goz", "luminosos": "lum", "dolorosos": "dol",
         "gloriosos": "glo"}


def main():
    misterios = json.loads((RAIZ / "assets/data/misterios.json").read_text())
    montfort = json.loads((RAIZ / "assets/data/montfort.json").read_text())
    imagens = json.loads((RAIZ / "assets/data/imagens.json").read_text())

    por_misterio = {}
    for img in imagens:
        por_misterio.setdefault(img["misterioId"], []).append({
            "arquivo": img["arquivo"],
            "obra": img["obra"],
            "artista": img["artista"],
            "ano": img.get("ano"),
        })

    dados = {
        "abertura": montfort["abertura"],
        "misterios": [
            {
                "id": m["id"],
                "grupo": m["grupo"],
                "numero": m["numero"],
                "titulo": m["titulo"],
                "referencia": m["referencia"],
                "fruto": m["fruto"],
                "meditacao": m["meditacao"],
                "montfort": montfort["misterios"][m["id"]],
                "imagens": por_misterio[
                    CURTO[m["grupo"]] + "_" + str(m["numero"])],
            }
            for m in misterios
        ],
    }
    for m in dados["misterios"]:
        assert len(m["imagens"]) == 10, m["id"]
        assert len(m["montfort"]["aveMarias"]) == 10, m["id"]

    saida = ("// Gerado por tool/gerar_dados_site.py a partir de "
             "assets/data/*.json — não edite à mão.\n"
             "window.SANTO_TERCO_DADOS = " +
             json.dumps(dados, ensure_ascii=False, separators=(",", ":")) +
             ";\n")
    (RAIZ / "docs/dados.js").write_text(saida)
    print("docs/dados.js:", len(saida), "bytes,",
          len(dados["misterios"]), "mistérios")


if __name__ == "__main__":
    main()
