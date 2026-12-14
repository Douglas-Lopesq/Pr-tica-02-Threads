# Prática 2 — Threads: relatório

**Aluno:** [preencher com nome completo]  
**Matrícula:** 20231094040020  
**Disciplina:** Sistemas Operacionais — IFRN, Campus Pau dos Ferros  
**Parâmetros:** conferência C124; 6 threads compartilhadas; incremento 7; 1.000 criações de processos e 1.000 de threads; paralelo com 2 threads e 540 milhões de elementos; 4 CPUs disponíveis.

> **Estado:** modelo de relatório, ainda incompleto. Nenhum campo entre colchetes é resultado medido. Preencha-os com as saídas reais e mantenha o relatório final em até duas páginas.

## Etapa 2 — Previsão e execução original

| Modo | Previsão | Resultado observado | Comparação |
|---|---|---|---|
| Compartilhado | Com IDs corretos: IDs 0–5; locais 7, 107, 207, 307, 407, 507; `global` esperado 42. No original, a barreira só libera depois do laço: como todas receberam `&i`, prevejo que todas leiam `i == 6` e tenham local 607. | [colar resultados de `saida-original.txt`] | [comparar previsão e saída] |
| Custo | Criar processo deve custar mais que criar thread; fator depende da máquina. | [anotar tempos e fator] | [comparar] |
| Paralelo | Soma matemática 269.730.000.000; o original pode somar antes de as threads concluírem. | [colar resultados de `saida-original.txt`] | [comparar] |

## Etapa 3 — Defeitos encontrados e correções

1. **Argumento incorreto no modo compartilhado.** Original (linha 118): `pthread_create(&t[i], NULL, trabalho, &i)`. A main entrega o mesmo endereço para todas; como a barreira libera depois do laço, todas leem o valor final `i == 6`. Correção: declarar `int ids[MAX_THREADS];`, atribuir `ids[i] = i;` antes de criar cada thread e passar `&ids[i]`; cada valor permanece válido até o `join`. **Conceito:** endereço/tempo de vida dos argumentos de threads. **Evidência exigida:** registrar os números de linha reais e colar a linha original e as linhas corrigidas; depois, mostrar a saída original e corrigida.

2. **Falta de espera no modo paralelo.** Original (linhas 197–199): zera `*total`, soma `pt[i].soma` e retorna sem `pthread_join`. Correção: inserir um laço `for` que chama `pthread_join(t[i], NULL)` para todas as threads antes de zerar/acumular `*total`. **Conceito:** sincronização e término da thread antes de consumir o resultado. **Evidência exigida:** registrar os números de linha reais e colar as linhas originais e corrigidas; depois, mostrar a saída original e corrigida.

**Resultados de referência após corrigir os dois defeitos:** no compartilhado, IDs 0 a 5 e locais 7, 107, 207, 307, 407 e 507; espera-se observar `global = 42`. No paralelo, ambas as execuções devem produzir 269.730.000.000. Nota técnica: o código também atualiza `global` e `heap_usado[id]` sem mutex; `usleep` não é sincronização formal. Essas corridas não são os dois defeitos didáticos destacados no roteiro, mas tornam o resultado formalmente não garantido. Registre a saída observada e não apresente 42 como garantia da linguagem C.

## Etapa 4 — Evidências Linux e medições

- **`/proc/PID/task`:** PID observado [preencher]; TIDs listados [preencher]. Esperado: 7 entradas durante a pausa — a main (TID igual ao PID) e seis threads. Saída de `ps -T` e `Threads` em `/proc/PID/status`: [colar e identificar main/threads].
- **Custo (três medições):** [registrar processo/thread e fator para cada rodada]. Fator médio observado: [preencher]×. O processo criado por `fork` tem contexto e estruturas próprios; threads compartilham recursos do processo, o que tende a tornar sua criação mais leve.
- **Curva de aceleração:** nproc = [preencher].

| Threads | Tempo medido | Aceleração (tempo com 1 thread ÷ tempo medido) |
|---:|---:|---:|
| 1 | [preencher] | 1,00× |
| 2 | [preencher] | [preencher]× |
| 4 | [preencher] | [preencher]× |
| 8 | [preencher] | [preencher]× |
| 2, limitadas à CPU 0 (`taskset`) | [preencher] | [preencher]× |

A aceleração pode parar de crescer ou cair quando há mais threads que CPUs disponíveis; escalonamento, criação e memória também têm custos. Com todas presas a uma CPU, as threads não executam simultaneamente. A aceleração da linha `taskset` deve ser calculada em relação à execução de uma thread também limitada à mesma CPU, se esse for o tempo-base usado; identifique claramente a base escolhida.

## Conclusão

Threads do mesmo processo compartilham espaço de endereços e variáveis globais, mas cada thread tem pilha, registradores e contador de programa próprios. O PID identifica o processo e é comum às threads; o TID identifica cada thread. O fator de custo e as acelerações observadas foram [preencher com os dados reais].

**Pendências para entrega:** anexar a foto da previsão manuscrita; incluir o `threads.c` corrigido e `saida-original.txt`, `saida-corrigida.txt` e `evidencias.txt`; substituir todos os campos entre colchetes pelos resultados reais; adicionar o link do vídeo (até 3 min), após gravá-lo. O vídeo e a foto não são gerados por este modelo de relatório.
