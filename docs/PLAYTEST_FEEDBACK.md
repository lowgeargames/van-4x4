# Feedback do beta test de 02/12/2026

O beta test da versão `0.1.0-beta.1` aconteceu em 02/12/2026 na Universidade Federal de Pelotas, em computadores Linux do laboratório e num notebook Acer (Windows, GeForce MX350). O responsável pelo projeto acompanhou os jogadores pessoalmente.

**O que este documento registra e o que não registra.** Só o que foi relatado pelo responsável, sem números inventados. **A telemetria coletada nos computadores do laboratório não foi recuperada**: não há dados quantitativos do playtest, a quantidade de participantes não foi registrada aqui e nenhuma frase abaixo deve ser lida como estatística. Os itens estão separados pela origem. O que o projeto decidiu fazer a partir de cada um aparece na última seção.

## 1. Observações do responsável (presencial)

- Muitos jogadores não descobriram que a van tem turbo.
- O responsável precisou explicar controles pessoalmente durante algumas partidas.
- A recuperação manual da van (R / Y) funcionou bem e recebeu elogios (o relato não diz de quem).
- A apresentação da pontuação é interessante, mas ainda não transmite a sensação de recompensa que se quer.
- Em testes anteriores ao beta, a van ficou presa sobre cercas, entre árvores e equilibrada na vertical sobre a carroceria. Todas as vezes a recuperação manual resolveu.
- O desempenho em computadores modestos precisa melhorar bastante.

## 2. Sugestões e comentários de jogadores

- Vários jogadores sugeriram pontuar o **drift**, como em Need for Speed Underground 2.

## 3. Comentários do professor

- Faltou música durante a gameplay.

## 4. Propostas de desenvolvimento do projeto

Estas não vieram dos jogadores nem do professor: são decisões e desejos da equipe.

- Faltam efeitos sonoros acompanhando o aparecimento das estrelas.
- Rampas mais absurdas, arcos de acrobacia e mais oportunidades de diversão.
- Melhorar a interatividade das missões e acrescentar uma ou duas etapas novas.
- Não desenvolver outro mapa para a apresentação final de 09/12/2026.

## 5. Planejamento resultante

| Pacote | Foco | Origem do pedido |
|---|---|---|
| **WP-10** · Gameplay, controles e recompensas | Legenda fixa de controles com troca automática teclado/controle (destaque ao turbo e à recuperação); sistema de drift integrado às façanhas e combos; efeitos sonoros das estrelas; evolução audiovisual da pontuação; drift nos resultados e na telemetria | Turbo não descoberto, controles explicados à mão, sugestão de drift, pontuação sem impacto, estrelas sem som |
| **WP-11** · Serra, acrobacias e diversão | Mega-rampas, arcos de acrobacia, áreas favoráveis a drift, novas oportunidades de destruição, expansão pequena do mapa só se necessária, câmera lenta em saltos extraordinários se for viável | Proposta do projeto |
| **WP-12** · Missões, dicas e identidade sonora | Melhorar as missões, uma ou duas novas, sistema reutilizável de dicas e pop-ups contextuais, música instrumental de rock vintage com volume próprio, encerramento do plantão, avaliar exploração depois das missões | Comentário do professor (música) e proposta do projeto |
| **WP-13** · Otimização e escalabilidade gráfica | Profiling, sombras, vegetação, terreno, água, partículas, presets gráficos, carregamento, memória, custo da telemetria, telemetria desligada por padrão na versão final, benchmarks em hardware modesto | Observação do responsável (desempenho) |
| **WP-14** · Release final | Auditoria, pendências de licenciamento, regressão completa, documentação, exportação Windows e Linux, validação | Proposta do projeto |

## 6. Situações físicas registradas como oportunidade futura

A van pode ficar presa sobre cercas, entre árvores ou equilibrada de pé sobre a carroceria. A recuperação manual atual resolve todos os casos observados, funcionou bem e foi elogiada: **não será alterada nem substituída por recuperação automática**. Soluções para o aprisionamento físico (colisores mais suaves nas cercas, folgas entre troncos, regras para a van de pé) ficam como melhoria futura, depois da apresentação.

## 7. Como este documento é mantido

Cada pacote acrescenta o que foi feito em resposta a cada item, em `docs/DEMO_STATUS.md`. Novas observações de humanos entram aqui, com a origem identificada. Telemetria de playtests futuros entra em análise própria, nunca neste arquivo.
