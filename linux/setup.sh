# Linux flavor for Debian and Ubuntu: apt and bash, no powerline.
# Sourced by install.sh.

# shellcheck disable=SC2034 # install.sh reads STEPS.
STEPS="packages gopls bash vim tmux"
LINUX_DIR="$REPO_DIR/linux"
BASHRC_EXTRA="$HOME/.config/env/bashrc"
# shellcheck disable=SC2016 # The line must expand at shell start, not here.
BASHRC_SOURCE_LINE='[ -f "$HOME/.config/env/bashrc" ] && . "$HOME/.config/env/bashrc"'

GH_KEYRING=/etc/apt/keyrings/githubcli-archive-keyring.gpg
GH_SOURCE=/etc/apt/sources.list.d/github-cli.list
K9S_RELEASE_URL=https://github.com/derailed/k9s/releases/latest/download

# Succeed when apt has an installable version of the package.
# A package with no candidate version shows "Candidate: (none)".
apt_has_candidate() {
	case "$(apt-cache policy "$1" 2>/dev/null)" in
	*"Candidate: ("* | "") return 1 ;;
	*) return 0 ;;
	esac
}

# A fresh system can lack curl and the CA certificates that HTTPS needs.
ensure_download_tools() {
	local missing=""
	have curl || missing="curl"
	dpkg -s ca-certificates >/dev/null 2>&1 || missing="$missing ca-certificates"
	if [ -n "$missing" ]; then
		# Word splitting is intended: one package per word.
		# shellcheck disable=SC2086
		as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y $missing
	fi
}

# Add the official GitHub CLI apt repo, so gh is current.
# On failure, leave no file behind. The distribution gh is the fallback.
add_gh_repo() {
	if grep -rqs 'cli\.github\.com' /etc/apt/sources.list /etc/apt/sources.list.d; then
		info "An apt source for cli.github.com exists"
		return 0
	fi
	local key
	key=$(mktemp)
	if ! curl -fsSL -o "$key" https://cli.github.com/packages/githubcli-archive-keyring.gpg; then
		rm -f "$key"
		warn "Could not download the GitHub CLI apt key, using the distribution gh"
		return 0
	fi
	as_root install -d -m 755 /etc/apt/keyrings
	as_root install -m 644 "$key" "$GH_KEYRING"
	rm -f "$key"
	printf 'deb [arch=%s signed-by=%s] https://cli.github.com/packages stable main\n' \
		"$(dpkg --print-architecture)" "$GH_KEYRING" | as_root tee "$GH_SOURCE" >/dev/null
	if as_root apt-get update; then
		info "Added the GitHub CLI apt source"
	else
		as_root rm -f "$GH_SOURCE" "$GH_KEYRING"
		as_root apt-get update || true
		warn "The GitHub CLI apt source failed, using the distribution gh"
	fi
}

# fetch_and_install_k9s_deb DIR ARCH
# Download the k9s .deb into DIR and check it against checksums.sha256.
# Install it only when the checksum matches.
fetch_and_install_k9s_deb() {
	local dir=$1 name="k9s_linux_$2.deb"
	if ! curl -fsSL -o "$dir/$name" "$K9S_RELEASE_URL/$name"; then
		warn "Could not download $name, k9s not installed"
		return 1
	fi
	if ! curl -fsSL -o "$dir/checksums.sha256" "$K9S_RELEASE_URL/checksums.sha256"; then
		warn "Could not download checksums.sha256, k9s not installed"
		return 1
	fi
	if ! (cd "$dir" && grep " $name\$" checksums.sha256 >"$name.sha256" && sha256sum -c "$name.sha256"); then
		warn "Checksum check of $name failed, k9s not installed"
		return 1
	fi
	as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$dir/$name"
}

# Install k9s from its GitHub release, for distributions that do not ship it.
install_k9s_deb() {
	local arch tmp status=0
	arch=$(dpkg --print-architecture)
	tmp=$(mktemp -d)
	# apt reads a local .deb as the _apt user, which needs access to the directory.
	chmod 755 "$tmp"
	fetch_and_install_k9s_deb "$tmp" "$arch" || status=1
	rm -rf "$tmp"
	return "$status"
}

step_packages() {
	as_root apt-get update
	ensure_download_tools
	add_gh_repo
	local pkg available="" skipped=""
	for pkg in $(read_list "$LINUX_DIR/apt.list"); do
		if apt_has_candidate "$pkg"; then
			available="$available $pkg"
		else
			skipped="$skipped $pkg"
		fi
	done
	if [ -n "$available" ]; then
		# Word splitting is intended: one package per word.
		# shellcheck disable=SC2086
		as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y $available
	fi
	case "$skipped " in
	*" k9s "*)
		if have k9s || install_k9s_deb; then
			skipped="$skipped "
			skipped=${skipped/ k9s / }
		fi
		;;
	esac
	skipped=${skipped% }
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
