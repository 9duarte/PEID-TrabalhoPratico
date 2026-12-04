#!/usr/bin/env python3
"""
Gerador dos dados de exemplo do trabalho de PEID (rede de bicicletas partilhadas).

Gera, a partir dos MESMOS dados, os ficheiros usados nas duas partes do trabalho:
  - ../xml/rede.xml                              (XML válido contra ../xsd/rede.xsd)
  - ../xml/invalidos/aluguer_ativo_duplicado.xml (XML INVÁLIDO: utilizador com 2 alugueres ativos)
  - ../mongodb/dados/alugueres.json              (coleção "alugueres" - Extended JSON)
  - ../mongodb/dados/estacoes.json               (coleção "estacoes")

Uso (a partir de qualquer pasta):
    python3 dados/gerar_dados.py

A semente aleatória é fixa, por isso os dados gerados são sempre iguais.
"""

import json
import random
from datetime import date, datetime, timedelta
from pathlib import Path
from xml.sax.saxutils import escape

random.seed(2026)

RAIZ = Path(__file__).resolve().parent.parent
DATA_ATUAL = datetime(2026, 12, 4, 9, 0, 0)  # "agora" no conjunto de dados

# ---------------------------------------------------------------------------
# Freguesias e estações (4 freguesias, máx. 2 estações cada)
# ---------------------------------------------------------------------------
FREGUESIAS = [
    {"codigo": "01", "nome": "Margaride", "estacoes": [
        {"codigo": "BP0101", "nome": "Praça da República", "localizacao": "Praça da República, Felgueiras", "capacidade": 12},
        {"codigo": "BP0102", "nome": "Parque da Cidade", "localizacao": "Avenida Dr. Leonardo Coimbra, Felgueiras", "capacidade": 10},
    ]},
    {"codigo": "02", "nome": "Pombeiro", "estacoes": [
        {"codigo": "BP0201", "nome": "Mosteiro de Pombeiro", "localizacao": "Largo do Mosteiro, Pombeiro", "capacidade": 8},
    ]},
    {"codigo": "03", "nome": "Lixa", "estacoes": [
        {"codigo": "BP0301", "nome": "Centro da Lixa", "localizacao": "Praça Dr. Teixeira de Vasconcelos, Lixa", "capacidade": 10},
        {"codigo": "BP0302", "nome": "Estação ESTG Lixa", "localizacao": "Rua da Escola, Lixa", "capacidade": 8},
    ]},
    {"codigo": "04", "nome": "Idães", "estacoes": [
        {"codigo": "BP0401", "nome": "Idães Centro", "localizacao": "Largo da Igreja, Idães", "capacidade": 6},
    ]},
]

ESTACOES = {e["codigo"]: {**e, "freguesia": {"codigo": f["codigo"], "nome": f["nome"]}}
            for f in FREGUESIAS for e in f["estacoes"]}
CODIGOS_ESTACAO = list(ESTACOES)
# Estações mais centrais têm mais movimento
PESOS_ESTACAO = [30, 22, 10, 20, 12, 6]

# ---------------------------------------------------------------------------
# Utilizadores (12)
# ---------------------------------------------------------------------------
UTILIZADORES = [
    ("14582367", "Ana Sofia Pereira",   "Rua de Santa Quitéria, 45",  "4610-116", "Felgueiras", "245871236", "ana.pereira@gmail.com",    "912345678", "1998-03-14"),
    ("13987412", "Bruno Miguel Costa",  "Avenida da Liberdade, 120",  "4610-150", "Felgueiras", "231478965", "bruno.costa@hotmail.com",  "936547821", "1990-07-22"),
    ("15874123", "Carla Marisa Ribeiro","Rua do Mosteiro, 8",         "4610-640", "Pombeiro",   "257896412", "carla.ribeiro@gmail.com",  "917896543", "2001-11-02"),
    ("12365478", "Diogo Filipe Moreira","Rua Dr. Magalhães Lemos, 3", "4615-628", "Lixa",       "219874563", "diogo.moreira@outlook.pt", "965478123", "1985-01-30"),
    ("16547893", "Eduarda Lopes Silva", "Travessa da Igreja, 17",     "4610-305", "Idães",      "263147852", "eduarda.silva@gmail.com",  "924785136", "2004-05-19"),
    ("11478523", "Fernando José Teixeira","Rua da Estação, 210",      "4610-104", "Felgueiras", "198745632", "fernando.teixeira@sapo.pt","253914785", "1972-09-08"),
    ("17852369", "Gabriela Mendes",     "Rua da Escola, 56",          "4615-601", "Lixa",       "271458963", "gabriela.mendes@gmail.com","938521476", "2009-02-11"),
    ("13698521", "Hugo Alexandre Sousa","Rua de São Jorge, 9",        "4610-210", "Felgueiras", "236985214", "hugo.sousa@gmail.com",     "916325874", "1995-12-25"),
    ("14789632", "Inês Carvalho Neto",  "Avenida Dr. Leonardo Coimbra, 77","4610-105","Felgueiras","248963257","ines.neto@hotmail.com",  "963258741", "1999-06-03"),
    ("12587496", "João Pedro Magalhães","Rua das Flores, 31",         "4615-655", "Lixa",       "224785196", "joao.magalhaes@gmail.com", "914785263", "1988-04-16"),
    ("15963247", "Leonor Faria",        "Rua do Outeiro, 12",         "4610-650", "Pombeiro",   "259632147", "leonor.faria@gmail.com",   "927418536", "2003-08-27"),
    ("11236547", "Manuel António Pinto","Rua Central, 5",             "4610-310", "Idães",      "187452369", "manuel.pinto@sapo.pt",     "255321478", "1965-10-09"),
]
UTILIZADORES = [
    {"cc": u[0], "nome": u[1], "morada": {"rua": u[2], "codigoPostal": u[3], "localidade": u[4]},
     "nif": u[5], "email": u[6], "telefone": u[7], "dataNascimento": u[8]}
    for u in UTILIZADORES
]
# Utilizadores frequentes alugam mais vezes
PESOS_UTILIZADOR = [14, 10, 6, 9, 7, 4, 5, 12, 8, 9, 6, 3]

# ---------------------------------------------------------------------------
# Bicicletas (18: 9 convencionais + 9 elétricas)
# ---------------------------------------------------------------------------
BICICLETAS_BASE = [
    ("Orbea", "Vector 20", "convencional", 2019, "bom"),
    ("Orbea", "Vector 20", "convencional", 2019, "razoavel"),
    ("Trek", "FX 2", "convencional", 2021, "bom"),
    ("Trek", "FX 2", "convencional", 2021, "novo"),
    ("Giant", "Escape 3", "convencional", 2018, "mau"),
    ("Giant", "Escape 3", "convencional", 2020, "razoavel"),
    ("Cube", "Hyde", "convencional", 2022, "bom"),
    ("Cube", "Hyde", "convencional", 2023, "novo"),
    ("Btwin", "Riverside 500", "convencional", 2017, "razoavel"),
    ("Specialized", "Turbo Vado 3.0", "eletrica", 2022, "bom"),
    ("Specialized", "Turbo Vado 3.0", "eletrica", 2022, "bom"),
    ("Cube", "Kathmandu Hybrid", "eletrica", 2023, "novo"),
    ("Cube", "Kathmandu Hybrid", "eletrica", 2023, "novo"),
    ("Riese & Müller", "Charger4", "eletrica", 2024, "novo"),
    ("Orbea", "Optima E50", "eletrica", 2021, "razoavel"),
    ("Orbea", "Optima E50", "eletrica", 2021, "bom"),
    ("Giant", "Explore E+ 2", "eletrica", 2020, "mau"),
    ("Giant", "Explore E+ 2", "eletrica", 2025, "novo"),
]
BICICLETAS = []
for i, (marca, modelo, tipo, ano, estado) in enumerate(BICICLETAS_BASE, start=1):
    bic = {"numeroSerie": f"SN-{i:06d}", "marca": marca, "modelo": modelo, "tipo": tipo,
           "anoFabrico": ano, "estadoConservacao": estado}
    if tipo == "eletrica":
        bic["bateria"] = random.randint(35, 100)
    BICICLETAS.append(bic)

TARIFA_HORA = {"convencional": 1.00, "eletrica": 2.00}
# Mais alugueres na primavera/verão
PESOS_MES = [5, 5, 7, 9, 11, 13, 15, 15, 11, 8, 6, 3]


def preco(bicicleta, inicio, fim):
    horas = (fim - inicio).total_seconds() / 3600
    return round(max(0.5, horas * TARIFA_HORA[bicicleta["tipo"]]), 2)


def idade(nascimento, em):
    n = date.fromisoformat(nascimento)
    return em.year - n.year - ((em.month, em.day) < (n.month, n.day))


def gerar_alugueres():
    alugueres = []

    # --- Histórico (concluídos e cancelados), de janeiro a 3 de dezembro de 2026
    for _ in range(118):
        mes = random.choices(range(1, 13), weights=PESOS_MES)[0]
        ultimo_dia = 3 if mes == 12 else (date(2026, mes + 1, 1) - timedelta(days=1)).day
        dia = random.randint(1, ultimo_dia)
        inicio = datetime(2026, mes, dia, random.randint(7, 20), random.choice([0, 15, 30, 45]))
        utilizador = random.choices(UTILIZADORES, weights=PESOS_UTILIZADOR)[0]
        if idade(utilizador["dataNascimento"], inicio.date()) < 16:
            continue  # idade mínima de 16 anos
        estacao = random.choices(CODIGOS_ESTACAO, weights=PESOS_ESTACAO)[0]
        bicicleta = random.choice(BICICLETAS)
        prevista = inicio + timedelta(minutes=random.choice([30, 60, 90, 120, 180, 240]))
        if random.random() < 0.06:
            alugueres.append({"estado": "cancelado", "estacao": estacao, "utilizador": utilizador,
                              "bicicleta": bicicleta, "dataLevantamento": inicio,
                              "dataDevolucaoPrevista": prevista, "preco": 0.0})
            continue
        efetiva = prevista + timedelta(minutes=random.randint(-25, 40))
        efetiva = max(efetiva, inicio + timedelta(minutes=10))
        destino = estacao if random.random() < 0.7 else random.choice(CODIGOS_ESTACAO)
        alugueres.append({"estado": "concluido", "estacao": estacao, "utilizador": utilizador,
                          "bicicleta": bicicleta, "dataLevantamento": inicio,
                          "dataDevolucaoPrevista": prevista, "dataDevolucaoEfetiva": efetiva,
                          "estacaoDevolucao": destino, "preco": preco(bicicleta, inicio, efetiva)})

    # --- Alugueres ativos (4 de dezembro de 2026): utilizadores e bicicletas distintos
    ativos = [
        (0, 9, "BP0101", datetime(2026, 12, 4, 8, 15), 120),
        (7, 2, "BP0101", datetime(2026, 12, 4, 8, 40), 60),
        (3, 13, "BP0301", datetime(2026, 12, 4, 7, 50), 180),
        (8, 6, "BP0102", datetime(2026, 12, 4, 8, 5), 90),
        (10, 11, "BP0201", datetime(2026, 12, 4, 8, 30), 120),
        (5, 4, "BP0401", datetime(2026, 12, 3, 17, 0), 120),  # em atraso (devolução prevista já passou)
        (9, 15, "BP0302", datetime(2026, 12, 4, 8, 55), 60),
    ]
    for u, b, estacao, inicio, minutos in ativos:
        prevista = inicio + timedelta(minutes=minutos)
        bicicleta = BICICLETAS[b]
        alugueres.append({"estado": "ativo", "estacao": estacao, "utilizador": UTILIZADORES[u],
                          "bicicleta": bicicleta, "dataLevantamento": inicio,
                          "dataDevolucaoPrevista": prevista, "preco": preco(bicicleta, inicio, prevista)})

    alugueres.sort(key=lambda a: a["dataLevantamento"])
    for numero, a in enumerate(alugueres, start=1):
        a["numero"] = numero
    return alugueres


# ---------------------------------------------------------------------------
# XML
# ---------------------------------------------------------------------------
def dt(d):
    return d.strftime("%Y-%m-%dT%H:%M:%S")


def x(texto):
    return escape(str(texto))


def xml_aluguer(a, ind):
    u, b = a["utilizador"], a["bicicleta"]
    p = " " * ind
    linhas = [
        f'{p}<aluguer numero="{a["numero"]}" estado="{a["estado"]}">',
        f'{p}  <utilizador cc="{u["cc"]}">',
        f'{p}    <nome>{x(u["nome"])}</nome>',
        f'{p}    <morada>',
        f'{p}      <rua>{x(u["morada"]["rua"])}</rua>',
        f'{p}      <codigoPostal>{u["morada"]["codigoPostal"]}</codigoPostal>',
        f'{p}      <localidade>{x(u["morada"]["localidade"])}</localidade>',
        f'{p}    </morada>',
        f'{p}    <nif>{u["nif"]}</nif>',
        f'{p}    <email>{x(u["email"])}</email>',
        f'{p}    <telefone>{u["telefone"]}</telefone>',
        f'{p}    <dataNascimento>{u["dataNascimento"]}</dataNascimento>',
        f'{p}  </utilizador>',
        f'{p}  <bicicleta numeroSerie="{b["numeroSerie"]}">',
        f'{p}    <marca>{x(b["marca"])}</marca>',
        f'{p}    <modelo>{x(b["modelo"])}</modelo>',
        f'{p}    <tipo>{b["tipo"]}</tipo>',
        f'{p}    <anoFabrico>{b["anoFabrico"]}</anoFabrico>',
        f'{p}    <estadoConservacao>{b["estadoConservacao"]}</estadoConservacao>',
    ]
    if "bateria" in b:
        linhas.append(f'{p}    <bateria>{b["bateria"]}</bateria>')
    linhas += [
        f'{p}  </bicicleta>',
        f'{p}  <dataLevantamento>{dt(a["dataLevantamento"])}</dataLevantamento>',
        f'{p}  <dataDevolucaoPrevista>{dt(a["dataDevolucaoPrevista"])}</dataDevolucaoPrevista>',
    ]
    if "dataDevolucaoEfetiva" in a:
        linhas += [
            f'{p}  <dataDevolucaoEfetiva>{dt(a["dataDevolucaoEfetiva"])}</dataDevolucaoEfetiva>',
            f'{p}  <estacaoDevolucao>{a["estacaoDevolucao"]}</estacaoDevolucao>',
        ]
    linhas += [
        f'{p}  <preco moeda="EUR">{a["preco"]:.2f}</preco>',
        f'{p}</aluguer>',
    ]
    return "\n".join(linhas)


def gerar_xml(alugueres):
    out = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<!-- Gerado por dados/gerar_dados.py - não editar à mão -->',
        '<rede xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"',
        '      xsi:noNamespaceSchemaLocation="../xsd/rede.xsd"',
        f'      municipio="Felgueiras" dataAtualizacao="{dt(DATA_ATUAL)}">',
    ]
    for f in FREGUESIAS:
        out.append(f'  <freguesia codigo="{f["codigo"]}" nome="{x(f["nome"])}">')
        for e in f["estacoes"]:
            da_estacao = [a for a in alugueres if a["estacao"] == e["codigo"]]
            out += [
                f'    <estacao codigo="{e["codigo"]}">',
                f'      <nome>{x(e["nome"])}</nome>',
                f'      <localizacao>{x(e["localizacao"])}</localizacao>',
                f'      <capacidade>{e["capacidade"]}</capacidade>',
                '      <alugueresAtivos>',
            ]
            out += [xml_aluguer(a, 8) for a in da_estacao if a["estado"] == "ativo"]
            out.append('      </alugueresAtivos>')
            out.append('      <historico>')
            out += [xml_aluguer(a, 8) for a in da_estacao if a["estado"] != "ativo"]
            out.append('      </historico>')
            out.append('    </estacao>')
        out.append('  </freguesia>')
    out.append('</rede>')
    return "\n".join(out) + "\n"


# ---------------------------------------------------------------------------
# JSON (MongoDB Extended JSON: as datas ficam como {"$date": ...})
# ---------------------------------------------------------------------------
def jdate(d):
    return {"$date": d.strftime("%Y-%m-%dT%H:%M:%S.000Z")}


def gerar_json(alugueres):
    docs = []
    for a in alugueres:
        e = ESTACOES[a["estacao"]]
        u = dict(a["utilizador"])
        u["dataNascimento"] = {"$date": u["dataNascimento"] + "T00:00:00.000Z"}
        doc = {
            "numero": a["numero"],
            "estado": a["estado"],
            "estacao": {"codigo": e["codigo"], "nome": e["nome"], "freguesia": e["freguesia"]["nome"]},
            "utilizador": u,
            "bicicleta": a["bicicleta"],
            "dataLevantamento": jdate(a["dataLevantamento"]),
            "dataDevolucaoPrevista": jdate(a["dataDevolucaoPrevista"]),
        }
        if "dataDevolucaoEfetiva" in a:
            doc["dataDevolucaoEfetiva"] = jdate(a["dataDevolucaoEfetiva"])
            doc["estacaoDevolucao"] = a["estacaoDevolucao"]
        doc["preco"] = {"valor": a["preco"], "moeda": "EUR"}
        docs.append(doc)

    estacoes = [{"codigo": e["codigo"], "nome": e["nome"], "localizacao": e["localizacao"],
                 "capacidade": e["capacidade"], "freguesia": e["freguesia"]}
                for e in ESTACOES.values()]
    return docs, estacoes


def main():
    alugueres = gerar_alugueres()

    (RAIZ / "xml").mkdir(exist_ok=True)
    (RAIZ / "xml" / "invalidos").mkdir(exist_ok=True)
    (RAIZ / "mongodb" / "dados").mkdir(parents=True, exist_ok=True)

    (RAIZ / "xml" / "rede.xml").write_text(gerar_xml(alugueres), encoding="utf-8")

    # XML inválido: a Ana (já com um aluguer ativo em BP0101) aparece com outro aluguer ativo em BP0302
    invalido = [dict(a) for a in alugueres]
    invalido.append({"numero": len(alugueres) + 1, "estado": "ativo", "estacao": "BP0302",
                     "utilizador": UTILIZADORES[0], "bicicleta": BICICLETAS[7],
                     "dataLevantamento": datetime(2026, 12, 4, 8, 50),
                     "dataDevolucaoPrevista": datetime(2026, 12, 4, 9, 50), "preco": 1.0})
    numeros = [str(a["numero"]) for a in invalido
               if a["estado"] == "ativo" and a["utilizador"]["cc"] == UTILIZADORES[0]["cc"]]
    xml_invalido = gerar_xml(invalido).replace(
        "<!-- Gerado por dados/gerar_dados.py - não editar à mão -->",
        f"<!-- INVÁLIDO DE PROPÓSITO: o utilizador {UTILIZADORES[0]['cc']} tem 2 alugueres "
        f"ativos (n.º {' e '.join(numeros)}) -->")
    (RAIZ / "xml" / "invalidos" / "aluguer_ativo_duplicado.xml").write_text(xml_invalido, encoding="utf-8")

    docs, estacoes = gerar_json(alugueres)
    (RAIZ / "mongodb" / "dados" / "alugueres.json").write_text(
        json.dumps(docs, ensure_ascii=False, indent=2), encoding="utf-8")
    (RAIZ / "mongodb" / "dados" / "estacoes.json").write_text(
        json.dumps(estacoes, ensure_ascii=False, indent=2), encoding="utf-8")

    ativos = sum(a["estado"] == "ativo" for a in alugueres)
    print(f"{len(alugueres)} alugueres gerados ({ativos} ativos), "
          f"{len(UTILIZADORES)} utilizadores, {len(BICICLETAS)} bicicletas, {len(ESTACOES)} estações.")


if __name__ == "__main__":
    main()
