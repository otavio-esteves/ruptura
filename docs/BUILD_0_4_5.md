# Build0.4.5 — correção da locomoção do protagonista

Pedido de28/10/2026: corrigir pernas com movimento quebrado e parte superior aparentemente estática. A apresentação da0.4.4 foi rejeitada pelo usuário; os testes daquela entrega não constituíam aprovação de animação.

A passada foi refeita como um movimento ligado de quadril, tronco, cabeça e ombros. A parte superior agora tem uma composição para cada amostra do ciclo, com compressão na transferência de peso, inclinação do peito e compensação da cabeça. Cabelo e gravata seguem essas mesmas juntas. Braços e origem física dos tiros acompanham os ombros, inclusive na recarga em movimento.

As pernas mantêm comprimentos fixos. O retorno do pé fica abaixo do quadril: a trajetória anterior subia demais e fazia a solução de joelho dobrar para trás em parte do ciclo. Silhuetas contínuas de calça fecham as emendas que antes dependiam de recortes transparentes; detalhes de tecido vêm da folha, com contornos e rasgos adaptados na autoria. Botas usam recortes da folha. Não são poses literais nem identidade pixel a pixel da referência.

São48amostras por ciclo de deslocamento e sprint, em atlas de8colunas para conservar dimensões de textura moderadas. A seleção usa a distância realmente percorrida, com passos de56/78unidades por ciclo: reduz a cadência excessiva e os saltos entre posições dos pés na escala do corredor. O relógio da passada usa a mesma decisão de deslocamento/sprint que o renderer durante a desaceleração, evitando mudar a cadência antes da pose. A amostragem mais densa serve à suavidade, sem representar aprovação artística por contagem de quadros. Velocidades corporais, gravidade, salto, colisores e dano foram preservados. O apoio das poses paradas/agachadas/pouso também foi alinhado à sola visível, evitando flutuação na transição de parada.

## Referências consultadas

A [SNK sobre Metal Slug](https://www.snk-corp.co.jp/us/anniversary/metalslug30th/) destaca movimentos sutis e soldados expressivos. A [entrevista de Steve Filby, Motion Twin, sobre Dead Cells](https://80.lv/articles/interview-with-the-developers-of-dead-cells) descreve animações de personagens produzidas a partir de um rig e ajustáveis às necessidades de jogo. Aplicação nesta revisão: avaliar o gesto completo e suas ligações, com peso e contrapeso. Nosso pipeline continua2D e nativo; não copia assets desses jogos nem implementa o pipeline3D de Dead Cells. Não foi estabelecida equivalência de acabamento.

## Evidências de revisão

`reports/locomotion-fix/before/pose-sheet.png` preserva a prancha anterior. A prancha atual em `reports/locomotion-review/12-pose-sheet.png` apresenta12amostras de cada ciclo completo, que tem48amostras. As gravações de `record_locomotion.gd` usam o controlador real e seus inputs, com parada no fim: deslocamento, sprint, recuo mantendo a mira e tiro/recarga em movimento. Cada gravação tem2,4s; o recorte640×360 mantém a densidade1:1 do personagem em jogo. CSVs registram posição, velocidade, estado, ciclo, mira e munição. São fixtures roteirizadas, não uma partida humana nem benchmark.

Testes de animação cobrem estabilidade dos acessórios, comprimentos fixos, pé de apoio sem deslizamento na trajetória autoral, retorno sem inversão do joelho, movimento do tronco/cabeça e alinhamento da mira em todas as amostras das duas passadas. A suíte também verifica combate, corredor e persistência. A suíte central concluiu20scripts e1.040linhas PASS, sem falhas ou avisos. Após alinhar a decisão de cadência/pose na desaceleração, os testes de player, controller_aim, player_combat e animation foram reaplicados e o sprint regravado. As gravações verificaram parada, deslocamento real e recarga concluída durante o movimento.

## Pacote e medição

Linux exportado e executado fora do projeto por180quadros, perfil temporário e áudio Dummy, sem gravar saves de missão/laboratório. Hash e evidências em `builds/linux/BUILD_INFO.json`. SHA-256 `43db5e79322c5dde7006f64f35ebe615926e82c0d2d14d28f1ae36f350d9434e`; `87182720`bytes.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.69|17.13ms|19.91ms|35.68ms|
|30FPS|361|30.00|33.85ms|37.71ms|40.59ms|

Carga curta de12s, após2s de aquecimento, dois inimigos ativos e imunidade apenas na fixture, na AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Não aprova benchmark prolongado nem conforto/diversão. Asserções estruturais e capturas não aprovam o aceite artístico humano.

Prévias APNG: `reports/locomotion-fix/{jog-60,sprint-60,backpedal-60,reload-60,jog-30}.png`. Capturas de poses/recarga e cenário no mesmo diretório. A0.4.4 foi preservada em `builds/archive/` para comparação.
