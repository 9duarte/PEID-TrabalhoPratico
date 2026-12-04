# Capturas de ecrã para o relatório

O enunciado diz que os itens sem captura de ecrã são considerados **não implementados**.
Guardar as imagens em `relatorio/capturas/` com os nomes indicados. Cada captura precisa de legenda e de uma breve descrição no relatório.

## Parte 1 – XML e BaseX (Duarte)

| # | Ficheiro | O que mostrar |
|---|---|---|
| 1 | `01_xsd_valido.png` | `xquery/00_validar_xsd.xq` no BaseX: `rede.xml` com `<status>valid</status>` |
| 2 | `02_xsd_invalido.png` | Mesmo resultado: `aluguer_ativo_duplicado.xml` inválido, com o erro do `umAluguerAtivoPorUtilizador` |
| 3 | `03_basex_bd.png` | BD `bicicletas` criada (painel Database / Properties com o `rede.xml`) |
| 4 | `04_xq_ativos_estacao.png` | Resultado de `01_alugueres_ativos_por_estacao.xq` |
| 5 | `05_xq_freguesias.png` | Resultado de `02_bicicletas_alugadas_por_freguesia.xq` |
| 6 | `06_xq_total.png` | Resultado de `03_total_alugueres.xq` |
| 7 | `07_api_ativos_estacao.png` | Postman: GET `/bicicletas/estacoes/BP0101/alugueres/ativos` + resposta |
| 8 | `08_api_freguesias.png` | Postman: GET `/bicicletas/freguesias/bicicletas-alugadas` + resposta |
| 9 | `09_api_total.png` | Postman: GET `/bicicletas/alugueres/total` + resposta |
| 10 | `10_api_extras.png` | Postman: estacoes, atrasados, utilizador, estatisticas (extra) |
| 11 | `11_api_post_201.png` | Postman: POST criar aluguer → 201 |
| 12 | `12_api_post_409.png` | Postman: POST com utilizador que já tem aluguer ativo → 409 |
| 13 | `13_api_put.png` | Postman: PUT devolução |
| 14 | `14_xq_extras.png` | Resultado de `04_extras.xq` (extra) |

## Parte 2 – MongoDB (Diogo)

| # | Ficheiro | O que mostrar |
|---|---|---|
| 15 | `15_mongo_colecoes.png` | Coleções `alugueres` e `estacoes` importadas |
| 16–19 | `16…19_mongo_consulta_N.png` | Cada uma das 4 consultas com o resultado |
| 20 | `20_atlas_cluster.png` | Cluster no Atlas com a base de dados |
| 21 | `21_charts_datasource.png` | Data source configurada |
| 22 | `22_charts_dashboard.png` | Dashboard com ≥ 2 visualizações |
