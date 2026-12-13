#!/usr/bin/env python3
"""Despachante web mínimo do ARA 394.

O núcleo matemático é todo em Wren (src/ara394.wren); este arquivo
só escuta em 127.0.0.1:3940 e repassa as rotas para o executável,
porque o Wren CLI não expõe um servidor HTTP.
"""
import json
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

RAIZ = Path(__file__).resolve().parent.parent
BIN = RAIZ / "bin" / "ara394"
ROTAS_MU = {"selano", "transcritica", "forquilha", "hopf"}
ROTAS_API = ROTAS_MU | {"resumo", "logistico", "cascata"}


def rodar(*args):
    r = subprocess.run([str(BIN), *args], capture_output=True, text=True,
                       timeout=120)
    return r.stdout


def numero(texto):
    try:
        return float(texto)
    except ValueError:
        return None


class Manipulador(BaseHTTPRequestHandler):
    def responder(self, codigo, corpo, tipo="application/json; charset=utf-8"):
        dados = corpo.encode("utf-8")
        self.send_response(codigo)
        self.send_header("Content-Type", tipo)
        self.send_header("Content-Length", str(len(dados)))
        self.end_headers()
        self.wfile.write(dados)

    def do_GET(self):
        url = urlparse(self.path)
        if url.path == "/":
            self.responder(200, rodar("pagina"), "text/html; charset=utf-8")
            return
        if not url.path.startswith("/api/"):
            self.responder(404, json.dumps({"erro": "rota desconhecida"}))
            return
        rota = url.path[len("/api/"):]
        if rota not in ROTAS_API:
            self.responder(404, json.dumps({"erro": "rota desconhecida"}))
            return
        qs = parse_qs(url.query)
        if rota in ROTAS_MU:
            mu = numero(qs.get("mu", ["0.25"])[0])
            if mu is None or not (-2 <= mu <= 2):
                self.responder(400, json.dumps(
                    {"erro": "mu deve ser um número entre -2 e 2"}))
                return
            self.responder(200, rodar("api", rota, repr(mu)).strip())
        elif rota == "logistico":
            r = numero(qs.get("r", ["3.2"])[0])
            if r is None or not (0 <= r <= 4):
                self.responder(400, json.dumps(
                    {"erro": "r deve ser um número entre 0 e 4"}))
                return
            self.responder(200, rodar("api", rota, repr(r)).strip())
        else:
            self.responder(200, rodar("api", rota).strip())

    def do_POST(self):
        self.responder(405, json.dumps({"erro": "método não permitido"}))

    do_PUT = do_POST
    do_DELETE = do_POST

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    porta = int(sys.argv[1]) if len(sys.argv) > 1 else 3940
    HTTPServer(("127.0.0.1", porta), Manipulador).serve_forever()
