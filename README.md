# ddl4megane

Programa de diagnostico OBD/KWP2000 feito **so** para um Renault Megane II
sedan Dynamique (plataforma X84), motor K4M 1.6 16V Hi-Flex, 2010/2011,
Brasil. Nao e uma ferramenta generica para qualquer carro.

O programa le codigos de falha de 7 centrais (motor, direcao, airbag,
painel, ar-condicionado, ABS/ESP, gestao de bateria/alternador) e
executa 3 acoes que mexem de verdade no carro: apagar codigos, calibrar a
direcao eletrica (EPS) e resetar os aprendizados do motor.

Tambem le, so leitura: identificacao de qualquer central, status do
aprendizado flex-fuel e contexto da ultima falha do motor, dados de
colisao do airbag, velocidade das rodas e dinamica do ABS/ESP, e status
do ar-condicionado. Uma auditoria completa de tudo que o DDT4ALL conhece
para este carro esta em `docs/protocolo.md` (secao 11), incluindo o que
foi decidido nao implementar (rotinas que mexem fisicamente no motor ou
no freio) e o que simplesmente nao existe neste carro.

## Avisos de seguranca

- O programa fala com a direcao eletrica e o airbag de um carro real.
  Comandos sem uso implementado (servicos `0x2E`, `0x30`, `0x3B`, `0x27`)
  sao **sempre recusados**, para qualquer central, em qualquer nivel - ver
  `lib/security/security_lock.dart` e os testes em
  `test/security/security_lock_test.dart`.
- Existem quatro niveis (Ler, Apagar, Aprender, Gravar). A seguranca de
  verdade vem da **lista de permitidos** (comando exato, por central) -
  ligar um nivel nao basta para um comando passar.
- **Gravacao no airbag fica bloqueada no codigo, sem opcao de liberar pela
  tela**, sempre. Isso foi uma decisao explicita do dono do projeto e
  continua valendo mesmo que outra central (ex: EPS) tenha GRAVAR
  liberado.
- Nenhum comando e inventado: todo endereco de central, comando e
  significado de codigo tem fonte documentada em `docs/protocolo.md` e no
  catalogo (`assets/catalogo/x84_megane2.json`). O que nao tem fonte
  confirmada aparece como "sem descricao", nunca como um palpite. Quando a
  fonte so da o nome do procedimento (ex: precondicoes de uma calibracao)
  sem bytes, isso fica marcado como "nao confirmado" na tela, nao vira
  suposicao silenciosa.
- Apagar codigos, calibrar a EPS e resetar aprendizados do motor sempre
  pedem confirmacao explicita na tela antes de enviar qualquer coisa ao
  carro, com um resumo do que vai acontecer.
- O programa nunca testa sozinho no carro - quem conecta e executa o teste
  real e o dono do projeto.

## Instalacao

Requisitos (Windows):

- [Flutter SDK](https://docs.flutter.dev/get-started/install/windows) (canal stable)
- Visual Studio (ou Build Tools) com a carga "Desenvolvimento para desktop com C++"
- Modo de Desenvolvedor do Windows ligado (Configuracoes > Privacidade e
  seguranca > Para desenvolvedores)

Depois de instalar:

```
flutter pub get
flutter test
flutter run -d windows
```

## Uso

1. Abra o aplicativo e escolha como conectar: **Simulador** (sem carro,
   com dados gravados) ou **Porta COM / Bluetooth classico** (o adaptador
   ELM327 pareado aparece como porta COM no Windows).
2. **Teste do adaptador:** envia comandos AT que nao gravam nada no
   adaptador (cabecalho, filtro, controle de fluxo, mensagens longas) e
   mostra o que ele aceita, recusa ou nao responde.
3. **Identificacao das centrais:** tenta conectar a cada central do
   catalogo (motor, direcao, airbag, painel, ar-condicionado, ABS/ESP,
   gestao de bateria/alternador), uma por vez, com tempo limite - uma
   central sem resposta nao trava as outras. Centrais com dados extra
   tem um icone de atalho: airbag (dados de colisao), ABS/ESP
   (velocidade das rodas/dinamica) e ar-condicionado (status).
4. **Leitura de codigos:** mostra os codigos encontrados com a descricao
   do catalogo (ou "sem descricao", se nao houver fonte confirmada) ao
   lado da resposta bruta do adaptador. Na mesma tela, um botao deixa
   **apagar os codigos** dessa central (pede confirmacao antes).
5. **Direcao eletrica (EPS):** tem uma tela propria que, ao abrir, ja
   mostra o status de calibracao e todos os outros dados ao vivo da
   central (angulo, torque, temperatura, etc) - sem rodar a calibracao
   sozinha. Um botao separado executa a calibracao de verdade (pede
   confirmacao antes).
6. **Motor:** alem de ler/apagar codigos, tem telas para **dados ao vivo**
   (rotacao, temperaturas, pressoes - formato proprietario Renault, este
   motor nao responde a PIDs OBD-II padrao), **status flex-fuel**
   (aprendizado do teor de alcool), **contexto da ultima falha**
   ("freeze frame": como o motor estava no instante da falha e pouco
   antes) e para **resetar todos os aprendizados** (nao existe comando so
   para a borboleta - este reseta borboleta, marcha lenta, mistura e
   couplemetro juntos).
7. **Relatorio:** mostra as falhas encontradas em cada central visitada
   nesta sessao (codigo, descricao, fonte), o caminho do log automatico
   com um botao para abrir o arquivo (ver abaixo), e um botao para
   **extrair um relatorio** em texto com os codigos e as informacoes de
   cada um - pronto para pesquisar ou levar a uma oficina.
8. **Relatorios anteriores:** na tela inicial, antes de conectar, um
   atalho lista todos os relatorios ja extraidos (do mais novo para o
   mais antigo) - da pra abrir qualquer um sem precisar conectar no
   carro de novo.

A sessao de diagnostico so e reaberta quando troca de central ou passa
muito tempo sem comando - reabrir sessao a toa entre dois comandos na
mesma central reseta o estado de rotinas em andamento (ver
`docs/protocolo.md`, secao sobre o bug corrigido na calibracao da EPS).

### Log automatico em arquivo

Toda sessao grava, em tempo real, cada comando e resposta numa subpasta
`logs` dentro da pasta onde o `.exe` esta rodando
(`logs/sessao_AAAAMMDD_HHMMSS.log`) - sobrevive a queda de conexao ou
travamento do app, para analisar depois. Nao depende de nenhuma acao do
usuario. O relatorio extraido pela tela de Relatorio ("Extrair
relatorio") grava numa subpasta `relatorios` no mesmo lugar, e fica
disponivel depois pela tela "Relatorios anteriores".

Isso e de proposito: a pasta "Documentos" do Windows costuma estar
redirecionada para o OneDrive, o que sincronizaria o log para a nuvem
sem avisar. Se a pasta de instalacao nao puder ser escrita (ex:
instalado em "Program Files"), o app cai de volta para "Documentos"
automaticamente - o caminho exato usado sempre aparece na tela de
Relatorio.

### Problemas de conexao (porta COM / Bluetooth)

Se a conexao cair e nao for mais possivel reconectar:

1. Toque em **Desconectar** (icone no topo das telas principais) antes de
   tentar de novo - isso libera a porta de verdade.
2. Se mesmo assim nao conectar, o Windows pode ter travado a porta a
   nivel de sistema (problema comum e documentado com adaptadores ELM327
   por Bluetooth, nao e bug deste app) - va em Configuracoes >
   Bluetooth e outros dispositivos > Mais opcoes de Bluetooth > aba COM,
   confira qual porta esta marcada como "Saida" (e nao "Entrada"), ou
   remova e pareie o adaptador de novo.
3. Detalhes tecnicos dos bugs corrigidos nesta area estao em
   `docs/protocolo.md`, secao 12.

### Simulador

O aplicativo inteiro pode ser usado sem carro nenhum, escolhendo
"Simulador" na tela de conexao. Ha 4 cenarios prontos:

- **Tudo normal** - todas as centrais respondem, com os codigos conhecidos
  do carro (motor, painel, direcao).
- **Clone com limitacoes** - reproduz o problema real ja visto com o
  adaptador: alguns comandos AT avancados sao recusados e a direcao
  devolve `WRONG RESPONSE` ao pedido de leitura de falhas.
- **Uma central nao responde** - o painel fica sem resposta em qualquer
  velocidade, sem travar a identificacao das outras centrais.
- **Queda de conexao** - simula o Bluetooth caindo no meio da sessao.

### Catalogo editavel

O catalogo das centrais e dos codigos conhecidos (`assets/catalogo/x84_megane2.json`)
e copiado, na primeira execucao, para uma pasta de dados do usuario e pode
ser editado ali sem recompilar o aplicativo (o caminho exato aparece em
`CatalogService.overrideFilePath()`).

## Arquitetura

```
packages/obd_protocol/   Protocolo (ELM327, CAN multi-quadro via texto do
                          adaptador, KWP2000, DTC) - pacote Dart puro, sem
                          Flutter, testado sozinho.
lib/security/             Trava de seguranca: lista de permitidos e niveis.
lib/catalog/              Catalogo fixo do X84 (centrais + codigos), com fonte.
lib/connection/           Conexao: porta COM/Bluetooth classico e simulador,
                          atras da mesma interface (ObdTransport).
lib/services/             Orquestra identificacao de centrais e leitura de codigos.
lib/logging/              Registro de comandos/respostas e exportacao do relatorio.
lib/screens/              Telas.
```

O protocolo (`packages/obd_protocol`) nao depende do Flutter, para poder
ser testado sozinho e reaproveitado se o projeto rodar em outra plataforma
depois (ex: Linux).

## Testes

```
flutter test                                  # app inteiro
dart test packages/obd_protocol               # so o protocolo
```

`flutter analyze` e `flutter test` devem rodar sem erro antes de qualquer
commit.

## O que nao vai para o repositorio

- O banco de dados de centrais do DDT4ALL (`ecu.zip`, pastas `json/` e
  `vehicles/`) - tem origem na Renault, so e lido localmente como
  referencia (ver `.gitignore`).
- Chassi, relatorios do carro, senhas ou chaves.

## Licenca e referencias

O codigo deste projeto foi escrito do zero. O [DDT4ALL](https://github.com/cedricp/ddt4all)
(GPL-3.0) foi usado so como referencia para entender o protocolo e os
enderecos das centrais do X84 - nenhum trecho do codigo dele foi copiado.
As fontes de cada dado de protocolo estao documentadas em
`docs/protocolo.md`.
