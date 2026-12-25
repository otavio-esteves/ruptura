# Build 0.4.6 — cintura comum e corrida livre

A locomoção da 0.4.5 também foi rejeitada: as pernas e a parte superior continuavam parecendo desconectadas. A nova revisão parte do [estudo com referências visuais](LOCOMOTION_STUDY.md) e da escolha expressa do usuário: arma mais baixa e braço livre acompanhando a passada.

A auditoria encontrou um pivô de braço perto do cotovelo e parte da manga presa ao busto. O sprint misturava perspectivas de duas poses e usava pernas longas para a anatomia da fonte. A correção compartilha a pose 0 entre os dois modos, articula o braço desde o ombro e usa coxa/canela de 32/31 pixels. O ritmo de contato, compressão e retorno controla cintura e tronco; a cabeça compensa parte da inclinação. Núcleo corporal e pernas são rasterizados juntos, com tecido contínuo na cintura. O antebraço livre passa à frente da roupa quando cruza o corpo, preservando a leitura do contrapeso. Cabelo e gravata herdam as mesmas transformações.

A arma baixa acompanha a passada sem atirar. O primeiro disparo aceito prepara a postura elevada antes de consultar a origem do cano; não espera a animação nem cria dano antecipado. A soltura do tiro mantém uma curta recuperação e baixa o braço. A recarga continua ligada à transferência real de munição, com a mão livre indo ao carregador/cintura. Nada disso altera velocidade física, salto, colisões, cadência de tiro ou dano.

As composições adaptam a folha autorizada do usuário e reconstruem tecido anteriormente coberto pelos braços. Não são poses literais. Nenhum asset dos jogos estudados integra o pacote. O corredor, NPCs, barras de vida e balas em viagem da 0.4.4 permanecem no escopo existente.

## Revisão e limites

Prancha e gravações do controlador real ficam em `reports/locomotion-046/`: deslocamento, sprint, primeiro tiro/manutenção/soltura, recarga, recuo e parada. Os recortes de 640×360 preservam a densidade de pixels do herói no corredor. CSVs registram estado, movimento, munição e peso da postura de tiro. Vídeos são montados a partir desses quadros, sem interpolação. A 0.4.5 foi arquivada para comparação.

Asserções verificam ligações de ombros, comprimentos, apoio, alcance, contraposição dos braços e origem física do projétil. Também é necessário verificar o primeiro tiro pelo controlador real, além da geometria isolada. Evidência automatizada não concede aprovação artística nem equivalência com Metal Slug ou os demais jogos. A troca final para a pose parada conserva o desenho parado da folha; esta revisão concentra a nova articulação na locomoção e na recarga em movimento.

A suíte central concluiu 20 scripts e 1047 linhas PASS, sem erros ou avisos. O teste integrado confirmou postura baixa sem tiro, elevação síncrona, primeira bala no cano elevado, dano depois do percurso, cooldown sem gasto duplicado e limpeza do timer no retry. Capturas incluem os seis modos/FPS indicados no manifesto, com parada verificada.

A bota traseira da pose parada apontava para trás; na corrida, somente esse recorte é reorientado em torno do tornozelo. Seu perfil de contato é reorientado junto, mantendo a sola sobre o piso. A perna inteira não é espelhada.

## Pacote e medição

Executável Linux aberto fora do projeto por 180 quadros com perfil temporário, sem gravar progresso de missão/laboratório. Manifesto local: `builds/linux/BUILD_INFO.json`. SHA-256 `fe3eb33889f95ccbdafbeb56a4b3b8f6f1c39e5068cfbb9a6574165e4b9ceb90`; 84182528 bytes.

| Limite | Frames | FPS médio | p95 | p99 | Máximo |
|---|---:|---:|---:|---:|---:|
|60 FPS|714|59.46|17.54 ms|23.47 ms|58.10 ms|
|30 FPS|361|30.00|33.86 ms|34.97 ms|42.38 ms|

Carga curta de 12 s após 2 s de aquecimento, dois inimigos ativos e imunidade exclusiva da fixture, na AMD Radeon R7 M260 (radeonsi, iceland, ACO, DRM 3.61, 6.12.113+deb13-amd64). Não estabelece gate de desempenho prolongado. Capturas fixadas em 30/60 FPS foram feitas na Intel HD Graphics 4400 e não medem desempenho. Arquivo `reports/locomotion-046/locomocao-046.mp4` reúne deslocamento, sprint, tiro, recarga e recuo (12 s); cada clipe também está disponível separadamente. PNGs e CSVs preservam os quadros e dados originais.

Na primeira medição a 60 FPS, a fixture avisou sobre dois objetos pendentes ao encerrar. Uma espera adicional para a limpeza diferida resolveu o aviso; a repetição com `--verbose` terminou sem erros/avisos. Isso altera apenas `benchmark_corridor.gd`; os dados da medição inicial e o pacote validado foram preservados.

## Regeneração

Definir `GODOT_BIN` como o caminho do executável Godot 4.7.2 e executar sequencialmente, sem outra instância importando o projeto:

```bash
"$GODOT_BIN" --headless --path . --script tools/art/import_reference_art.gd
"$GODOT_BIN" --headless --path . --script tools/art/build_hero_gait.gd
python3 tools/validation/validate.py check
```

A importação organiza a folha; a segunda ferramenta reconstrói núcleo corporal, pernas, partes de braço/arma e perfis de contato. `check` importa os recursos resultantes antes de executar os testes.
