# Linux flavor for Debian and Ubuntu: apt and bash, no powerline.
# Sourced by install.sh.

# shellcheck disable=SC2034 # install.sh reads STEPS.
STEPS="packages gopls bash vim tmux"
LINUX_DIR="$REPO_DIR/linux"
BASHRC_EXTRA="$HOME/.config/env/bashrc"
# shellcheck disable=SC2016 # The line must expand at shell start, not here.
BASHRC_SOURCE_LINE='[ -f "$HOME/.config/env/bashrc" ] && . "$HOME/.config/env/bashrc"'

step_packages() {
	as_root apt-get update
	local pkg available="" skipped=""
	for pkg in $(read_list "$LINUX_DIR/apt.list"); do
		# A package with no candidate version shows "Candidate: (none)".
		case "$(apt-cache policy "$pkg" 2>/dev/null)" in
		*"Candidate: ("* | "") skipped="$skipped $pkg" ;;
		*) available="$available $pkg" ;;
		esac
	done
	if [ -n "$available" ]; then
		# Word splitting is intended: one package per word.
		# shellcheck disable=SC2086
		as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y $available
	fi
	if [ -n "$skipped" ]; then
		warn "Not available in this release, skipped:$skipped"
	fi
}

step_gopls() {
	if ! have go; then
		warn "go not found, gopls not installed"
		return 0
	fi
	if go install golang.org/x/tools/gopls@latest; then
		info "Installed gopls to $(go env GOPATH)/bin"
	else
		warn "gopls install failed"
	fi
}

step_bash() {
	install_file "$LINUX_DIR/bashrc" "$BASHRC_EXTRA"
	local rc="$HOME/.bashrc"
	if [ ! -e "$rc" ] && [ -f /etc/skel/.bashrc ]; then
		cp /etc/skel/.bashrc "$rc"
		info "Created $rc from /etc/skel"
	fi
	if grep -q '^#force_color_prompt=yes$' "$rc" 2>/dev/null; then
		cp -p "$rc" "$rc$(backup_suffix)"
		sed -i 's/^#force_color_prompt=yes$/force_color_prompt=yes/' "$rc"
		info "Enabled force_color_prompt in $rc"
	fi
	if grep -qxF "$BASHRC_SOURCE_LINE" "$rc" 2>/dev/null; then
		info "$rc already sources $BASHRC_EXTRA"
	else
		printf '\n%s\n' "$BASHRC_SOURCE_LINE" >>"$rc"
		info "Added the source line for $BASHRC_EXTRA to $rc"
	fi
}

step_vim() {
	install_file "$LINUX_DIR/vimrc" "$HOME/.vimrc"
	install_vundle_plugins
}

step_tmux() {
	install_file "$LINUX_DIR/tmux.conf" "$HOME/.tmux.conf"
}
