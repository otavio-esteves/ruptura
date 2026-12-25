# Build0.4.4 — corredor ampliado, animação e projéteis

Pedido:27/10/2026; revisão integrada:28/10/2026. Godot4.7.2 stable, Compatibility, Linux x86_64. Entrega sobre a árvore local existente, preservando suas mudanças; não representa um commit novo.

## Resultado

Pedido direto de Otávio: concentrar o trabalho no corredor, com três agentes e integração central, antes de expandir o restante. O percurso passou de407.25 para2036.25unidades, exatamente5×. Recepção, Operações, Arquivo, Lounge e Segurança têm cinco controles de acesso e nove guardas em grupos1/2/2/2/2. Piso620, teto539, saída(2019,620). Recortes de panoramas existentes e pilares compõem a extensão sem esticar a arte.

O protagonista mantém a identidade da folha fornecida. Doze poses autorais por ciclo de deslocamento e sprint percorrem um ciclo ligado ao deslocamento real; NPCs usam oito de cada. Braços acompanham mira/recuo e recarga parada, agachada ou em movimento. Cabelo e gravata respondem a velocidade, aceleração, inversão, pouso e tiro por molas visuais com raízes fixas. `hero-literal.png` preserva os recortes separados das composições adaptadas; as poses compostas não são pixel a pixel idênticas à fonte.

Pistola, espingarda e recrutas emitem balas compactas que viajam e causam dano no impacto. Varredura entre posições evita atravessar paredes; entrar/sair da trajetória depois do disparo altera o resultado. Mantidos danos, munição, recarga e velocidades corporais. Clarão curto em duas fases, fumaça, estojo com queda/rebote e impactos de vidro/papel/metal/madeira/tecido completam o disparo. O controlador compartilhado também altera o tempo do dano nas arenas existentes; a regressão inclui essas cenas.

HUD tem vida numérica, medidor e perda recente ligados ao Health real. Inimigos têm barras mínimas acima da cabeça, sem texto sobre o rosto; os medidores se empilham quando duas ameaças cruzam a mesma posição. Arquivos móveis de aço, monitores, vidro e bateria oferecem proteção/destruição real, loot e resíduos cosméticos. Ventiladores, indicadores, monitores e folhas dão movimento discreto ao ambiente; relógio, impressora, sinalização de arquivo, cordão da persiana e câmera distinguem as atividades dos recintos. Efeitos reduzidos estabilizam a ambientação, interrompem fumaça residual e preservam balas/avisos/colisão. O vidro dos portões conserva colisão exatamente na parte ainda visível durante o recolhimento; avisos de tiro param na cobertura real. Estojos de tiros durante salto usam uma superfície sondada abaixo do ponto de ejeção, sem inventar apoio na altura do jogador.

Abrir, limpar e repetir a abertura conserva os saves de Cinzas/laboratório. Há15de vida e10de munição por controle, recursos opcionais no percurso e espingarda após o terceiro. F5 reinicia a abertura; E/↑ na saída retoma o checkpoint anterior de Cinzas. Não foi criado checkpoint persistente do corredor.

## Revisão e limites

A revisão gráfica identificou e corrigiu pernas rasgadas por deformação de recortes cruzados, pele removida indevidamente nas poses de dano, bota vizinha no recorte de morte, objetos planos destoando do fundo e dois erros de integração GDScript. A deformação dos recortes de pernas cruzadas foi substituída por máscaras explícitas de coxa, canela e bota, rasterizadas na autoria a partir de alvos de apoio/retorno e solução de joelho. O apoio considera o contorno da bota girada; não há IK físico em runtime. Braços em mira alta podem sobrepor o rosto, conforme a composição da folha. Os ciclos de deslocamento e sprint agora têm12poses novas cada, em vez da seleção dos cinco recortes próximos da fonte; precisam ser comparados em movimento na escala do jogo. A espingarda ganhou extensão autoral de cano, tubo e empunhadura com a paleta amostrada da arma fornecida. Mãos e recebedor continuam da folha; a ponta física acompanha a extensão e o recuo. A recarga combina a mesma arma base com extensão orientada por pose. A inspeção da espingarda também revelou marcadores genéricos de cano e extração parcial da arma no salto: a tabela de pontas foi auditada nos recortes e as máscaras aéreas passaram a transferir o cano inteiro aos braços. A mira do mouse resolve o deslocamento lateral da arma em relação ao ombro para manter cursor, cano e trajetória alinhados após trocar a pose. As composições continuam sujeitas à curadoria jogável do corredor.

Metal Slug é parâmetro de detalhe, expressividade e diversão, estudado pela [apresentação oficial da SNK](https://www.snk-corp.co.jp/us/anniversary/metalslug30th/). Não foram copiados seus assets. A implementação melhora os requisitos concretos, mas equivalência artística/diversão, gamepad físico, audição e desempenho prolongado continuam exigindo revisão humana. Não há aprovação de gates nem produção de outros capítulos.

## Validação e artefatos

- Suíte central:20scripts,1.040linhas `PASS` e teste adicional de estabilidade de molas/poses, todos concluídos sem falhas. Inclui viagem/impacto/anti-túnel, munição/recarga, inimigos, cobertura, explosão/LOS, saves, missão existente, cinco encontros e ligação da vida ao HUD. Perfis isolados pelo validador, incluindo o smoke inicial de arena. Dois avisos de leitura PNG da fixture de animação foram corrigidos e esse teste reexecutado sem diagnósticos.
- Importação e capturas gráficas: logs em `/tmp/ruptura-044-*.log`. Capturas em `reports/corridor-review/`: entrada, cinco zonas, saída e poses. Sessão gráfica Radeon R7M260 confirmada no log; áudio Dummy nas fixtures.
- Ferramentas: `preview_corridor.gd`, `record_movement.gd` e `record_corridor_action.gd`, em `tools/art/`. Gravações roteirizadas mostram o controlador real e os encontros; não são playtest humano. `benchmark_corridor.gd` mede uma carga curta com dois NPCs e imunidade exclusivamente na fixture.
- Executável final e hashes: `builds/linux/ruptura.x86_64` e `builds/linux/BUILD_INFO.json`. O binário0.4.3 foi preservado em `builds/archive/ruptura-0.4.3.x86_64`.

Resultados de exportação, execução portátil, gravações e benchmark são registrados no manifesto e nos relatórios locais após cada execução; os números abaixo são os medidos nesta entrega.

Revisão de movimento atual (roteirizada, não playtest humano): `reports/locomotion-review/12-pose-sheet.png`, `jog-preview.png` e `sprint-preview.png` (72quadros cada a30FPS). A ação dos cinco encontros é recapturada em `reports/corridor-action-frames/` e empacotada em `reports/corridor-review/action-preview.png` (240quadros a12FPS, física60Hz). `hero-shotgun-poses.png` complementa a prancha da pistola. As prévias antigas da0.4.3 permanecem históricas.

### Medição e pacote da revisão28/10

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|707|58.85|18.51ms|31.01ms|53.94ms|
|30FPS|361|30.01|35.92ms|38.75ms|40.49ms|

Carga curta com dois NPCs e imunidade da fixture,12s mais2s de aquecimento, AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Não aprova o gate prolongado. Pacote Linux: `86322608`bytes; SHA-256 `f11f05db29eb6510ea2b76e36b9afffd56240e385100417b4055879232a0cbca`. Executado fora do projeto por180quadros com perfil isolado, áudio Dummy e sem gravar missão/laboratório.
