#!/bin/bash
# Set up the user environment on macOS (Homebrew) or Debian/Ubuntu (apt).
# Usage: ./install.sh [--help] [STEP...]
set -euo pipefail

REPO_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
export REPO_DIR

# shellcheck source=lib/common.sh
. "$REPO_DIR/lib/common.sh"

case "$(uname -s)" in
Darwin)
	FLAVOR=macos
	;;
Linux)
	have apt-get || die "apt-get not found. The Linux flavor supports only Debian and Ubuntu."
	FLAVOR=linux
	;;
*)
	die "Unsupported OS: $(uname -s)"
	;;
esac

# Each flavor sets STEPS and defines one step_NAME function per step.
# shellcheck source=/dev/null
. "$REPO_DIR/$FLAVOR/setup.sh"
# shellcheck source=claude/setup.sh
. "$REPO_DIR/claude/setup.sh"
STEPS="$STEPS claude"

usage() {
	printf 'Usage: %s [--help] [STEP...]\n\n' "$0"
	printf 'Flavor: %s\n' "$FLAVOR"
	printf 'Steps, in run order:\n'
	for s in $STEPS; do
		printf '  %s\n' "$s"
	done
	printf '\nWith no STEP, run all steps.\n'
}

is_step() {
	local s
	for s in $STEPS; do
		[ "$s" = "$1" ] && return 0
	done
	return 1
}

selected=""
for arg in "$@"; do
	case "$arg" in
	-h | --help)
		usage
		exit 0
		;;
	*)
		is_step "$arg" || die "Unknown step: $arg. Run $0 --help to list the steps."
		selected="$selected $arg"
		;;
	esac
done
[ -n "$selected" ] || selected=$STEPS

for s in $selected; do
	info "Step: $s"
	"step_$s"
done
info "Done."
