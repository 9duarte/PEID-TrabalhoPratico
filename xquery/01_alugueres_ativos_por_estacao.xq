(:~
 : Alugueres ativos por estação (expressão FLWOR + constructors).
 : Requer a base de dados "bicicletas" (basex/criar_bd.xq).
 :)
<alugueresAtivosPorEstacao>{
  for $estacao in collection('bicicletas')//estacao
  let $ativos := $estacao/alugueresAtivos/aluguer
  order by $estacao/@codigo
  return
    <estacao codigo="{ $estacao/@codigo }" nome="{ $estacao/nome }"
             freguesia="{ $estacao/../@nome }" total="{ count($ativos) }">{
      for $a in $ativos
      order by xs:dateTime($a/dataLevantamento)
      return
        <aluguer numero="{ $a/@numero }">
          <utilizador>{ $a/utilizador/nome/text() }</utilizador>
          <bicicleta tipo="{ $a/bicicleta/tipo }">{ data($a/bicicleta/@numeroSerie) }</bicicleta>
          { $a/dataLevantamento, $a/dataDevolucaoPrevista }
        </aluguer>
    }</estacao>
}</alugueresAtivosPorEstacao>
