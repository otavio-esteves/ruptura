# Playtest da build0.4 — executivo / Cinzas

1. Inicie Nova missão Cinzas. Sem ler o guia completo, tente aprender movimento, tiro, recarga, golpe e esquiva. Anote onde foi necessário procurar ajuda.
2. Elimine os dois encontros do Arquivo Morto e procure uma rota alta. Se encontrar um registro, use E/↑ e confirme o feedback. Teste voltar à esquerda e descer plataformas.
3. Após limpar o setor, use o portão leste. Feche/reabra em Operações e confirme checkpoint, recursos e descoberta opcional. O laboratório deve continuar separado.
4. Compare pistola e espingarda; observe os avisos do recruta/batedor, uso de cobertura e risco dos barris para ambos os lados. Cancelar recarga por esquiva não pode duplicar munição.
5. Chegue ao conselho, perca uma tentativa e use retry. Verifique controle imediato, boss em fase1/420HP, props reconstruídos e preferências mantidas.
6. Observe os três padrões da Chacal e conte se a causa de cada dano foi identificável. Experimente recuperação, cobertura, barril, plataforma e esquiva. Relate ataques inevitáveis, barris sem efeito claro ou chefe preso.
7. Derrote Chacal, pegue a prova e transmita. Confira mensagem coletiva, recompensa, resumo e persistência da conclusão. Retorne do laboratório para Continuar Cinzas sem perder o final salvo.
8. Compare mouse/teclado e gamepad: esquerdo move/orienta por padrão; habilite Mira independente no direito para comparar recuo e mira separada. Teste neutralização/deadzone, diagonais, A/LB,30/60FPS e assistência opt-in. Teste volume, efeitos reduzidos, tremor opcional, remapeamento, foco, fullscreen e reconexão.

Anote versão/commit, dispositivo, dificuldade, duração observada, tentativas, trecho e reprodução. Registre três pontos: o que foi satisfatório, confuso e frustrante. Os testes automáticos cobrem lógica e regressões, não substituem esse relato. Não há duração mínima comprometida; não prolongar conteúdo para cumprir uma meta.

O roteiro da arena anterior permanece no histórico de Git e seu modo Laboratório continua disponível. Para medição prolongada, siga PERFORMANCE, mantendo a janela ativa; abrir menu ou perder foco invalida a captura.

A segurança da0.4 causa mais dano e reage mais rápido, com HP mantido. Observe se os avisos continuam suficientes e se o reposicionamento do recruta exige mudar sua rota. Compare padrão e assistido; reporte qualquer morte inevitável ou leitura difícil do terno preto.


## Corredor0.4.4 — revisão antes de ampliar

- Abrir **Jogar corredor / início**; comparar os cinco recintos em1280×720 e resolução da tela real. Conferir teto, pilares/emendas, piso e limite de circulação.
- Andar, correr, recuar, agachar e saltar contra cobertura. Conferir apoio/passagem dos pés, braços ligados à arma, mechas/gravata com retorno e ausência de pixels alongados entre pernas cruzadas. Testar mira nas oito direções, recuo e recarga parada/agachada/em movimento.
- Atirar à esquerda/direita/cima/diagonal; acompanhar uma bala compacta saindo do cano e atingindo objeto ou inimigo depois da viagem. Agachar/saltar/esquivar de uma bala inimiga já disparada. Diferenciar aviso pontilhado, bala e clarão. Conferir que o aviso termina na cobertura e que os estojos de tiros durante salto descem até uma superfície real.
- Conferir vida numérica/barra do protagonista ao tomar dano, curar, morrer e repetir. Medidores inimigos devem ficar acima do cabelo e continuar mínimos.
- Quebrar vidro, arquivo e monitor; confirmar proteção antes da destruição, passagem depois, resíduos sem nova colisão e bateria com explosão bloqueada por parede. Durante a abertura do portão, tentar passar abaixo do painel e saltar contra a parte ainda visível.
- Limpar cinco controles; observar antecipação dos guardas, pausas/recompensas, legibilidade das duas ameaças e se o percurso prolongado continua divertido. Anotar repetição e tempos reais; não aceitar comprimento como substituto de ritmo.
- Alternar efeitos reduzidos durante a partida; comparar balas, avisos, impactos, movimentos ambientais e HUD. Pausar com bala em viagem, retomar e repetir.
- Usar E/↑ na saída e conferir checkpoint anterior de Cinzas; repetir corredor sem alterar saves de missão/laboratório.

As gravações roteirizadas e o benchmark com imunidade de fixture não validam dificuldade, diversão, conforto em gamepad ou equivalência artística com Metal Slug. Registrar essas decisões jogando.

## Revisão de locomoção 0.4.6

A 0.4.5 foi rejeitada por desconexão entre pernas e tronco. A escolha vigente é arma baixa e braço livre acompanhando a passada sem atirar. O estudo e seus limites estão em `docs/LOCOMOTION_STUDY.md`.

Na entrada do corredor, comparar deslocamento normal e sprint sem tiro; observar o apoio do pé junto da compressão de cintura/peito e do braço oposto. Disparar mantendo o movimento, inclusive nas diagonais e para o outro lado: arma elevada e bala devem aparecer juntas no primeiro comando. Soltar o tiro, recarregar andando, recuar mantendo mira independente, inverter o movimento e parar. Conferir silhueta, cabelo e gravata na escala normal e com efeitos reduzidos. Confirmar especialmente que não há manga presa ao busto, membro esticado, mão duplicada ou bota voltada contra a corrida.

`reports/locomotion-046/locomocao-046.mp4` é uma fixture de revisão do controlador, não uma partida humana. A postura parada conserva a pose original da folha. Gamepad físico, conforto e aprovação do gesto continuam exigindo avaliação humana; a suíte não aprova esse gate.

## Corrida fornecida0.4.7

Usar `Jogar corredor / início`. A velocidade normal deve mostrar o ciclo de oito poses a12,5FPS; sprint acelera a seleção sem mudar a velocidade física anterior. Correr para ambos os lados, parar e reiniciar; conferir corpo inteiro e início em contato. Segurar movimento contra cobertura: o ciclo deve parar com o deslocamento real. Testar tiro imediato, diagonais/vertical, recuo com mira independente, recarga em marcha e cancelamento por esquiva. Verificar saída da bala pelo cano e retomada das poses de salto/agachamento ao mudar de estado. A referência fornecida tem resíduos/variações de arma declarados no LEIA-ME; distinguir esses pontos de um defeito de integração. Dados desta revisão ficam em `reports/locomotion-047/`.
