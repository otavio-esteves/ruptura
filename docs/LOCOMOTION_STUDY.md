# Estudo de locomoção — corredor

Revisão de 28/10/2026. Otávio rejeitou a locomoção da 0.4.5: as pernas continuavam parecendo separadas da parte superior. Testes e capturas daquela versão não demonstravam que o gesto estava convincente. Para a nova revisão, escolheu **arma mais baixa e braço livre acompanhando a passada** durante o deslocamento sem tiro. A resposta ao comando de disparar deve continuar imediata.

## Material observado e limites

Foram consultados trechos dos trailers oficiais publicados pelas distribuidoras nas páginas Steam de [Metal Slug 3, SNK](https://store.steampowered.com/app/250180/METAL_SLUG_3/), [Dead Cells, Motion Twin](https://store.steampowered.com/app/588650/Dead_Cells/) e [Mega Man X Legacy Collection, Capcom](https://store.steampowered.com/app/743890/Mega_Man_X_Legacy_Collection/). Quadros extraídos desses vídeos permitiram comparar poses e mudanças de postura. A amostragem de um trailer não determina a cadência nativa da animação nem isola a influência de câmera, terreno ou edição.

Como consulta do desenho original, foram examinados os sprites de Alucard na [folha arquivada de Symphony of the Night](https://www.castlevaniacrypt.com/sotn-sprites/) e os quadros de caminhada de X no [arquivo de Mega Man X](https://megaman.retropixel.net/mmx/1/sprites.php). São obras dos jogos originais hospedadas em arquivos de terceiros, não documentação de implementação da Konami ou da Capcom. O tempo entre quadros de um GIF do arquivo não comprova o tempo usado no jogo.

Os materiais baixados servem apenas ao estudo local. Nenhum sprite, quadro ou som desses jogos foi incorporado aos assets de RUPTURA. A folha de protagonista fornecida pelo usuário continua sendo a fonte visual autorizada do projeto; as novas composições são adaptações dessa folha.

## O que a comparação orienta

| Referência | Observação visual | Aplicação em RUPTURA |
|---|---|---|
| Mega Man X | A abertura da passada vem acompanhada de mudança dos braços e da altura do corpo. A sequência comunica corrida pela silhueta completa. | Conferir braço, perna oposta, quadril e peito juntos em cada pose; não avaliar apenas o deslocamento dos pés. |
| Metal Slug 3 | No trecho observado, a arma baixa durante deslocamento dá lugar à postura de disparo. A mudança é legível mesmo em ação. A água encobre parte das pernas nesse recorte. | Separar visualmente corrida livre e corrida atirando. Usar esse trecho para postura de braços/arma, sem deduzir dele a trajetória exata dos pés. |
| Symphony of the Night | As poses de Alucard mantêm uma silhueta reconhecível enquanto pernas, cabelo e capa mudam. A roupa reforça a direção e o gesto. | Preservar rosto e proporções do executivo; cabelo e gravata acompanham o corpo com atraso, sem substituir o movimento principal. |
| Dead Cells | Os trechos de ação dão prioridade à leitura do gesto e da direção em movimento. | Julgar o resultado no controlador real, com câmera e cenário, além da prancha isolada. |

Essas aplicações são decisões de autoria para RUPTURA, não afirmações sobre os algoritmos internos desses jogos. A [entrevista de Steve Filby, da Motion Twin](https://80.lv/articles/interview-with-the-developers-of-dead-cells) descreve o uso de personagens 3D renderizados em 2D para revisar animações. O pipeline deste projeto permanece em 2D: a contribuição útil é revisar o gesto inteiro em função do jogo, sem reproduzir aquele pipeline.

O princípio adotado é ligar contato, compressão, passagem e impulso a uma mesma cintura. Peito e ombros recebem o peso desse apoio; a cabeça pode compensar parte da inclinação para conservar a leitura. Isso não exige balançar todas as partes com a mesma amplitude ou acrescentar quadros para aparentar qualidade.

## Diagnóstico na montagem anterior

A auditoria da pose 0 encontrou o ombro do braço livre próximo de `(32, 63)`, o cotovelo em `(36, 94)` e o ombro dianteiro em `(82, 72)`, em pixels locais do recorte. O pivô anterior próximo de `(32, 81)` ficava perto do cotovelo, enquanto parte da manga permanecia no tronco. Girar essa montagem não produzia um braço inteiro saindo do ombro.

O sprint também combinava a parte superior da pose 9 com uma cintura derivada da pose 0, misturando perspectivas. Os comprimentos anteriores de coxa/canela, 43/41 pixels, excediam a anatomia útil da fonte, aproximada agora por 32/31 pixels. Com os mesmos alvos de pé, isso induzia flexão excessiva. Além disso, a oscilação do tronco completava um período por ciclo enquanto os apoios aconteciam duas vezes: havia movimento, mas seu ritmo não correspondia às duas passadas.

## Correção implementada

`hero_gait.gd` fornece cintura, pernas e transformação de peito/cabeça para os dois modos de deslocamento. `build_hero_gait.gd` compõe pernas e núcleo do corpo no mesmo raster, a partir da anatomia comum da pose 0. A silhueta da roupa cobre as juntas; não se depende de recortes transparentes para esconder emendas.

`hero_run_rig.gd` articula os braços a partir dos ombros auditados. O braço livre serve de contrapeso e a mão armada permanece mais baixa na corrida livre. A postura de tiro precisa ser preparada antes de calcular a origem física do disparo: elevar a arma apenas depois de criar a bala deixaria uma divergência entre apresentação e combate. Cabelo e gravata herdam a transformação corporal antes do movimento secundário.

As poses compostas incluem reconstrução de tecido antes encoberto pelos braços e adaptação das partes da folha. Não são recortes literais nem identidade pixel a pixel. Comprimentos, máscaras e amplitudes são escolhas de autoria sujeitas à revisão visual; a correção não autoriza alterar velocidades, colisões, dano ou munição.

## Critérios da revisão jogável

A comparação deve mostrar deslocamento normal e sprint em velocidade real, corrida sem tiro, primeiro disparo, manutenção e soltura do tiro, recarga em movimento, recuo, inversão de direção e parada. Na escala do corredor, conferir:

- braços ligados aos ombros, sem manga imóvel ou mão duplicada;
- cintura contínua, sem separação entre calça e tronco;
- compressão corporal correspondente ao apoio, sem balanço independente do peito;
- pés retornando com leitura de joelho e sola, sem inversões ou mudanças de comprimento;
- arma elevada no primeiro tiro e bala saindo do cano mostrado;
- cabelo e gravata acompanhando a direção sem tremor ou domínio sobre o gesto principal.

Pranchas ajudam a localizar emendas; gravações com controlador real mostram ritmo e transições. Testes verificam contratos de juntas, geometria e combate. Nenhum desses instrumentos concede aprovação artística humana ou demonstra equivalência com os jogos de referência. Este estudo não registra resultado de suíte, exportação ou aceite da revisão em integração.

A bota traseira da pose parada apontava para trás; na corrida, somente esse recorte é reorientado em torno do tornozelo. Seu perfil de contato é reorientado junto, mantendo a sola sobre o piso. A perna inteira não é espelhada.
