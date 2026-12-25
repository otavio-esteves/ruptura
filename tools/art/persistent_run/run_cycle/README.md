# Corrida persistente — Ruptura

`rig.py` é a fonte matemática. `config.json` guarda comprimentos, apoio, passada e duração da prévia. `art.py` constrói contornos contínuos de roupa a partir das juntas e aplica recortes rígidos de cabeça, blazer, botas, bolsa e arma. Não há geração por IA, aleatoriedade, suavização ou dependência da engine na autoria. Única dependência: Pillow13; Python3.10+.

Da pasta `gif`:

```sh
./run_cycle/regenerate.sh
# Instala explicitamente os atlas no projeto Godot localizado na inspeção:
./run_cycle/regenerate.sh --install ../rupture
python3 -m http.server 8000
# Abrir http://localhost:8000/run_cycle/preview.html
```

`--install` escreve somente `assets/art/persistent_run/`. A integração em `game/visuals/reference_run.gd` aponta para esse diretório. O projeto também recebe uma cópia independente da ferramenta em `tools/art/persistent_run/`, com instruções próprias. Não substitui nenhum spritesheet original.

A direita anatômica é o lado próximo da câmera na vista direita. Nomes, marcas e profundidade permanecem fixos; espelhar à esquerda muda somente a apresentação. Uma perna à frente emX continua atrás em profundidade se estiver no lado distante. A bolsa acompanha a coxa direita; as rasgaduras acompanham suas respectivas coxas. Arma carregada pela mão direita, braço esquerdo livre. Ao mirar/atirar, a camada direita roda no ombro pelo contrato de combate existente.

O ciclo usa fase contínua em radianos, pernas separadas porπ, IK analítica com ramo fixo de joelho e segmentos constantes. Apoio de24% por perna; intervalos aéreos entre apoios. O pé recua linearmente durante o apoio e usa Hermite cúbica com derivadas coincidentes na recuperação e no fechamento. Tronco e cabeça compensam parte da oscilação vertical; braços têm balanço contralateral com uma pequena harmônica secundária.

Origem nativa(64,112), célula128×128,16poses uniformes em grade4×4. Runtime duplica por nearest para célula256 e origem(128,224), mantendo escala0,1875 e os contratos de colisão, tiro e demais animações. A versão30é uma amostragem real da função contínua, em grade6×5; não é a versão ativa do jogo. A prévia permite examinar ambas.

`output/run.gif` e `skeleton.gif` duram840ms por ciclo. GIF só aceita centésimos: atrasos50/60ms distribuídos uniformemente, sem prolongar uma metade do ciclo. PNGs e atlas têm alpha binário real. O GIF final usa uma paleta compartilhada e índice transparente reservado. Não existe sombra externa.

## Velocidade física e limite de cadência

A passada mede168pixels nativos, ou63unidades do jogo. O pé desloca40,32pixels durante24% do ciclo. A fase do controlador já avança pelo deslocamento real dividido pela passada; assim, durante apoio, deslocamento do jogador e do pé se cancelam, salvo quantização temporal e espacial. Bloqueio por parede congela a fase. Reinício escolhe contato; inversão e recuo mantêm o contrato existente.

A150unidades/s o ciclo precisa durar0,42s; a220, cerca de0,286s. A840ms, a velocidade correspondente é75unidades/s. Não é possível manter simultaneamente essa duração, pernas nesta escala, apoio natural e150/220unidades/s sem deslizar. A física foi preservada; por isso o ritmo integrado continua mais rápido que a prévia. Os sprites discretos ainda produzem deslocamento entre amostras; não alegamos contato subpixel perfeito em todos os renders. Alterar a velocidade física exige uma decisão de design posterior.

## Evidências e avaliação

- `output/skeleton_sheet.png`, `skeleton_frames/`, `joints.json`: identidade e cruzamentos.
- `output/run.png`, `run_frames/`, `run-body.png`, `run-arms.png`: assets transparentes.
- `output/run_30.png`:30poses intermediárias distintas.
- `output/trajectories.png`, `overlay.png`, `comparison.png`: continuidade e comparação.
- `source/reference_v4.png`: cópia preservada da referência; SHA256 no manifesto.
- `source/bind.png`: primeiro quadro reduzido para121×121 por nearest; máscaras fixas em `art.py`.
- `source/integration_before/`: cópia dos dois arquivos de jogo anteriores à integração.
- `../tests/`: testes matemáticos, de ligação visual e de exportação; ver `REPORT.md` para resultados Godot.

As montagens foram examinadas visualmente. Houve correções de contralateralidade, posição da arma, máscara da mão antiga, espessura de calça, origem das botas e remoção de ilhas de até2pixels. Os testes não aprovam naturalidade artística.

Após o retorno do usuário sobre deformações, a montagem de mangas e calça por recortes esticados foi removida. Cabeça, botas e arma vêm da referência e recebem apenas transformações rígidas. Tronco, mangas e calças usam contornos contínuos, cores e marcas inspiradas na fonte, com detalhes de tamanho fixo; não são cópia literal do corpo original. Veja `output/body_fix_comparison.png`. O rig e seu GIF aprovado permaneceram idênticos byte a byte. A rotação por nearest ainda varia as escadinhas dos contornos. A bolsa é simplificada, e a arma é portada com uma mão para permitir balanço contralateral. Idle e demais estados mantêm as artes anteriores, portanto ainda há diferença de acabamento na transição. Não há aceite humano de fidelidade ou equivalência às referências de jogos comerciais.


## Revisão das proporções após o segundo retorno visual

A montagem anterior também foi rejeitada por deformação. O corpo não deve ser considerado artisticamente aprovado. A revisão atual restaura a silhueta e recortes do blazer da pose original, reconstrói uma única faixa antes coberta pelos braços e usa o mesmo encaixe de origem para cabeça, colarinho e cintura. O comparativo com a revisão imediatamente anterior está em `output/proportion_fix_comparison.png`; a referência original aparece em `output/comparison.png`.

O rig aprovado continua idêntico, assim como a fase e coordenação entre passadas/braços. A ligação visual usa proporções constantes próprias da referência: braço17pixels, antebraço21pixels e ombro deslocado15pixels para trás em relação ao controle esquemático. Esses valores ficam em `art.py` (`ARM_UPPER_LENGTH`, `ARM_FORE_LENGTH`, `ARM_SHOULDER_OFFSET`). Portanto as juntas visíveis dos braços **não coincidem diretamente** com os traços13/13do GIF esquemático. O teste mede a constância dos comprimentos visíveis, a preservação de identidade/fase e a cobertura do encaixe no blazer. Não há escala variável entre quadros nem estiramento dos recortes raster.

A arma agora fica próxima da horizontal e recebeu o preenchimento do carregador antes encoberto pela mão da referência. A bolsa vem do recorte original. As coxas e joelhos têm mais volume. O acabamento das pernas e a faixa reconstruída do blazer continuam sendo adaptações, sem alegação de fidelidade literal integral.

Os16testes técnicos e a validação Godot de animação passaram. Evidências desta revisão em `evidence/proportion-fix/`; a versão anterior está em `revisions/before_proportion_fix/`.
