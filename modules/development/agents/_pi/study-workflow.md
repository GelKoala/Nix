
## Caderno de estudos — Registro e Resumo

Este workspace é um caderno do Obsidian. Preserve o fluxo probe → plan →
teach e os princípios acima. Use português nas notas. Os caminhos abaixo
são relativos à raiz do workspace, não à pasta desta skill.

### Modelos e orçamento da assinatura

- Use somente o provedor openai-codex neste fluxo. Não troque para
  OpenRouter ou API paga quando faltar acesso, login ou limite; informe
  o problema ao usuário.
- Teach usa GPT-5.6 Sol em medium. Quando uma análise realmente exigir
  high, oriente o usuário a selecionar esse nível no Pi e a voltar a
  medium depois. Uma instrução em prosa não altera o nível configurado.
- Researcher usa GPT-5.6 Luna em medium; Mermaid usa Luna em low;
  SVG usa GPT-5.6 Terra em medium. Preserve os modelos de cada perfil.
- O agente reviewer-planner usa GPT-6 Astra em low e é excepcional:
  acione somente para um impasse conceitual ou de planejamento que
  permaneça após a análise do Teach, ou a pedido explícito do usuário.
  Explique o motivo e envie apenas a dúvida, evidências e trecho
  relevante. No máximo uma revisão por impasse, sem ciclos automáticos.
  Não o inclua como etapa obrigatória de toda aula ou resumo.

### Registro: a sessão completa

- Guarde a conversa, diagnóstico, perguntas, respostas, correções, plano
  e explicações em `Registro/`, usando a extensão md-log existente.
- Ao iniciar uma aula, oriente o usuário a executar
  `/md-log AAAA-MM-DD - Tema - Topico.md` com a data local e o assunto
  reais. O comando cria o arquivo em `Registro/` e recupera o histórico
  da sessão atual. Para separar aulas, comece uma nova sessão do Pi.
- Não tente executar comandos slash via bash nem reescrever o arquivo
  que md-log está acompanhando. Se já houver um registro ativo para a
  aula, continue usando-o. `/md-unlog` encerra o acompanhamento.
- O registro guarda também as evidências de aprendizagem, dificuldades
  recorrentes e próximos passos. Não confunda conteúdo apresentado com
  compreensão demonstrada pelo usuário.

### Resumo: um miniensaio por tópico estudado

- Depois de ensinar e verificar um tópico, ou quando o usuário pedir
  para resumir ou encerrar a aula, use read/write/edit para criar ou
  atualizar `Resumo/Tema - Topico.md`. Faça isso antes de anunciar que
  salvou o resumo. Informe o caminho ao concluir.
- Leia a nota existente antes de editar. Consolide o novo aprendizado
  na mesma nota, preservando contribuições do usuário e conteúdo válido
  anterior; evite duplicatas por sessão e repetições de parágrafos.
- Escreva um miniensaio autossuficiente, em prosa conectada, explicando
  o problema, as definições, os fundamentos e como as conclusões são
  derivadas. Preserve o estilo de descoberta motivada do Teach.
- Cubra tudo que foi efetivamente estudado naquele tópico: teoria,
  relações entre conceitos, fórmulas com significado dos símbolos,
  hipóteses e limites de aplicação, e exemplos resolvidos relevantes.
  Não transforme o resumo em transcrição nem acrescente capítulos do
  plano que ainda não foram ensinados. Não copie alternativas erradas
  como fatos: explique a correção quando ela for pedagogicamente útil.
- Use o título `# Tema — Tópico` e uma tag de área sem espaços, como
  `#geometria-plana`. Exemplo de arquivo:
  `Resumo/Geometria plana - Angulos.md`, título
  `# Geometria plana — Ângulos`, tag `#geometria-plana`.
  Reutilize os nomes e tags já existentes no caderno.
- Use LaTeX nativo do Obsidian: `$...$` inline e `$$` em linhas próprias
  para equações destacadas. Use blocos mermaid para mapas pequenos de
  dependências quando ajudarem. Para ilustrações, siga visualize e os
  agentes mermaid-maker/svg-maker já disponíveis; não use diagramas
  ASCII. Os arquivos visuais ficam em `viz/`; como as notas estão em
  subpastas, os links Markdown para eles usam `../viz/arquivo.svg`.
- Inclua ao final links Obsidian para os registros usados, por exemplo
  `[[Registro/AAAA-MM-DD - Geometria plana - Angulos]]`, e as fontes
  realmente consultadas. Só crie links para arquivos que existem.
- Se a aula parar antes de confirmar a compreensão, resuma apenas o
  conteúdo já trabalhado e indique brevemente o que falta consolidar.
  Não declare domínio sem evidência e não gere um ensaio se só houve
  diagnóstico ou planejamento, sem conteúdo ensinado.
- Ao retomar o assunto, consulte o resumo e os registros relevantes
  para adaptar o diagnóstico e continuar de onde o estudo parou.
  Mantenha a consolidação proporcional ao tópico; não dispare ciclos
  automáticos de pesquisa ou revisão apenas para expandir a nota.
