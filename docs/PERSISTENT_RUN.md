# Relatório de reconstrução da corrida — 30/10/2026

## Resultado implementado

Autoria determinística com identidades anatômicas persistentes, IK de duas cadeias para as pernas, curvas Hermite periódicas para os pés, braços contralaterais e corpo/cabeça coordenados.16poses principais;30amostras reais adicionais. Não houve geração independente de imagens por IA. Uma única pose da referênciav4 fornece cabeça, botas e arma como recortes rígidos. A revisão após o retorno do usuário substituiu recortes esticados de mangas/calça por roupa de contorno contínuo ligada às juntas. A versão anterior deste relatório foi preservada em `revisions/before_body_fix/REPORT.md`.

A pasta inicialmente aberta (`gif`) continha somente imagens, prompts e uma préviaHTML. A inspeção localizou o jogo em `../rupture`, Godot4.7.2, GDScript, Compatibility, física60Hz, velocidades150/220unidades/s. A corrida ativa anterior usava30desenhos importados sem rig persistente e passada150. A préviav4 desta pasta ainda prolongava os quatro primeiros quadros para compensar assimetria da sequência. Os pipelines anteriores tinham IK e recortes experimentais, porém a corrida ativa os contornava; também havia risco de ramo de joelho inadequado na convenção de coordenadas e trajetórias com derivadas discrepantes no contato.

## Correção visual após revisão do usuário

O usuário aprovou o esqueleto e rejeitou a deformação do protagonista. O rig, seus parâmetros e o GIF estrutural foram preservados **byte a byte**, conforme `evidence/body-fix/skeleton_unchanged.log`.

A causa estava na montagem visual: tronco e braços usavam âncoras de origem incompatíveis, e texturas pequenas eram alongadas em um eixo para cobrir ossos maiores. A correção remove essa montagem e cria camisa, blazer, mangas e calças como superfícies contínuas diretamente sobre as juntas aprovadas. As articulações são unidas antes do sombreamento; não têm contornos internos que as dividam em pedaços. Detalhes, rasgos e punhos têm tamanho fixo. Botas, cabeça e arma aceitam apenas transformações rígidas; uma tentativa de esticamento agora produz erro explícito.

Um teste novo encontrou ainda uma autointerseção na silhueta de um joelho profundamente flexionado. O renderer passou a construir a união das duas partes antes de colorir, mantendo cobertura contínua. A largura do tornozelo também foi ajustada para conservar a linha de chão sem alterar a posição da junta.

As14verificações passaram, incluindo quatro testes específicos da montagem: rejeição de estiramento, conservação de área em rotação, cobertura das cadeias de braço/perna em160fases e ligação do torso aos ombros/quadril. O comparativo está em `output/body_fix_comparison.png`; a versão rejeitada está em `revisions/before_body_fix/`. Os testes de cobertura não substituem a revisão visual do autor. As cores e marcas das roupas foram reconstruídas; não há alegação de fidelidade literal ao desenho integral original.

Os logs novos de importação, teste Godot e renderização estão em `evidence/body-fix/`. As gravações e o benchmark descritos adiante pertencem à calibração estrutural anterior; seus dados não foram reclassificados como evidência artística da roupa nova.

## Revisão seguinte — proporções e desenho de referência

O segundo retorno do usuário informou que a figura continuava deformada; a roupa geométrica anterior **não foi aprovada**. A inspeção comparativa mostrou tronco estreito, braços curtos em relação ao desenho de origem e cabeça alta demais sobre o colarinho. A revisão atual recupera uma silhueta canônica do blazer original, incluindo costas, gola e cauda; somente a faixa antes encoberta pelos braços é reconstruída uma vez. Cabeça e camisa usam uma origem comum na cintura da referência, conservando os pixels do rosto/cabelo e fechando a junção do pescoço.

A animação de controle permanece idêntica byte a byte. O encaixe visível dos braços foi recalibrado para comprimentos constantes de17/21pixels e ombro15pixels para trás do controle esquemático. Isso preserva fase, flexão, identidade e alternância, mas as juntas visíveis não coincidem diretamente com os segmentos13/13do esqueleto de depuração. Os comprimentos visíveis são verificados em160fases, assim como a sobreposição das mangas ao blazer. O novo encaixe de ombro é exportado nos metadados e compartilhado com mira e tiro no Godot.

As pernas receberam mais volume; a bolsa é um recorte rígido da referência. A arma foi aproximada da horizontal, evitando sobrepor o cano às pernas durante a recuperação. O carregador foi preenchido onde antes havia um buraco deixado pela remoção da mão da imagem original. Não houve alteração de velocidade, colisões ou lógica de combate.

**16testes passaram**, junto com `animation_smoke.gd` e a renderização da folha de corrida/mira/recarga no Godot. Evidências em `evidence/proportion-fix/`, comparação da revisão anterior em `output/proportion_fix_comparison.png` e comparação com a fonte em `output/comparison.png`. As verificações anteriores e o benchmark permanecem históricos, sem implicar aceite artístico desta revisão. A versão rejeitada foi preservada em `revisions/before_proportion_fix/`.

## Arquivos de entrega

Todos os caminhos abaixo são relativos à pasta `gif`:

| Entrega | Caminho |
| --- | --- |
| Modelo e parâmetros | `run_cycle/rig.py`, `run_cycle/config.json` |
| Máscaras, textura e reconstrução de roupa | `run_cycle/art.py` |
| Gerador/exportador | `run_cycle/build.py`, `regenerate.sh` |
| Depuração | `run_cycle/output/skeleton.gif`, `skeleton_sheet.png`, `skeleton_frames/` |
| Protagonista | `run_cycle/output/run.gif`, `run.png`, `run_frames/` |
| Camadas de combate | `run_cycle/output/run-body.png`, `run-arms.png` |
|30poses | `run_cycle/output/run_30.png` |
| Comparação e sobreposição | `run_cycle/output/comparison.png`, `overlay.png`, `contact_sheet.png` |
| Trajetórias e medidas | `run_cycle/output/trajectories.png`, `joints.json`, `diagnostics.json` |
| Prévia com pausa, fase, espelho e velocidade | `run_cycle/preview.html` |
| Testes | `tests/test_rig.py`, `tests/test_exports.py`, `tests/test_art_binding.py` |
| Instruções | `run_cycle/README.md` |
| Evidências Godot | `run_cycle/evidence/` |

Integração no repositório do jogo:

- `assets/art/persistent_run/hero-run{,-body,-arms}.png`: atlas1024×1024, grade4×4, células256.
- `assets/art/persistent_run/hero-run.json`: ombro e ponta da arma de cada pose.
- `assets/art/persistent_run/hero-run-config.gd`: parâmetros gerados, sem ajuste manual.
- `game/visuals/reference_run.gd`: utiliza os novos recursos; conserva mira, recarga, recoil, cano físico, espelho e interface do player.
- `tests/animation_smoke.gd`: expectativas atualizadas para16poses e a passada física auditada.
- `tools/art/persistent_run/`: cópia independente de toda a autoria, fonte e testes; não depende desta pasta`gif`.
- `tools/art/{preview,record}_persistent_run.gd`: capturas com o renderer e controlador reais.
- `tools/validation/benchmark_persistent_run.gd`: medição no corredor real.
- `docs/PERSISTENT_RUN.md`: relatório desta integração.

O controlador do jogador, colisores, hitboxes, dano, munição, saves e velocidades físicas não foram alterados. A fase já avançava por distância e agora usa a nova passada por meio da interface existente. O bloqueio em parede congela o ciclo; reinício parte do contato. Poses de outros estados permanecem na implementação anterior.

## Iteração e revisão visual

Primeiro foram gerados o esqueleto colorido e suas trajetórias. Após os testes e a inspeção das montagens, foram corrigidos o sentido inicial dos braços, a máscara da mão antiga na arma, a trajetória das mãos diante do rosto, a largura da calça, as origens das botas e pixels isolados nas transformações. Uma primeira calibração com passada45ficou rápida; a revisão final adotou63unidades e apoio24%, com mais extensão de perna e cadência menor.

Foram examinadas a folha estrutural, trajetórias, montagens completas, zoom de pixels, comparação com a fonte, mira/recarga no renderer real e montagens das gravações para direita, esquerda e sprint, incluindo a parada. Os GIFs foram decodificados programaticamente; a análise visual aqui usou imagens e montagens estáticas, não uma observação humana contínua da reprodução. Não há declaração de aprovação artística definitiva.

## Verificações e medidas

`python -m unittest discover -s tests -v`: **16testes passaram**. Cobrem comprimentos de braços/pernas, identificadores, ramo do joelho, limites de joelho/cotovelo, continuidadeC1 nos nós e fechamento, contralateralidade, alternância temporal, velocidade do pé durante apoio, grade/pivô, composição das camadas, alpha binário, paleta limitada, pixels conectados, timing e alpha do GIF,30amostras distintas e reprodução determinística.

Diagnóstico de4000amostras contínuas:

- Erro máximo de comprimento:1,78×10⁻¹⁴pixel.
- Ângulo interno dos joelhos:31,34°–165,15°; nenhum ramo invertido ou extensão forçada.
- Maior deslocamento de junta entre poses principais:14,25pixels nativos; emenda15→0:5,21pixels. O fechamento da função é exato; as poses finais distintas não precisam ser iguais.
- Apoio rasterizado termina no chão112; varredura de240amostras admite até1pixel de quantização durante voo.
-16PNGs distintos e30amostras distintas; GIF final16quadros/840ms/loop infinito, alpha igual aos PNGs em todos os quadros.

`python3 ../rupture/tools/validation/validate.py check`: **suíte completa passou** na primeira integração, incluindo movimento, combate, saves, missão, corredor e animação. Após a calibração final, importação, `animation_smoke.gd` e `check_run_flow.gd` passaram novamente. Logs em`evidence/`. A sintaxeJavaScript da prévia também foi compilada; não houve teste automatizado de navegador.

Gravações finais do controlador real:

| Cenário | FPS | Quadros | Poses observadas | Resultado |
| --- | ---: | ---: | ---: | --- |
| Direita e parada |60|144|16|Passou|
| Esquerda e parada |30|72|16|Passou|
| Sprint e parada |60|144|16|Passou|

`review_game.py` verificou310intervalos em corrida contra a distância física registrada, com erro máximo de fase de1,0×10⁻⁵ciclo (CSV arredondado), e velocidade final zero nos três cenários. Evidências: `evidence/game_{jog_60,left_30,sprint_60}.{gif,png}`, CSVs e `controller_checks.json`. Os PNGs brutos ficam no jogo em`reports/persistent-run/`.

A cópia de autoria instalada no repositório do jogo regenerou os **cinco arquivos de runtime idênticos byte a byte** em outro diretório. Hashes em`evidence/reproducibility.json`. A fonte preservada temSHA256`86d71203cd296864efd356376a96d55d692303701eb5d8fc02176d67c2a9b8c0`, igual ao PNGv4 original.

## Desempenho

Corredor real1280×720, Compatibility, AMDRadeonR7M260, dois inimigos ativos, fixture imune,2s de aquecimento e12s de medição:721amostras, média16,666ms (60,00FPS),P9519,297ms,P9921,629ms. Medição limitada a60FPS; não mede capacidade máxima nem garante o mesmo desempenho em outras máquinas. Dados brutos e metadados em`evidence/performance.{csv,json}`.

O runtime não executa IK, splines ou rasterização de membros. Continua desenhando atlas pré-calculados e transformando a camada de mira pelo ombro. Os três atlas agora somam12MiB emRGBA sem compressão, contra22,5MiB dos atlas anteriores; isso é uma estimativa de armazenamento de textura, não da memória total do jogo.

## Limitações e aceite

A correção estrutural, exportação e integração têm evidência automatizada e gráfica. Naturalidade e fidelidade artística ainda exigem revisão do autor; não se consideram todos os critérios estéticos encerrados.

- O ciclo de prévia dura0,84s; para não deslizar no jogo, a passada63exige0,42s a150unidades/s e0,286s a220. Manter0,75–1,0s simultaneamente às velocidades físicas e à escala atual exigiria outro compromisso de design. O sprint ainda pode parecer rápido.
- A função contínua não desliza durante apoio. A reprodução dos sprites pré-calculados mantém a quantização de tempo e posição; não há foot-lock subpixel em cada render.
- O tronco encoberto foi reconstruído e a bolsa simplificada. Há diferenças de silhueta e acabamento em relação ao desenho integral original. Contornos rotacionados por nearest variam suas escadinhas.
- A arma é carregada pela mão direita; o braço esquerdo fica livre para a contralateralidade. Mira/recarga reutilizam a articulação do ombro existente, em vez de IK de duas mãos específica de cada arma.
- Idle e outros estados usam a arte anterior; as gravações mostram diferença visível de acabamento ao parar. Não foi aplicada dissolvência entre sprites, que prejudicaria a leitura de pixel art.
- O benchmark foi executado na máquina disponível; gamepad físico e teste humano prolongado não foram realizados.

Não foram apagados ou substituídos os sprites originais. As alterações anteriores já existentes no projeto foram preservadas. Os dois arquivos de integração alterados têm cópias anteriores em`source/integration_before/` e diffs em`evidence/`.
