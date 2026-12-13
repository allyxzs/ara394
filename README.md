# ARA 394 — Teoria da bifurcação em Wren

![logo](assets/logo.svg)

**Onde o rio se divide**

![demo](assets/demo.gif)

Um delta de rio visto de cima, desenhado como carta fluvial: um
canal só, depois dois, depois quatro, até a foz virar um leque de
canais. É a mesma figura das bifurcações — quando o parâmetro cruza
um limiar, o destino do sistema se divide. Sela-nó, transcrítica,
forquilha, Hopf e a cascata de duplicação de período do mapa
logístico, com a constante de Feigenbaum estimada por parâmetros
superestáveis resolvidos por bisseção. Todo o núcleo matemático é
escrito em **Wren**, a linguagem de script pequena e orientada a
objetos, compilada da fonte oficial do wren-lang.

![print](assets/print.png)

![gráfico](assets/grafico.svg)

## Perguntas e respostas

| Pergunta | Resposta |
|---|---|
| Sela-nó dx/dt = mu − x² com mu = 0,25: equilíbrios? | x = **−0,5** (instável) e x = **+0,5** (estável); com mu < 0, nenhum |
| E com mu = 2? | x = ±√2 = **±1,414214** |
| Transcrítica mu·x − x² com mu = 0,5: quem manda? | x = 0 instável, x = **0,5 estável** — trocaram de guarda em mu = 0 |
| Forquilha mu·x − x³ com mu = 0,25? | o zero fica instável e nascem x = **±0,5 estáveis** (±√mu) |
| Hopf com mu = 0,25: ciclo de que tamanho? | raio √mu = **0,5**, período 2π = **6,283185**; RK4 confirma raio 0,500000 |
| Mapa logístico r = 2,5: ponto fixo? | x* = 1 − 1/r = **0,6**, multiplicador 2 − r = **−0,5** (estável) |
| Quando nasce o período 2? E o 4? | r₁ = **3**; r₂ = 1 + √6 = **3,449490** |
| Ciclo de período 2 em r = 3,2? | **0,513045** e **0,799455** |
| Janela de período 3 nasce onde? | r = 1 + 2√2 = **3,828427** (sela-nó de ciclos) |
| Superestáveis s₀…s₄? | **2**; **3,236068**; **3,498562**; **3,554641**; **3,566667** |
| Estimativas de Feigenbaum? | **4,708943**, **4,680771**, **4,662960** → δ = **4,669202** |
| Onde a cascata acumula? | r∞ ≈ **3,569945** (extrapolado dos superestáveis) |
| Expoente de Lyapunov em r = 4? | **0,693149** ≈ ln 2 (caos); em r = 3,2, **−0,916291** (ordem) |

## Como rodar

Requer o Wren CLI 0.4.0 compilado da fonte oficial
(github.com/wren-lang/wren-cli, que embute o núcleo wren-lang):

```sh
git clone --depth 1 --recurse-submodules \
  https://github.com/wren-lang/wren-cli.git ~/wren-ara394
make -C ~/wren-ara394/projects/make
```

O lançador procura o executável nesta ordem: `$WREN_BIN`,
`~/wren-ara394/bin/wren_cli`, `./wren/bin/wren_cli` e
`wren_cli`/`wren` no PATH.

```sh
chmod +x bin/ara394
./bin/ara394 --version
./bin/ara394 demo
./bin/ara394 logistico 3.83
make test
make serve   # http://127.0.0.1:3940
```

Saída real de `./bin/ara394 logistico 3.2`:

```text
Mapa logístico: x -> r*x*(1-x), r = 3.200000
  ponto fixo x* = 1 - 1/r = 0.687500, multiplicador 2 - r = -1.200000
  ciclo de período 2: 0.513045 e 0.799455
  período detectado: 2
  expoente de Lyapunov: -0.916291
  órbita (após transitório): 0.513045, 0.799455, 0.513045, 0.799455, 0.513045, 0.799455, 0.513045, 0.799455
```

Saída real de `./bin/ara394 cascata`:

```text
Cascata de duplicação de período do mapa logístico
  r1 = 3.000000 (nasce o período 2)
  r2 = 1 + sqrt(6) = 3.449490 (nasce o período 4)
  janela de período 3 em r = 1 + 2*sqrt(2) = 3.828427
  parâmetros superestáveis s_n (bisseção, f^(2^n)(0.5) = 0.5):
    s_0 = 2.000000  (período 1)
    s_1 = 3.236068  (período 2)
    s_2 = 3.498562  (período 4)
    s_3 = 3.554641  (período 8)
    s_4 = 3.566667  (período 16)
  estimativa de Feigenbaum (s_1): 4.708943
  estimativa de Feigenbaum (s_2): 4.680771
  estimativa de Feigenbaum (s_3): 4.662960
  delta de Feigenbaum (conhecido): 4.669202
  r_inf extrapolado: 3.569945 (acúmulo da cascata)
```

## Comandos

| Comando | O que faz |
|---|---|
| `--version` | `ARA 394 1.0.0` |
| `demo` | demonstração determinística completa (90 linhas) |
| `selano [mu]` | sela-nó dx/dt = mu − x² (mu padrão 0,25; −2 a 2) |
| `transcritica [mu]` | transcrítica dx/dt = mu·x − x² (padrão 0,5) |
| `forquilha [mu]` | forquilha dx/dt = mu·x − x³ (padrão 0,25) |
| `hopf [mu]` | Hopf: ciclo de raio √mu, período 2π (padrão 0,25) |
| `logistico [r]` | mapa logístico: fixo, período, Lyapunov (r padrão 3,2; 0 a 4) |
| `cascata` | superestáveis por bisseção e estimativas de Feigenbaum |
| `grafico` | SVG do diagrama de bifurcação (stdout) |
| `pagina` | página HTML da carta fluvial (stdout) |
| `api <rota> [p]` | JSON: `resumo`, `selano`, `transcritica`, `forquilha`, `hopf`, `logistico`, `cascata` |
| `testes` | 80 verificações internas em Wren |
| `ajuda` | ajuda |

## Web e API

`make serve` sobe um despachante Python mínimo em **127.0.0.1:3940**
(o núcleo é todo Wren; o despachante só repassa rotas, porque o
Wren CLI não expõe servidor HTTP). A página é a carta fluvial:
papel areia, moldura dupla, canais do delta desenhados em SVG.

- `GET /` — página da carta fluvial
- `GET /api/resumo`, `/api/cascata` — JSON
- `GET /api/selano?mu=0.25`, `/api/transcritica?mu=0.5`,
  `/api/forquilha?mu=0.25`, `/api/hopf?mu=0.25` — JSON
  (`mu` de −2 a 2; fora disso, 400)
- `GET /api/logistico?r=3.2` — JSON (`r` de 0 a 4; fora disso, 400)
- rota desconhecida: 404; método diferente de GET: 405

Exemplo real de `GET /api/logistico?r=3.2`:

```json
{"r":3.200000,"ponto_fixo":0.687500,"multiplicador":-1.200000,"periodo":2,"lyapunov":-0.916291}
```

## A matemática, canal a canal

**Sela-nó.** dx/dt = mu − x². Para mu < 0 não há equilíbrio; em
mu = 0 nasce um par do nada; para mu > 0, x = ±√mu, o positivo
estável (f′(x) = −2x). É o mecanismo que também cria a janela de
período 3 do mapa logístico, em r = 1 + 2√2.

**Transcrítica.** dx/dt = mu·x − x² = x(mu − x). Os equilíbrios 0 e
mu existem sempre, mas trocam de estabilidade em mu = 0: é o modelo
da invasão que só pega quando o parâmetro vira positivo.

**Forquilha.** dx/dt = mu·x − x³. O zero, estável para mu < 0, perde
a estabilidade e se divide em dois ramos estáveis ±√mu — simetria
quebrada. A variante subcrítica mu·x + x³ tem ramos instáveis
±√(−mu) para mu < 0, a fronteira da bacia do zero.

**Hopf.** Na forma normal polar, dr/dt = mu·r − r³ e dθ/dt = 1:
para mu > 0 a origem espirala para fora até o ciclo-limite de raio
√mu, percorrido com período 2π. A simulação cartesiana por RK4 de
(0,1; 0) até t = 60 pousa em raio 0,500000 para mu = 0,25.

**Mapa logístico.** x → r·x·(1−x). O ponto fixo x* = 1 − 1/r tem
multiplicador 2 − r: estável até r₁ = 3, quando nasce o período 2
(ciclo ((r+1) ± √((r−3)(r+1)))/(2r)); o período 4 nasce em
r₂ = 1 + √6 ≈ 3,449490, e a cascata acumula em r∞ ≈ 3,569946.
Além disso, caos — medido pelo expoente de Lyapunov, ln 2 em r = 4 —
pontuado por janelas de ordem como a de período 3.

**Feigenbaum.** Os parâmetros superestáveis sₙ, onde o ponto
crítico 0,5 volta a 0,5 após 2ⁿ iterações, são resolvidos por
bisseção (s₀ = 2, s₁ = 1 + √5, s₂ ≈ 3,498562, s₃ ≈ 3,554641,
s₄ ≈ 3,566667). As razões (sₙ − sₙ₋₁)/(sₙ₊₁ − sₙ) dão 4,708943,
4,680771 e 4,662960, convergindo para δ = 4,669202 — a mesma
constante de qualquer mapa unimodal com máximo quadrático.

## Testes

```sh
make test
```

80 verificações internas em Wren (equilíbrios e derivadas das
quatro bifurcações, fluxos RK4, raio de Hopf, período e Lyapunov do
mapa logístico, superestáveis e estimativas de Feigenbaum
conferidos contra âncoras independentes, gráfico/página/API) e
testes de integração em shell, incluindo o `grafico.svg`
byte-idêntico ao gerado pelo núcleo.

## Estrutura

```text
bin/ara394            lançador (localiza o Wren CLI)
src/ara394.wren       núcleo completo em Wren
src/web.py            despachante web mínimo (127.0.0.1:3940)
tests/testes.sh       integração
tools/make_gifs.py    gera demo.gif e print.png da demo real
assets/               logo.svg, grafico.svg, demo.gif, print.png
```

## Ressalvas honestas

- As formas normais são os modelos universais perto do limiar; um
  sistema concreto só se reduz a elas após mudança de coordenadas e
  truncamento, válido para mu pequeno.
- A detecção de período procura ciclos de período até 64 após o
  transitório; "nenhum até 64" é evidência de caos, não prova — o
  expoente de Lyapunov positivo é o segundo indício.
- O Lyapunov é uma média finita de 50.000 iterações: em r = 4 dá
  0,693149 contra ln 2 = 0,693147 analítico.
- As estimativas de Feigenbaum usam só s₀…s₄; a extrapolação de r∞
  usa o δ conhecido (4,669202) apenas no passo final, e o resultado
  3,569945 fica a ~10⁻⁶ do valor de referência 3,569946.
- O Wren CLI não tem servidor HTTP nem código de saída programável:
  o despachante Python repassa rotas e erros de parâmetro viram
  mensagem (na web, 400 de verdade).

## Licença

MIT © 2026 allyxzs. Veja [LICENSE](LICENSE).
