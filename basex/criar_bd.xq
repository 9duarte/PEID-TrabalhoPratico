(:~
 : Cria (ou recria) a base de dados "bicicletas" a partir de xml/rede.xml.
 : Abrir este ficheiro no BaseX GUI e executar (o caminho é relativo a este ficheiro,
 : por isso funciona em qualquer computador).
 : Correr outra vez repõe os dados originais (útil depois de testar POST/PUT).
 :)
let $xml := file:resolve-path('../xml/rede.xml', file:base-dir())
return db:create('bicicletas', $xml, 'rede.xml')
