# =============================================================================
#  so.ps1 — atalho do laboratório de Sistemas Operacionais (TADS/IFRN 2026.1)
#  Para Windows (PowerShell).  No Linux e no macOS, use o so.sh.
#
#  Na primeira vez, o Windows bloqueia scripts. Libere só para esta sessão:
#      Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
#
#  Uso:
#    .\so.ps1              abre o terminal Linux do laboratório
#    .\so.ps1 aba          abre OUTRO terminal na MESMA sessão já aberta
#    .\so.ps1 build        (re)constrói a imagem a partir do Dockerfile
#    .\so.ps1 run prog.c   compila prog.c e executa, tudo dentro do container
#    .\so.ps1 exec "cmd"   roda um comando avulso num container descartável
#    .\so.ps1 limpar       apaga a imagem para liberar espaço em disco
# =============================================================================
param(
    [string]$Acao = "shell",
    [string]$Alvo = ""
)

$ErrorActionPreference = "Stop"
$Imagem = "so-ifrn"
$Pasta  = $PSScriptRoot

function Aviso($m) { Write-Host "-> $m" -ForegroundColor Cyan }
function Erro($m)  { Write-Host "X  $m" -ForegroundColor Red; exit 1 }

# --- flags do docker run, uma a uma, com o motivo de cada uma -----------------
#  -it                        terminal interativo (você digita, ele responde)
#  --rm                       descarta o container ao sair; a imagem continua
#  -v "$Pasta:/so"            espelha esta pasta do seu computador em /so
#  --cap-add=SYS_PTRACE       libera ptrace(2): sem isso gdb e strace falham
#  --security-opt seccomp=... afrouxa o filtro de chamadas de sistema (idem)
#
#  O --name NAO entra aqui de proposito. Ele vale so para a sessao principal
#  (.\so.ps1 shell); se ficasse nesta lista, um ".\so.ps1 run" disparado com um
#  terminal ja aberto colidiria com o nome e morreria com um erro do Docker que
#  nao diz ao aluno o que fazer.
$Flags = @(
    "-it", "--rm",
    "-v", "${Pasta}:/so",
    "--cap-add=SYS_PTRACE",
    "--security-opt", "seccomp=unconfined"
)

# Nome da sessao principal. E por ele que ".\so.ps1 aba" encontra o container.
$NomePadrao = "so-lab" 

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Erro "Docker nao encontrado. Instale o Docker Desktop primeiro."
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Erro "Docker instalado, mas nao esta rodando. Abra o Docker Desktop e espere ficar verde."
}

function Construir {
    Aviso "Construindo a imagem $Imagem (so na primeira vez; demora alguns minutos)..."
    docker build -t $Imagem $Pasta
    if ($LASTEXITCODE -ne 0) { Erro "A construcao da imagem falhou." }
    Aviso "Imagem pronta."
}

function GarantirImagem {
    docker image inspect $Imagem *> $null
    if ($LASTEXITCODE -ne 0) { Construir }
}

# "running", "exited"... ou vazio se nao existe container com esse nome.
function EstadoDoLab {
    $e = docker ps -a --filter "name=^$NomePadrao$" --format "{{.State}}" 2>$null
    if ($null -eq $e) { return "" }
    return ($e | Select-Object -First 1)
}

# Decide como esta sessao vai se chamar:
#   nome livre       -> usa so-lab (e o que o .\so.ps1 aba procura)
#   container orfao  -> remove o cadaver e usa so-lab
#   sessao em uso    -> usa um nome unico, SEM derrubar quem ja esta la dentro
function NomeDestaSessao {
    $est = EstadoDoLab
    if ([string]::IsNullOrWhiteSpace($est)) { return $NomePadrao }
    if ($est -eq "running")                 { return "$NomePadrao-$PID" }
    # Sobrou de uma sessao que nao encerrou direito. O --rm nao deu conta.
    docker rm -f $NomePadrao *> $null
    return $NomePadrao
}

switch ($Acao) {

    { $_ -in "build", "construir" } {
        Construir
    }

    "shell" {
        GarantirImagem
        $Nome = NomeDestaSessao
        if ($Nome -ne $NomePadrao) {
            Aviso "Ja existe uma sessao '$NomePadrao' aberta - nao vou mexer nela."
            Aviso "Esta aqui e uma sessao SEPARADA, chamada '$Nome'."
            Aviso "Se voce queria outro terminal na MESMA sessao, use: .\so.ps1 aba"
        }
        Aviso "Entrando no laboratorio. Sua pasta esta em /so. Digite 'exit' para sair."
        docker run @Flags --name $Nome $Imagem
    }

    { $_ -in "aba", "terminal" } {
        if ((EstadoDoLab) -ne "running") {
            Erro "Nenhuma sessao '$NomePadrao' aberta. Rode .\so.ps1 em outro terminal primeiro."
        }
        Aviso "Entrando na sessao '$NomePadrao' que ja esta aberta."
        Aviso "O 'exit' aqui fecha so esta aba; a sessao original continua."
        docker exec -it $NomePadrao bash
    }

    "run" {
        if ([string]::IsNullOrWhiteSpace($Alvo)) { Erro "Diga qual arquivo compilar. Ex.: .\so.ps1 run teste.c" }
        if (-not (Test-Path (Join-Path $Pasta $Alvo)))  { Erro "Arquivo '$Alvo' nao existe nesta pasta." }
        $Bin = [System.IO.Path]::GetFileNameWithoutExtension($Alvo)
        GarantirImagem
        Aviso "gcc -Wall -Wextra -g -pthread -fopenmp -o $Bin $Alvo  &&  ./$Bin"
        docker run @Flags $Imagem bash -c "gcc -Wall -Wextra -g -pthread -fopenmp -o '$Bin' '$Alvo' && echo '--- saida ---' && ./'$Bin'"
    }

    "exec" {
        if ([string]::IsNullOrWhiteSpace($Alvo)) { Erro "Diga o comando. Ex.: .\so.ps1 exec 'man 2 fork'" }
        GarantirImagem
        docker run @Flags $Imagem bash -c $Alvo
    }

    "limpar" {
        docker rmi -f $Imagem *> $null
        Aviso "Imagem removida. Rode .\so.ps1 build quando precisar de novo."
    }

    default {
        Erro "Opcao desconhecida: $Acao   (use: shell | aba | build | run | exec | limpar)"
    }
}
