# Prática 2 — Previsão da Etapa 1

**Aluno:** [preencher com nome completo]  
**Matrícula:** 20231094040020  
**Disciplina:** Sistemas Operacionais — IFRN, Campus Pau dos Ferros  
**Registro dos parâmetros:** conferência C124; 4 CPUs disponíveis no container. Antes de executar os modos da prática, consultei os parâmetros e `nproc`.

> Use este documento como roteiro para passar a previsão para uma folha manuscrita e fotografá-la. A foto precisa ser feita pelo aluno; este arquivo não substitui a evidência manuscrita pedida.

## A. Compartilhamento entre threads

Parâmetros do modo: **6 threads**, cada uma soma **7**. Para o funcionamento correto, com IDs de 0 a 5, prevejo:

| ID | `local` inicial (`id × 100`) | `local` após somar 7 |
|---:|---:|---:|
| 0 | 0 | 7 |
| 1 | 100 | 107 |
| 2 | 200 | 207 |
| 3 | 300 | 307 |
| 4 | 400 | 407 |
| 5 | 500 | 507 |

Se cada thread executar sua atualização de `global` sem perda, a main terminará com **42** (`6 × 7`). `&global` deve ser igual em todas, pois é uma variável global no espaço de endereços compartilhado pelo processo. `&local` deve ser diferente, pois cada thread tem sua própria pilha. O PID será o mesmo para main e threads; cada thread terá seu próprio TID. Com as seis threads vivas, espero **7 entradas** em `/proc/PID/task`: a main mais as seis threads.

**Previsão específica para o código original:** em `pthread_create`, a main passa `&i`, o endereço da mesma variável do laço a todas as threads. A barreira só libera depois que o laço termina; assim, espero que todas leiam `i == 6`, em vez de receberem IDs próprios. Cada `local` deverá então ser **607**. Como todas tentam atualizar o mesmo `global` sem mutex, há uma condição de corrida: o resultado formalmente não é garantido, embora a saída observada possa mostrar 42. Vou registrar o que a execução realmente mostrar, sem tratar esse resultado como garantido.

## B. Custo de criação

O modo custo fará **1.000 criações de processos** e **1.000 criações de threads**. Prevejo que `fork` + `waitpid` será mais caro que `pthread_create` + `pthread_join`; meu palpite qualitativo é “algumas vezes mais caro”, mas o fator real depende da máquina e será medido, não presumido. Em `fork`, o kernel precisa criar uma nova identidade/estrutura de processo, contexto de escalonamento e espaço de endereços virtual próprio, incluindo estruturas de mapeamento de memória (geralmente copy-on-write), além de herdar/preparar recursos como descritores de arquivos. Uma thread também precisa de TID, contexto de escalonamento, registradores e pilha próprios, mas compartilha o espaço de endereços e recursos do processo.

## C. Paralelismo

O total é **540.000.000 elementos**. Como cada bloco de 1.000 soma 499.500:

$$540.000 \times 499.500 = 269.730.000.000$$

Prevejo que a soma correta seja **269.730.000.000** tanto com uma thread quanto com duas. Em condições ideais, espero aceleração maior que 1 e menor ou próxima de **2×** (P = 2 threads, em 4 CPUs), devido aos custos de criação e divisão do trabalho. No modelo ideal, não se espera superar P nem as CPUs disponíveis; medições reais podem ocasionalmente ultrapassar esses valores por variação de frequência, cache, escalonamento ou ruído de medição, sem significar ganho paralelo sustentável. Se ambas as threads forem limitadas a uma CPU, espero aceleração próxima de 1 ou menor, pois não executarão simultaneamente e haverá custo adicional de threads.

**Ressalva sobre o código original:** a main soma os resultados parciais logo após criar as threads, sem `pthread_join`. Prevejo que possa mostrar soma parcial ou zero, pois a leitura ocorre sem esperar a conclusão; a leitura e escrita concorrentes também não estão sincronizadas, portanto o resultado não é garantido.
