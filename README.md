# env

My personal dotfiles and the setup scripts that I use often on a new machine.
One script sets up macOS or Debian/Ubuntu, including my Claude Code setup.

## Usage

```sh
git clone https://github.com/tjjh89017/env.git
cd env
./install.sh            # run all steps for this OS
./install.sh vim tmux   # run only these steps
./install.sh --help     # list the steps
```

The script can run again. Before it replaces an existing file that is
different, it saves a backup as `FILE.bak.YYYYMMDD-HHMMSS`.

## Flavors

| | macOS | Linux (Debian, Ubuntu) |
| --- | --- | --- |
| Packages | Homebrew (`macos/brew.list`) | apt (`linux/apt.list`) |
| Shell | fish with powerline-go | bash |
| Vim, tmux | with powerline | without powerline |
| Font | Meslo LG S for Powerline | none |
| Claude Code | yes | yes |

## Layout

```
install.sh     entry point, detects the OS
lib/           shared helpers
macos/         macOS steps and config files
linux/         Linux steps and config files
claude/        CLAUDE.md, settings.json, plugins.list
```

## Manual steps

- macOS: make fish the login shell. The `fish` step prints the commands.
- macOS: import the iTerm2 profile. In iTerm2, open Settings > Profiles >
  Other Actions... > Import JSON Profiles..., and select
  `macos/iterm_profile.json`. Run the `fonts` step first.
- `gh auth login`. The shell config gives the token to the Claude Code
  github plugin.
- Start `claude` once and log in.
