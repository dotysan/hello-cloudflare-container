#! /usr/bin/env -S make -f

PYVER := 3.14
VB = .venv/bin
HERE := $(notdir $(CURDIR))
UV_BIN := $(shell command -v uv 2>/dev/null)
GH_WHOAMI := $(shell gh auth status |awk '/Logged in to/{print$$7}')

export CREATE_CLOUDFLARE_TELEMETRY_DISABLED=1
# or npm create cloudflare telemetry disable

# $(HERE) is a temporary subdir with same name as cwd
Dockerfile: $(VB)/pnpm | uv unlock-keyring
	@uv run pnpm create cloudflare@latest $(HERE) \
		--template=cloudflare/templates/containers-template \
		--agents --git --no-deploy && \
	mv $(HERE)/* $(HERE)/.git* $(HERE)/.vscode ./ && \
	rmdir $(HERE) && \
	git add Makefile && \
	git commit -m 'Add this bootstrap Makefile'
	gh repo create $(HERE) --description=$(HERE) --public --source=. --push

$(VB)/pnpm: $(VB)/npm |uv
	@uv run npm install --global pnpm

$(VB)/npm: $(VB)/nodeenv |uv
	@uv run nodeenv --python-virtualenv --node=lts && \
	touch -r $(VB)/activate.csh $(VB)/activate && \
	uv run npm install --global npm

$(VB)/nodeenv: $(VB)/activate |uv
	@uv pip install nodeenv

$(VB)/activate: |uv
	@uv venv --managed-python --python=$(PYVER)

.PHONY: unlock-keyring
unlock-keyring:
	@key=$$(git config user.signingkey); \
	[ "$$key" ] && gpg --sign --local-user "$$key" </dev/null >/dev/null

.PHONY: uv
uv:
ifeq ($(UV_BIN),)
	curl --location https://gist.github.com/dotysan/fdbfc77b924a08ceab7197d010280dac/raw/uv-install.sh |bash
else
	@uv self update
endif

.PHONY: clean
clean:
	rm --recursive --force node_modules .venv
