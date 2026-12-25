# Desempenho e verificação Linux

Referência de escopo e gates: plano vigente, seções 8, 9 e 13. Este registro não aprova conforto, aparência ou compatibilidade por testes headless.

## Ambiente observado — 25/10/2026

- DMI: Dell Inc. Inspiron 5547, revisão A13. É o notebook-alvo do plano.
- CPU Intel Core i7-4510U, 2 núcleos/4 threads; MemTotal observado 16.261.896 kB (~15,5 GiB).
- Debian GNU/Linux 13.7 (trixie), kernel 6.12.111+deb13-amd64, x86_64.
- Sessão Wayland; DISPLAY=:0 e WAYLAND_DISPLAY=wayland-0.
- Sonda `glxinfo -B`: renderização direta acelerada Intel HD Graphics 4400 (HSW GT2), Mesa 25.0.7-2+deb13u1, OpenGL Compatibility 4.6.
- PCI também identifica AMD Topaz XT, driver amdgpu. A Godot selecionou automaticamente a dedicada e registrou `AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.111+deb13-amd64)` no runtime gráfico. Intel usa i915.
- Engine executada para identificação: 4.7.2.stable.official.ed1daf0bf.
- Templates ausentes inicialmente; instalados pelo integrador após conferir SHA-512 oficial. Versão4.7.2 igual à engine; detalhes em [TOOLCHAIN](TOOLCHAIN.md). Fonte de energia AC conectada na verificação final.

O renderer da sonda GLX não comprova qual GPU a Godot efetivamente usará. Registrar também o cabeçalho de uma execução gráfica, resolução, limite de FPS, perfil, estado de energia e commit da build. Relatório completo local: `reports/environment.json`, gerado por `collect_environment.py`; não contém números de série.

## Comandos reproduzíveis

Executar da raiz do projeto, uma operação Godot por vez. `GODOT_BIN` pode apontar para outra instalação **4.7.2 estável**; padrão: `/home/otavio/Downloads/Apps/Godot_v4.7.2-stable_linux.x86_64`.

```bash
python3 tools/validation/collect_environment.py
python3 tools/validation/validate.py import
python3 tools/validation/validate.py check
python3 tools/validation/validate.py export-linux
```

`check` importa, executa 120 frames headless com `--auto-arena` e roda `tests/player_smoke.gd`, sem valor de benchmark. Os comandos falham se houver erros de processo, parser ou runtime emitidos pela engine. Cada subprocesso de importação/teste tem limite de 120 s; exportação, 180 s; identificação de engine, 15 s. O preset de exportação deve se chamar `Linux`; saída padrão `builds/linux/ruptura.x86_64`, com permissão executável. Exportação ausente ou malsucedida não equivale a suporte validado. Estes scripts não instalam dependências.

Para medir o pacote, copiar o executável gerado (PCK embutido) para uma pasta temporária fora do projeto, entrar nessa pasta e executar graficamente:

```bash
./ruptura.x86_64 -- --auto-arena --benchmark-seconds=600
```

O overlay integrado descarta 2 s de aquecimento e então gera `user://benchmarks/<timestamp>.csv` com coluna `frame_ms`. Na configuração padrão Linux, `user://` fica sob `~/.local/share/godot/app_userdata/RUPTURA/`; conferir o caminho exibido pelo jogo. Benchmark headless deve ser rejeitado pela coleta. Registrar separadamente observações de carregamento e percurso feito; uma arena sem inimigos não representa combate.

```bash
python3 tools/validation/summarize_frames.py /caminho/benchmark.csv --output reports/benchmark-summary.json
```

O coletor usa diferenças de `Time.get_ticks_usec()` entre frames, em milissegundos; não usa o delta ajustado pela engine. O CSV recebe um sidecar `.json` com GPU, engine, resolução e limite de FPS. Perda de foco ou abertura do menu cancela a captura sem produzir resultado; captura automática cancelada termina com código1. O resumo usa esses intervalos de tempo real por frame renderizado. Média de FPS = `1000 / média(frame_ms)`. Percentis p95/p99 usam nearest rank: ordenar N intervalos e selecionar índice `ceil(p*N)-1`. O **1% low** é `1000 / média dos ceil(N*0.01) maiores intervalos`; para N<100 usa ao menos um frame. Não equivale a 1/p99. Nenhuma amostra é removida silenciosamente: valores vazios, não finitos, zero ou negativos causam falha; stutters presentes permanecem no resultado. Nenhum filtro de aquecimento é aplicado pelo resumo. A soma dos intervalos informa duração observada.

## Verificação das ferramentas neste ciclo

Executados: identificação da engine, coleta de ambiente e verificação das fórmulas com sequência 1..100 ms (p95=95, p99=99, 1% low=10 FPS), amostra única e rejeição de conjuntos vazios/valores inválidos. Integração central executou importação, arena headless e21 verificações de jogador/menu, todas aprovadas. Exportação Linux release concluída e executável gráfico iniciado de `/tmp/ruptura-package`, fora do projeto, com saída0 após120 frames e sem erros. Escrita em `user://prototype_probe.txt` confirmada. Menu/arena capturados e inspecionados visualmente; tom sintetizado executou sem erro, mas audição não foi validada.

## Pendências do gate

- Capturar 10 minutos no pacote gráfico, com resolução/perfil/cap de FPS e commit; medir memória e observar stutters.
- Validar input, áudio, gravação em `user://`, foco, redimensionamento, fullscreen e reconexão de controle físico.
- Comparar mira e movimento a 30/60 FPS com mouse/teclado e gamepad real.
- Cenários com inimigos, explosões e boss ficam para os marcos próprios; não aprovados pelo benchmark vazio.
- Windows exige validação nativa própria; não executada.

As metas experimentais do plano são p95≤16,7 ms/p99≤33,3 ms a 60 FPS ou, por decisão explícita, p95≤33,3 ms/p99≤50 ms a 30 FPS. Este registro não declara nenhuma meta atingida.

## Evidências do pacote e medições exploratórias

Fonte do pacote: commit `908401e26c1f4bea269b26756b91b702ef95db5e`. Binário Linux x86_64 com73.547.568 bytes, SHA-256 `7b15c4104b58eba6bc80799ab54e06f964e7030d087d7eec41c0ab796728297b`. Manifesto local `builds/linux/BUILD_INFO.json`. Resolução interna640×360 e janela1280×720, cap60FPS, Compatibility; sem inimigos/combate. A sessão declarada é Wayland, sem afirmar backend nativo Wayland da janela Godot.

Antes da correção para relógio monotônico, duas sondagens no runtime de desenvolvimento produziram: AMD10s, média48,54FPS/p95 36,27ms/p99 51,88ms; Intel30s, média56,28FPS/p95 25,24ms/p99 34,03ms. A Intel foi selecionada com `DRI_PRIME=0`; a engine emitiu aviso sobre esse valor, mas identificou explicitamente Intel HD4400. São dados exploratórios baseados no delta da engine, sem controle suficiente de foco/carga; não são comparação conclusiva das GPUs e não aprovam meta alguma.

A tentativa de captura30s no pacote final foi cancelada por perda de foco e retornou1, sem CSV, como previsto. O smoke gráfico subsequente fora do diretório do projeto passou. Ainda é necessário medir o pacote final com janela ativa por10min e observar memória/stutters. Logs, capturas e relatórios brutos locais em `reports/` e `/tmp/ruptura-tools/`, não versionados.

## Ciclo0.2 — arena de combate

A build0.2 acrescenta combate e três encontros; os números exploratórios da0.1 acima não representam esse cenário. A suíte completa passou171 verificações, seguida por mais duas regressões de remapeamento no teste de menu. Inclui testes de munição/recarga/obstrução, dano/invulnerabilidade, explosões/LOS/cadeia, IA/ataque cancelado, salto/queda com colisão real, checkpoint/corrupção/settings e fluxo completo do encontro. Os testes de fluxo eliminam os inimigos por API para verificar o diretor; não simulam playtest de habilidade. Dez resets verificam uma única instância do jogador e o conjunto esperado de props. Saves de teste usam caminhos isolados.

Sessão gráfica local Compatibility na Radeon abriu menu/opções/arena e executou arma sem erros de console. Capturas em `reports/combat-{menu,options,arena}.png` inspecionadas. O menu inclui modo assistido, volume e remapeamento de teclado; gamepad tem presets, sem remapeamento completo. Audição e controle físico não verificados. Ainda não há dados suficientes para aprovar desempenho em combate ou sessenta FPS. Repetir benchmark prolongado no pacote exportado com janela ativa após o playtest.

## Ciclo0.3 — Cinzas expandido

Suíte consolidada:746 verificações aprovadas, sem erros ou avisos no log. A contagem inclui contratos de autoria dos layouts; não equivale a746 sessões de jogo. Cobre geometria/apoios reais dos três setores, padrões/fases/LOS da Chacal, dano único por ataque, impacto no piso avisado, cobertura atingida por dash, assistência de mira sem atravessar parede, corrupção/backup e fluxo completo com retry/segredos/transmissão/reabertura. Os testes de progressão eliminam inimigos por API; os de chefe exercitam tanto regras quanto colisões físicas em cenas de teste. Não comprovam diversão ou balanceamento.

A sessão gráfica de inspeção abriu ruína, pátio, duas fases do chefe, opções e encerramento na Radeon R7M260/Compatibility. Capturas em `reports/cinzas-*.png`. Os estados das capturas foram preparados por script para permitir inspeção repetível; não representam uma partida humana concluída. Arte de fundo estática e superfícies simples, sem luz dinâmica ou partículas permanentes. A função de assistência é opt-in e permanece pendente de avaliação com controle físico.

A aprovação do benchmark longo permanece aberta. As capturas exploratórias0.1 não valem para os cenários0.3. Para reproduzir a entrada de Cinzas no pacote, usar `-- --auto-mission --benchmark-seconds=600` com a janela ativa; a entrada parada não mede combate, chefe ou explosões. Para esses cenários, usar a mesma rota/atividade em capturas manuais e registrar o trecho. Guardar commit, GPU efetiva, estado de energia, resolução e opções junto dos CSVs.

## Polimento visual0.3.1

Novos atlas de pixels são gerados somente na autoria; o jogo seleciona regiões de texturas cacheadas. Passada e estados visuais acrescentam timers sem alterar a física. Fundo/material permanecem estáticos; não há luz dinâmica, shader caro ou ruído por pixel em runtime. Filtragem nearest e snapping de transforms atuam na apresentação.

A suíte de regressão existente passou746 verificações sem erros/avisos neste incremento. Capturas gráficas da missão e da prancha utilizaram a Radeon R7M260/Compatibility. `record_movement.gd` captura o controlador em um cenário de revisão isolado e roteirizado; não mede desempenho nem substitui teste humano. A prévia APNG usa os PNGs capturados sem interpolação. As medições antigas não aprovam desempenho da build0.3.1; o benchmark prolongado continua pendente.

## Ciclo0.4 — direção corporativa e controle

Suíte consolidada:829 verificações aprovadas, sem erros/avisos. Novos testes cobrem vetor do esquerdo, precisão independente opcional do direito, centro/deadzone/diagonais/mouse, persistência do modo e pressão dos inimigos. A comparação de dificuldade usa ataques em física real, modo padrão/assistido, reposição com parede/limite de plataforma e dano único. Nenhuma fixture escreve em progresso real.

Cenários agora usam decoração corporativa estática, com fundos escuros e faixa recuada para preservar o executivo preto. Não foi acrescentada iluminação dinâmica nem overlay sobre o HUD. Novos sprites têm o mesmo tamanho e orçamento de atlas. Reposicionamento adiciona uma sondagem curta de chão apenas na recuperação ativa do recruta. Desempenho prolongado e conforto de mira com controle físico continuam pendentes; as medições0.3 não aprovam a0.4.

## Refinamento0.4.1 — exercício gráfico em Operações

`tools/validation/benchmark_corporate.gd` instancia a missão real em estágio2, com três inimigos ativos, deslocamento alternado, tiros e recarga. A fixture mantém imunidade no jogador/inimigos para conservar a carga, silencia áudio e usa perfis temporários isolados. Não equivale a uma partida ou benchmark do pacote. A perda de foco é ignorada apenas nesta ferramenta. O overlay mede12s após2s de aquecimento, sem remover stutters.

Comandos: executar graficamente `--path . --script tools/validation/benchmark_corporate.gd`; repetir com `-- --fps=30`. Resumos via `summarize_frames.py`; CSVs em `reports/corporate-combat.csv` e `reports/corporate-combat-30.csv`. O validador marca `reports/` com `.gdignore` para impedir que a Godot importe CSVs como traduções ou PNGs de revisão como recursos do jogo.

Em26/10/2026, Radeon R7M260/Compatibility, janela1280×720, viewport640×360, energia AC conectada:

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|675|56,24|30,32ms|34,25ms|39,54ms|
|30FPS|361|30,00|34,61ms|37,20ms|40,90ms|

As amostras curtas não atingem os limiares de p95 do plano e não aprovam o gate. Também não estabelecem regressão contra builds anteriores, pois o cenário/atividade medidos são novos. O limite padrão permanece60FPS; F3 continua oferecendo30FPS. Benchmark prolongado no pacote e avaliação de conforto seguem pendentes. Logs locais em `/tmp/ruptura-041-benchmark*.log`, resumos JSON e dados brutos em `reports/`.

## Fechamento0.4.2 — inicialização gráfica

Em27/10/2026, suíte completa com834verificações e exportação Linux passaram sem erros/avisos. O pacote1280×720/câmera2× abriu fora do projeto na Intel HD4400 por180quadros, com perfil temporário, escrita em user:// confirmada e saída0. Essa execução usou áudio Dummy e não foi benchmark. Não há nova medição prolongada nem comparação de desempenho aprovada para a resolução0.4.2; números0.4.1 acima continuam históricos. Evidências e hash em [BUILD_0_4_2](BUILD_0_4_2.md).

## Corredor0.4.3 — verificação técnica

Suíte final:857verificações aprovadas sem erros/avisos. Novo pacote abriu o corredor por180quadros na Intel HD4400, fora do projeto e com perfil temporário, sem gravar saves da missão/laboratório. Câmera16/3 e assets em3/16 produzem pixels1:1 em1280×720. A captura offline de160quadros a12FPS usa tempo fixo e grava PNGs lentamente; não é benchmark. Não foram aprovadas metas de desempenho para essa apresentação. Hash e limites em [BUILD_0_4_3](BUILD_0_4_3.md).

## Corredor0.4.4 — revisão integrada28/10/2026

Suíte central:20scripts,1.040linhas PASS e asserções de animação, sem falhas. Avisos de leitura PNG da fixture foram corrigidos e ela reexecutada limpa. Linux exportado e aberto fora do projeto por180quadros, em perfil temporário e áudio Dummy; nenhum save de missão/laboratório escrito.

Carga curta em1280×720, Compatibility, AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Dois inimigos ativos, movimento, tiros e recarga; imunidade apenas na fixture. Janela de12s após2s de aquecimento, sem remover stutters.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|707|58.85|18.51ms|31.01ms|53.94ms|
|30FPS|361|30.01|35.92ms|38.75ms|40.49ms|

Dados e metadados em `reports/corridor-combat{,-30}.csv` e resumos JSON correspondentes. A medição curta não aprova benchmark prolongado, gamepad físico, áudio audível ou diversão. Hash e detalhes do pacote em `builds/linux/BUILD_INFO.json`.

## Locomoção0.4.5 — 28/10/2026

Ciclos de corpo inteiro são rasterizados na autoria em atlas2048×3072; amostras de juntas são cacheadas no runtime. Suíte20scripts/1.040linhas PASS e regressão direcionada passaram sem diagnósticos. Gravações do controlador real a30/60FPS verificaram deslocamento, sprint, recuo, parada e recarga em movimento.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.69|17.13ms|19.91ms|35.68ms|
|30FPS|361|30.00|33.85ms|37.71ms|40.59ms|

Carga curta de12s após2s de aquecimento, dois NPCs ativos,1280×720/Compatibility, AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Imunidade é exclusiva da fixture. Dados com versão em `reports/corridor-045-combat{,-30}.csv` e resumos JSON. Comparações com a0.4.4 não são um A/B controlado. O pacote abriu fora do projeto por180quadros sem escrever progresso. Benchmark prolongado e aceite humano continuam pendentes.

## Locomoção 0.4.6 — 28/10/2026

20 scripts passaram, incluindo a origem física do primeiro disparo na corrida. O renderer usa núcleo corporal/pernas juntos e partes de braço desde os ombros; o atlas superior de autoria não é carregado separadamente no runtime. Capturas fixadas a 30/60 FPS são evidência de animação, sem representar taxa de renderização medida.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60 FPS|714|59.46|17.54 ms|23.47 ms|58.10 ms|
|30 FPS|361|30.00|33.86 ms|34.97 ms|42.38 ms|

Carga curta de 12 s após 2 s de aquecimento; AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). CSVs com versão em `reports/corridor-046-combat{,-30}.csv`. Não é comparação A/B controlada com revisões anteriores. Gate prolongado e aceite artístico permanecem pendentes.

## Corrida fornecida0.4.7

O runtime desenha as oito poses coordenadas; o atlas procedural anterior não é carregado para corrida. Suíte20scripts/1.047linhas PASS, regressão direcionada após máscaras e verificação de partida/parede/esquerda passaram.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.68|17.87ms|21.09ms|44.40ms|
|30FPS|361|30.00|33.79ms|34.90ms|36.08ms|

Carga curta de12s após2s de aquecimento, AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Dados em `reports/corridor-047-combat{,-30}.csv`; não é comparação A/B. As capturas a30/60FPS são fixadas, sem representar taxa de renderização medida. Gate prolongado e aceite artístico continuam pendentes.

## Corrida30quadros /0.4.8

Atlas1536×1280 em6×5células. Recuperação dos30personagens ocorre na autoria, sem segmentação em runtime.30FPS de animação na velocidade normal; o renderizador pode operar a30/60FPS. A suíte20scripts e a verificação de partida/parede/esquerda passaram.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60FPS|717|59.67|18.06ms|20.90ms|51.55ms|
|30FPS|360|30.00|35.64ms|38.10ms|52.41ms|

Carga curta de12s após2s de aquecimento; AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Dados em `reports/corridor-048-combat{,-30}.csv`. Capturas de animação fixadas a30/60FPS não são benchmark. Gate prolongado e aceite artístico permanecem pendentes.
