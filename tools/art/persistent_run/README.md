# Autoria determinística da corrida

Da raiz desta ferramenta (`tools/art/persistent_run`):

```sh
./run_cycle/regenerate.sh --install ../../..
```

O script cria uma venv local, instala somente Pillow e gera os assets e testes. A opção `--install` copia somente atlas, metadados e parâmetros gerados para `assets/art/persistent_run`. Em seguida execute a importação Godot pela ferramenta de validação normal do projeto.

`run_cycle/README.md` descreve anatomia, recortes, prévia e limites. `run_cycle/source/reference_v4.png` preserva a fonte completa. A pasta é ignorada pelo importador Godot; não é carregada em runtime. `docs/PERSISTENT_RUN.md` contém o relatório da integração.
