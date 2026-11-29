@AGENTS.md

# Particularidades do ambiente do Claude

- Desde 28/11/2026 o Claude trabalha com o **Claude Code local**, direto no repositório original (no Windows: PowerShell ou Git Bash). Git continua somente leitura (AGENTS.md §3).
- **A Godot 4.7.x roda localmente.** O caminho do executável muda de máquina para máquina: use `godot` do PATH ou localize o binário (no Windows, prefira a variante `_console`, que devolve o log). Não grave caminhos pessoais em arquivos versionados.
- Confira se o editor da Godot está fechado antes de importar ou editar cenas.
- Depois de criar ou mover scripts, shaders e assets fora do editor, rode a importação antes de executar. Sem isso o cache local de UIDs fica desatualizado e a Godot avisa `invalid UID`:
  `godot --headless --path game --import`
- Valide executando: testes headless (AGENTS.md §5) e, para o que é visual, físico ou de desempenho, o jogo com janela. Capturas e medições saem de scripts temporários **fora do repositório**, passados por `--script` com caminho absoluto (`--audio-driver Dummy`; `--disable-vsync` para tempos de quadro). O monitor `TIME_PHYSICS_PROCESS` mostra o máximo de cada segundo, não a média.
- Sem janela (`--headless`) os MultiMeshes não devolvem poses e não há preparo gráfico: colisões da mata da Serra, câmera e travadas só se testam com janela.
- Não presuma Python instalado: ferramentas novas de autoria em GDScript.
- Automação não substitui o playtest do responsável: sensação de condução, áudio e aprovação artística continuam sendo dele.
- Num ambiente sem Godot, declare que a validação foi só estática.
