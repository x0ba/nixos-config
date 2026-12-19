# Destination for darwin/copy
NIXADDR ?= unset
NIXUSER ?= danielx

# Get the path to this Makefile and directory
MAKEFILE_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

# We need to do some OS switching below.
UNAME := $(shell uname)

# The name of the system configuration in the flake.
ifeq ($(UNAME),Darwin)
LOCALHOSTNAME := $(shell scutil --get LocalHostName 2>/dev/null)
ifeq ($(LOCALHOSTNAME),mac-studio)
NIXNAME ?= mac-studio
else ifeq ($(LOCALHOSTNAME),mac-mini)
NIXNAME ?= mac-mini
else
NIXNAME ?= macbook-pro
endif
else
NIXNAME ?= wsl
endif

.PHONY: switch
switch:
ifeq ($(UNAME), Darwin)
	nix build ".#darwinConfigurations.${NIXNAME}.system"
	sudo ./result/sw/bin/darwin-rebuild switch --flake "$$(pwd)#${NIXNAME}"
else
	sudo nixos-rebuild switch --flake ".#${NIXNAME}"
endif

.PHONY: test
test:
ifeq ($(UNAME), Darwin)
	nix build ".#darwinConfigurations.${NIXNAME}.system"
	sudo ./result/sw/bin/darwin-rebuild test --flake "$$(pwd)#${NIXNAME}"
else
	sudo nixos-rebuild test --flake ".#$(NIXNAME)"
endif

.PHONY: cache
cache:
	cache_file="$$(nix eval --raw --file lib/caches.nix file)" && \
		sudo /bin/sh scripts/install-cache.sh "$$cache_file"
ifeq ($(UNAME),Darwin)
	sudo launchctl kickstart -k system/systems.determinate.nix-daemon
else
	sudo systemctl restart nix-daemon.service
endif

.PHONY: apply
apply:
	nix --extra-experimental-features 'nix-command flakes' build --accept-flake-config ".#homeConfigurations.$$(hostname -s).activationPackage"
	# Oh My Posh resolves the theme path when activation generates the hook.
	./result/home-path/bin/chezmoi apply "$$HOME/.config/omp.json"
	./result/activate
	./result/home-path/bin/chezmoi apply

.PHONY: check
check:
	nix eval --raw '.#homeConfigurations.hill.activationPackage.drvPath' >/dev/null
	nix eval --raw '.#homeConfigurations.sand.activationPackage.drvPath' >/dev/null
	nix flake check --all-systems --no-build
	nix eval --raw '.#nixosConfigurations.wsl.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.macbook-pro.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.mac-studio.config.system.build.toplevel.drvPath' >/dev/null
	nix eval --raw '.#darwinConfigurations.mac-mini.config.system.build.toplevel.drvPath' >/dev/null

# Build a Darwin configuration here and copy its closure to another Mac.
# This is how we bootstrap a new Mac: nix-rosetta-builder needs an existing
# Linux builder to build its own image, which a fresh Mac doesn't have. The
# remote user must be in trusted-users on the destination.
.PHONY: darwin/copy
darwin/copy:
	nix build ".#darwinConfigurations.$(NIXNAME).system"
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

# Build a WSL installer
.PHONY: wsl
wsl:
	 nix build ".#nixosConfigurations.wsl.config.system.build.installer"
