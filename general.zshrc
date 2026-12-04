# vi: filetype=zsh
# general.zshrc
#
# Maintained by Byungjin Park <posquit0.bj@gmail.com>
# https://www.posquit0.com/


# Preferred editor for local and remote sessions
for _editor in nvim vim vi; do
  if (( $+commands[$_editor] )); then
    export EDITOR=$_editor
    break
  fi
done
unset _editor

# Need to use gpg-agent with pinentry in macOS
export GPG_TTY=$(tty)
# Use TUI pinentry (via pinentry-executor) in remote SSH sessions
if [[ -n "$SSH_CONNECTION" || -n "$SSH_TTY" ]]; then
  export PINENTRY_USER_DATA="MODE=curses"
fi

# Use ~/.config directory
export XDG_CONFIG_HOME="$HOME/.config"


### Locale {{{
  # You may need to manually set your language environment
  export LANG="en_US.UTF-8"
  export LANGUAGE=
  export LC_CTYPE="en_US.UTF-8"
  export LC_NUMERIC="en_US.UTF-8"
  export LC_TIME="en_US.UTF-8"
  export LC_COLLATE="C"
  export LC_MONETARY="ko_KR.UTF-8"
  export LC_MESSAGES="POSIX"
  export LC_PAPER="ko_KR.UTF-8"
  export LC_NAME="ko_KR.UTF-8"
  export LC_ADDRESS="ko_KR.UTF-8"
  export LC_TELEPHONE="ko_KR.UTF-8"
  export LC_MEASUREMENT="ko_KR.UTF-8"
  export LC_IDENTIFICATION="ko_KR.UTF-8"
  export LC_ALL=
### }}}


### History {{{
  # Tell it where to save the history
  export HISTFILE=$HOME/.zsh_history
  # The number of lines from $HISTFILE to read at the start of an interactive session
  export HISTSIZE=100000
  # The number of lines of your history you want saved
  export SAVEHIST=100000

  # Ensure that commands are added to the history immediately
  setopt inc_append_history
  # Record the timestamp of each command in HISTFILE
  setopt extended_history
  # Skip duplicates while searching
  setopt hist_find_no_dups
  # Remove older duplicates when a command is re-entered
  setopt hist_ignore_all_dups
  # Do not write duplicates to the history file
  setopt hist_save_no_dups
  # Remove superfluous blanks before recording
  setopt hist_reduce_blanks
  # Do not record commands starting with a space
  setopt hist_ignore_space
### }}}


### Path {{{
  # Keep entries in $path (and the tied $PATH) unique; the first occurrence wins
  typeset -U path PATH
  export PATH

  # One-time PATH setup, inherited by child shells through PATH_LOADED.
  # Child shells inherit the results (including $GEM_USER_BIN) through the environment.
  if [ ! "$PATH_LOADED" = "true" ]; then
    # Extend $PATH with the system binary directories
    path=(/usr/local/bin /usr/local/sbin /usr/bin /usr/sbin $path)

    if (( $+commands[kiro-cli] )); then
      [[ -f "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh" ]] && builtin source "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh"
    fi
  fi

  ### Homebrew {{{
    # Login shells run macOS path_helper, so inherited PATH_LOADED does not
    # mean Homebrew's PATH order is intact. Keep the architecture-specific setup
    # before the higher-priority user, mise, and Gem paths below.
    if [[ "$PATH_LOADED" != "true" ]] || [[ -o login ]]; then
      if [[ $OSTYPE == darwin* && $CPUTYPE == arm64 ]]; then
        eval $(/opt/homebrew/bin/brew shellenv)
      elif [[ $OSTYPE == darwin* && $CPUTYPE == i386 ]]; then
        eval $(/usr/local/bin/brew shellenv)
      fi
    fi
  ### }}}

  if [ ! "$PATH_LOADED" = "true" ]; then
    if (( $+commands[kubectl] )); then
      path+=($HOME/.krew/bin)
    fi

    if (( $+commands[antigravity] )); then
      path+=($HOME/.antigravity/antigravity/bin)
    fi

    # Resolving the Ruby Gem user dir forks `ruby`; cache it so child shells can re-prepend it below without paying the cost again.
    if (( $+commands[ruby] )) && (( $+commands[gem] )); then
      export GEM_USER_BIN="$(ruby -r rubygems -e 'puts Gem.user_dir')/bin"
    fi

    export PATH_LOADED="true"
  fi

  # Extend $PATH with user's binary paths in home directory.
  # Re-assert high-priority entries on EVERY shell, not just the first one.
  # macOS runs `/usr/libexec/path_helper` from /etc/zprofile on every login
  # shell, which rebuilds an inherited $PATH by hoisting /etc/paths and
  # /etc/paths.d/* (e.g. /etc/paths.d/homebrew -> /opt/homebrew/bin) to the
  # front, pushing entries like ~/.local/bin behind Homebrew. Prepending these
  # again here restores their priority; `typeset -U path` keeps it idempotent
  # (an existing entry is just moved to the front, $PATH never grows).
  [ -d $HOME/.bin ] && path=($HOME/.bin $path)
  [ -d $HOME/bin ] && path=($HOME/bin $path)
  [ -d $HOME/.local/bin ] && path=($HOME/.local/bin $path)
  [ -d $HOME/scripts ] && path=($HOME/scripts $path)

  # Extend $PATH with mise shims so mise-managed tools are visible to non-interactive shells and to startup-time checks; `mise activate` swaps these for the real tool paths in interactive shells
  [ -d ${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims ] \
    && path=(${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims $path)

  [ -n "$GEM_USER_BIN" ] && path=($GEM_USER_BIN $path)

  # Rex CLI
  if (( ! $+commands[rex] )); then
    for _rex_bin in /Applications/Rex{," Beta"}.app/Contents/Helpers/"Rex Server.rex"/Contents/MacOS/rex; do
      if [[ -x "$_rex_bin" ]]; then
        path+=("${_rex_bin:h}")
        break
      fi
    done
    unset _rex_bin
  fi

  # Go PATH
  if (( $+commands[go] )); then
    export GOPATH=$HOME/go
    # `go install` drops binaries in $GOPATH/bin (unless $GOBIN overrides it)
    [ -d ${GOBIN:-$GOPATH/bin} ] && path+=(${GOBIN:-$GOPATH/bin})
  fi
### }}}


### SSH {{{
  if [[ "$(uname -s)" == "Darwin" ]]; then
    # The macOS allows us to store SSH keys in the keychain
    # Use `ssh-add -K /path/to/key` to store SSH keys into the macOS keychain
    # Load all SSH keys that have passphrases stored in the macOS keychain
    # ssh-add -A
  fi
  [ -d $HOME/.1password ] && export SSH_AUTH_SOCK=~/.1password/agent.sock
### }}}


### Misc {{{
  # Move to that directory, if a command is issued that can't be executed as a normal command and the command is the name of a directory.
  setopt auto_cd
  # Enable comments in interactive shell
  setopt interactive_comments

  if (( $+commands[aws-vault] )); then
    if [[ $OSTYPE == darwin* ]]; then
      export AWS_VAULT_BACKEND=keychain
      export AWS_VAULT_PROMPT=osascript
    elif (( $+commands[gopass] )); then
      export AWS_VAULT_BACKEND=pass
      export AWS_VAULT_PROMPT=osascript
      export AWS_VAULT_PASS_CMD=gopass
      export AWS_VAULT_PASS_PASSWORD_STORE_DIR=$HOME/.local/share/gopass/stores/root
      export AWS_VAULT_PASS_PREFIX=aws-vault/
    fi
  fi

  if (( $+commands[nvim] )); then
    export KUBE_EDITOR=nvim
  fi

  if (( $+commands[zoxide] )); then
    eval "$(zoxide init zsh)"
  fi

  if (( $+commands[cw] )); then
    eval "$(cw init zsh)"
  fi

  # Open $BROWSER URLs in a multiplexer pane (herdr, Rex, Herdr.app)
  if (( $+commands[mux-pane-browser] )); then
    if [[ -n $HERDR_PANE_ID || -n $REX_BLOCK ]] \
      || { [[ -n $HC_TERMINAL_ID ]] && pgrep -qx Herdr }; then
      export BROWSER=$commands[mux-pane-browser]
    fi
  fi
### }}}
