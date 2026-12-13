#!/bin/sh
# Testes de integração do ARA 394.
set -eu
cd "$(dirname "$0")/.."
falhas=0
total=0
conferir() {
    total=$((total + 1))
    if [ "$1" = "$2" ]; then
        :
    else
        falhas=$((falhas + 1))
        echo "FALHOU: $3 (esperado [$2], obtido [$1])"
    fi
}
contem() {
    total=$((total + 1))
    case "$1" in
        *"$2"*) : ;;
        *) falhas=$((falhas + 1)); echo "FALHOU: $3 não contém [$2]" ;;
    esac
}

conferir "$(./bin/ara394 --version)" "ARA 394 1.0.0" "versão"
demo=$(./bin/ara394 demo)
contem "$demo" "Onde o rio se divide" "demo slogan"
contem "$demo" "x = 0.500000 (estável" "demo sela-nó"
contem "$demo" "trocaram de estabilidade" "demo transcrítica"
contem "$demo" "o canal se divide em dois" "demo forquilha"
contem "$demo" "ciclo-limite de raio sqrt(mu) = 0.500000" "demo Hopf"
contem "$demo" "ciclo de período 2: 0.513045 e 0.799455" "demo logístico"
contem "$demo" "r2 = 1 + sqrt(6) = 3.449490" "demo cascata"
contem "$demo" "estimativa de Feigenbaum (s_3): 4.662960" "demo Feigenbaum"
contem "$(./bin/ara394 selano -0.25)" "nenhum equilíbrio" "sela-nó sem equilíbrio"
contem "$(./bin/ara394 selano 2)" "x = 1.414214" "sela-nó mu=2"
contem "$(./bin/ara394 transcritica 0.5)" "fluxo de x0 = 0.1" "transcrítica"
contem "$(./bin/ara394 forquilha 0.25)" "x = -0.500000" "forquilha"
contem "$(./bin/ara394 hopf 0.25)" "período = 2*pi = 6.283185" "Hopf"
contem "$(./bin/ara394 logistico 3.83)" "período detectado: 3" "janela período 3"
contem "$(./bin/ara394 logistico 4)" "expoente de Lyapunov: 0.693149" "Lyapunov r=4"
contem "$(./bin/ara394 cascata)" "s_4 = 3.566667" "cascata s4"
contem "$(./bin/ara394 api resumo)" '"linguagem":"Wren"' "api resumo"
contem "$(./bin/ara394 api logistico 3.2)" '"periodo":2' "api logístico"
contem "$(./bin/ara394 api hopf 0.25)" '"raio_ciclo":0.500000' "api Hopf"
contem "$(./bin/ara394 pagina)" "CARTA FLUVIAL" "página"
contem "$(./bin/ara394 ajuda)" "grafico" "ajuda"
contem "$(./bin/ara394 selano 99)" "Erro: mu" "mu inválido"
contem "$(./bin/ara394 logistico 9)" "Erro: r" "r inválido"

# grafico.svg gerado pelo núcleo deve ser byte-idêntico ao versionado
./bin/ara394 grafico > /tmp/ara394-grafico-teste.svg
total=$((total + 1))
if ! cmp -s /tmp/ara394-grafico-teste.svg assets/grafico.svg; then
    falhas=$((falhas + 1)); echo "FALHOU: grafico.svg difere do gerado"
fi

# testes internos em Wren (80 verificações)
./bin/ara394 testes > /tmp/ara394-testes-teste.txt
contem "$(cat /tmp/ara394-testes-teste.txt)" "80/80" "testes Wren"

echo "Integração: $((total - falhas))/$total passaram"
[ "$falhas" -eq 0 ]
