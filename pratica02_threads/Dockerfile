# Sistemas Operacionais — TADS/IFRN 2026.1 · docker build -t so-ifrn .

FROM ubuntu:24.04

# O Ubuntu base vem sem páginas de manual. Removendo esta
# regra ANTES do apt-get, o "man 2 fork" passa a funcionar.
RUN rm -f /etc/dpkg/dpkg.cfg.d/excludes

# Sem isto, alguns pacotes param esperando o fuso e travam.
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=America/Fortaleza
ENV LANG=C.UTF-8

RUN apt-get update && apt-get install -y \
      --no-install-recommends \
      build-essential gdb valgrind libomp-dev \
      strace ltrace procps psmisc htop time \
      python3 nano vim less \
      man-db manpages manpages-dev \
      manpages-posix manpages-posix-dev \
      file tree bsdextrautils \
 && rm -rf /var/lib/apt/lists/*

# A imagem base desvia /usr/bin/man para um aviso de
# "sistema minimizado". Desfeito o desvio, o man-db
# recém-instalado volta a ser o man de verdade.
RUN rm -f /usr/bin/man \
 && dpkg-divert --quiet --remove --rename /usr/bin/man

# Prompt verde "so:" — assim você sempre sabe que está
# DENTRO do container. O ~/.bashrc do root é lido depois
# do /etc/bash.bashrc e redefiniria o prompt, por isso o
# tee grava nos dois arquivos.
RUN printf '%s\n' \
    "export PS1='\[\e[1;32m\]so\[\e[0m\]:\w\$ '" \
    "alias ll='ls -lh --color=auto'" \
    "alias cc='gcc -Wall -Wextra -g'" \
    | tee -a /etc/bash.bashrc >> /root/.bashrc

# /so é a pasta do seu computador, montada aqui dentro.
WORKDIR /so
CMD ["/bin/bash"]
