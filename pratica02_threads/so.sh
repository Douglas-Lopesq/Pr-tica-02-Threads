#!/usr/bin/env bash
# =============================================================================
#  so.sh — atalho do laboratório de Sistemas Operacionais (TADS/IFRN 2026.1)
#  Para Linux e macOS.  No Windows, use o so.ps1 (PowerShell).
#
#  Uso:
#    ./so.sh              abre o terminal Linux do laboratório
#    ./so.sh aba          abre OUTRO terminal na MESMA sessão já aberta
#    ./so.sh build        (re)constrói a imagem a partir do Dockerfile
#    ./so.sh run prog.c   compila prog.c e executa, tudo dentro do container
#    ./so.sh exec "cmd"   roda um comando avulso num container descartável
#    ./so.sh limpar       apaga a imagem para liberar espaço em disco
# =============================================================================
set -euo pipefail

IMAGEM="so-ifrn"
PASTA="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- flags do docker run, uma a uma, com o motivo de cada uma -----------------
#  -it                        terminal interativo (você digita, ele responde)
#  --rm                       descarta o container ao sair; a imagem continua
#  -v "$PASTA":/so            espelha esta pasta do seu computador em /so
#  --cap-add=SYS_PTRACE       libera ptrace(2): sem isso gdb e strace falham
#  --security-opt seccomp=... afrouxa o filtro de chamadas de sistema (idem)
#
#  O --name NÃO entra aqui de propósito. Ele vale só para a sessão principal
#  (./so.sh shell); se ficasse nesta lista, um "./so.sh run" disparado enquanto
#  há um terminal aberto colidiria com o nome e morreria com um erro do Docker
#  que não diz ao aluno o que fazer.
FLAGS=(
  -i --rm
  -v "$PASTA":/so
  --cap-add=SYS_PTRACE
  --security-opt seccomp=unconfined
)

# Nome da sessão principal. É por ele que "./so.sh aba" encontra o container.
NOME_PADRAO="so-lab" 

# -t só quando existe terminal de verdade (senão o docker recusa a executar).
[ -t 0 ] && FLAGS+=( -t )

# No Linux, os arquivos criados dentro do container sairiam pertencendo ao root.
# Rodando com o SEU usuário, eles nascem com o dono certo. (macOS e Windows não
# precisam disso — o Docker Desktop já traduz o dono automaticamente.)
if [ "$(uname -s)" = "Linux" ]; then
  FLAGS+=( --user "$(id -u):$(id -g)" )
fi

erro()  { printf '\033[1;31m✗ %s\033[0m\n' "$1" >&2; exit 1; }
aviso() { printf '\033[1;34m→ %s\033[0m\n' "$1"; }

command -v docker >/dev/null 2>&1 || erro "Docker não encontrado. Instale o Docker Desktop primeiro."
docker info >/dev/null 2>&1        || erro "Docker instalado, mas não está rodando. Abra o Docker Desktop e espere ficar verde."

construir() {
  aviso "Construindo a imagem $IMAGEM (só na primeira vez; demora alguns minutos)..."
  docker build -t "$IMAGEM" "$PASTA"
  aviso "Imagem pronta."
}

# Se a imagem ainda não existe, constrói sozinha antes de qualquer coisa.
garantir_imagem() {
  docker image inspect "$IMAGEM" >/dev/null 2>&1 || construir
}

# "running", "exited"/"created"… ou vazio se não existe container com esse nome.
estado_do_lab() {
  docker ps -a --filter "name=^${NOME_PADRAO}$" --format '{{.State}}' 2>/dev/null | head -1 || true
}

# Decide como esta sessão vai se chamar:
#   nome livre        → usa so-lab (é o que o ./so.sh aba procura)
#   container órfão   → remove o cadáver e usa so-lab
#   sessão em uso     → usa um nome único, SEM derrubar quem já está lá dentro
nome_desta_sessao() {
  local est
  est="$(estado_do_lab)"
  case "$est" in
    "")
      echo "$NOME_PADRAO"
      ;;
    running)
      echo "${NOME_PADRAO}-$$"
      ;;
    *)
      # Sobrou de uma sessão que não encerrou direito (Docker reiniciado,
      # máquina suspensa, janela fechada no tranco). O --rm não deu conta.
      docker rm -f "$NOME_PADRAO" >/dev/null 2>&1 || true
      echo "$NOME_PADRAO"
      ;;
  esac
}

case "${1:-shell}" in

  build|construir)
    construir
    ;;

  shell)
    garantir_imagem
    NOME="$(nome_desta_sessao)"
    if [ "$NOME" != "$NOME_PADRAO" ]; then
      aviso "Já existe uma sessão '$NOME_PADRAO' aberta — não vou mexer nela."
      aviso "Esta aqui é uma sessão SEPARADA, chamada '$NOME'."
      aviso "Se você queria outro terminal na MESMA sessão, use: ./so.sh aba"
    fi
    aviso "Entrando no laboratório. Sua pasta está em /so. Digite 'exit' para sair."
    docker run "${FLAGS[@]}" --name "$NOME" "$IMAGEM"
    ;;

  aba|terminal)
    [ "$(estado_do_lab)" = "running" ] || erro \
      "Nenhuma sessão '$NOME_PADRAO' aberta. Rode ./so.sh em outro terminal primeiro."
    aviso "Entrando na sessão '$NOME_PADRAO' que já está aberta."
    aviso "O 'exit' aqui fecha só esta aba; a sessão original continua."
    docker exec -it "$NOME_PADRAO" bash
    ;;

  run)
    [ $# -ge 2 ] || erro "Diga qual arquivo compilar. Ex.: ./so.sh run teste.c"
    FONTE="$2"
    [ -f "$PASTA/$FONTE" ] || erro "Arquivo '$FONTE' não existe nesta pasta."
    BIN="${FONTE%.*}"
    shift 2
    garantir_imagem
    aviso "gcc -Wall -Wextra -g -pthread -fopenmp -o $BIN $FONTE  &&  ./$BIN"
    docker run "${FLAGS[@]}" "$IMAGEM" \
      bash -c "gcc -Wall -Wextra -g -pthread -fopenmp -o '$BIN' '$FONTE' && echo '--- saída ---' && ./'$BIN' $*"
    ;;

  exec)
    [ $# -ge 2 ] || erro "Diga o comando. Ex.: ./so.sh exec \"man 2 fork\""
    garantir_imagem
    shift
    docker run "${FLAGS[@]}" "$IMAGEM" bash -c "$*"
    ;;

  limpar)
    docker rmi -f "$IMAGEM" 2>/dev/null || true
    aviso "Imagem removida. Rode ./so.sh build quando precisar de novo."
    ;;

  *)
    erro "Opção desconhecida: $1   (use: shell | aba | build | run | exec | limpar)"
    ;;
esac
