# Build0.4.8 — run-30fps

Otávio forneceu `references/run-30fps/` e confirmou a cadência de30FPS. O GIF e o APNG originais têm30quadros de70ms (aproximadamente14,3FPS); esse tempo original não foi adotado para o jogo. O ciclo normal passou a um segundo, com30quadros a150unidades/s. Sprint acelera o ciclo proporcionalmente à distância, mantendo as velocidades físicas anteriores.

## Recuperação dos desenhos

A imagem `ruptura_corrida_30_frames_transparente.png` tem1880×636, mas os personagens não respeitam células regulares de188×212. Essa divisão, usada no APNG, corta pernas e inclui botas de personagens vizinhos. O atlas inteiro conserva30figuras completas.

`tools/art/import_run_reference.gd` encontra os30componentes de corpo inteiro por alpha≥100. Copia os pixelsRGBA e um halo de1pixel, excluindo componentes vizinhos, sem reamostrar a arte. O registro horizontal usa o centro do rosto emX152; o eixoY mantém a posição relativa à fileira original e chão comum224. Isso remove a deriva do empacotamento e preserva o voo. As máscaras recuperadas e os marcadores são conferidos contra `tools/art/run30_recipe.json`.

Os três atlas de runtime têm1536×1280, seis colunas e cinco linhas de células256×256. A corrida livre desenha o corpo completo. Mira e recarga articulam manga, mãos e arma em torno do ombro próprio de cada quadro; tecido antes oculto é reconstruído. A borda superior da extração inclui o trilho do cano, evitando a linha fixa sobre o corpo ao levantar a arma. Não se acrescentam torso, pernas ou cabelo do rig procedural anterior.

## Cadência e combate

`reference_run.gd` seleciona30quadros pela distância: stride150,30FPS na velocidade normal150 e44FPS no sprint220. Parada e colisão com parede interrompem o avanço; reinício parte de contato. O jogador conserva colisores, salto, dano, munição, controles e saves.

O primeiro tiro prepara a postura antes da criação da bala. Pivô, ponta do cano, recuo e extensão da espingarda compartilham a transformação visual/física. Balas continuam em viagem, com dano no impacto. A recarga visual acompanha o progresso real, sem transferir munição no renderer.

A suíte central de20scripts e a verificação de entrada real passaram sem erros/avisos. Cobertura:30poses distintas, limites/retorno do ciclo, cadência autorizada, ausência de cano/trilho duplicado, mira em ambos os lados e direções, primeira bala, reinício em contato e fase congelada contra parede. Esses testes não concedem aceite artístico humano nem equivalência aos jogos estudados.

## Reproduzir

Com `GODOT_BIN` apontando para Godot4.7.2, executar sequencialmente:

```bash
"$GODOT_BIN" --headless --path . --script tools/art/import_run_reference.gd
python3 tools/validation/validate.py check
```

Referências e relatórios não integram o pacote exportado. A0.4.7 foi arquivada. As oito capturas de controlador real concluíram deslocamento, parada,30poses exercitadas e recarga em movimento. Foram verificados esquerda, recuo com mira independente, tiro horizontal/diagonal e renderização a30/60FPS.

## Pacote e evidências

Linux exportado e aberto fora do projeto por180quadros, perfil temporário, sem erros/avisos e sem gravar progresso de missão/laboratório. Manifesto `builds/linux/BUILD_INFO.json`. SHA-256 `d02f62b9783e07887a2265f4e3ed27c254308f2045ff3a346e755af93cfa2dfd`; 86324472bytes.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.67|18.06ms|20.90ms|51.55ms|
|30FPS|360|30.00|35.64ms|38.10ms|52.41ms|

Carga curta de12s após2s de aquecimento, dois NPCs ativos e imunidade exclusiva da fixture, na AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Não estabelece desempenho prolongado ou comparação A/B.

`reports/locomotion-048/corrida-integrada-048.mp4` reúne corrida, sprint, tiro horizontal/diagonal, recarga, esquerda e recuo (16,8s). Clips individuais e PNGs/CSVs acompanham. Capturas fixadas a30/60FPS na Intel HD Graphics4400 não medem desempenho. `corrida-integrada-30fps.png` é APNG com os30quadros do runtime e tempo exato1/30s; o GIF usa intervalos30/30/40ms para manter média30FPS dentro da precisão de10ms do formato. Prancha de origem/mira e capturas do corredor ficam no mesmo diretório.
