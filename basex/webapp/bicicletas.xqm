(:~
 : REST API da rede de bicicletas partilhadas (BaseX + RESTXQ).
 :
 : Instalação: copiar este ficheiro para a pasta "webapp" da instalação do BaseX,
 : criar a base de dados "bicicletas" (ver basex/criar_bd.xq) e iniciar o
 : servidor HTTP (bin/basexhttp). URL base: http://localhost:8080
 :
 : Endpoints pedidos no enunciado:
 :   GET  /bicicletas/estacoes/{codigo}/alugueres/ativos  alugueres ativos de uma estação
 :   GET  /bicicletas/freguesias/bicicletas-alugadas      bicicletas alugadas por freguesia
 :   GET  /bicicletas/alugueres/total                     total de alugueres em todas as estações
 :
 : Endpoints extra (enriquecimento do domínio):
 :   GET  /bicicletas/alugueres/ativos                    alugueres ativos de todas as estações
 :   GET  /bicicletas/estacoes                            estações com capacidade e ocupação
 :   GET  /bicicletas/alugueres/atrasados                 alugueres ativos com devolução em atraso
 :   GET  /bicicletas/utilizadores/{cc}/alugueres         histórico de um utilizador
 :   GET  /bicicletas/estatisticas                        estatísticas por tipo de bicicleta e receita
 :   POST /bicicletas/estacoes/{codigo}/alugueres         criar um aluguer (com validações)
 :   PUT  /bicicletas/alugueres/{numero}/devolucao        devolver uma bicicleta
 :)
module namespace bike = 'http://www.estg.ipp.pt/peid/bicicletas';

declare namespace http = 'http://expath.org/ns/http-client';

(: Nome da base de dados criada no BaseX :)
declare variable $bike:BD := 'bicicletas';

(: Idade mínima para alugar uma bicicleta :)
declare variable $bike:IDADE-MINIMA := 16;

(: Preço por hora de cada tipo de bicicleta :)
declare variable $bike:TARIFA := map { 'convencional': 1.00, 'eletrica': 2.00 };


(: ======================================================================
   Funções auxiliares (user-defined functions - Aula 6)
   ====================================================================== :)

(:~ Raiz do documento guardado na base de dados. :)
declare function bike:rede() as element(rede) {
  collection($bike:BD)/rede
};

(:~ Resposta de erro com o código HTTP indicado. :)
declare function bike:erro($codigo as xs:integer, $mensagem as xs:string) as item()+ {
  <rest:response>
    <http:response status="{ $codigo }"/>
  </rest:response>,
  <erro codigo="{ $codigo }">{ $mensagem }</erro>
};

(:~ Idade (em anos) de uma pessoa numa determinada data. :)
declare function bike:idade($nascimento as xs:date, $em as xs:date) as xs:integer {
  let $anos := year-from-date($em) - year-from-date($nascimento)
  return
    if (month-from-date($em) * 100 + day-from-date($em)
        lt month-from-date($nascimento) * 100 + day-from-date($nascimento))
    then $anos - 1
    else $anos
};

(:~ Data/hora atual sem fuso horário (mesmo formato dos dados). :)
declare function bike:agora() as xs:dateTime {
  xs:dateTime(substring(string(current-dateTime()), 1, 19))
};

(:~ Preço de um aluguer: horas x tarifa do tipo de bicicleta (mínimo 0,50 €). :)
declare function bike:preco($tipo as xs:string, $inicio as xs:dateTime, $fim as xs:dateTime) as xs:decimal {
  let $horas := ($fim - $inicio) div xs:dayTimeDuration('PT1H')
  return round(max((0.5, $horas * $bike:TARIFA($tipo))), 2)
};

(:~ Resumo de um aluguer (usado nas listagens). :)
declare function bike:resumo($a as element(aluguer)) as element(aluguer) {
  <aluguer numero="{ $a/@numero }" estado="{ $a/@estado }"
           estacao="{ $a/ancestor::estacao/@codigo }">
    <utilizador cc="{ $a/utilizador/@cc }">{ $a/utilizador/nome/text() }</utilizador>
    <bicicleta numeroSerie="{ $a/bicicleta/@numeroSerie }" tipo="{ $a/bicicleta/tipo }">{
      $a/bicicleta/marca || ' ' || $a/bicicleta/modelo
    }</bicicleta>
    { $a/dataLevantamento, $a/dataDevolucaoPrevista, $a/dataDevolucaoEfetiva,
      $a/estacaoDevolucao, $a/preco }
  </aluguer>
};


(: ======================================================================
   1) Alugueres ativos por estação
   ====================================================================== :)

declare
  %rest:path('/bicicletas/estacoes/{$codigo}/alugueres/ativos')
  %rest:GET
function bike:alugueres-ativos-estacao($codigo as xs:string) {
  let $estacao := bike:rede()//estacao[@codigo = upper-case($codigo)]
  return
    if (empty($estacao)) then
      bike:erro(404, 'A estação ' || $codigo || ' não existe.')
    else
      <alugueresAtivos estacao="{ $estacao/@codigo }" nome="{ $estacao/nome }"
                       freguesia="{ $estacao/../@nome }"
                       total="{ count($estacao/alugueresAtivos/aluguer) }">{
        for $a in $estacao/alugueresAtivos/aluguer
        order by xs:dateTime($a/dataLevantamento)
        return $a
      }</alugueresAtivos>
};

(:~ Extra: alugueres ativos de todas as estações, agrupados por estação. :)
declare
  %rest:path('/bicicletas/alugueres/ativos')
  %rest:GET
function bike:alugueres-ativos() {
  let $rede := bike:rede()
  return
    <alugueresAtivos total="{ count($rede//alugueresAtivos/aluguer) }">{
      for $e in $rede//estacao
      return
        <estacao codigo="{ $e/@codigo }" nome="{ $e/nome }" freguesia="{ $e/../@nome }"
                 total="{ count($e/alugueresAtivos/aluguer) }">{
          for $a in $e/alugueresAtivos/aluguer
          return bike:resumo($a)
        }</estacao>
    }</alugueresAtivos>
};


(: ======================================================================
   2) Quantidade de bicicletas alugadas por freguesia
   ====================================================================== :)

declare
  %rest:path('/bicicletas/freguesias/bicicletas-alugadas')
  %rest:GET
function bike:bicicletas-alugadas-freguesia() {
  let $rede := bike:rede()
  return
    <bicicletasAlugadas total="{ count($rede//alugueresAtivos/aluguer) }">{
      for $f in $rede/freguesia
      let $ativos := $f/estacao/alugueresAtivos/aluguer
      order by count($ativos) descending, $f/@nome
      return
        <freguesia codigo="{ $f/@codigo }" nome="{ $f/@nome }"
                   bicicletasAlugadas="{ count($ativos) }"
                   convencionais="{ count($ativos[bicicleta/tipo = 'convencional']) }"
                   eletricas="{ count($ativos[bicicleta/tipo = 'eletrica']) }"
                   totalAlugueresHistorico="{ count($f/estacao//aluguer) }">{
          for $e in $f/estacao
          return
            <estacao codigo="{ $e/@codigo }" nome="{ $e/nome }"
                     bicicletasAlugadas="{ count($e/alugueresAtivos/aluguer) }"/>
        }</freguesia>
    }</bicicletasAlugadas>
};


(: ======================================================================
   3) Total de alugueres em todas as estações
   ====================================================================== :)

declare
  %rest:path('/bicicletas/alugueres/total')
  %rest:GET
function bike:total-alugueres() {
  let $rede := bike:rede()
  let $todos := $rede//aluguer
  return
    <totalAlugueres total="{ count($todos) }"
                    ativos="{ count($todos[@estado = 'ativo']) }"
                    concluidos="{ count($todos[@estado = 'concluido']) }"
                    cancelados="{ count($todos[@estado = 'cancelado']) }">{
      for $e in $rede//estacao
      let $n := count($e//aluguer)
      order by $n descending
      return
        <estacao codigo="{ $e/@codigo }" nome="{ $e/nome }" freguesia="{ $e/../@nome }"
                 total="{ $n }"/>
    }</totalAlugueres>
};


(: ======================================================================
   Endpoints extra (enriquecimento do domínio)
   ====================================================================== :)

(:~ Estações com capacidade, bicicletas alugadas e taxa de ocupação. :)
declare
  %rest:path('/bicicletas/estacoes')
  %rest:GET
function bike:estacoes() {
  <estacoes>{
    for $e in bike:rede()//estacao
    let $alugadas := count($e/alugueresAtivos/aluguer)
    let $capacidade := xs:integer($e/capacidade)
    return
      <estacao codigo="{ $e/@codigo }" freguesia="{ $e/../@nome }">
        { $e/nome, $e/localizacao, $e/capacidade }
        <bicicletasAlugadas>{ $alugadas }</bicicletasAlugadas>
        <ocupacao unidade="%">{ round($alugadas div $capacidade * 100, 1) }</ocupacao>
        <cheia>{ $alugadas ge $capacidade }</cheia>
      </estacao>
  }</estacoes>
};

(:~ Alugueres ativos cuja devolução prevista já passou. :)
declare
  %rest:path('/bicicletas/alugueres/atrasados')
  %rest:GET
function bike:alugueres-atrasados() {
  let $agora := bike:agora()
  let $atrasados := bike:rede()//alugueresAtivos/aluguer
                      [xs:dateTime(dataDevolucaoPrevista) lt $agora]
  return
    <alugueresAtrasados dataConsulta="{ $agora }" total="{ count($atrasados) }">{
      for $a in $atrasados
      let $atraso := $agora - xs:dateTime($a/dataDevolucaoPrevista)
      order by $atraso descending
      return
        <aluguer numero="{ $a/@numero }" estacao="{ $a/ancestor::estacao/@codigo }"
                 minutosAtraso="{ $atraso div xs:dayTimeDuration('PT1M') }">
          <utilizador cc="{ $a/utilizador/@cc }">{ $a/utilizador/nome/text() }</utilizador>
          { $a/utilizador/telefone, $a/dataDevolucaoPrevista }
        </aluguer>
    }</alugueresAtrasados>
};

(:~ Histórico de alugueres de um utilizador (com idade e gasto total). :)
declare
  %rest:path('/bicicletas/utilizadores/{$cc}/alugueres')
  %rest:GET
function bike:alugueres-utilizador($cc as xs:string) {
  let $alugueres := bike:rede()//aluguer[utilizador/@cc = $cc]
  let $u := ($alugueres/utilizador)[1]
  return
    if (empty($u)) then
      bike:erro(404, 'Não existe nenhum utilizador com o cartão de cidadão ' || $cc || '.')
    else
      <utilizador cc="{ $cc }"
                  idade="{ bike:idade(xs:date($u/dataNascimento), current-date()) }"
                  totalAlugueres="{ count($alugueres) }"
                  temAluguerAtivo="{ some $a in $alugueres satisfies $a/@estado = 'ativo' }"
                  totalGasto="{ sum($alugueres/preco) }">
        { $u/nome, $u/email, $u/telefone }
        <alugueres>{
          for $a in $alugueres
          order by xs:dateTime($a/dataLevantamento) descending
          return bike:resumo($a)
        }</alugueres>
      </utilizador>
};

(:~ Estatísticas por tipo de bicicleta (usa expressões quantificadas - Aula 6). :)
declare
  %rest:path('/bicicletas/estatisticas')
  %rest:GET
function bike:estatisticas() {
  let $todos := bike:rede()//aluguer
  let $concluidos := $todos[@estado = 'concluido']
  return
    <estatisticas totalAlugueres="{ count($todos) }"
                  receitaTotal="{ sum($todos/preco) }"
                  todasEletricasComBateria="{
                    every $b in $todos/bicicleta[tipo = 'eletrica'] satisfies exists($b/bateria)
                  }"
                  existemAlugueresCancelados="{
                    some $a in $todos satisfies $a/@estado = 'cancelado'
                  }">{
      for $tipo in distinct-values($todos/bicicleta/tipo)
      let $doTipo := $todos[bicicleta/tipo = $tipo]
      let $duracoes :=
        for $a in $doTipo[@estado = 'concluido']
        return (xs:dateTime($a/dataDevolucaoEfetiva) - xs:dateTime($a/dataLevantamento))
               div xs:dayTimeDuration('PT1M')
      order by $tipo
      return
        <tipo nome="{ $tipo }"
              alugueres="{ count($doTipo) }"
              percentagem="{ round(count($doTipo) div count($todos) * 100, 1) }"
              receita="{ sum($doTipo/preco) }"
              duracaoMediaMinutos="{ round(avg($duracoes)) }"
              bicicletasDiferentes="{ count(distinct-values($doTipo/bicicleta/@numeroSerie)) }"/>
    }</estatisticas>
};


(: ======================================================================
   POST e PUT - alterar os dados (XQuery Update)
   Depois de testar, pode-se repor os dados correndo outra vez basex/criar_bd.xq
   ====================================================================== :)

(:~
 : Cria um aluguer na estação indicada. Corpo do pedido (application/xml):
 :   <pedido><cc>12345678</cc><numeroSerie>SN-000001</numeroSerie><horas>2</horas></pedido>
 : Valida: estação existe, utilizador e bicicleta registados, idade mínima,
 : 1 aluguer ativo por utilizador, bicicleta livre e capacidade da estação.
 :)
declare
  %updating
  %rest:path('/bicicletas/estacoes/{$codigo}/alugueres')
  %rest:POST('{$corpo}')
  %rest:consumes('application/xml', 'text/xml')
function bike:criar-aluguer($codigo as xs:string, $corpo) {
  let $rede := bike:rede()
  let $estacao := $rede//estacao[@codigo = upper-case($codigo)]
  let $cc := normalize-space($corpo//cc)
  let $serie := normalize-space($corpo//numeroSerie)
  let $horas := if ($corpo//horas castable as xs:decimal) then xs:decimal($corpo//horas) else 1
  let $utilizador := ($rede//utilizador[@cc = $cc])[1]
  let $bicicleta := ($rede//bicicleta[@numeroSerie = $serie])[1]
  let $agora := bike:agora()
  return
    if (empty($estacao)) then
      update:output(bike:erro(404, 'A estação ' || $codigo || ' não existe.'))
    else if (empty($utilizador)) then
      update:output(bike:erro(404, 'Utilizador ' || $cc || ' não registado.'))
    else if (empty($bicicleta)) then
      update:output(bike:erro(404, 'Bicicleta ' || $serie || ' não existe.'))
    else if (bike:idade(xs:date($utilizador/dataNascimento), current-date()) lt $bike:IDADE-MINIMA) then
      update:output(bike:erro(403, 'O utilizador tem menos de ' || $bike:IDADE-MINIMA || ' anos.'))
    else if (exists($rede//alugueresAtivos/aluguer[utilizador/@cc = $cc])) then
      update:output(bike:erro(409, 'O utilizador ' || $cc || ' já tem um aluguer ativo.'))
    else if (exists($rede//alugueresAtivos/aluguer[bicicleta/@numeroSerie = $serie])) then
      update:output(bike:erro(409, 'A bicicleta ' || $serie || ' já está alugada.'))
    else if (count($estacao/alugueresAtivos/aluguer) ge xs:integer($estacao/capacidade)) then
      update:output(bike:erro(409, 'A estação ' || $codigo || ' atingiu a capacidade máxima.'))
    else
      let $numero := max($rede//aluguer/@numero) + 1
      let $prevista := $agora + $horas * xs:dayTimeDuration('PT1H')
      let $novo :=
        <aluguer numero="{ $numero }" estado="ativo">
          { $utilizador, $bicicleta }
          <dataLevantamento>{ $agora }</dataLevantamento>
          <dataDevolucaoPrevista>{ $prevista }</dataDevolucaoPrevista>
          <preco moeda="EUR">{ bike:preco($bicicleta/tipo, $agora, $prevista) }</preco>
        </aluguer>
      return (
        insert node $novo as last into $estacao/alugueresAtivos,
        update:output((
          <rest:response><http:response status="201"/></rest:response>,
          <aluguerCriado estacao="{ $estacao/@codigo }">{ $novo }</aluguerCriado>
        ))
      )
};

(:~
 : Devolve a bicicleta de um aluguer ativo: passa-o para o histórico da estação
 : com estado "concluido", data de devolução efetiva e preço final.
 : Corpo do pedido (application/xml): <devolucao><estacao>BP0102</estacao></devolucao>
 :)
declare
  %updating
  %rest:path('/bicicletas/alugueres/{$numero}/devolucao')
  %rest:PUT('{$corpo}')
  %rest:consumes('application/xml', 'text/xml')
function bike:devolver($numero as xs:string, $corpo) {
  let $rede := bike:rede()
  let $a := $rede//alugueresAtivos/aluguer[@numero = $numero]
  let $destino := upper-case(normalize-space($corpo//estacao))
  let $agora := bike:agora()
  return
    if (empty($a)) then
      update:output(bike:erro(404, 'Não existe nenhum aluguer ativo com o número ' || $numero || '.'))
    else if (empty($rede//estacao[@codigo = $destino])) then
      update:output(bike:erro(404, 'A estação de devolução ' || $destino || ' não existe.'))
    else
      let $concluido :=
        <aluguer numero="{ $a/@numero }" estado="concluido">
          { $a/utilizador, $a/bicicleta, $a/dataLevantamento, $a/dataDevolucaoPrevista }
          <dataDevolucaoEfetiva>{ $agora }</dataDevolucaoEfetiva>
          <estacaoDevolucao>{ $destino }</estacaoDevolucao>
          <preco moeda="EUR">{
            bike:preco($a/bicicleta/tipo, xs:dateTime($a/dataLevantamento), $agora)
          }</preco>
        </aluguer>
      return (
        delete node $a,
        insert node $concluido as last into $a/ancestor::estacao/historico,
        update:output(<aluguerConcluido>{ $concluido }</aluguerConcluido>)
      )
};
