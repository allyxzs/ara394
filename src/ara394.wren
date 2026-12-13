// ARA 394 — Teoria da bifurcação em Wren.
// "Onde o rio se divide"
//
// Um delta de rio visto de cima: um canal só, depois dois, depois
// quatro, até a foz virar um leque de canais. É a mesma figura das
// bifurcações: quando o parâmetro mu (ou r) cruza um limiar, o
// destino do sistema se divide. Sela-nó, transcrítica, forquilha,
// Hopf e a cascata de duplicação de período do mapa logístico,
// com a constante de Feigenbaum estimada por parâmetros
// superestáveis resolvidos por bisseção.
//
// Uso: wren src/ara394.wren <comando> [parâmetro]

import "os" for Process

// ---------- formatação de números com casas fixas ----------
class Fmt {
  static n(x, casas) {
    var pot = 1
    for (i in 0...casas) pot = pot * 10
    var escalado = (x.abs * pot + 0.5).floor
    var sinal = ""
    if (x < 0 && escalado > 0) sinal = "-"
    var inteiro = (escalado / pot).floor
    var resto = escalado - inteiro * pot
    var frac = "%(resto)"
    while (frac.count < casas) frac = "0" + frac
    if (casas == 0) return "%(sinal)%(inteiro)"
    return "%(sinal)%(inteiro).%(frac)"
  }
  static n6(x) {
    return Fmt.n(x, 6)
  }
  static n4(x) {
    return Fmt.n(x, 4)
  }
  static n2(x) {
    return Fmt.n(x, 2)
  }
  static n1(x) {
    return Fmt.n(x, 1)
  }
}

// ---------- núcleo matemático ----------
class Bif {
  // ----- sela-nó: dx/dt = mu - x^2 -----
  // mu < 0: nenhum equilíbrio; mu = 0: um (semiestável);
  // mu > 0: x = +/-sqrt(mu), o positivo estável (f' = -2x).
  static selanoEq(mu) {
    if (mu < 0) return []
    if (mu == 0) return [0]
    var s = mu.sqrt
    return [-s, s]
  }
  static selanoDeriv(x) {
    return -2 * x
  }

  // ----- transcrítica: dx/dt = mu*x - x^2 = x*(mu - x) -----
  // Equilíbrios 0 e mu trocam de estabilidade em mu = 0.
  static transEq(mu) {
    return [0, mu]
  }
  static transDeriv(mu, x) {
    return mu - 2 * x
  }

  // ----- forquilha supercrítica: dx/dt = mu*x - x^3 -----
  // mu <= 0: só o 0 (estável). mu > 0: 0 instável e +/-sqrt(mu) estáveis.
  static forquilhaEq(mu) {
    if (mu <= 0) return [0]
    var s = mu.sqrt
    return [-s, 0, s]
  }
  static forquilhaDeriv(mu, x) {
    return mu - 3 * x * x
  }
  // Subcrítica: dx/dt = mu*x + x^3; para mu < 0, +/-sqrt(-mu) instáveis.
  static subcriticaEq(mu) {
    if (mu >= 0) return [0]
    var s = (-mu).sqrt
    return [-s, 0, s]
  }

  // ----- Hopf (forma normal): dr/dt = mu*r - r^3, dtheta/dt = 1 -----
  // mu > 0: ciclo-limite de raio sqrt(mu), período 2*pi.
  static hopfRaio(mu) {
    if (mu <= 0) return 0
    return mu.sqrt
  }
  // Simulação cartesiana por RK4:
  // dx/dt = mu*x - y - (x^2+y^2)*x ; dy/dt = x + mu*y - (x^2+y^2)*y
  static hopfSim(mu, x0, y0, tempo) {
    var x = x0
    var y = y0
    var dt = 0.01
    var passos = (tempo / dt).floor
    for (i in 1..passos) {
      var r2 = x * x + y * y
      var ax = mu * x - y - r2 * x
      var ay = x + mu * y - r2 * y
      var bx0 = x + dt / 2 * ax
      var by0 = y + dt / 2 * ay
      r2 = bx0 * bx0 + by0 * by0
      var bx = mu * bx0 - by0 - r2 * bx0
      var by = bx0 + mu * by0 - r2 * by0
      var cx0 = x + dt / 2 * bx
      var cy0 = y + dt / 2 * by
      r2 = cx0 * cx0 + cy0 * cy0
      var cx = mu * cx0 - cy0 - r2 * cx0
      var cy = cx0 + mu * cy0 - r2 * cy0
      var dx0 = x + dt * cx
      var dy0 = y + dt * cy
      r2 = dx0 * dx0 + dy0 * dy0
      var dx = mu * dx0 - dy0 - r2 * dx0
      var dy = dx0 + mu * dy0 - r2 * dy0
      x = x + dt / 6 * (ax + 2 * bx + 2 * cx + dx)
      y = y + dt / 6 * (ay + 2 * by + 2 * cy + dy)
    }
    return [x, y, (x * x + y * y).sqrt]
  }

  // Fluxo escalar genérico por RK4, f é um Fn de uma variável.
  static fluxo(f, x0, tempo) {
    var x = x0
    var dt = 0.001
    var passos = (tempo / dt).floor
    for (i in 1..passos) {
      var k1 = f.call(x)
      var k2 = f.call(x + dt / 2 * k1)
      var k3 = f.call(x + dt / 2 * k2)
      var k4 = f.call(x + dt * k3)
      x = x + dt / 6 * (k1 + 2 * k2 + 2 * k3 + k4)
    }
    return x
  }

  // ----- mapa logístico: x -> r*x*(1-x) -----
  static logi(r, x) {
    return r * x * (1 - x)
  }
  // Ponto fixo não nulo x* = 1 - 1/r, multiplicador 2 - r:
  // estável para 1 < r < 3; em r = 3 nasce o período 2.
  static logiFixo(r) {
    return 1 - 1 / r
  }
  static logiMult(r) {
    return 2 - r
  }
  // Ciclo de período 2 (r > 3): ((r+1) +/- sqrt((r-3)(r+1))) / (2r).
  static logiPeriodo2(r) {
    var d = ((r - 3) * (r + 1)).sqrt
    return [(r + 1 - d) / (2 * r), (r + 1 + d) / (2 * r)]
  }
  // Limiares da cascata: r1 = 3, r2 = 1 + sqrt(6) (período 4).
  static r1 {
    return 3
  }
  static r2 {
    return 1 + 6.sqrt
  }
  // Janela de período 3 nasce em r = 1 + 2*sqrt(2) (sela-nó de ciclos).
  static rJanela3 {
    return 1 + 2 * 2.sqrt
  }
  // Órbita após descartar o transitório.
  static orbita(r, x0, transiente, n) {
    var x = x0
    for (i in 1..transiente) x = Bif.logi(r, x)
    var pts = []
    for (i in 1..n) {
      x = Bif.logi(r, x)
      pts.add(x)
    }
    return pts
  }
  // Menor período detectado (até 64); 0 = não detectado (caos provável).
  static periodo(r) {
    var pts = Bif.orbita(r, 0.3, 2000, 200)
    for (p in 1..64) {
      var ok = true
      for (i in 0..(100 - 1)) {
        if ((pts[i + p] - pts[i]).abs > 0.000000001) ok = false
      }
      if (ok) return p
    }
    return 0
  }
  // Expoente de Lyapunov: média de log|r*(1-2x)| ao longo da órbita.
  // Em r = 4 vale log(2) = 0.693147...
  static lyapunov(r) {
    var x = 0.3
    for (i in 1..1000) x = Bif.logi(r, x)
    var soma = 0
    var n = 50000
    for (i in 1..n) {
      soma = soma + (r * (1 - 2 * x)).abs.log
      x = Bif.logi(r, x)
    }
    return soma / n
  }
  // Parâmetro superestável s_n: o ponto crítico 0.5 volta a 0.5 após
  // 2^n iterações. Resolvido por bisseção num intervalo estreito.
  // s_0 = 2, s_1 = 1 + sqrt(5), s_2, s_3, s_4 -> r_inf.
  static superestavel(n) {
    var intervalos = [[1.9, 2.1], [3.2, 3.27], [3.49, 3.51],
                      [3.55, 3.56], [3.564, 3.569]]
    var a = intervalos[n][0]
    var b = intervalos[n][1]
    var iter = 1
    for (i in 0...n) iter = iter * 2
    var fa = Bif.critico(a, iter)
    for (k in 1..80) {
      var m = (a + b) / 2
      var fm = Bif.critico(m, iter)
      if ((fm > 0) == (fa > 0)) {
        a = m
        fa = fm
      } else {
        b = m
      }
    }
    return (a + b) / 2
  }
  static critico(r, iter) {
    var x = 0.5
    for (i in 1..iter) x = Bif.logi(r, x)
    return x - 0.5
  }
  static cascata {
    var s = []
    for (n in 0..4) s.add(Bif.superestavel(n))
    return s
  }
  // Estimativas de Feigenbaum a partir dos s_n e extrapolação de r_inf
  // usando delta = 4.669202 (valor conhecido) só na extrapolação final.
  static deltaConhecido {
    return 4.669201609
  }
}

// ---------- apresentação ----------
class Mostra {
  static estabilidade(deriv) {
    if (deriv < 0) return "estável"
    if (deriv > 0) return "instável"
    return "não hiperbólico"
  }
  static selano(mu) {
    System.print("Sela-nó: dx/dt = mu - x^2, mu = %(Fmt.n6(mu))")
    var eq = Bif.selanoEq(mu)
    if (eq.count == 0) {
      System.print("  nenhum equilíbrio: o canal secou, x cai sem parar.")
    } else if (mu == 0) {
      System.print("  x = 0.000000 (semiestável: atrai por cima, repele por baixo)")
      System.print("  é o limiar onde o par de equilíbrios nasce.")
    } else {
      for (x in eq) {
        System.print("  x = %(Fmt.n6(x)) (%(Mostra.estabilidade(Bif.selanoDeriv(x))), f'(x) = %(Fmt.n6(Bif.selanoDeriv(x))))")
      }
      var fim = Bif.fluxo(Fn.new { |x| mu - x * x }, 0, 20)
      System.print("  fluxo de x0 = 0 até t = 20: x = %(Fmt.n6(fim))")
    }
  }
  static transcritica(mu) {
    System.print("Transcrítica: dx/dt = mu*x - x^2, mu = %(Fmt.n6(mu))")
    for (x in Bif.transEq(mu)) {
      System.print("  x = %(Fmt.n6(x)) (%(Mostra.estabilidade(Bif.transDeriv(mu, x))), f'(x) = %(Fmt.n6(Bif.transDeriv(mu, x))))")
    }
    if (mu > 0) {
      System.print("  os dois equilíbrios trocaram de estabilidade em mu = 0.")
      var fim = Bif.fluxo(Fn.new { |x| mu * x - x * x }, 0.1, 30)
      System.print("  fluxo de x0 = 0.1 até t = 30: x = %(Fmt.n6(fim))")
    } else if (mu < 0) {
      System.print("  antes da troca: o zero ainda manda no canal.")
    } else {
      System.print("  em mu = 0 os dois equilíbrios coincidem.")
    }
  }
  static forquilha(mu) {
    System.print("Forquilha supercrítica: dx/dt = mu*x - x^3, mu = %(Fmt.n6(mu))")
    for (x in Bif.forquilhaEq(mu)) {
      System.print("  x = %(Fmt.n6(x)) (%(Mostra.estabilidade(Bif.forquilhaDeriv(mu, x))), f'(x) = %(Fmt.n6(Bif.forquilhaDeriv(mu, x))))")
    }
    if (mu > 0) {
      var mais = Bif.fluxo(Fn.new { |x| mu * x - x * x * x }, 0.1, 40)
      var menos = Bif.fluxo(Fn.new { |x| mu * x - x * x * x }, -0.1, 40)
      System.print("  fluxo de x0 = +0.1: x = %(Fmt.n6(mais)); de x0 = -0.1: x = %(Fmt.n6(menos))")
      System.print("  o canal se divide em dois: +/-sqrt(mu) = +/-%(Fmt.n6(mu.sqrt)).")
    } else {
      System.print("  um canal só: tudo volta para o zero.")
    }
    var sub = Bif.subcriticaEq(-0.25)
    System.print("  (subcrítica mu*x + x^3, mu = -0.25: equilíbrios instáveis em +/-%(Fmt.n6(sub[2])))")
  }
  static hopf(mu) {
    System.print("Hopf: dr/dt = mu*r - r^3, dtheta/dt = 1, mu = %(Fmt.n6(mu))")
    if (mu > 0) {
      System.print("  origem instável; ciclo-limite de raio sqrt(mu) = %(Fmt.n6(Bif.hopfRaio(mu)))")
      System.print("  período = 2*pi = %(Fmt.n6(2 * Num.pi))")
      var sim = Bif.hopfSim(mu, 0.1, 0, 60)
      System.print("  RK4 de (0.1, 0) até t = 60: raio final = %(Fmt.n6(sim[2]))")
    } else if (mu < 0) {
      System.print("  origem estável: espiral para dentro, sem ciclo.")
      var sim = Bif.hopfSim(mu, 1, 0, 20)
      System.print("  RK4 de (1, 0) até t = 20: raio final = %(Fmt.n6(sim[2]))")
    } else {
      System.print("  em mu = 0 nasce o ciclo: é o limiar de Hopf.")
    }
  }
  static logistico(r) {
    System.print("Mapa logístico: x -> r*x*(1-x), r = %(Fmt.n6(r))")
    if (r > 1) {
      System.print("  ponto fixo x* = 1 - 1/r = %(Fmt.n6(Bif.logiFixo(r))), multiplicador 2 - r = %(Fmt.n6(Bif.logiMult(r)))")
    }
    if (r > 3 && r < 3.449490) {
      var c2 = Bif.logiPeriodo2(r)
      System.print("  ciclo de período 2: %(Fmt.n6(c2[0])) e %(Fmt.n6(c2[1]))")
    }
    var p = Bif.periodo(r)
    if (p > 0) {
      System.print("  período detectado: %(p)")
    } else {
      System.print("  período detectado: nenhum até 64 (caos provável)")
    }
    System.print("  expoente de Lyapunov: %(Fmt.n6(Bif.lyapunov(r)))")
    var pts = Bif.orbita(r, 0.3, 1000, 8)
    var lista = []
    for (x in pts) lista.add(Fmt.n6(x))
    System.print("  órbita (após transitório): %(lista.join(", "))")
  }
  static cascata() {
    var s = Bif.cascata
    System.print("Cascata de duplicação de período do mapa logístico")
    System.print("  r1 = 3.000000 (nasce o período 2)")
    System.print("  r2 = 1 + sqrt(6) = %(Fmt.n6(Bif.r2)) (nasce o período 4)")
    System.print("  janela de período 3 em r = 1 + 2*sqrt(2) = %(Fmt.n6(Bif.rJanela3))")
    System.print("  parâmetros superestáveis s_n (bisseção, f^(2^n)(0.5) = 0.5):")
    for (n in 0..4) {
      var per = 1
      for (i in 0...n) per = per * 2
      System.print("    s_%(n) = %(Fmt.n6(s[n]))  (período %(per))")
    }
    for (n in 1..3) {
      var est = (s[n] - s[n - 1]) / (s[n + 1] - s[n])
      System.print("  estimativa de Feigenbaum (s_%(n)): %(Fmt.n6(est))")
    }
    System.print("  delta de Feigenbaum (conhecido): %(Fmt.n6(Bif.deltaConhecido))")
    var rinf = s[4] + (s[4] - s[3]) / (Bif.deltaConhecido - 1)
    System.print("  r_inf extrapolado: %(Fmt.n6(rinf)) (acúmulo da cascata)")
  }
  static demo() {
    System.print("ARA 394 — Teoria da bifurcação em Wren")
    System.print("Onde o rio se divide")
    System.print("")
    System.print("[1] Sela-nó: o par que nasce do nada")
    Mostra.selano(-0.25)
    Mostra.selano(0.25)
    System.print("")
    System.print("[2] Transcrítica: a troca de guarda")
    Mostra.transcritica(-0.5)
    Mostra.transcritica(0.5)
    System.print("")
    System.print("[3] Forquilha: um canal vira dois")
    Mostra.forquilha(-0.25)
    Mostra.forquilha(0.25)
    System.print("")
    System.print("[4] Hopf: o equilíbrio vira ciclo")
    Mostra.hopf(-0.25)
    Mostra.hopf(0.25)
    System.print("")
    System.print("[5] Mapa logístico: duplicar até o caos")
    Mostra.logistico(2.5)
    Mostra.logistico(3.2)
    Mostra.logistico(3.5)
    Mostra.logistico(3.83)
    Mostra.logistico(4)
    System.print("")
    System.print("[6] Cascata e a constante de Feigenbaum")
    Mostra.cascata()
    System.print("")
    System.print("Um canal, dois canais, quatro: na foz, o delta inteiro.")
  }
  static ajuda() {
    System.print("ARA 394 — Teoria da bifurcação em Wren")
    System.print("Onde o rio se divide")
    System.print("")
    System.print("Uso: ./bin/ara394 <comando> [parâmetro]")
    System.print("  --version        versão")
    System.print("  demo             demonstração determinística completa")
    System.print("  selano [mu]      sela-nó dx/dt = mu - x^2 (mu padrão 0.25)")
    System.print("  transcritica [mu] transcrítica dx/dt = mu*x - x^2 (padrão 0.5)")
    System.print("  forquilha [mu]   forquilha dx/dt = mu*x - x^3 (padrão 0.25)")
    System.print("  hopf [mu]        Hopf, ciclo de raio sqrt(mu) (padrão 0.25)")
    System.print("  logistico [r]    mapa logístico (r padrão 3.2)")
    System.print("  cascata          cascata, superestáveis e Feigenbaum")
    System.print("  grafico          SVG do diagrama de bifurcação (stdout)")
    System.print("  pagina           página HTML da carta fluvial (stdout)")
    System.print("  api <rota> [p]   JSON: resumo, selano, transcritica,")
    System.print("                   forquilha, hopf, logistico, cascata")
    System.print("  testes           verificações internas")
    System.print("  ajuda            esta ajuda")
  }
}

// ---------- gráfico SVG: o diagrama como delta ----------
class Grafico {
  static svg() {
    var s = ""
    s = s + "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"820\" height=\"460\" viewBox=\"0 0 820 460\">\n"
    s = s + "<rect x=\"0\" y=\"0\" width=\"820\" height=\"460\" fill=\"#f2e8d5\"/>\n"
    s = s + "<rect x=\"14\" y=\"14\" width=\"792\" height=\"432\" fill=\"none\" stroke=\"#17556b\" stroke-width=\"2\"/>\n"
    s = s + "<rect x=\"22\" y=\"22\" width=\"776\" height=\"416\" fill=\"none\" stroke=\"#b39b6d\" stroke-width=\"1\"/>\n"
    s = s + "<text x=\"410\" y=\"48\" text-anchor=\"middle\" font-family=\"Georgia, serif\" font-size=\"19\" fill=\"#14313d\">Diagrama de bifurcação do mapa logístico</text>\n"
    s = s + "<text x=\"410\" y=\"70\" text-anchor=\"middle\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#5d6b5a\">um canal, dois canais, quatro — a foz em leque</text>\n"
    // moldura do desenho: r em [2.8, 4.0] -> x em [80, 770];
    // valor em [0, 1] -> y em [400, 95]
    s = s + "<rect x=\"80\" y=\"95\" width=\"690\" height=\"305\" fill=\"#f8f2e2\" stroke=\"#8a7a55\" stroke-width=\"1\"/>\n"
    for (g in 0..4) {
      var y = 400 - g * 305 / 4
      s = s + "<line x1=\"80\" y1=\"%(Fmt.n1(y))\" x2=\"770\" y2=\"%(Fmt.n1(y))\" stroke=\"#ddd0ae\" stroke-width=\"1\"/>\n"
      s = s + "<text x=\"72\" y=\"%(Fmt.n1(y + 4))\" text-anchor=\"end\" font-family=\"Georgia, serif\" font-size=\"12\" fill=\"#14313d\">%(Fmt.n2(g / 4))</text>\n"
    }
    for (g in 0..6) {
      var r = 2.8 + g * 0.2
      var x = 80 + (r - 2.8) / 1.2 * 690
      s = s + "<text x=\"%(Fmt.n1(x))\" y=\"420\" text-anchor=\"middle\" font-family=\"Georgia, serif\" font-size=\"12\" fill=\"#14313d\">%(Fmt.n1(r))</text>\n"
    }
    s = s + "<text x=\"425\" y=\"440\" text-anchor=\"middle\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\">r</text>\n"
    s = s + "<text x=\"40\" y=\"250\" text-anchor=\"middle\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\" transform=\"rotate(-90 40 250)\">x</text>\n"
    // pontos da órbita: os canais do delta
    var partes = []
    for (i in 0..150) {
      var r = 2.8 + i * 0.008
      var px = Fmt.n1(80 + (r - 2.8) / 1.2 * 690)
      var x = 0.5
      for (k in 1..300) x = Bif.logi(r, x)
      for (k in 1..30) {
        x = Bif.logi(r, x)
        partes.add("M%(px) %(Fmt.n1(400 - x * 305))h1.4")
      }
    }
    s = s + "<path d=\"%(partes.join(""))\" stroke=\"#17556b\" stroke-width=\"1.4\" fill=\"none\"/>\n"
    // limiares
    var marcas = [[3, "r1 = 3"], [Bif.r2, "r2 = 3,449"],
                  [3.569946, "r_inf = 3,570"], [Bif.rJanela3, "janela 3"]]
    for (m in marcas) {
      var x = 80 + (m[0] - 2.8) / 1.2 * 690
      s = s + "<line x1=\"%(Fmt.n1(x))\" y1=\"95\" x2=\"%(Fmt.n1(x))\" y2=\"400\" stroke=\"#a8542f\" stroke-width=\"1\" stroke-dasharray=\"5 4\"/>\n"
      s = s + "<text x=\"%(Fmt.n1(x + 4))\" y=\"112\" font-family=\"Georgia, serif\" font-size=\"12\" fill=\"#a8542f\">%(m[1])</text>\n"
    }
    s = s + "</svg>\n"
    return s
  }
}

// ---------- página HTML: carta fluvial ----------
class Pagina {
  static html() {
    var s = Bif.cascata
    var est = (s[3] - s[2]) / (s[4] - s[3])
    var h = ""
    h = h + "<!DOCTYPE html>\n<html lang=\"pt-BR\">\n<head>\n<meta charset=\"utf-8\">\n"
    h = h + "<title>ARA 394 — Teoria da bifurcação</title>\n<style>\n"
    h = h + "body{background:#e9dfc9;margin:0;font-family:Georgia,'Times New Roman',serif;color:#14313d}\n"
    h = h + ".carta{max-width:860px;margin:28px auto;background:#f2e8d5;border:2px solid #17556b;outline:1px solid #b39b6d;outline-offset:6px;padding:36px 44px}\n"
    h = h + "h1{font-size:30px;margin:0;text-align:center;letter-spacing:1px}\n"
    h = h + ".slogan{text-align:center;font-style:italic;color:#5d6b5a;margin:6px 0 4px}\n"
    h = h + ".coord{text-align:center;font-size:12px;letter-spacing:3px;color:#a8542f;margin-bottom:18px}\n"
    h = h + "h2{font-size:19px;border-bottom:1px solid #b39b6d;padding-bottom:4px;margin-top:28px}\n"
    h = h + "table{border-collapse:collapse;margin:12px auto}\n"
    h = h + "td,th{border:1px solid #b39b6d;padding:6px 14px;text-align:left}\n"
    h = h + "th{background:#e3d5b4}\n"
    h = h + ".nota{font-size:14px;color:#3d4a42}\n"
    h = h + "a{color:#17556b}\n"
    h = h + "</style>\n</head>\n<body>\n<div class=\"carta\">\n"
    h = h + "<div class=\"coord\">CARTA FLUVIAL · FOLHA 394 · ESCALA 1 : MU</div>\n"
    h = h + "<h1>ARA 394 — Teoria da bifurcação</h1>\n"
    h = h + "<p class=\"slogan\">Onde o rio se divide</p>\n"
    // delta esquemático: canais que se dividem
    h = h + "<svg viewBox=\"0 0 760 190\" width=\"760\" role=\"img\" aria-label=\"Delta de rio com canais que se dividem\">\n"
    h = h + "<rect x=\"0\" y=\"0\" width=\"760\" height=\"190\" fill=\"#f8f2e2\"/>\n"
    var canais = [
      "M380 0 C380 40 380 55 380 80",
      "M380 80 C340 105 300 115 250 140 C215 157 180 170 130 190",
      "M380 80 C420 105 460 115 510 140 C545 157 580 170 630 190",
      "M250 140 C225 160 205 172 175 190",
      "M250 140 C280 158 300 172 320 190",
      "M510 140 C480 158 460 172 440 190",
      "M510 140 C535 160 555 172 585 190",
      "M380 80 C380 120 380 150 380 190"]
    var larguras = [16, 10, 10, 6, 6, 6, 6, 7]
    for (i in 0...(canais.count)) {
      h = h + "<path d=\"%(canais[i])\" fill=\"none\" stroke=\"#17556b\" stroke-width=\"%(larguras[i])\" stroke-linecap=\"round\"/>\n"
    }
    h = h + "<text x=\"392\" y=\"34\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\">um equilíbrio</text>\n"
    h = h + "<text x=\"392\" y=\"104\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\">período 2</text>\n"
    h = h + "<text x=\"120\" y=\"128\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\">período 4</text>\n"
    h = h + "<text x=\"560\" y=\"128\" font-family=\"Georgia, serif\" font-size=\"13\" fill=\"#14313d\">período 8, 16, ...</text>\n"
    h = h + "</svg>\n"
    h = h + "<p>Um delta visto de cima é um diagrama de bifurcação desenhado pela água: "
    h = h + "um canal só, depois dois, depois quatro, até o leque de canais da foz. "
    h = h + "Aqui cada divisão tem nome e limiar exato.</p>\n"
    h = h + "<h2>As quatro bifurcações clássicas</h2>\n<table>\n"
    h = h + "<tr><th>Bifurcação</th><th>Forma normal</th><th>O que acontece em mu = 0</th><th>Exemplo</th></tr>\n"
    h = h + "<tr><td>Sela-nó</td><td>dx/dt = mu − x²</td><td>nasce um par de equilíbrios</td><td>mu = 0,25: x = ±0,5</td></tr>\n"
    h = h + "<tr><td>Transcrítica</td><td>dx/dt = mu·x − x²</td><td>0 e mu trocam de estabilidade</td><td>mu = 0,5: x = 0,5 estável</td></tr>\n"
    h = h + "<tr><td>Forquilha</td><td>dx/dt = mu·x − x³</td><td>o zero se divide em ±√mu</td><td>mu = 0,25: x = ±0,5 estáveis</td></tr>\n"
    h = h + "<tr><td>Hopf</td><td>dr/dt = mu·r − r³</td><td>nasce um ciclo-limite</td><td>mu = 0,25: raio 0,5, período 2π</td></tr>\n"
    h = h + "</table>\n"
    h = h + "<h2>Mapa logístico e a cascata</h2>\n"
    h = h + "<p>x → r·x·(1−x): ponto fixo x* = 1 − 1/r estável até r<sub>1</sub> = 3; "
    h = h + "período 2 até r<sub>2</sub> = 1 + √6 = %(Fmt.n6(Bif.r2)); período 4, 8, 16, ... "
    h = h + "acumulando em r<sub>∞</sub> ≈ 3,569946. Depois, caos — com janelas de ordem, "
    h = h + "como a de período 3 que nasce em r = 1 + 2√2 = %(Fmt.n6(Bif.rJanela3)).</p>\n"
    h = h + "<table>\n<tr><th>Superestável</th><th>Valor</th><th>Período</th></tr>\n"
    for (n in 0..4) {
      var per = 1
      for (i in 0...n) per = per * 2
      h = h + "<tr><td>s<sub>%(n)</sub></td><td>%(Fmt.n6(s[n]))</td><td>%(per)</td></tr>\n"
    }
    h = h + "</table>\n"
    h = h + "<p class=\"nota\">Razões sucessivas tendem à constante de Feigenbaum "
    h = h + "δ = 4,669202; a última estimativa desta carta é %(Fmt.n6(est)). "
    h = h + "Em r = 4 o expoente de Lyapunov vale ln 2 = %(Fmt.n6(Bif.lyapunov(4))).</p>\n"
    h = h + "<h2>API</h2>\n<p class=\"nota\">"
    h = h + "<a href=\"/api/resumo\">/api/resumo</a> · "
    h = h + "<a href=\"/api/selano?mu=0.25\">/api/selano?mu=0.25</a> · "
    h = h + "<a href=\"/api/forquilha?mu=0.25\">/api/forquilha?mu=0.25</a> · "
    h = h + "<a href=\"/api/hopf?mu=0.25\">/api/hopf?mu=0.25</a> · "
    h = h + "<a href=\"/api/logistico?r=3.2\">/api/logistico?r=3.2</a> · "
    h = h + "<a href=\"/api/cascata\">/api/cascata</a></p>\n"
    h = h + "<p class=\"nota\">Núcleo em Wren; despachante Python mínimo em 127.0.0.1:3940.</p>\n"
    h = h + "</div>\n</body>\n</html>\n"
    return h
  }
}

// ---------- API JSON ----------
class Api {
  static listaEq(eq) {
    var partes = []
    for (x in eq) partes.add(Fmt.n6(x))
    return "[%(partes.join(","))]"
  }
  static resumo() {
    var s = Bif.cascata
    var est = (s[3] - s[2]) / (s[4] - s[3])
    return "{\"projeto\":\"ARA 394\",\"tema\":\"teoria da bifurcação\",\"linguagem\":\"Wren\",\"slogan\":\"Onde o rio se divide\",\"r1\":3.000000,\"r2\":%(Fmt.n6(Bif.r2)),\"janela_periodo_3\":%(Fmt.n6(Bif.rJanela3)),\"feigenbaum_estimativa\":%(Fmt.n6(est)),\"feigenbaum\":%(Fmt.n6(Bif.deltaConhecido))}"
  }
  static selano(mu) {
    return "{\"mu\":%(Fmt.n6(mu)),\"equilibrios\":%(Api.listaEq(Bif.selanoEq(mu)))}"
  }
  static transcritica(mu) {
    return "{\"mu\":%(Fmt.n6(mu)),\"equilibrios\":%(Api.listaEq(Bif.transEq(mu))),\"derivadas\":[%(Fmt.n6(Bif.transDeriv(mu, 0))),%(Fmt.n6(Bif.transDeriv(mu, mu)))]}"
  }
  static forquilha(mu) {
    return "{\"mu\":%(Fmt.n6(mu)),\"equilibrios\":%(Api.listaEq(Bif.forquilhaEq(mu)))}"
  }
  static hopf(mu) {
    var sim = Bif.hopfSim(mu, 0.1, 0, 60)
    return "{\"mu\":%(Fmt.n6(mu)),\"raio_ciclo\":%(Fmt.n6(Bif.hopfRaio(mu))),\"periodo\":%(Fmt.n6(2 * Num.pi)),\"raio_simulado\":%(Fmt.n6(sim[2]))}"
  }
  static logistico(r) {
    var fixo = "null"
    if (r > 1) fixo = Fmt.n6(Bif.logiFixo(r))
    return "{\"r\":%(Fmt.n6(r)),\"ponto_fixo\":%(fixo),\"multiplicador\":%(Fmt.n6(Bif.logiMult(r))),\"periodo\":%(Bif.periodo(r)),\"lyapunov\":%(Fmt.n6(Bif.lyapunov(r)))}"
  }
  static cascata() {
    var s = Bif.cascata
    var partes = []
    for (x in s) partes.add(Fmt.n6(x))
    var ests = []
    for (n in 1..3) ests.add(Fmt.n6((s[n] - s[n - 1]) / (s[n + 1] - s[n])))
    var rinf = s[4] + (s[4] - s[3]) / (Bif.deltaConhecido - 1)
    return "{\"superestaveis\":[%(partes.join(","))],\"estimativas_delta\":[%(ests.join(","))],\"delta\":%(Fmt.n6(Bif.deltaConhecido)),\"r_inf\":%(Fmt.n6(rinf))}"
  }
}

// ---------- testes internos ----------
class T {
  construct new() {
    _total = 0
    _ok = 0
  }
  total { _total }
  ok { _ok }
  check(c) {
    _total = _total + 1
    if (c) {
      _ok = _ok + 1
    } else {
      System.print("  FALHOU: verificação %(_total)")
    }
  }
  perto(a, b, tol) {
    check((a - b).abs < tol)
  }
  contem(texto, trecho) {
    check(texto.contains(trecho))
  }
}

class Testes {
  static rodar() {
    var t = T.new()
    // formatação
    t.check(Fmt.n6(0.5) == "0.500000")
    t.check(Fmt.n6(-1.41421356) == "-1.414214")
    t.check(Fmt.n6(3) == "3.000000")
    t.check(Fmt.n2(0.125) == "0.13")
    t.check(Fmt.n6(-0.0000001) == "0.000000")
    t.check(Fmt.n1(2.8) == "2.8")
    // sela-nó
    t.check(Bif.selanoEq(-0.25).count == 0)
    t.check(Bif.selanoEq(0).count == 1)
    t.perto(Bif.selanoEq(0.25)[1], 0.5, 0.000000001)
    t.perto(Bif.selanoEq(2)[1], 1.414214, 0.000001)
    t.perto(Bif.selanoEq(0.25)[0], -0.5, 0.000000001)
    t.check(Bif.selanoDeriv(0.5) < 0)
    t.check(Bif.selanoDeriv(-0.5) > 0)
    t.perto(Bif.fluxo(Fn.new { |x| 0.25 - x * x }, 0, 20), 0.5, 0.000001)
    // transcrítica
    t.check(Bif.transEq(0.5).count == 2)
    t.perto(Bif.transEq(0.5)[1], 0.5, 0.000000001)
    t.check(Bif.transDeriv(0.5, 0) > 0)
    t.check(Bif.transDeriv(0.5, 0.5) < 0)
    t.check(Bif.transDeriv(-0.5, 0) < 0)
    t.check(Bif.transDeriv(-0.5, -0.5) > 0)
    t.perto(Bif.fluxo(Fn.new { |x| 0.5 * x - x * x }, 0.1, 30), 0.5, 0.00001)
    // forquilha
    t.check(Bif.forquilhaEq(-0.25).count == 1)
    t.check(Bif.forquilhaEq(0.25).count == 3)
    t.perto(Bif.forquilhaEq(0.25)[2], 0.5, 0.000000001)
    t.perto(Bif.forquilhaEq(1)[2], 1, 0.000000001)
    t.check(Bif.forquilhaDeriv(0.25, 0) > 0)
    t.check(Bif.forquilhaDeriv(0.25, 0.5) < 0)
    t.check(Bif.forquilhaDeriv(-0.25, 0) < 0)
    t.perto(Bif.fluxo(Fn.new { |x| 0.25 * x - x * x * x }, 0.1, 40), 0.5, 0.00001)
    t.perto(Bif.fluxo(Fn.new { |x| 0.25 * x - x * x * x }, -0.1, 40), -0.5, 0.00001)
    t.perto(Bif.subcriticaEq(-0.25)[2], 0.5, 0.000000001)
    t.check(Bif.subcriticaEq(0.25).count == 1)
    // Hopf
    t.perto(Bif.hopfRaio(0.25), 0.5, 0.000000001)
    t.perto(Bif.hopfRaio(1), 1, 0.000000001)
    t.perto(Bif.hopfRaio(-0.25), 0, 0.000000001)
    t.perto(2 * Num.pi, 6.283185, 0.000001)
    t.perto(Bif.hopfSim(0.25, 0.1, 0, 60)[2], 0.5, 0.0001)
    t.perto(Bif.hopfSim(1, 0.1, 0, 60)[2], 1, 0.0001)
    t.check(Bif.hopfSim(-0.25, 1, 0, 20)[2] < 0.01)
    // mapa logístico
    t.perto(Bif.logiFixo(2.5), 0.6, 0.000000001)
    t.perto(Bif.logiFixo(4), 0.75, 0.000000001)
    t.perto(Bif.logiMult(2.5), -0.5, 0.000000001)
    t.perto(Bif.logiMult(3), -1, 0.000000001)
    t.perto(Bif.r1, 3, 0.000000001)
    t.perto(Bif.r2, 3.449490, 0.000001)
    t.perto(Bif.rJanela3, 3.828427, 0.000001)
    t.perto(Bif.logiPeriodo2(3.2)[0], 0.513045, 0.000001)
    t.perto(Bif.logiPeriodo2(3.2)[1], 0.799455, 0.000001)
    t.perto(Bif.logi(3.2, Bif.logiPeriodo2(3.2)[0]), Bif.logiPeriodo2(3.2)[1], 0.000000001)
    t.check(Bif.periodo(2.5) == 1)
    t.check(Bif.periodo(3.2) == 2)
    t.check(Bif.periodo(3.5) == 4)
    t.check(Bif.periodo(3.83) == 3)
    t.check(Bif.periodo(3.9) == 0)
    t.perto(Bif.lyapunov(4), 0.693147, 0.01)
    t.check(Bif.lyapunov(3.2) < 0)
    t.check(Bif.lyapunov(3.9) > 0)
    t.perto(Bif.orbita(2.5, 0.5, 500, 1)[0], 0.6, 0.000001)
    // cascata e Feigenbaum
    var s = Bif.cascata
    t.perto(s[0], 2, 0.000001)
    t.perto(s[1], 3.236068, 0.000001)
    t.perto(s[1], 1 + 5.sqrt, 0.000001)
    t.perto(s[2], 3.498562, 0.000001)
    t.perto(s[3], 3.554641, 0.000001)
    t.perto(s[4], 3.566667, 0.000001)
    t.check(s[0] < s[1] && s[1] < s[2] && s[2] < s[3] && s[3] < s[4])
    t.perto((s[1] - s[0]) / (s[2] - s[1]), 4.708943, 0.0001)
    t.perto((s[2] - s[1]) / (s[3] - s[2]), 4.680771, 0.0001)
    t.perto((s[3] - s[2]) / (s[4] - s[3]), 4.662960, 0.0001)
    t.perto(s[4] + (s[4] - s[3]) / (Bif.deltaConhecido - 1), 3.569945, 0.00001)
    t.perto(Bif.critico(s[2], 4), 0, 0.000001)
    // gráfico, página e API
    t.contem(Grafico.svg(), "Diagrama de bifurcação")
    t.contem(Grafico.svg(), "r_inf = 3,570")
    t.contem(Pagina.html(), "CARTA FLUVIAL")
    t.contem(Pagina.html(), "Onde o rio se divide")
    t.contem(Api.resumo(), "\"linguagem\":\"Wren\"")
    t.contem(Api.selano(0.25), "0.500000")
    t.contem(Api.forquilha(0.25), "-0.500000")
    t.contem(Api.hopf(0.25), "\"raio_ciclo\":0.500000")
    t.contem(Api.logistico(3.2), "\"periodo\":2")
    t.contem(Api.cascata(), "3.566667")
    System.print("Testes internos (Wren): %(t.ok)/%(t.total) passaram")
    return t.ok == t.total
  }
}

// ---------- entrada ----------
var args = Process.arguments
var comando = args.count > 0 ? args[0] : "ajuda"

class Entrada {
  static param(args, padrao) {
    if (args.count < 2) return padrao
    return Num.fromString(args[1])
  }
  static muValido(mu) {
    return mu != null && mu >= -2 && mu <= 2
  }
  static erroMu() {
    System.print("Erro: mu deve ser um número entre -2 e 2.")
  }
}

if (comando == "--version" || comando == "versao") {
  System.print("ARA 394 1.0.0")
} else if (comando == "demo") {
  Mostra.demo()
} else if (comando == "selano") {
  var mu = Entrada.param(args, 0.25)
  if (Entrada.muValido(mu)) Mostra.selano(mu) else Entrada.erroMu()
} else if (comando == "transcritica") {
  var mu = Entrada.param(args, 0.5)
  if (Entrada.muValido(mu)) Mostra.transcritica(mu) else Entrada.erroMu()
} else if (comando == "forquilha") {
  var mu = Entrada.param(args, 0.25)
  if (Entrada.muValido(mu)) Mostra.forquilha(mu) else Entrada.erroMu()
} else if (comando == "hopf") {
  var mu = Entrada.param(args, 0.25)
  if (Entrada.muValido(mu)) Mostra.hopf(mu) else Entrada.erroMu()
} else if (comando == "logistico") {
  var r = Entrada.param(args, 3.2)
  if (r != null && r >= 0 && r <= 4) {
    Mostra.logistico(r)
  } else {
    System.print("Erro: r deve ser um número entre 0 e 4.")
  }
} else if (comando == "cascata") {
  Mostra.cascata()
} else if (comando == "grafico") {
  System.write(Grafico.svg())
} else if (comando == "pagina") {
  System.write(Pagina.html())
} else if (comando == "api") {
  var rota = args.count > 1 ? args[1] : "resumo"
  var p = args.count > 2 ? Num.fromString(args[2]) : null
  if (rota == "resumo") {
    System.print(Api.resumo())
  } else if (rota == "cascata") {
    System.print(Api.cascata())
  } else if (rota == "selano" || rota == "transcritica" ||
             rota == "forquilha" || rota == "hopf") {
    var mu = p == null ? 0.25 : p
    if (!Entrada.muValido(mu)) {
      System.print("{\"erro\":\"mu deve ser um número entre -2 e 2\"}")
    } else if (rota == "selano") {
      System.print(Api.selano(mu))
    } else if (rota == "transcritica") {
      System.print(Api.transcritica(mu))
    } else if (rota == "forquilha") {
      System.print(Api.forquilha(mu))
    } else {
      System.print(Api.hopf(mu))
    }
  } else if (rota == "logistico") {
    var r = p == null ? 3.2 : p
    if (r < 0 || r > 4) {
      System.print("{\"erro\":\"r deve ser um número entre 0 e 4\"}")
    } else {
      System.print(Api.logistico(r))
    }
  } else {
    System.print("{\"erro\":\"rota desconhecida\"}")
  }
} else if (comando == "testes") {
  Testes.rodar()
} else if (comando == "ajuda" || comando == "--help" || comando == "-h") {
  Mostra.ajuda()
} else {
  System.print("Comando desconhecido: %(comando)")
  Mostra.ajuda()
}
