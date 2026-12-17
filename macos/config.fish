set -x LANG en_US.UTF-8
set -x POWERLINE_PATH $HOME/.vim/bundle/powerline

# Homebrew: /opt/homebrew on Apple Silicon, /usr/local on Intel.
for brew in /opt/homebrew/bin/brew /usr/local/bin/brew
    if test -x $brew
        $brew shellenv | source
        break
    end
end

# Go tools and the native claude install
set -x GOPATH $HOME/go
fish_add_path $HOME/go/bin $HOME/.local/bin

# override python
#set PYTHON $(brew info python --json | jq -r .[0].name)
#set PYTHON_PATH $(brew --prefix)/opt/$PYTHON/libexec/bin
#fish_add_path -pP $PYTHON_PATH

if status is-interactive
    # The github plugin of Claude Code sends this token to the GitHub MCP server.
    # 'gh auth token' fails without a login and needs no network.
    if command -q gh; and set -l token (gh auth token 2>/dev/null)
        set -gx GITHUB_PERSONAL_ACCESS_TOKEN $token
    end
end

function fish_prompt
	eval powerline-go -error $status -jobs (count (jobs -p))
end

#function __fish_cancel_commandline
#	commandline ""
#	commandline -f repaint
#end
