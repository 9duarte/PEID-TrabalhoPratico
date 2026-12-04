(:~
 : Valida os documentos XML de exemplo contra o XML Schema (xsd/rede.xsd).
 : - xml/rede.xml                              -> deve ser VÁLIDO
 : - xml/invalidos/aluguer_ativo_duplicado.xml -> deve ser INVÁLIDO
 :   (utilizador com 2 alugueres ativos: viola o xs:unique "umAluguerAtivoPorUtilizador")
 :)
let $xsd := file:resolve-path('../xsd/rede.xsd', file:base-dir())
for $ficheiro in ('../xml/rede.xml', '../xml/invalidos/aluguer_ativo_duplicado.xml')
let $xml := file:resolve-path($ficheiro, file:base-dir())
return
  <validacao ficheiro="{ $ficheiro }">{
    validate:xsd-report($xml, $xsd)
  }</validacao>
