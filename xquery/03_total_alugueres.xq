(:~
 : Total de alugueres em todas as estações, com o detalhe por estado e por estação.
 :)
let $todos := collection('bicicletas')//aluguer
return
  <totalAlugueres total="{ count($todos) }">
    <porEstado>{
      for $estado in distinct-values($todos/@estado)
      return <estado nome="{ $estado }" total="{ count($todos[@estado = $estado]) }"/>
    }</porEstado>
    <porEstacao>{
      for $e in collection('bicicletas')//estacao
      return <estacao codigo="{ $e/@codigo }" total="{ count($e//aluguer) }"/>
    }</porEstacao>
  </totalAlugueres>
