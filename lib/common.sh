# Shared helpers. Sourced by install.sh. Must run on bash 3.2 (macOS).

info() { printf '==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# Print the timestamp that names backup files. One value per run.
backup_suffix() {
	if [ -z "${BACKUP_STAMP:-}" ]; then
		BACKUP_STAMP=$(date +%Y%m%d-%H%M%S)
	fi
	printf '.bak.%s' "$BACKUP_STAMP"
}

# install_file SRC DEST
# Copy SRC to DEST. Do nothing when the content is equal.
# Keep a timestamped backup of a different DEST before it is replaced.
install_file() {
	local src=$1 dest=$2
	mkdir -p "$(dirname "$dest")"
	if [ -f "$dest" ] && cmp -s "$src" "$dest"; then
		info "$dest is up to date"
		return 0
	fi
	if [ -e "$dest" ]; then
		local bak
		bak="$dest$(backup_suffix)"
		cp -p "$dest" "$bak"
		info "Backed up $dest to $bak"
	fi
	cp "$src" "$dest"
	info "Installed $dest"
}

# read_list FILE
# Print the entries of a list file, one per line.
# Ignore blank lines, '#' comments and surrounding spaces.
read_list() {
	sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$' || true
}

# Run a command as root. Use sudo only when the user is not root.
as_root() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	else
		sudo "$@"
	fi
}

# Clone Vundle.vim if it is missing, then install the plugins of ~/.vimrc.
# Vim runs in silent Ex mode, so no terminal is needed.
install_vundle_plugins() {
	local vundle="$HOME/.vim/bundle/Vundle.vim"
	if [ -d "$vundle" ]; then
		info "Vundle.vim is installed"
	elif ! git clone https://github.com/VundleVim/Vundle.vim.git "$vundle"; then
		warn "Could not clone Vundle.vim"
		return 0
	fi
	if ! have vim; then
		warn "vim not found, Vim plugins not installed"
		return 0
	fi
	if vim -E -s -u "$HOME/.vimrc" +PluginInstall +qall </dev/null; then
		info "Installed the Vim plugins"
	else
		warn "PluginInstall failed"
	fi
}
