(:~
 : Consultas extra (enriquecimento do domínio) que mostram outra matéria das aulas:
 : funções definidas pelo utilizador, expressões quantificadas (some/every),
 : if-then-else, variável posicional "at" e funções pré-definidas.
 :)
declare function local:idade($nascimento as xs:date) as xs:integer {
  let $hoje := current-date()
  let $anos := year-from-date($hoje) - year-from-date($nascimento)
  return
    if (format-date($hoje, '[M01][D01]') lt format-date($nascimento, '[M01][D01]'))
    then $anos - 1 else $anos
};

let $rede := collection('bicicletas')/rede
let $alugueres := $rede//aluguer
return
  <extras>
    <!-- Verificações com expressões quantificadas -->
    <verificacoes
      todosUtilizadoresTem16Anos="{
        every $n in $alugueres/utilizador/dataNascimento satisfies local:idade(xs:date($n)) ge 16
      }"
      existeEstacaoCheia="{
        some $e in $rede//estacao satisfies count($e/alugueresAtivos/aluguer) ge xs:integer($e/capacidade)
      }"/>

    <!-- Top 5 utilizadores com mais alugueres (variável posicional "at") -->
    <topUtilizadores>{
      let $ranking :=
        for $cc in distinct-values($alugueres/utilizador/@cc)
        let $doUtilizador := $alugueres[utilizador/@cc = $cc]
        order by count($doUtilizador) descending
        return $doUtilizador[1]/utilizador
      for $u at $pos in subsequence($ranking, 1, 5)
      return
        <utilizador posicao="{ $pos }" nome="{ $u/nome }" idade="{ local:idade(xs:date($u/dataNascimento)) }"
                    alugueres="{ count($alugueres[utilizador/@cc = $u/@cc]) }"/>
    }</topUtilizadores>

    <!-- Bicicletas elétricas com bateria baixa (if-then-else) -->
    <bateriaEletricas>{
      for $b in $alugueres/bicicleta[tipo = 'eletrica']
      group by $serie := $b/@numeroSerie
      let $bateria := xs:integer($b[1]/bateria)
      order by $bateria
      return
        <bicicleta numeroSerie="{ $serie }" bateria="{ $bateria }"
                   alerta="{ if ($bateria lt 50) then 'carregar' else 'ok' }"/>
    }</bateriaEletricas>

    <!-- Receita por mês -->
    <receitaMensal>{
      for $a in $alugueres
      group by $mes := substring($a/dataLevantamento, 1, 7)
      order by $mes
      return <mes valor="{ $mes }" alugueres="{ count($a) }" receita="{ sum($a/preco) }"/>
    }</receitaMensal>
  </extras>
