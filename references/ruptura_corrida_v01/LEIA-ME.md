# Ruptura — Corrida armada v0.1 (base de integração)

Arquivos:
- `corrida_armada_spritesheet.png`: atlas RGBA 1024×512 px (4 colunas × 2 linhas, células 256×256).
- `frames/`: 8 PNGs RGBA, cada um 256×256.
- `corrida_armada_transparente.gif`: loop transparente, 80 ms por quadro.
- `corrida_armada_preview.gif`: visualização sobre fundo escuro.
- `corrida_armada_alpha.png`: APNG animado, preserva cor e transparência.
- `corrida_armada_contato.png`: revisão visual sobre grade xadrez.
- `manifest.json`: ordem e deslocamentos aplicados.

## Godot 4
Em `AnimatedSprite2D > SpriteFrames`, crie `run_armed` a 12.5 FPS, loop ativo. Importe os oito PNGs na ordem 00–07, ou recorte a atlas em 4 colunas × 2 linhas. Coloque `Texture Filter = Nearest` no nó/canvas. Para correr à esquerda, use `flip_h`, se o comportamento de armas permitir.

## Limitações IMPORTANTES
Os quadros enviados têm fundo incorporado e variações geradas na anatomia, silhueta e arma. A remoção do fundo por segmentação recupera boa parte, mas não substitui limpeza pixel a pixel. Em alguns quadros pode haver recortes, manchas residuais e armas de forma inconsistente. O quadro 04 já veio cortado na borda esquerda; foi recomposta apenas a parte visível da bota. Esta é uma base funcional para revisão, não arte aprovada como final.

## O que travar antes de produção
Silhueta do cabelo/rosto, proporções do torso, pegada da arma, origem de disparo, contorno da arma e quadro de contato dos pés. Depois refinar os quadros à mão, reaproveitando o mesmo atlas, ponto de origem e tempo de quadro.
