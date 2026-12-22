.DEFAULT_GOAL := help

STOW       ?= stow
TARGET     ?= $(HOME)
STOW_FLAGS ?=

BASE_PKGS := zsh tmux neovim git starship mise btop
GUI_PKGS  := ghostty qutebrowser rex doom
ALL_PKGS  := $(BASE_PKGS) $(GUI_PKGS)

BASE_SUBMODULES := \
	zsh/.zsh_plugins/zsh-vi-mode \
	tmux/.config/tmux/plugins/tpm \
	tmux/.config/tmux/plugins/tmux-sensible \
	starship/rose-pine \
	starship/marathon \
	git/.config/git/themes/rose-pine \
	btop/.config/btop/themes/rose-pine

GUI_SUBMODULES := \
	ghostty/.config/ghostty/shaders \
	ghostty/.config/ghostty/cursor_shaders

.PHONY: help check-stow \
	headless desktop install \
	remove remove-headless remove-gui remove-pkg deinit-gui

help:
	@echo "Felix's Dotfiles Management (target: $(TARGET))"
	@echo ""
	@echo "Install / Restow:"
	@echo "  make headless              Init CLI submodules & stow CLI packages"
	@echo "  make desktop               Init all submodules & stow CLI + GUI packages"
	@echo "  make install PKG=\"...\"     Stow specific package(s), e.g. PKG=\"git btop\""
	@echo ""
	@echo "Remove / Unstow:"
	@echo "  make remove                Unstow all packages (CLI + GUI)"
	@echo "  make remove-headless       Unstow CLI packages only"
	@echo "  make remove-gui            Unstow GUI packages only"
	@echo "  make remove-pkg PKG=\"...\"  Unstow specific package(s), e.g. PKG=\"rex\""
	@echo "  make deinit-gui            Unstow GUI packages & deinit GUI submodules"
	@echo ""
	@echo "Tips:"
	@echo "  Add STOW_FLAGS=-nv to preview without making changes, e.g.:"
	@echo "    make headless STOW_FLAGS=-nv"
	@echo ""
	@echo "Packages:"
	@echo "  BASE: $(BASE_PKGS)"
	@echo "  GUI:  $(GUI_PKGS)"

check-stow:
	@command -v $(STOW) >/dev/null 2>&1 || { echo "Error: '$(STOW)' not found. Please install GNU Stow first."; exit 1; }

headless: check-stow
	git submodule update --init $(BASE_SUBMODULES)
	$(STOW) -d $(CURDIR) -t $(TARGET) -R $(STOW_FLAGS) $(BASE_PKGS)

desktop: headless
	git submodule update --init $(GUI_SUBMODULES)
	$(STOW) -d $(CURDIR) -t $(TARGET) -R $(STOW_FLAGS) $(GUI_PKGS)

install: check-stow
	@test -n "$(PKG)" || { echo "Usage: make install PKG=\"<pkg1> [pkg2 ...]\""; exit 1; }
	$(STOW) -d $(CURDIR) -t $(TARGET) -R $(STOW_FLAGS) $(PKG)

remove-headless: check-stow
	$(STOW) -d $(CURDIR) -t $(TARGET) -D $(STOW_FLAGS) $(BASE_PKGS)

remove-gui: check-stow
	$(STOW) -d $(CURDIR) -t $(TARGET) -D $(STOW_FLAGS) $(GUI_PKGS)

remove: check-stow
	$(STOW) -d $(CURDIR) -t $(TARGET) -D $(STOW_FLAGS) $(ALL_PKGS)

remove-pkg: check-stow
	@test -n "$(PKG)" || { echo "Usage: make remove-pkg PKG=\"<pkg1> [pkg2 ...]\""; exit 1; }
	$(STOW) -d $(CURDIR) -t $(TARGET) -D $(STOW_FLAGS) $(PKG)

deinit-gui: remove-gui
	git submodule deinit -f $(GUI_SUBMODULES)
