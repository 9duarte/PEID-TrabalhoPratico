(:~
 : Quantidade de bicicletas alugadas (alugueres ativos) por freguesia.
 :)
<bicicletasAlugadasPorFreguesia>{
  for $f in collection('bicicletas')/rede/freguesia
  let $ativos := $f/estacao/alugueresAtivos/aluguer
  order by count($ativos) descending
  return
    <freguesia nome="{ $f/@nome }"
               bicicletasAlugadas="{ count($ativos) }"
               eletricas="{ count($ativos[bicicleta/tipo = 'eletrica']) }"
               convencionais="{ count($ativos[bicicleta/tipo = 'convencional']) }"/>
}</bicicletasAlugadasPorFreguesia>
