# Makefile do ARA 394 — Teoria da bifurcação em Wren.

.PHONY: build test demo grafico serve clean

build:
	./bin/ara394 --version

test:
	sh tests/testes.sh

demo:
	./bin/ara394 demo

grafico:
	./bin/ara394 grafico > assets/grafico.svg

serve:
	python3 src/web.py 3940

clean:
	rm -rf build
