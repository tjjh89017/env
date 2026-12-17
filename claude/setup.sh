# Claude Code setup, shared by both flavors. Sourced by install.sh.
# Must run on bash 3.2 and BSD tools.

CLAUDE_SRC="$REPO_DIR/claude"

# Merge two settings files and print the result.
# The repo value wins for the same key. Keys that only the machine has stay.
# permissions.allow, deny and ask become the union of both files: machine
# rules first, then the repo rules that the machine does not have.
# shellcheck disable=SC2016 # jq variables, not shell variables.
CLAUDE_SETTINGS_MERGE='
$machine[0] as $m | $repo[0] as $r
| ($m * $r)
| reduce ("allow", "deny", "ask") as $k (.;
    if ($m.permissions[$k] == null) and ($r.permissions[$k] == null) then .
    else .permissions[$k] = reduce ($r.permissions[$k] // [])[] as $x
        ($m.permissions[$k] // []; if any(.[]; . == $x) then . else . + [$x] end)
    end)
'

claude_settings() {
	local src="$CLAUDE_SRC/settings.json" dest="$HOME/.claude/settings.json"
	if [ ! -f "$dest" ]; then
		install_file "$src" "$dest"
		return 0
	fi
	if ! have jq; then
		warn "jq not found, $dest not merged"
		return 0
	fi
	local tmp
	tmp=$(mktemp)
	if ! jq -n --slurpfile machine "$dest" --slurpfile repo "$src" "$CLAUDE_SETTINGS_MERGE" >"$tmp"; then
		rm -f "$tmp"
		warn "Could not merge $dest"
		return 0
	fi
	if [ "$(jq -S . "$tmp")" = "$(jq -S . "$dest")" ]; then
		info "$dest is up to date"
	else
		install_file "$tmp" "$dest"
	fi
	rm -f "$tmp"
}

claude_plugins() {
	local kind value
	while read -r kind value; do
		case "$kind" in
		marketplace)
			claude plugin marketplace add "$value" </dev/null ||
				warn "Could not add marketplace $value"
			;;
		plugin)
			claude plugin install -s user "$value" </dev/null ||
				warn "Could not install plugin $value"
			;;
		*)
			warn "Unknown line in plugins.list: $kind $value"
			;;
		esac
	done <<EOF
$(read_list "$CLAUDE_SRC/plugins.list")
EOF
}

step_claude() {
	case ":$PATH:" in
	*":$HOME/.local/bin:"*) ;;
	*) PATH="$HOME/.local/bin:$PATH" ;;
	esac
	if have claude; then
		info "claude is installed: $(claude --version)"
	else
		info "Installing Claude Code"
		curl -fsSL https://claude.ai/install.sh | bash
		have claude || die "claude not found after the install"
	fi
	install_file "$CLAUDE_SRC/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
	claude_settings
	claude_plugins
}
