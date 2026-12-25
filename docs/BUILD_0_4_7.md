# Build 0.4.7 — corrida a partir da nova referência

Otávio forneceu `references/ruptura_corrida_v01/` para orientar uma implementação funcional da corrida no corredor. O pedido segue as rejeições do ciclo da 0.4.6 e das prévias de oito quadros: a revisão precisa funcionar no jogador real, com movimento, mira, tiro e recarga, além de apresentar um loop isolado.

## Material fornecido

A base contém oito PNGs RGBA de 256×256, ordenados de `00` a `07`, e um atlas de 1024×512 em quatro colunas e duas linhas. O manifesto especifica orientação para a direita, filtro Nearest, 80 ms por quadro e 12,5 FPS; o ciclo completo indicado tem 640 ms. GIFs, APNG, prancha de contato e folha original acompanham o material. Esses valores descrevem a referência fornecida; a cadência efetivamente integrada será registrada após a implementação.

O `LEIA-ME.md` da própria referência a apresenta como base de integração sujeita a revisão. Ele registra resíduos da segmentação do fundo, variações de anatomia/silhueta/arma e uma bota parcialmente recomposta no quadro `04`, cuja borda esquerda já estava cortada. Importar os oito quadros não equivale a aprovar esses defeitos como acabamento final. A integração deve conferir especialmente rosto/cabelo, proporções do tronco, pegada e contorno da arma, origem do disparo e contato dos pés.

O material foi fornecido pelo usuário para este trabalho. Recortes ou composições derivados dele devem ser identificados como tal, sem atribuir sua autoria original ao pipeline do projeto nem prometer identidade pixel a pixel de poses adaptadas.

## Escopo da integração

A revisão permanece no corredor existente. A animação precisa acompanhar o deslocamento e conservar leitura nas duas direções, na partida/parada, no sprint e no recuo com mira independente. Tiro e recarga devem manter a origem física do cano coerente com o desenho, inclusive na primeira bala, sem atraso de comando, dano antecipado ou transferência de munição pelo renderer.

Velocidades físicas, salto, colisões, regras de dano, munição e persistência permanecem sob os contratos existentes. As balas continuam viajando no espaço e aplicando dano no impacto. A integração não autoriza novos capítulos nem encerra gates humanos de arte, conforto ou diversão.

## Implementação e validação

`import_run_reference.gd` importa os oito PNGs fornecidos e gera atlas completo, corpo sem braço, braço/mãos/arma e marcadores JSON. A normalização uniforme7/8 usa Nearest e offset(16,16), com origem comum(128,224), para manter altura próxima à pose parada. Não se alinha cada pé individualmente: a variação de altura dos quadros de voo permanece. As composições são adaptações, não cópias literais pixel a pixel da base.

O runtime `reference_run.gd` usa os oito quadros completos durante a corrida livre; não soma as pernas, busto ou acessórios do rig anterior. Cabelo e gravata variam nos próprios quadros. Stride96unidades liga a seleção ao movimento real:150unidades/s correspondem a12,5FPS/640ms por ciclo; o sprint a220unidades/s acelera para aproximadamente18,33FPS. A animação não avança ao empurrar uma parede. Partida após parada reinicia em contato; recuo com mira independente percorre o ciclo ao contrário.

O braço desde o ombro, mãos e arma usam pivô, ponta e ângulo por quadro. A arma sobe no primeiro disparo antes da criação da bala. Posição visual e origem física compartilham a mesma transformação, inclusive recuo e espingarda. A recarga inclina a montagem do braço e anima o carregador a partir do progresso real; a transferência de munição permanece exclusiva do controlador. Roupa oculta é reconstruída na região liberada pelo braço durante a mira; isso não redesenha as pernas.

Testes técnicos cobrem ordem/retorno dos oito quadros, cadência, fases de voo, ausência de cano duplicado no corpo e alinhamento visual/físico em ambos os lados e todas as direções. O teste com jogador e arma reais confirma a primeira bala no cano elevado e dano após percurso. A suíte central concluiu20scripts e1.047linhas PASS, sem erros ou avisos. Após refinar os limites das máscaras do ombro/arma e a orientação do carregador, os testes de animação e combate do jogador passaram novamente. `tools/validation/check_run_flow.gd` verificou reinício em contato, fase congelada contra parede e movimento para a esquerda com entrada real. As oito gravações terminaram com deslocamento real, parada, oito poses exercitadas e recarga concluída. Abaixo estão pacote e medições desta revisão.

## Reproduzir a autoria

Com `GODOT_BIN` apontando para Godot4.7.2, executar sequencialmente:

```bash
"$GODOT_BIN" --headless --path . --script tools/art/import_run_reference.gd
python3 tools/validation/validate.py check
```

Capturas usam `tools/art/record_locomotion.gd`; prancha de mira/recarga usa `tools/art/preview_reference_run.gd`. Referências e relatórios não integram o pacote exportado. A0.4.6 foi arquivada para comparação.

## Pacote e evidências

Linux exportado e aberto fora do projeto por180quadros com perfil temporário, sem erros/avisos e sem gravar progresso de missão/laboratório. Manifesto: `builds/linux/BUILD_INFO.json`. SHA-256 `55e9a3a9201e04e8884b74b59f57703a7a5685570fb93282f696a5b31971247d`; 84660120bytes.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.68|17.87ms|21.09ms|44.40ms|
|30FPS|361|30.00|33.79ms|34.90ms|36.08ms|

Carga curta de12s após2s de aquecimento, dois NPCs ativos e imunidade exclusiva da fixture, na AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Não estabelece desempenho prolongado ou comparação A/B controlada.

`reports/locomotion-047/corrida-integrada-047.mp4` reúne marcha, sprint, tiro horizontal/diagonal, recarga, esquerda e recuo (16,8s). Clips individuais e PNGs/CSVs acompanham. Há captura normal adicional a30FPS; as capturas fixadas a30/60FPS na Intel HD Graphics4400 são evidência de animação, não medição de desempenho. `corrida-integrada-8-quadros.gif` usa os mesmos oito quadros normalizados do runtime a80ms por quadro. Pranchas de mira/recarga e do corredor ficam no mesmo diretório.
