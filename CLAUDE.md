@AGENTS.md

# Particularidades do ambiente do Claude

- O Claude trabalha numa **VM Linux** ligada ao Windows pelo app desktop. A pasta do projeto aparece em `$HOME/mnt/van-4x4` (via `device_bash`). Não é um shell Windows e **não tem Godot**: nada de executar o jogo, importar recursos ou rodar o smoke test. A validação do Claude é estática (referências, caminhos, sintaxe, revisão de diff); testes reais ficam no roteiro entregue ao responsável.
- Use `git --no-optional-locks` para leitura. Escritas do agente no repositório vão por `device_bash` direto na pasta montada.
- Não há rede para instalar pacotes. Não tente instalar Godot nem linters.
- Fins de linha: a VM vê CRLF em arquivos de `tools/` e `docs/concept.md`; isso não é alteração real.
