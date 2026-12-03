.PHONY: build watch lint test-pdf check clean

PDF_OUT := dist/linux-para-macos.pdf

build:
	@mkdir -p dist
	typst compile --root . main.typ $(PDF_OUT)

watch:
	@mkdir -p dist
	typst watch --root . main.typ $(PDF_OUT)

lint:
	shellcheck snippets/*.sh tests/*.sh
	shfmt -d -i 2 -ci snippets/*.sh tests/*.sh
	@for f in snippets/*.plist; do \
		if command -v plutil >/dev/null 2>&1; then plutil -lint "$$f"; else xmllint --noout "$$f"; fi; \
	done

test-pdf: build
	@./tests/check.sh

check:
	@chmod +x tests/check.sh snippets/bootstrap.sh
	@./tests/check.sh

clean:
	rm -rf dist/
