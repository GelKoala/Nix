# Cyberpunk 2077 a 2560×1080

As quatro capturas na mesma rua mostram que a densidade de população teve o maior efeito sobre os FPS observados. Em Baixo, o ganho ao reduzir a densidade veio com apenas 70% de uso de GPU. Isso favorece um limite do lado da CPU ou do motor do jogo. Em Ultra com densidade Baixa, a GPU atingiu 96% e 150 W, o teto de potência exposto pelo driver. Nesse cenário, a renderização provavelmente passou a limitar mais o desempenho.

## Comparação na rua

| Captura | Gráficos | Densidade | FPS | Frametime | GPU | Potência GPU | VRAM | CPU total |
|---|---|---|---:|---:|---:|---:|---:|---:|
| 1 | Baixo | Alta | 82 | 12,2 ms | 67% | 62,4 W | 6,0 GiB | 64% |
| 2 | Ultra | Alta | 73 | 13,7 ms | 80% | 148 W | 6,4 GiB | 66% |
| 3 | Baixo | Baixa | 100 | 10,0 ms | 70% | 84,2 W | 6,0 GiB | 65% |
| 4 | Ultra | Baixa | 87 | 11,5 ms | 96% | 150 W | 6,6 GiB | 58% |

- **Densidade Alta → Baixa** — 82 → 100 FPS em Baixo (+22%) e 73 → 87 FPS em Ultra (+19%). O frametime exibido melhorou 2,2 ms nas duas comparações.
- **Gráficos Ultra → Baixo** — 73 → 82 FPS com densidade Alta (+12%) e 87 → 100 FPS com densidade Baixa (+15%). O frametime exibido melhorou 1,5 ms nas duas comparações.
- **Para preservar os gráficos** — Ultra com densidade Baixa marcou 87 FPS, contra 82 FPS de Baixo com densidade Alta. Essa foi a troca mais favorável nas capturas para manter Ultra acima de 75 FPS naquele ponto.

Cada foto é uma leitura pontual. Tráfego, pessoas, posição e horário no jogo variaram um pouco. Usei os campos `FPS` e frametime e preservei `AVG` e `1%` somente no CSV, pois falta confirmar se a janela foi reiniciada para cada cenário. A resolução e o modo `IMMEDIATE` aparecem nos quatro prints. FSR, RT e geração de quadros ficaram como controles planejados e não aparecem no overlay. As diferenças são observadas nesta cena e ainda não medem ganhos sustentados na cidade. [Dados dos quatro prints](logs/rua-mangohud.csv) e [gráfico comparativo](graficos/comparacao-rua.svg).

## Medição ao vivo de threads na rua

A coleta de 60 segundos começou às 18:09:03, na sessão do print com 67 FPS, 63% de CPU e 72% de GPU. O FPS veio do print e o preset da coleta ficou sem confirmação. A telemetria desse minuto não incluiu log de frametimes do MangoHud.

| Métrica | Resultado |
|---|---:|
| `GameThread` (TID 15024), tempo em execução | 57,19 de 60 s (95,3% de uma CPU lógica) |
| Intervalos de um segundo com a `GameThread` em pelo menos 90% | 58 de 60 |
| Tempo da `GameThread` pronta, esperando CPU | 1,16 s (1,9% da janela) |
| Uso agregado médio das CPUs lógicas | 58,2% |
| Workers `redDispatcher` mais ativos | Cerca de 47% por thread |
| GPU, ocupação média global e do motor gráfico do jogo | 60,2% e 58,8% |
| Temperatura do pacote da CPU | 60–69 °C, zero incremento de throttling térmico |

A `GameThread` passou quase todo o minuto trabalhando. O restante da CPU tinha tempo ocioso e o motor gráfico do jogo também tinha folga. A thread teve 24.300 migrações entre CPUs lógicas. Em 61 leituras da CPU mais recente, 53 apontaram para um P-core e oito para um E-core. Esses pontos não quantificam tempo de execução por tipo de núcleo. As migrações podem ter custo mesmo com pouca espera em fila, e o ganho de restringir a afinidade requer A/B. A coleta manteve afinidade 0–15. [Resumo por thread](logs/RUA-THREADS-20261119-180902-976417/threads-resumo.csv) e [gráfico da coleta](graficos/RUA-THREADS-20261119-180902-976417.svg).

## Teste de afinidade na rua

O teste alternou três linhas de base e dois ajustes no mesmo processo, mantendo o jogo aberto. Cada janela durou 20 segundos. As estatísticas de quadros descartam dois segundos em cada extremidade para reduzir o efeito das transições. As métricas de migração e espera usam a janela completa.

| Máscara de afinidade | FPS médio | 1% low | p99 | Migrações da `GameThread` | Espera da `GameThread` |
|---|---:|---:|---:|---:|---:|
| Original A1 | 80,09 | 52,36 | 17,43 ms | 7.261 | 446 ms |
| Só a `GameThread` nos P-cores | 81,00 | 55,39 | 16,80 ms | 2.353 | 377 ms |
| Original A2 | 79,68 | 50,92 | 17,17 ms | 7.157 | 469 ms |
| As 80 threads do jogo nos P-cores | 77,42 | 52,39 | 17,94 ms | 4.079 | 776 ms |
| Original A3 | 80,44 | 38,42 | 18,92 ms | 7.430 | 470 ms |

Restringir só a thread principal reduziu em cerca de 67% as migrações comparado às referências adjacentes. O FPS médio subiu cerca de 1,4%. O 1% low subiu na janela de teste, com variação maior nas linhas de base. Restringir o jogo inteiro aos P-cores reduziu cerca de 3,3% do FPS médio e aumentou a espera da thread principal na fila. A máscara era o conjunto dos P-cores, portanto migrações entre P-cores ainda eram possíveis.

O teste favorece manter os E-cores disponíveis ao jogo. A afinidade seletiva mexeu no agendamento, com ganho médio pequeno nessa cena. A rodada sem frametimes serviu para conferir a aplicação das máscaras. Os números da tabela vêm da rodada medida com o MangoHud. A última linha de base registrou de novo a máscara 0–15 e o arquivo temporário do MangoHud foi removido. [Resultados por janela](logs/afinidade-comparacao.csv) e [script de teste](testar-afinidade.py).

## Auditoria e hipóteses

A execução foi pela Steam no NixOS, kernel `7.3.4-cachyos`, KDE Wayland com KWin, monitor a 74,99 Hz e GameMode inativo. Na coleta, o jogo carregou o RADV do Mesa 26.3.0, Vulkan 1.4.363, e o Proton-CachyOS `11.0-20261015-slr` v3, com Wine 11.0. As DLLs D3D12 mapeadas conferem por SHA-256 com as DLLs do VKD3D-Proton dessa distribuição, revisão `0bb64c56c8f0dcc11ecc0f6c56e00e4f7bd8d506`. Foram observados `WINEFSYNC=1`, `VKD3D_CONFIG=force_bindless_texel_buffer` e `WINE_UPSCALER_REPLACE=fsr4`. O MangoHud identificou a mesma pilha nas quatro capturas. [Metadados do processo](logs/INTERNO-TELEMETRIA-20261119-175245-041303/execucao.json).

| Hipótese | Evidência disponível | Avaliação |
|---|---|---|
| Simulação e preparação da cena na CPU | Reduzir densidade deu o maior ganho nos dois presets. Na coleta ao vivo, a `GameThread` usou 95,3% de uma CPU lógica e o motor gráfico do jogo ficou ocupado 58,8% em média. | Principal hipótese na rua medida. O perfil das funções executadas pela thread ficou sem aferição. |
| Limite gráfico | Com densidade Baixa, Ultra levou a GPU a 96% e 150 W. Com densidade Alta, Ultra marcou 80% e 148 W. O MangoHud indicou `Power` nas duas capturas Ultra e também pontualmente em Baixo/Baixa. | Forte sinal de limite da GPU em Ultra/Baixa. Em Ultra/Alta há custo gráfico e influência da densidade. |
| Agendamento híbrido | O PMU confirmou P-cores nas CPUs lógicas 0–11 e E-cores nas 12–15. Fixar a `GameThread` no grupo P reduziu migrações em cerca de 67%, com aumento de aproximadamente 1,4% na média. Restringir todo o jogo piorou a média em 3,3%. | Há efeito mensurável sobre o agendamento. O ganho local na janela seletiva é pequeno e precisa de repetição para caracterizar os lows. |
| Temperatura ou potência da CPU | Temperaturas de CPU de 64–68 °C nos prints. A amostra interna ficou em torno de 4,07 GHz nos P-cores ativos e sem incremento de throttling térmico. Perfil `performance`, `intel_pstate` ativo com EPP `performance`, turbo habilitado, PL1 65 W, PL2 148 W e `sched_ext` desativado. | Sem evidência de limitação térmica. O consumo de CPU ficou indisponível sem acesso a RAPL, portanto o limite de potência da CPU segue sem aferição. |
| RAM assimétrica | Os prints mostram 12,7–12,8 GiB em uso. Na amostra interna havia cerca de 10 GiB disponíveis, sem entrada ou saída de swap. A frequência efetiva da DDR4 e a disposição dos módulos por canal ficaram sem confirmação. | Pressão de capacidade pouco provável. O impacto de largura de banda em 8+16 GiB exige comparação de memória. |
| VRAM e streaming | Os prints mostram 6,0–6,6 GiB frente a 7,95 GiB disponíveis. Na amostra interna, VRAM global ficou em cerca de 4,92 GiB e GTT em 0,71 GiB. | A capacidade tinha folga nas amostras. A telemetria não cobre uma travessia longa na rua. |
| Proton, compositor ou limite de FPS | Mesma pilha nos quatro cenários. O overlay mostra `IMMEDIATE` e os FPS passam dos 74,99 Hz do monitor. Proton Experimental e GE-Proton também estavam disponíveis. | Um teto global próximo de 75 FPS é incompatível com as leituras. A contribuição do Proton ainda exige comparação no mesmo trajeto. |

O indicador `Throttling: Power` é da GPU no MangoHud. A leitura de 150 W coincide com `power1_cap` do amdgpu, também em 150 W. O uso percentual de GPU agrega atividade e não indica o tempo de GPU de cada quadro. [Código do MangoHud v0.8.4](https://raw.githubusercontent.com/flightlessmango/MangoHud/v0.8.4/src/hud_elements.cpp), [documentação do amdgpu](https://docs.kernel.org/gpu/amdgpu/thermal.html).

## Referência do benchmark interno

| Rodada | FPS médio | 1% low | 0,1% low | p99 de frametime |
|---|---:|---:|---:|---:|
| Inicial, texturas Baixa | 114,26 | 63,62 | 51,67 | 14,53 ms |
| Ultra, densidade Alta, texturas Alta | 94,78 | 59,55 | 48,76 | 15,43 ms |

Ambos os resultados exportados registram `Personalizado`, 2560×1080 com FSR 4 Qualidade, sem RT, geração de quadros ou VSync. As médias e lows foram calculados a partir do CSV de quadros. O low é o inverso do frametime médio dos quadros mais lentos da fração correspondente. A amostra interna de CPU e GPU cobre apenas parte da primeira rodada e tem seu próprio relógio. [CSV com os resultados e a telemetria](logs/resumo.csv).

## Captura contínua na rua

Se for necessário medir a estabilidade ou investigar o agendamento, o teste de maior valor é repetir o mesmo trajeto de 60 segundos com densidade Alta e Baixa, três vezes em cada condição. Para investigar GPU com densidade Alta fixa, varie a resolução interna mantendo 2560×1080 de saída. Queda de uso ou potência sem ganho de FPS reforçaria um limite do lado da CPU ou do motor.

O coletor lê o processo em execução e sincroniza o início do MangoHud com a amostragem de CPU, GPU e memória. A coleta sem o socket foi usada na primeira rodada interna. O registro por quadro foi validado na rua durante o teste de afinidade. Perf e turbostat ficaram pendentes. Nenhuma configuração do NixOS, BIOS ou arquivo do jogo foi alterado pelo diagnóstico.

```bash
python3 /home/gelkola/.revachol/diagnostics/cyberpunk-2077/coletar.py preparar
python3 /home/gelkola/.revachol/diagnostics/cyberpunk-2077/coletar.py capturar BAIXO-ALTA-1 --duracao 60 --espera 15
python3 /home/gelkola/.revachol/diagnostics/cyberpunk-2077/analisar.py
```

A primeira linha imprime as opções de lançamento temporárias para a Steam. A segunda começa a medir após a espera. A terceira escreve os resumos e usa gnuplot, quando disponível no PATH, para gerar os SVGs.
