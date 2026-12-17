# macOS flavor: Homebrew, fish and powerline. Sourced by install.sh.
# Must run on bash 3.2 and BSD tools.

# shellcheck disable=SC2034 # install.sh reads STEPS.
STEPS="homebrew packages fonts fish vim tmux dsstore"
MACOS_DIR="$REPO_DIR/macos"

# Pinned commit of https://github.com/powerline/fonts
POWERLINE_FONTS_REV=a029626780dd4af32f15a3e708a5b00528c22f1d
# Meslo LG S has the line gap nearest to Menlo, the Apple monospace font.
POWERLINE_FONT_DIR="Meslo Slashed"
POWERLINE_FONT_FILES="Regular Bold Italic Bold_Italic"

load_brew_env() {
	local prefix
	for prefix in /opt/homebrew /usr/local; do
		if [ -x "$prefix/bin/brew" ]; then
			eval "$("$prefix/bin/brew" shellenv)"
			return 0
		fi
	done
	return 1
}

step_homebrew() {
	if load_brew_env; then
		info "Homebrew is installed"
		return 0
	fi
	info "Installing Homebrew"
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
	load_brew_env || die "brew not found after the Homebrew install"
}

step_packages() {
	load_brew_env || die "Homebrew is missing. Run: $0 homebrew"
	# Word splitting is intended: one formula per word.
	# shellcheck disable=SC2046
	brew install $(read_list "$MACOS_DIR/brew.list")
}

step_fonts() {
	local dest="$HOME/Library/Fonts" style name url
	mkdir -p "$dest"
	for style in $POWERLINE_FONT_FILES; do
		name="Meslo LG S $(printf '%s' "$style" | tr '_' ' ') for Powerline.ttf"
		if [ -f "$dest/$name" ]; then
			info "$name is installed"
			continue
		fi
		url="https://raw.githubusercontent.com/powerline/fonts/$POWERLINE_FONTS_REV/$POWERLINE_FONT_DIR/$name"
		url=$(printf '%s' "$url" | sed 's/ /%20/g')
		if curl -fsSL -o "$dest/$name.tmp" "$url"; then
			mv "$dest/$name.tmp" "$dest/$name"
			info "Installed $dest/$name"
		else
			rm -f "$dest/$name.tmp"
			warn "Could not download $name"
		fi
	done
}

step_fish() {
	install_file "$MACOS_DIR/config.fish" "$HOME/.config/fish/config.fish"
	local fish_path
	fish_path=$(command -v fish || true)
	if [ -n "$fish_path" ] && [ "${SHELL:-}" != "$fish_path" ]; then
		info "To make fish the login shell, run:"
		printf '  grep -qx %s /etc/shells || echo %s | sudo tee -a /etc/shells\n' "$fish_path" "$fish_path"
		printf '  chsh -s %s\n' "$fish_path"
	fi
}

step_vim() {
	install_file "$MACOS_DIR/vimrc" "$HOME/.vimrc"
	install_vundle_plugins
}

step_tmux() {
	install_file "$MACOS_DIR/tmux.conf" "$HOME/.config/tmux/tmux.conf"
}

step_dsstore() {
	defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
	defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
}
