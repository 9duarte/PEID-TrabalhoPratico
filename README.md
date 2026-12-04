# PEID – Rede de Bicicletas Partilhadas

Trabalho prático de **Processo, Estruturação e Integração de Dados** (CTeSP DWDM – ESTG Felgueiras, 2026/2027) – **Grupo 2**.

Sistema de gestão de alugueres da rede municipal de bicicletas partilhadas de Felgueiras:

- **Parte 1 – XML e BaseX**: vocabulário XML (XML Schema) e REST API (RESTXQ).
- **Parte 2 – JSON e MongoDB**: base de dados MongoDB (Atlas) e dashboard no MongoDB Charts.

| Parte | Responsável |
|---|---|
| XML Schema, XML de exemplo, XQuery, REST API BaseX, Postman | Duarte |
| JSON, consultas MongoDB, MongoDB Atlas, MongoDB Charts | Diogo |
| Relatório (PDF) e apresentação | Os dois |

**Entrega:** Moodle até 03-01-2027 às 23:55, ficheiro `PEID_DWDM_2.zip` (os dois elementos submetem).
**Defesa:** 08-01-2027, ~15 minutos.

---

## Estrutura do projeto

```
├── dados/
│   └── gerar_dados.py          # gera os MESMOS dados para o XML e para o JSON
├── xsd/                        # XML Schema, dividido em módulos (xs:include)
│   ├── rede.xsd                # schema principal (raiz + restrições de identidade)
│   ├── estacao.xsd             # freguesias e estações
│   ├── aluguer.xsd             # alugueres ativos e histórico
│   ├── utilizador.xsd
│   ├── bicicleta.xsd
│   └── tipos.xsd               # tipos simples com restrições (facets)
├── xml/
│   ├── rede.xml                # documento de exemplo VÁLIDO
│   └── invalidos/
│       └── aluguer_ativo_duplicado.xml   # INVÁLIDO de propósito (2 alugueres ativos)
├── xquery/                     # consultas para correr no BaseX GUI
├── basex/
│   ├── criar_bd.xq             # cria a base de dados "bicicletas"
│   └── webapp/bicicletas.xqm   # REST API (RESTXQ)
├── postman/                    # coleção de pedidos HTTP
├── mongodb/
│   ├── dados/                  # alugueres.json e estacoes.json (gerados)
│   └── scripts/                # scripts MongoDB (Diogo)
├── charts/                     # exportação da dashboard (Diogo)
├── relatorio/                  # relatório PDF + capturas de ecrã
└── apresentacao/               # PowerPoint da defesa
```

---

## Modelo de dados

- **4 freguesias**, com no máximo 2 estações cada (6 estações no total):

  | Freguesia | Estações |
  |---|---|
  | 01 Margaride | BP0101 Praça da República, BP0102 Parque da Cidade |
  | 02 Pombeiro | BP0201 Mosteiro de Pombeiro |
  | 03 Lixa | BP0301 Centro da Lixa, BP0302 Estação ESTG Lixa |
  | 04 Idães | BP0401 Idães Centro |

- **Código da estação**: 2 letras + 4 números (`BP` + nº freguesia + nº estação).
- **Utilizador**: cartão de cidadão (8 dígitos), nome, morada (rua, código postal, localidade), NIF, email, telefone, data de nascimento (idade mínima 16 anos).
- **Bicicleta**: número de série, marca, modelo, tipo (`convencional`/`eletrica`), ano de fabrico, estado de conservação (`novo`/`bom`/`razoavel`/`mau`), bateria (%, só elétricas).
- **Aluguer**: número, estado (`ativo`/`concluido`/`cancelado`), utilizador, bicicleta, data de levantamento, data de devolução prevista, data de devolução efetiva, estação de devolução, preço (1 €/h convencional, 2 €/h elétrica).
- **Dados de exemplo**: 12 utilizadores, 18 bicicletas (9+9), 125 alugueres de jan. a dez. 2026 (7 ativos). Data de referência dos dados: 04-12-2026, 09:00. O endpoint `atrasados` compara com a hora real, por isso o número de alugueres em atraso depende de quando é testado.
- **Convenções**: nomes em camelCase, português sem acentos, datas em ISO 8601.

### Regenerar os dados

```bash
python3 dados/gerar_dados.py
```

Gera `xml/rede.xml`, `xml/invalidos/aluguer_ativo_duplicado.xml`, `mongodb/dados/alugueres.json` e `mongodb/dados/estacoes.json`. A semente é fixa, por isso o resultado é sempre o mesmo.

---

## Parte 1 – XML e BaseX

### Vocabulário XML (XSD)

Os ficheiros são juntados com `xs:include` em `rede.xsd`. Os XML usam `xsi:noNamespaceSchemaLocation="../xsd/rede.xsd"`.

Matéria usada: tipos simples e complexos, `simpleContent` + `extension` (preço com moeda), facets (`pattern`, `enumeration`, `minInclusive`/`maxInclusive`, `minLength`/`maxLength`, `fractionDigits`), indicadores de ocorrência, tipos globais reutilizados com `type`, `xs:group`, `xs:annotation` e restrições de identidade.

**Restrição de 1 aluguer ativo por utilizador.** Os alugueres ativos ficam em `<alugueresAtivos>` e os terminados em `<historico>`. Assim, um `xs:unique` sobre `.//alugueresAtivos/aluguer` com campo `utilizador/@cc` impede que o mesmo cartão de cidadão apareça em dois alugueres ativos, mesmo em estações diferentes. O tipo de cada aluguer obriga `estado="ativo"` em `alugueresAtivos` e `concluido`/`cancelado` em `historico`.

Outras restrições em `rede.xsd`:

| Restrição | Tipo |
|---|---|
| Uma bicicleta só pode estar num aluguer ativo | `xs:unique` |
| Número do aluguer único | `xs:key` |
| Código da estação único | `xs:key` |
| Código da freguesia único | `xs:unique` |
| A estação de devolução tem de existir | `xs:keyref` |
| Exatamente 4 freguesias, cada uma com 1 ou 2 estações | `minOccurs`/`maxOccurs` |

**Validar:**
- No BaseX GUI: abrir `xquery/00_validar_xsd.xq` e executar.
- Na linha de comandos: `xmllint --noout --schema xsd/rede.xsd xml/rede.xml`

Resultado esperado: `rede.xml` válido; `aluguer_ativo_duplicado.xml` inválido com *Duplicate key-sequence ['14582367'] in unique identity-constraint 'umAluguerAtivoPorUtilizador'*.

### BaseX: base de dados

1. Abrir `basex/criar_bd.xq` no BaseX GUI e executar. Cria a BD `bicicletas` com `xml/rede.xml`.
2. As consultas de `xquery/01_…` a `04_…` podem ser corridas no GUI para as capturas de ecrã.

### REST API (RESTXQ)

1. Copiar `basex/webapp/bicicletas.xqm` para a pasta `webapp` da instalação do BaseX.
2. Iniciar o servidor HTTP: `bin/basexhttp` (ou `basexhttp.bat` no Windows).
3. Importar `postman/PEID_Bicicletas.postman_collection.json` no Postman. A variável `{{url}}` é `http://localhost:8080`.

| Método | Endpoint | Descrição |
|---|---|---|
| GET | `/bicicletas/estacoes/{codigo}/alugueres/ativos` | **Alugueres ativos por estação** |
| GET | `/bicicletas/freguesias/bicicletas-alugadas` | **Bicicletas alugadas por freguesia** |
| GET | `/bicicletas/alugueres/total` | **Total de alugueres em todas as estações** |
| GET | `/bicicletas/alugueres/ativos` | Alugueres ativos de todas as estações |
| GET | `/bicicletas/estacoes` | Estações com capacidade e taxa de ocupação |
| GET | `/bicicletas/alugueres/atrasados` | Alugueres com devolução em atraso |
| GET | `/bicicletas/utilizadores/{cc}/alugueres` | Histórico, idade e gasto de um utilizador |
| GET | `/bicicletas/estatisticas` | Estatísticas por tipo de bicicleta (some/every) |
| POST | `/bicicletas/estacoes/{codigo}/alugueres` | Criar aluguer (valida idade ≥ 16, 1 ativo por utilizador, bicicleta livre, capacidade) |
| PUT | `/bicicletas/alugueres/{numero}/devolucao` | Devolver bicicleta (passa para o histórico) |

Corpo do POST (`Content-Type: application/xml`):
```xml
<pedido><cc>13987412</cc><numeroSerie>SN-000008</numeroSerie><horas>2</horas></pedido>
```
Corpo do PUT:
```xml
<devolucao><estacao>BP0102</estacao></devolucao>
```

Os pedidos POST e PUT alteram a BD. Para repor os dados originais, basta correr outra vez `basex/criar_bd.xq`.

> Nota: os endpoints POST/PUT usam `update:output` (BaseX 9.x ou mais recente). Em versões antigas substituir por `db:output`.

---

## Parte 2 – JSON e MongoDB (Diogo)

- Dados: `mongodb/dados/alugueres.json` (utilizador e bicicleta embutidos) e `mongodb/dados/estacoes.json`. Estão em Extended JSON: as datas vêm como `{"$date": …}`, prontas a importar no Compass ou com `mongoimport --jsonArray`.
- Consultas pedidas: total de alugueres por tipo de bicicleta, alugueres por freguesia, média mensal de alugueres, freguesia com mais alugueres.
- MongoDB Atlas (cluster M0) e MongoDB Charts (dashboard com ≥ 2 visualizações).

---

## Estado

- [x] Estrutura do projeto e gerador de dados
- [x] XML Schema + XML de exemplo (válido e inválido), validados com xmllint
- [x] XQuerys e REST API (RESTXQ) + coleção Postman
- [ ] Testar a API no BaseX e tirar as capturas de ecrã (ver `relatorio/capturas.md`)
- [ ] Parte MongoDB / Atlas / Charts
- [ ] Relatório PDF
- [ ] Apresentação
