# Protocolo - Renault Megane II (X84)

Este documento reune os dados de protocolo usados pelo aplicativo nesta
etapa, com a fonte de cada um. Nenhum dado aqui foi copiado do codigo do
DDT4ALL (GPL-3.0) - os valores (enderecos, comandos, nomes de campo) foram
lidos e transcritos manualmente a partir dos arquivos indicados, e a logica
do nosso programa foi escrita do zero.

O banco de dados de centrais do DDT4ALL (`ecu.zip` e as pastas `json/`,
`vehicles/`) tem origem na Renault e **nao esta neste repositorio** (ver
`.gitignore`). As referencias abaixo apontam para arquivos dentro desse
pacote, que ficam em `C:\Program Files\DDT4ALL\` nesta maquina.

## 1. Inicializacao do ELM327

Comandos AT usados na configuracao basica e no "teste do adaptador" (nenhum
grava nada no adaptador - nenhum `AT PP`/`AT BRD`):

| Comando | Para que serve |
|---|---|
| `ATZ` | Reseta o adaptador |
| `ATE0` | Desliga eco do comando enviado |
| `ATL0` | Desliga quebra de linha extra |
| `ATS0` | Desliga espacos na resposta |
| `ATH0` / `ATH1` | Desliga/liga cabecalho CAN na resposta |
| `ATCAF0` / `ATCAF1` | Desliga/liga formatacao automatica CAN |
| `ATAL` | Permite respostas CAN maiores que 7 bytes (mensagens longas) |
| `ATCFC0` / `ATCFC1` | Desliga/liga controle de fluxo automatico |
| `ATSP6` / `ATSP8` | Seleciona protocolo CAN 11 bits, 500 kbps / 250 kbps |
| `ATSH<end>` | Define o endereco CAN de envio (cabecalho) |
| `ATCRA<end>` | Filtra respostas so do endereco indicado |
| `ATFCSH` / `ATFCSD` / `ATFCSM` | Parametros do quadro de controle de fluxo |

Fonte: `C:\Program Files\DDT4ALL\src\ddt4all\core\elm\elm.py`, funcoes
`init_can()` (~linha 1622), `set_can_addr()` (~linha 1652) e `send_raw()`
(~linha 1512). Os nomes e numeros exatos dos comandos AT tambem constam na
folha de dados publica do chip ELM327 (nao e informacao exclusiva da
Renault).

## 2. Sessao de diagnostico e pedidos usados nesta etapa

| Funcao | Comando | Onde foi confirmado |
|---|---|---|
| Abrir sessao | `10 C0` | `elm.py`, `ecu_file.py` `is_responding()`/`connect_to_hardware()` (~linha 235-329): `10C0` e chamada no codigo de "sessao classica Renault/PSA" |
| Identificacao | `21 80` | `ecu_scanner.py` `identify_old()` (~linha 46-73), interpretada em `check_ecu()` (~linha 488-524) |
| Ler codigos de falha | `17 FF 00` | Estrutura do servico `0x17` (ReadDiagnosticTroubleCodesByStatus) presente nos arquivos de central (ex: `DAE_X84_Serie_V1.json`), com campos `FirstDTC`/`NDTC`/`MoreDTC`/`DTC status` |
| Apagar codigos | `14 FF 00` | Nao usado nesta etapa (bloqueado pela trava) |

Interpretado o formato padrao do servico `0x17` do KWP2000 (ISO 14230-3,
publico) como: `[numeroDeFalhas, (byteAlto, byteBaixo, status) x N]`. Isso
bate com os nomes de campo encontrados no arquivo da central de direcao,
mas a contagem exata so fica confirmada comparando com a resposta real do
carro - por isso a tela de leitura sempre mostra a resposta bruta ao lado.

## 3. Enderecos CAN das centrais do X84 usadas nesta etapa

| Central | Envio (tx) | Resposta (rx) | Endereco funcional | Arquivo de origem |
|---|---|---|---|---|
| Motor | `7E0` | `7E8` | `7A` | `S3000_AD_CAN_3_X84_FLEXFUEL.json` / `S3000_AD_CAN_4_X84_FLEXFUEL.json` (dentro de `ecu.zip`) |
| Direcao eletrica (EPS) | `742` | `762` | `04` | `DAE_X84_Serie_V1.json` |
| Airbag | `752` | `772` | `2C` | `ACU4_X84_MK2.json` |
| Painel / BSI (UCH) | `745` | `765` | `26` | `UCH_84_J84_05_00.json` / `UCH_84P2_85_V9_3.json` |
| Ar-condicionado | `744` | `764` | `29` | `Clim_X84_SERIE.json` |

`7E0`/`7E8` tambem e o endereco padrao OBD-II (ISO 15765-4), confirmado de
forma independente do DDT4ALL.

### Sobre a velocidade de barramento (500 kbps vs 250 kbps)

Os arquivos de airbag e ar-condicionado trazem um campo `"baudrate": 10400`
junto com `"protocol": "CAN"`. Isso **nao e** uma taxa de linha K (KWP2000
classico serial) - e um valor-sentinela que o proprio DDT4ALL usa para
dizer "velocidade de barramento CAN desconhecida, sondar". Fonte:
`C:\Program Files\DDT4ALL\src\ddt4all\core\ecu\ecu_file.py`, comentario nas
linhas ~269-273 ("10400 is a K-line rate, not a CAN one: the bus speed is
unknown here. Let set_can_addr() probe..."). Por isso o aplicativo sonda a
velocidade (`ATSP6` = 500 kbps, depois `ATSP8` = 250 kbps) em vez de supor
um numero fixo - ver `Elm327Driver.connectToCanEcu` em
`packages/obd_protocol/lib/src/elm327/elm327_driver.dart`.

Nenhuma central usada nesta etapa fala KWP2000 classico em linha K serial -
isso so existe no DDT4ALL para outras plataformas/centrais (ex:
`AB70_X65.json`, que tem `"protocol": "KWP2000"`, `"fastinit"`, `"kw1"`,
`"kw2"` - nao usada aqui).

## 4. Direcao eletrica (EPS) - nota sobre o problema relatado

O arquivo `DAE_X84_Serie_V1.json` (o mesmo que o usuario ja usava a mao no
DDT4ALL) lista 4 formas de abrir sessao: `10 81`, `10 86`, `10 C0`, `10 FA`.
Esta etapa usa **so `10 C0`**, por decisao conservadora (ver conversa do
projeto) - as outras tres nao estao na lista de permitidos. O `WRONG
RESPONSE` relatado ao pedir `17 FF 00` apos `10 C0` pode ter sido por causa
disso (sessao errada para leitura de falhas) ou por limitacao do adaptador
clone - nao foi confirmado, e fica para investigar no teste real.

Identificacao da central (autoident em `DAE_X84_Serie_V1.json`): fornecedor
`DZ9`, software `8341`, versoes `0011`/`0012` - tipico de EPS
Nissan/JTEKT usada na plataforma do Megane II. O nome do arquivo bate com a
plataforma X84, mas nao ha campo que confirme a variante exata (sedan
Dynamique Hi-Flex 2010/2011) - isso so e confirmado lendo a resposta real
da central ao pedido `21 80`.

### Nao reabrir sessao a toa (bug corrigido)

No teste real, calibrar (`31 01 00`) e depois consultar o status (`31 01 01`)
sempre devolvia "Routine not activated", mesmo logo apos calibrar. Causa:
o app reabria a sessao `10 C0` antes de cada comando, e reabrir uma sessao
de diagnostico reseta o estado de rotinas em andamento na central (padrao
UDS/KWP2000). O proprio DDT4ALL evita isso de proposito - variavel
`self.currentsession` em `C:\Program Files\DDT4ALL\src\ddt4all\ui\parameters\param_widget.py`
(`startDiagnosticSession()`, ~linha 1089), que so reenvia `10 C0` se a
sessao realmente mudou. Corrigido em `DiagnosticService._ensureConnected()`:
so reconecta se trocou de central ou se ja faz mais de 4s desde o ultimo
comando que deu certo.

## 5. Dados ao vivo (motor e EPS)

Este motor (K4M FlexFuel do X84) **nao responde a PIDs OBD-II padrao (modo
`01`)** - confirmado: nenhum request `01xx` existe em
`S3000_AD_CAN_3_X84_FLEXFUEL.json`. Tanto o motor quanto a EPS so expoem
dados ao vivo pelo formato proprietario Renault, servico `0x21`
(ReadDataByLocalIdentifier):

- **Motor**: `21 A0` ("Trame 01: Parametres generaux", `minbytes: 28`) -
  rotacao, velocidade, temperaturas de agua/ar, tensao da bateria, pressao
  do coletor/sobrealimentacao, avanco de ignicao, etc.
- **EPS**: `21 01` ("RDBLI - System Frame", `minbytes: 17`) - angulo do
  volante, torque, velocidade angular, corrente de assistencia,
  temperatura, e 4 campos categoricos empacotados no ultimo byte:
  indicador de falha, estado do motor de assistencia, **status de
  calibracao/indexacao** e marcha a re.

Cada campo, com `firstbyte`/formula/lista exatos, esta em
`packages/obd_protocol/lib/src/frame/motor_live_frame.dart` e
`eps_live_frame.dart`, citando `S3000_AD_CAN_3_X84_FLEXFUEL.json` e
`DAE_X84_Serie_V1.json` respectivamente. Campos sem `step`/`divideby`/
`offset` documentados no arquivo (ex: rotacao do motor, corrente de
assistencia da EPS) sao mostrados com o valor bruto, marcados na tela como
"sem fator de escala confirmado" - nunca com uma formula inventada. Um
campo do motor (correcao do tempo de injecao por combustivel exotico, 10
bits cruzando dois bytes) foi deixado de fora por ser dificil de decodificar
com seguranca e nao ter unidade documentada.

**Importante**: o campo "Status de calibracao" do quadro `21 01` **nao e a
mesma coisa** que o "Routine Status" do pedido `31 01 01`. Sao campos
diferentes, com escalas diferentes: "Status de calibracao" (2 bits, valores
0-3: nao calibrado/nao indexado, nao calibrado/indexado, calibrado/nao
inicializado, calibrado e inicializado) reflete o estado persistente da
central; "Routine Status" (0/1/2/4/8) reflete o resultado da ultima
execucao da rotina NESTA sessao de diagnostico. A tela de calibracao da
EPS usa o primeiro (mais confiavel, nao exige ter rodado nada antes) para
o resumo "esta calibrado: sim/nao", e ainda oferece calibrar via o
segundo quando o usuario pedir.

## 6. Codigos de falha (DTC)

O DDT4ALL nao guarda texto de descricao por codigo SAE (Pxxxx/Bxxxx/Cxxxx)
- so define a estrutura generica do pedido `17 FF 00`. As descricoes usadas
no catalogo (`assets/catalogo/x84_megane2.json`) vem dos manuais Renault
indicados pelo usuario (S3000, MR-366) e de definicao geral SAE para os
codigos de airbag - nao do DDT4ALL. Ver tabela completa e fontes em
`assets/catalogo/x84_megane2.json`.

Conversao bruto -> SAE: os 2 bits mais altos do primeiro byte definem a
letra (`00`=P, `01`=C, `10`=B, `11`=U) - padrao publico SAE J2012/ISO
15031-6, implementado em
`packages/obd_protocol/lib/src/dtc/dtc_code.dart` e testado em
`packages/obd_protocol/test/dtc_code_test.dart` com os exemplos
confirmados pelo usuario (`9402` -> `B1402`, `5602` -> `C1602`).

## 7. Apagar codigos de falha (0x14)

`14 FF 00` (ClearDiagnosticInformation, grupo "todos") confirmado nos
arquivos de 4 centrais diferentes dentro de `ecu.zip`: `S3000_AD_CAN_3_X84_FLEXFUEL.json`
(motor, campo "ClearDiagInfor Init des DTC"), `DAE_X84_Serie_V1.json`
(direcao, campo "ClearDTC"), `ACU4_X84_MK2.json` (airbag, campo
"ClearDiagnosticInformation") e `UCH_84_J84_05_00.json` (painel, campo
"Effacement des defauts et DTC"). Resposta positiva esperada: `54 FF 00`.
Implementado em `DiagnosticService.eraseDtc()`.

## 8. Calibracao da direcao eletrica (EPS) - DF053/C1602

Dois pedidos de servico `0x31` (RoutineControl / "SRBLID" no DDT4ALL),
ambos em `DAE_X84_Serie_V1.json`:

- `31 01 00` - "SRBLID - Angle Calibration" (executa a rotina)
- `31 01 01` - "SRBLID - Calibration Status" (so consulta o status)

Resposta positiva: `71 01 <status>`, onde o byte de status vem da mesma
tabela do arquivo (`data.Routine Status`): `0`=nao ativada, `1`=em
andamento, `2`=terminada OK, `4`=terminada com falha, `8`=terminada com
problema geral.

Confirmacao cruzada fora do DDT4ALL: paginas que transcrevem o manual
tecnico oficial da Renault ("Revue technique", mesmo estilo do MR-366 ja
usado neste projeto) para a central "DA Electrique N, Programme a partir
de 8341" - o mesmo software (`8341`) identificado no autoident do arquivo
`DAE_X84_Serie_V1.json` - descrevem o DF053 como "Configuration vehicule
incorrecte" e o comando `CF088 "Configuration Calculateur"` como o jeito
de corrigir. Essas paginas nao sao o dominio oficial da Renault, mas
parecem ser copia do manual oficial (nao foi possivel confirmar no
dominio da Renault diretamente). Fontes: https://www.manuelmeg.org/configuration_et_apprentissages-940.html
e https://www.manuelmeg.org/interpr_eacute_tation_des_d_eacute_fauts-957.html.

Existe tambem `3B 02 00` ("WDBLI - EPS Tuning", servico `0x3B`, grava um
"Tuning Number") no mesmo arquivo - usado para configurar qual das 4
curvas de assistencia a central deve usar, tipicamente so apos trocar a
central fisica. **Nao implementado** (serviço `0x3B` continua bloqueado
de forma generica) porque exigiria saber o numero de ajuste certo para o
seu carro, que nao foi confirmado.

Implementado em `DiagnosticService.calibrateEpsAngle()` /
`checkEpsCalibrationStatus()`.

### Procedimento fisico confirmado (o que fazer com as maos no carro)

A mesma pagina do manual tecnico citada acima
(`configuration_et_apprentissages-940.html`) descreve o procedimento
completo da operacao equivalente no CLIP oficial ("apprentissage angle
volant", comando `CF085`), na ordem exata:

1. Com o motor ligado, girar o volante ate a batente esquerda e depois
   ate a batente direita; deixar o carro com as rodas retas e o volante
   no ponto medio.
2. Disparar a rotina (no CLIP, selecionar `CF085`; neste app, o botao
   "Calibrar direcao eletrica"). Enquanto ela roda, girar o volante um
   quarto de volta para a esquerda - e esse movimento que a central
   espera para marcar a rotina como `commande terminee`.
3. Depois do sucesso: desligar a ignicao e esperar **15 segundos**
   antes de ligar de novo (texto original: "couper le contact et
   attendre imperativement 15 secondes avant de remettre le contact") -
   e nesse intervalo que a calibracao e gravada de verdade.
4. Ligar a ignicao de novo e girar o volante ate as duas batentes outra
   vez antes de considerar o procedimento terminado.
5. Verificacao: no CLIP, consultar o valor do sensor de angulo (`LC012`,
   estados 1 a 4, sendo 4 "calibrado e inicializado"); neste app, isso
   corresponde ao campo "Status de calibracao" do quadro `21 01` descrito
   na secao 7 (escala 0-3, onde `3` e o equivalente a `calibrado e
   inicializado`).

Nao foi possivel confirmar que o comando `31 01 00` implementado aqui
seja byte-a-byte identico ao fluxo do `CF085` do CLIP (o CLIP pode
embutir passos de configuracao adicionais, como o `CF088` citado acima) -
mas o defeito corrigido (DF053/C1602) e a central (mesmo software 8341)
sao os mesmos, e os passos fisicos (girar o volante, esperar os 15s)
nao dependem de qual ferramenta dispara a rotina. Por isso a tela de
calibracao deste app agora pede esses mesmos passos ao redor do botao.

## 9. Reset de aprendizados do motor (0x11)

Nao existe, nos arquivos do motor K4M (`S3000_AD_CAN_3_X84_FLEXFUEL.json`,
`S3000_AD_CAN_4_X84_FLEXFUEL.json`, `S3000_AD_CAN_3_X84ph2_S.json`), um
comando de rotina dedicado so ao corpo de borboleta ("TAC"/"papillon").
O unico comando confirmado e `11 FF` ("ECUReset - Reinit des
Apprentissages"), com o byte de modo `255` ("tous les apprentissages" -
todos os aprendizados), que reseta ao mesmo tempo: borboleta, regulacao
de marcha lenta, adaptativos de mistura e couplemetro.

Pesquisa na internet encontrou nomes de comando do CAN CLIP para esse
tipo de procedimento (`AC037` para "Adaptations" no menu de ferramentas
CAN-based, `RZ008`/`RZ009` para ferramentas S2000/Sirius34 mais antigas),
mas nenhuma fonte deu os bytes reais - por isso a implementacao usa
exclusivamente o `11 FF` confirmado no DDT4ALL, e a tela deixa claro que
reseta tudo, nao so a borboleta.

Implementado em `DiagnosticService.resetMotorLearnings()`.

### Procedimento fisico confirmado (o que fazer depois do reset)

Pesquisa no manual tecnico Renault (paginas no mesmo estilo/dominio do
MR-366 ja usado neste projeto) encontrou os dois procedimentos de
reaprendizado a seguir confirmados - os outros dois (marcha lenta e
mistura) nao tem procedimento fixo descrito nessas fontes:

1. **Batentes da borboleta motorizada** (`configurations_et_apprentissage-900.html`,
   secao "Apprentissage des butees papillon"): com a ignicao ligada e o
   motor desligado, esperar 30 segundos sem tocar no acelerador - texto
   original: "contact mis, attendre 30 secondes pour que le calculateur
   memorise les butees MAXI et MINI". Verificacao no CLIP: parametro
   `ET051` (nao implementado neste app - so leitura do quadro `21 00`
   descrita na secao 6 serve como equivalente pratico).
2. **Alvo do volante do motor** (mesma pagina, secao "Apprentissage
   cible volant moteur" - este e o procedimento ligado ao couplemetro,
   que usa o padrao de dentes do volante do motor para medir torque):
   acelerar ate 4000 rpm em 3a marcha e depois soltar o acelerador ate
   o corte de combustivel religar; repetir a sequencia duas vezes
   seguidas. Verificacao no CLIP: parametro `ET089` (idem, nao
   implementado - sem equivalente de leitura neste app ainda).
3. **Marcha lenta e mistura/riqueza**: nenhuma fonte consultada (manual
   tecnico ou DDT4ALL) descreve um procedimento fixo com passos - o
   conhecimento geral sobre este tipo de central e que ela reaprende
   esses dois valores progressivamente durante o uso normal (parado em
   marcha lenta, variando aceleracao/desaceleracao), sem acao especial
   do condutor. Isso fica marcado como pratica geral, nao como instrucao
   especifica confirmada para este software.

Fonte: https://www.manuelmeg.org/configurations_et_apprentissage-900.html

## 10. Centrais adicionais identificadas

A tabela `addressing` do projeto X84 no DDT4ALL tem 350 entradas, a
maioria de plataformas mais modernas (hibridos, ADAS) que nao existem
neste carro. As que batem com arquivos de central realmente presentes no
`ecu.zip` e fazem sentido para um Megane II 2010/2011, alem das 5 ja
usadas, foram adicionadas ao catalogo:

- **ABS/ESP** (`740`/`760`, funcional `01`): `Abs_X84_Bosch8.0_F05_V2.json`,
  `Esp_X84_Bosch8.0_F05_V2.json` / `Esp_X84_Phase_2_v4.json` - ABS e ESP
  dividem a mesma central Bosch 8.0 nos arquivos do DDT4ALL.
- **USM** (`74D`/`76D`, funcional `27`): `USM_X84_C5_45.json`. **Correcao**:
  nomeada por engano como "vidros e alarme" numa etapa anterior - o
  conteudo real (`funcname: "UPC"`) e gestao de bateria/alternador,
  recurso tipicamente europeu, provavelmente ausente neste carro.

Ficou de fora o sensor de estacionamento (`AAP_Ar_X84Ph2.json`, funcional
`0E`): o proprio DDT4ALL mostra essa central como KWP2000 classico em
linha K com "fastinit" (sem endereco CAN), um protocolo que este app nao
implementa (so fala CAN/ISO-TP). Incluir essa central exigiria escrever
uma camada de protocolo nova.

## 11. Auditoria completa (todos os pedidos conhecidos de cada central)

A pedido do usuario, todos os `requests` de cada arquivo de central foram
revisados (nao so os ja usados), pra levantar o que faltava. Resultado:

### Implementado nesta rodada (so leitura, risco zero)

- **Identificacao generica** (`21 80`): decodificada (numero de peca,
  hardware, software, fornecedor) - formato confirmado igual no motor e
  na EPS, reaproveitado para qualquer central.
  `packages/obd_protocol/lib/src/identification/identification_info.dart`.
- **Motor**: status do aprendizado flex-fuel (`21 A7`) e os 4 quadros de
  contexto da ultima falha / "freeze frame" (`12 00/01/02/03 04 00 00`).
- **Airbag**: resumo rapido de status (`21 02` - ja disparou? precisa
  trocar a central?) e os 2 telegramas de colisao (`21 A2`/`21 A3` -
  velocidade/frenagem antes do crash, km e hora do crash). As linhas
  pirotecnicas disparadas (`21 A2`/`21 A3`/`21 0B`) e os DTCs memorizados
  antes do crash (`21 A5`) ficaram de fora: o arquivo nao documenta o
  significado dos bits 0/1 para essas linhas especificas, so o nome do
  componente - preferimos nao adivinhar.
- **ABS/ESP**: velocidade de cada roda (`21 04`), status geral/pedal de
  freio (`21 06`), dinamica do veiculo - angulo do volante, aceleracoes,
  guinada, so se tiver ESP (`21 07`), e a variante do veiculo configurada
  (`21 01`, confirma motor K4M).
- **Ar-condicionado**: configuracao (`21 C0`), temperaturas/tensao
  (`21 C1`) e status de funcionamento - ventilador, compressor, demanda
  de AC (`21 C2`).

Durante essa implementacao, um bug real foi encontrado e corrigido no
decodificador generico (`frame_field.dart`): quando um campo combina
`step`, `offset` e `divideBy` ao mesmo tempo (ex: angulo do volante do
ESP), a ordem das operacoes importa - a formula certa e
`(bruto * step + offset) / divideBy`, nao a ordem que estava implementada
antes. Nenhum campo ja testado foi afetado (nenhum combinava os tres ao
mesmo tempo), mas os campos novos do ESP exigiam a ordem certa.

### Decidido nao implementar agora (mexem fisicamente no carro)

Tudo isto foi encontrado, mas fica fora por decisao do usuario (perguntado
explicitamente antes de mexer):

- **Motor**: testes de atuador via IOControl (`30 01 01 0A` - bomba de
  combustivel, aquecimento das sondas lambda, valvula do canister,
  borboleta, bomba do reservatorio flex), rotinas de fabrica (`31 01 xx`
  RLOCID 1/4/5/14 - inibicao de combustivel, reinicializacao de memoria
  nao volatil, reconhecimento de cilindro, calibracao de marcha lenta),
  teste de catalisador/sonda O2 (`31 08 00 00`), resets parciais
  (`11 80`/`11 82`/`11 83`/`11 86` - so ralenti/so mistura/so
  torquimetro/so consumo).
- **ABS/ESP**: sangria de freio (`31 05 00 0x`), teste de circuito
  hidraulico por roda (`31 03 00 0x`), contagem de polos do sensor de
  roda (`31 01 00 0x`), calibracao do sensor de guinada do ESP
  (`3B 0A 00...`).
- **EPS**: escrita do "Tuning Number" (`3B 02 00`, valores 1-5 sem
  significado documentado - qual corresponde a este carro nao foi
  confirmado).
- **UCH**: aprendizado seguro de chave/trinco antifurto (`31 30`/`31 33`,
  so na variante `UCH_84P2_85_V9_3.json`), reset de EEPROM (`3B 92`,
  explicitamente arriscado no proprio arquivo).

### Nao existe no carro (nao e falta de implementacao)

- Nivel/pressao de oleo do motor, contador de troca de oleo e autonomia
  de combustivel: **nao encontrados** em nenhum arquivo do motor
  (buscado "huile"/"entretien"/"vidange"/"autonomie", zero ocorrencias).
  Se existirem no seu carro, nao sao lidos por este ECU.
- Inicializacao/calibracao de vidro eletrico, calibracao de sensor de
  combustivel, configuracao de odometro apos troca de quadro: **nao
  encontrados** em nenhum arquivo da UCH/USM.
- Pressao do gas do ar-condicionado: **nao encontrado** - o sistema so
  tem um pressostato binario (liga/desliga o compressor), sem sensor de
  pressao analogico lido por diagnostico.
- EGR: este motor/ECU nao tem EGR eletronico monitorado (zero ocorrencias
  de "EGR" no arquivo).

## 12. Bugs reais encontrados no primeiro teste longo no carro

Depois de testar as novidades do item 11 no carro de verdade, apareceram
3 problemas reais - todos corrigidos:

1. **Porta serial travava e nao reconectava.** Se a escrita na porta
   falhasse no meio (ex: Bluetooth cair), a variavel que marca "ja tem
   comando esperando resposta" nunca era limpa - toda tentativa seguinte
   batia num erro interno, para sempre, mesmo tentando reconectar.
   Corrigido em `lib/connection/serial/serial_transport.dart`
   (`sendRaw`): qualquer falha na escrita agora limpa esse estado antes
   de propagar o erro.
2. **A porta nunca era fechada.** `SerialTransport.close()` existia mas
   nunca era chamado em lugar nenhum - a porta ficava "presa" para o
   sistema. Agora existe um botao "Desconectar" (`lib/screens/widgets/disconnect_action.dart`)
   que fecha a porta de verdade antes de voltar pra tela de conectar, e
   uma tentativa de conectar que falha tambem fecha a porta antes de
   mostrar o erro (`lib/screens/connection_screen.dart`).
3. **Quadros CAN de varios frames vinham incompletos/ilegiveis.**
   Confirmado em fontes publicas sobre o chip ELM327: adaptadores clone
   descartam os frames seguintes de uma resposta CAN maior que 7 bytes se
   o controle de fluxo (`AT FC SH`/`AT FC SD`/`AT FC SM`) nao for
   configurado para aquele endereco antes do pedido. O app nunca mandava
   esses 3 comandos antes de abrir sessao numa central - nao dava problema
   em pedidos curtos (sessao, DTC), mas falhava justamente nos quadros
   novos do item 11 (todos com mais de 7 bytes). Corrigido em
   `Elm327Driver.connectToCanEcu()`
   (`packages/obd_protocol/lib/src/elm327/elm327_driver.dart`): agora
   manda `AT FC SH <tx>`, `AT FC SD 30 00 00` e `AT FC SM 1` para cada
   central, nessa ordem, antes de qualquer pedido.

Alem disso, qualquer excecao de conexao de verdade (nao so os erros
"esperados" do protocolo) agora e capturada em
`DiagnosticService._runCommand()`/`identifyEcus()` e vira um resultado de
erro normal, em vez de travar a tela sem explicacao.

### Log automatico em arquivo

Cada comando/resposta agora tambem e gravado em tempo real num arquivo
de log (`lib/logging/session_file_logger.dart`), um por sessao, em
`logs/sessao_AAAAMMDD_HHMMSS.log` dentro da pasta de instalacao -
sobrevive a queda de conexao ou travamento, porque grava linha a linha
com `flush` sincrono (nao depende do app fechar certinho). O caminho
aparece na tela de Relatorio. (Nota: a localizacao exata mudou depois -
ver secao 14, "pasta de log ia parar no OneDrive".)

### Resposta bruta gravada mesmo quando nao reconhecida

Revisao adicional: em todo pedido KWP2000/UDS dentro de `_runCommand()`
(positivo, negativo, pendente ou erro de transporte), a resposta bruta
sempre ia para o log - isso ja estava correto. Mas havia uma lacuna
especifica em dois pontos que tentam *abrir ou reabrir sessao* numa
central (`identifyEcus()` e a reconexao automatica dentro de
`_ensureConnected()`): quando nenhuma velocidade CAN respondia com uma
sessao valida, so se gravava o texto generico "sem resposta"/"sem
resposta ao reabrir sessao", descartando o que a central realmente
devolveu em cada tentativa (que pode ser um texto nao reconhecido, nao
necessariamente silencio). Corrigido com um callback `onAttempt` em
`Elm327Driver.connectToCanEcu()`
(`packages/obd_protocol/lib/src/elm327/elm327_driver.dart`), chamado a
cada velocidade tentada com o resultado bruto daquela tentativa;
`DiagnosticService` (`identifyEcus()` e `_ensureConnected()`, que mudou
de `Future<bool>` para `Future<String?>`) agora junta e grava essas
respostas brutas no log em vez do texto generico. Testado em
`test/services/diagnostic_service_test.dart`, grupo "resposta bruta vai
pro log mesmo quando o programa nao a reconhece".

### Dica de hardware/Windows (nao e bug do app)

Documentacao publica sobre ELM327 por Bluetooth no Windows confirma um
problema comum e fora do nosso controle: o pareamento as vezes cria
**duas portas COM**, e so uma delas ("outgoing") funciona de verdade; e,
depois de uma queda, o Windows pode nao reconectar sozinho, exigindo
remover e parear o adaptador de novo. Se "Desconectar" + "Conectar" nao
resolver, confira em Configuracoes > Bluetooth > Mais opcoes de
Bluetooth > aba COM qual porta esta marcada como "Saida" (outgoing).

## 13. Tratamento de erros do adaptador

Strings reconhecidas (padrao do chip ELM327, nao exclusivas da Renault):
`NO DATA`, `CAN ERROR`, `BUS ERROR`, `BUFFER FULL`, `UNABLE TO CONNECT`,
`STOPPED`, `RX ERROR`, `?` (comando nao suportado). Resposta negativa
KWP2000/UDS (`7F <sid> <nrc>`) e "resposta pendente" (`nrc = 0x78`) seguem
a tabela publica ISO 14230-3 / ISO 14229 Anexo A. Implementado em
`packages/obd_protocol/lib/src/elm327/adapter_response.dart` e
`packages/obd_protocol/lib/src/kwp/negative_response_codes.dart`.

## 14. Segundo teste real no carro - telas de dados ao vivo e pasta de log

Teste real no carro (log colado pelo usuario) mostrou 3 problemas:

1. **Toda tela de dados ao vivo (EPS, Airbag, Motor, identificacao de
   qualquer central) dava "(erro: unknown)".** Causa: respostas CAN com
   mais de 7 bytes de dados (qualquer quadro de dados ao vivo - as
   leituras de DTC continuaram funcionando porque sao curtas) chegam do
   ELM327 num formato especial de varios quadros, documentado na folha
   de dados publica do chip (nao especifico da Renault):
   ```
   011                 <- contagem total de bytes, em hex (aqui: 0x11 = 17)
   0:61010C1D02FF      <- 1o quadro: 6 bytes de dado (PCI do "First Frame" usa 2 bytes)
   1:C60000FFFFFF1E    <- quadros seguintes: 7 bytes de dado cada
   2:630000CC000000    <- o ultimo quadro vem com preenchimento alem da contagem total
   ```
   O parser so sabia lidar com uma linha de hex "pura" (ex: `61 80 01
   02`) ou com erros conhecidos (`NO DATA` etc) - cada uma dessas linhas
   numeradas falhava sozinha como hexadecimal invalido (`:` nao e digito
   hex), terminando em "nenhuma linha reconhecida" = erro `unknown`.
   Corrigido em `_reassembleMultiFrameCan()`
   (`packages/obd_protocol/lib/src/elm327/adapter_response.dart`):
   detecta esse formato exato (1a linha so com hex, linhas seguintes
   `indice:dados` comecando em 0 e sequenciais), remonta os bytes na
   ordem e corta no tamanho informado pela 1a linha (descarta o
   preenchimento do ultimo quadro). Se o formato nao bater exatamente
   (ex: indices fora de ordem, contagem maior que os dados recebidos),
   devolve as linhas originais sem arriscar remontar errado. Testado em
   `packages/obd_protocol/test/adapter_response_test.dart` com os
   quadros reais do log (EPS, Airbag, identificacao).

2. **Leitura de codigos (DTC) do Airbag devolve `7F 17 11` (servico
   0x17 nao suportado pela central) de forma consistente, mesmo depois
   de reabrir a sessao.** Diferente de uma falha de sessao (que daria
   `7F 7E`/`7F 7F`, "nao suportado NESTA sessao") ou de timeout, NRC
   `0x11` quer dizer que esta central especificamente nao implementa o
   servico generico `17 FF 00` usado hoje para TODAS as centrais - as
   outras 4 centrais testadas (Motor, EPS, Painel, Ar-condicionado)
   responderam normalmente com o mesmo comando. O app ja mostra a
   descricao publica deste NRC (`Servico nao suportado pela central`,
   `negative_response_codes.dart`), entao isto nao trava nem engana a
   tela - mas a leitura de DTC do Airbag continua **nao funcional**
   nesta etapa. **Atualizacao:** conferido contra a referencia do
   DDT4ALL (arquivo baixado separadamente pelo dono do projeto de fonte
   publica, sem dados da Renault incluidos no repositorio - ver
   `.gitignore`), em **duas** variantes de hardware/firmware desta
   central (`ACU4_X84_MK2.json` e `ACU4_B_C_X84.json`, ambas com os
   mesmos enderecos `752`/`772`/func `2C` do catalogo): as duas definem
   exatamente o mesmo par sessao+pedido que este app ja usa (`10 C0` +
   `17 FF 00`, campo `requests[].sentbytes`, sem nenhuma restricao de
   sessao - `deny_sds` vazio) e **nenhuma das duas define um pedido
   alternativo** para leitura de falhas desta central. Ou seja: o app
   ja manda o comando certo, confirmado contra a fonte oficial - o
   `7F 17 11` e uma limitacao real do firmware desta central especifica
   (nao documentada em nenhuma fonte disponivel), nao um comando errado
   da nossa parte. Nao ha fix de codigo a fazer aqui sem inventar um
   comando sem fonte, o que vai contra a regra do projeto.

   **Atualizacao 2:** o usuario confirmou que outra ferramenta consegue
   ler os codigos desta central no mesmo carro - ou seja, nao e uma
   limitacao de hardware, so o comando certo ainda nao foi confirmado
   pra este app. Pesquisa em fontes publicas (nao especificas da
   Renault) encontrou a enum completa de Service IDs do KWP2000/ISO
   14230-3 confirmando que `0x13` (`ReadDiagnosticTroubleCodes`, o
   servico "simples", sem filtro de status) e `0x18`
   (`ReadDiagnosticTroubleCodesByStatus`, formato `[PID, grupo, 0x00]`,
   PID `0x02`="Stored DTC (KWP2000)"/`0x03`="Supported DTC (KWP2000)")
   sao servicos **diferentes** de `0x17` para o mesmo proposito -
   fontes: enum `KwpCommand` do crate publico `automotive_diag`
   (https://github.com/oxibus/automotive_diag,
   `src/kwp2000/commands.rs`) e a biblioteca `ecu_diagnostics`
   correspondente (https://github.com/rnd-ash/ecu_diagnostics). Como
   nenhum dos dois tem fonte confirmada especificamente para o Airbag
   desta central, foram adicionados so como candidatos EXPERIMENTAIS
   (`kEcuScopedCommands['Airbag']` em `security_lock.dart`, nivel LER,
   claramente comentados) e uma tela dedicada
   (`AirbagDtcProbeScreen`, acessivel pelo botao "Testar comandos
   alternativos de leitura (experimental)" na leitura de DTC do
   Airbag) deixa o usuario testar cada um manualmente e comparar a
   resposta bruta - `DiagnosticService.tryAirbagDtcReadCandidate()` /
   `kAirbagDtcReadCandidates`. Assim que um candidato for confirmado
   funcionando no carro, isto deve virar a implementacao definitiva
   (substituir `_readDtcHex` so para esta central) e a lista
   experimental sai.
3. **O log automatico ia parar na pasta "Documentos" redirecionada para
   o OneDrive pelo Windows**, sincronizando o arquivo para a nuvem sem
   o usuario pedir. Corrigido: `resolveWritableDirectory()`
   (`lib/logging/writable_directory.dart`) agora grava primeiro numa
   subpasta `logs`/`relatorios` dentro da pasta onde o `.exe` esta
   rodando (`Platform.resolvedExecutable`), e so cai de volta para
   "Documentos" se essa pasta nao puder ser escrita (ex: instalado em
   "Program Files"). Usado por `SessionFileLogger` e, mais tarde,
   `FindingsReportWriter` (ver secao 15). Testado em
   `test/logging/session_file_logger_test.dart` (grava na pasta de
   instalacao; cai para Documentos se ela nao for gravavel).

## 15. Redesenho da tela de Relatorio + historico de relatorios

Revisao de design pedida pelo usuario encontrou um bug real de layout: o
dialogo de confirmacao (`confirmAction()`,
`lib/screens/widgets/confirm_action_dialog.dart`) tinha o botao
"Cancelar" aparecendo pequeno e sobreposto ao botao de confirmar. Causa:
o tema global (`app_theme.dart`, `filledButtonTheme`) define
`minimumSize: Size.fromHeight(52)` para todo `FilledButton` - o que e
`Size(double.infinity, 52)`. Isso e certo nos botoes de tela (ficam
dentro de uma `Column` com `stretch`), mas dentro do `actions` de um
`AlertDialog` (sem stretch) um filho pedindo largura infinita espreme o
botao vizinho. Corrigido estilizando os dois botoes do dialogo
localmente, com `minimumSize` finito - o tema global nao mudou.

Aproveitando a revisao, a tela de Relatorio deixou de despejar o texto
bruto do log inteiro (isso sobrecarregava a tela e duplicava o que ja
fica gravado, comando a comando, no arquivo de log). Agora mostra:

1. O caminho do log desta sessao + botao para abrir o arquivo
   (`url_launcher`, `Uri.file(path)` - abre com o programa padrao do
   Windows).
2. As falhas encontradas em cada central visitada nesta sessao -
   `DiagnosticService.ultimosResultadosPorCentral`, um mapa atualizado a
   cada `readDtc()` (sucesso ou erro), consultado sem precisar ler a
   central de novo.
3. Um botao "Extrair relatorio" (`FindingsReportWriter`, substitui o
   antigo `ReportWriter` que so duplicava o log bruto): salva um `.txt`
   em `relatorios/relatorio_AAAAMMDD_HHMMSS.txt` com uma secao por
   central e, para cada codigo, descricao/fonte/observacao do catalogo -
   pensado para pesquisar ou levar a uma oficina.

Novo: tela "Relatorios anteriores" (`ReportHistoryScreen`,
`lib/logging/report_history.dart` lista os arquivos), acessivel direto
da tela inicial (antes de conectar) - mostra os relatorios extraidos do
mais novo para o mais antigo (ordenado pelo proprio nome do arquivo, que
ja tem o timestamp) e abre qualquer um sem precisar conectar no carro.

## 16. Investigacao: dados ao vivo do ar-condicionado "nao mudam"

Usuario relatou que a tela do ar-condicionado parecia travada: pressao
nao aparecia, ligar o ventilador da cabine nao mudava nada, compressor
sempre "Desligado" mesmo acoplando. Investigacao contra a referencia do
DDT4ALL (`Clim_X84_SERIE.json`, a unica variante especifica do X84 -
nao existe `_MK2`/`_B_C` para esta central como existe para o airbag)
confirmou que **todo campo decodificado em `ac_live_frame.dart` bate
exatamente** com `firstbyte`/`bitoffset`/formula do arquivo de origem:
`Temperatura da agua/evaporador/externa/interna`, `Sensor de
insolacao`, `Tensao da bateria`, `Velocidade`, `Compressor` (`firstByte
6, bitOffset 2, bitsCount 2`), `Demanda de ar-condicionado` (`firstByte
17, bitOffset 1`), `Ventilador do habitaculo` (`firstByte 21, bitOffset
0, bitsCount 2`) e `Recirculacao de ar` (`firstByte 21, bitOffset 2`) -
nenhum erro de posicao/formula encontrado.

Conferindo o log colado pelo usuario byte a byte: `Recirculacao de ar`
de fato mudou de estado entre duas leituras (prova que a decodificacao
funciona) - mas `Compressor`, `Ventilador do habitaculo` e `Demanda de
ar-condicionado` ficaram em "Desligado"/0 em **todas** as leituras do
log, o que e internamente consistente (sem pedido de AC, sem comando de
compressor) e bate com a propria descricao do usuario de ter ligado so
o ventilador da cabine, nao o botao de AC. Nao foi encontrado bug de
decodificacao para corrigir com confianca - forcar uma mudanca de
bit/formula sem fonte confirmada violaria a regra do projeto de nunca
adivinhar o significado de um bit.

Como melhoria concreta (em vez de uma correcao nao confirmada): toda
`LiveFrameSection` agora mostra a resposta bruta embaixo dos campos
decodificados, mesmo em caso de sucesso (antes so aparecia em erro) -
`lib/screens/widgets/live_frame_section.dart`. Isso deixa qualquer
usuario comparar o byte bruto contra o campo decodificado direto na
tela, sem precisar abrir o log, em um proximo teste real (ex: tocar
"Atualizar" no exato instante em que o compressor acopla ouvindo o
clique).
