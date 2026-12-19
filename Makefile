# Destination for darwin/copy
NIXADDR ?=
NIXUSER ?= danielx
# Use an explicit NIXNAME or the destination's short name, never the source's.
COPY_NAME := $(if $(NIXNAME),$(NIXNAME),$(firstword $(subst ., ,$(NIXADDR))))

# Get the path to this Makefile and directory
MAKEFILE_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

DARWIN_HOSTS := macbook-pro mac-studio mac-mini
HOME_HOSTS := hill sand
UNAME := $(shell uname -s)

# Use the Bonjour name on macOS, even when DNS changes the hostname.
ifeq ($(UNAME),Darwin)
LOCALHOSTNAME := $(shell scutil --get LocalHostName 2>/dev/null || hostname -s)
else
LOCALHOSTNAME := $(shell hostname -s 2>/dev/null || uname -n)
endif
HOST_SHORT := $(shell printf '%s\n' "$(LOCALHOSTNAME)" | cut -d. -f1 | tr '[:upper:]' '[:lower:]')

PLATFORM :=
ifeq ($(UNAME),Darwin)
# This MacBook advertises itself as Daniels-MacBook-Pro.
NIXNAME ?= $(patsubst %-macbook-pro,macbook-pro,$(HOST_SHORT))
ifneq ($(filter $(DARWIN_HOSTS),$(NIXNAME)),)
PLATFORM := darwin
endif
else ifeq ($(UNAME),Linux)
# WSL can inherit the Windows computer name, even inside a NixOS distro.
ifneq ($(strip $(WSL_DISTRO_NAME) $(WSL_INTEROP) $(shell uname -r | grep -i microsoft)),)
NIXNAME ?= wsl
endif
NIXNAME ?= $(HOST_SHORT)
ifneq ($(filter $(HOME_HOSTS),$(NIXNAME)),)
PLATFORM := home
else ifeq ($(NIXNAME),wsl)
PLATFORM := nixos
endif
endif

.DEFAULT_GOAL := switch
.PHONY: switch apply test build cache
apply: switch

ifeq ($(PLATFORM),darwin)
build:
	nix build ".#darwinConfigurations.$(NIXNAME).system"

# nix-darwin calls its pre-activation checks "check".
switch test: build
	sudo ./result/sw/bin/darwin-rebuild $(if $(filter test,$@),check,switch) --flake "$(CURDIR)#$(NIXNAME)"

else ifeq ($(PLATFORM),nixos)
build:
	nix build ".#nixosConfigurations.$(NIXNAME).config.system.build.toplevel"

switch test:
	sudo nixos-rebuild $@ --flake ".#$(NIXNAME)"

else ifeq ($(PLATFORM),home)
build:
	nix --extra-experimental-features 'nix-command flakes' build --accept-flake-config ".#homeConfigurations.$(NIXNAME).activationPackage"

switch: build
	# Oh My Posh resolves the theme path when activation generates the hook.
	./result/home-path/bin/chezmoi apply "$$HOME/.config/omp.json"
	./result/activate
	./result/home-path/bin/chezmoi apply

test: build
	DRY_RUN=1 ./result/activate
	./result/home-path/bin/chezmoi apply --dry-run

else
switch test build cache:
	$(error Unsupported host '$(LOCALHOSTNAME)' ($(UNAME), NIXNAME=$(NIXNAME)). Set NIXNAME to a configured host for this OS)
endif

ifeq ($(PLATFORM),nixos)
cache:
	@echo "Use make switch to update NixOS caches."
	nix config show substituters
else ifneq ($(filter darwin home,$(PLATFORM)),)
cache:
	cache_file="$$(nix eval --raw --file lib/caches.nix file)" && \
		sudo /bin/sh scripts/install-cache.sh "$$cache_file"
ifeq ($(PLATFORM),darwin)
	sudo launchctl kickstart -k system/systems.determinate.nix-daemon
else
	sudo systemctl restart nix-daemon.service
endif
endif

.PHONY: check
check:
	nix eval --raw '.#homeConfigurations.hill.activationPackage.drvPath' >/dev/null
	nix eval --raw '.#homeConfigurations.sand.activationPackage.drvPath' >/dev/null
	nix flake check --all-systems --no-build
	nix eval --raw '.#nixosConfigurations.wsl.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#nixosConfigurations.wsl.config.system.build.tarballBuilder.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.macbook-pro.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.mac-studio.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.mac-mini.config.system.build.toplevel.drvPath' >/dev/null

# Build a Darwin configuration here and copy its closure to another Mac.
# This is how we bootstrap a new Mac: nix-rosetta-builder needs an existing
# Linux builder to build its own image, which a fresh Mac doesn't have. The
# remote user must be in trusted-users on the destination.
.PHONY: darwin/copy
darwin/copy:
	$(if $(NIXADDR),,$(error Set NIXADDR to the destination Mac))
	$(if $(filter $(DARWIN_HOSTS),$(COPY_NAME)),,$(error Set NIXNAME to the destination configuration: $(DARWIN_HOSTS)))
	nix build ".#darwinConfigurations.$(COPY_NAME).system"
	nix copy -s --no-check-sigs --to "ssh-ng://$(NIXUSER)@$(NIXADDR)?remote-program=/nix/var/nix/profiles/default/bin/nix-daemon" ./result

# Backup secrets so that we can transer them to new machines via
# sneakernet or other means.
.PHONY: secrets/backup
secrets/backup:
	tar -czvf $(MAKEFILE_DIR)/backup.tar.gz \
		-C $(HOME) \
		--exclude='.gnupg/.#*' \
		--exclude='.gnupg/S.*' \
		--exclude='.gnupg/*.conf' \
		--exclude='.ssh/environment' \
		.ssh/ \
		.gnupg

.PHONY: secrets/restore
secrets/restore:
	if [ ! -f $(MAKEFILE_DIR)/backup.tar.gz ]; then \
		echo "Error: backup.tar.gz not found in $(MAKEFILE_DIR)"; \
		exit 1; \
	fi
	echo "Restoring SSH keys and GPG keyring from backup..."
	mkdir -p $(HOME)/.ssh $(HOME)/.gnupg
	tar -xzvf $(MAKEFILE_DIR)/backup.tar.gz -C $(HOME)
	chmod 700 $(HOME)/.ssh $(HOME)/.gnupg
	chmod 600 $(HOME)/.ssh/* || true
	chmod 700 $(HOME)/.gnupg/* || true

# The installer runs nixos-install locally and writes nixos.wsl.
.PHONY: wsl
wsl:
	@test "$(UNAME)-$$(uname -m)" = Linux-x86_64 || { echo "Run make wsl on x86-64 Linux." >&2; exit 1; }
	nix build ".#nixosConfigurations.wsl.config.system.build.tarballBuilder"
	sudo ./result/bin/nixos-wsl-tarball-builder
