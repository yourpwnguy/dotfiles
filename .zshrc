alias fastfetch="~/.config/scripts/random_logo.sh"
fastfetch
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your oh-my-zsh installation.
#ZSH=/usr/share/oh-my-zsh/

# Path to powerlevel10k theme
#source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme

# List of plugins used
#plugins=( git sudo zsh-256color zsh-autosuggestions zsh-syntax-highlighting zoxide )
#source $ZSH/oh-my-zsh.sh

ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

if [ ! -d "$ZINIT_HOME" ]; then
  mkdir -p "$(dirname $ZINIT_HOME )"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

source "${ZINIT_HOME}/zinit.zsh"

zinit ice depth=1; zinit light romkatv/powerlevel10k

zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

zinit snippet OMZP::git
zinit snippet OMZP::sudo

autoload -Uz compinit && compinit
eval "$(register-python-argcomplete pipx)"
zinit cdreplay -q

ZSH_HIGHLIGHT_STYLES[path]='none'

# In case a command is not found, try to find the package that has it
function command_not_found_handler {
    local purple='\e[1;35m' bright='\e[0;1m' green='\e[1;32m' reset='\e[0m'
    printf 'zsh: command not found: %s\n' "$1"
    local entries=( ${(f)"$(/usr/bin/pacman -F --machinereadable -- "/usr/bin/$1")"} )
    if (( ${#entries[@]} )) ; then
        printf "${bright}$1${reset} may be found in the following packages:\n"
        local pkg
        for entry in "${entries[@]}" ; do
            local fields=( ${(0)entry} )
            if [[ "$pkg" != "${fields[2]}" ]] ; then
                printf "${purple}%s/${bright}%s ${green}%s${reset}\n" "${fields[1]}" "${fields[2]}" "${fields[3]}"
            fi
            printf '    /%s\n' "${fields[4]}"
            pkg="${fields[2]}"
        done
    fi
    return 127
}

# Detect the AUR wrapper
if pacman -Qi yay &>/dev/null ; then
   aurhelper="yay"
elif pacman -Qi paru &>/dev/null ; then
   aurhelper="paru"
fi

if [[ -n $DISPLAY ]]; then
    copy_line_to_x_clipboard() {
        echo -n $BUFFER | wl-copy
        zle reset-prompt
    }
    zle -N copy_line_to_x_clipboard
    bindkey '^Y' copy_line_to_x_clipboard
fi


function in {
    local -a inPkg=("$@")
    local -a arch=()
    local -a aur=()

    for pkg in "${inPkg[@]}"; do
        if pacman -Si "${pkg}" &>/dev/null ; then
            arch+=("${pkg}")
        else 
            aur+=("${pkg}")
        fi
    done

    if [[ ${#arch[@]} -gt 0 ]]; then
        sudo pacman -S "${arch[@]}"
    fi

    if [[ ${#aur[@]} -gt 0 ]]; then
        ${aurhelper} -S "${aur[@]}"
    fi
}

function yy() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# Helpful aliases
alias cls='clear; fastfetch' # clear terminal
alias  c='clear'
alias  l='eza -lh  --icons=auto' # long list
alias ls='eza -1   --icons=auto' # short list
alias ll='eza -lha --icons=auto --sort=name --group-directories-first' # long list all
alias ld='eza -lhD --icons=auto' # long list dirs
alias lt='eza --icons=auto --tree' # list folder as tree
alias un='$aurhelper -Rns' # uninstall package
alias up='$aurhelper -Syu' # update system/package/aur
alias pl='$aurhelper -Qs' # list installed package
alias pa='$aurhelper -Ss' # list availabe package
alias pc='$aurhelper -Sc' # remove unused cache
alias po='$aurhelper -Qtdq | $aurhelper -Rns -' # remove unused packages, also try > $aurhelper -Qqd | $aurhelper -Rsu --print -
alias vim='nvim'
alias vi='nvim'
alias v='nvim'
alias yt="yt-dlp"

# alias ls='ls --color'

alias pac='sudo pacman -S'
alias pas='sudo pacman -Ss'
alias par='sudo pacman -Rns'

alias df='df -h'
alias reload='source ~/.zshrc'

# alias venv='source ~/Desktop/Projects/Py\ Projects/Pyglet/bin`/activate'

# alias hx='helix'

alias icat='c; kitten icat'

# Handy change dir shortcuts
alias ..='cd ..'
alias ...='cd ../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'
# alias cat="bat"

# Always mkdir a path (this doesn't inhibit functionality to make a single dir)
alias mkdir='mkdir -p'

alias fast='~/.config/fastfetch/fast'

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

HISTSIZE=100000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'
# zstyle ':z4h:' start-tmux no
# zstyle ':z4h:' term-shell-integration 'yes'
# zstyle ':z4h:' term-vresize top

eval "$(fzf --zsh)"
eval "$(zoxide init --cmd cd zsh)"

#Display Pokemon
# pokemon-colorscripts --no-title -r -n ditto

# export TERMINAL="/usr/bin/kitty"
export NODE_OPTIONS="--max-old-space-size=8192"
alias gdb="gdb -q"
alias op=xdg-open
# alias ida="QT_QPA_PLATFORM=xcb QT_SCALE_FACTOR=1.05 ida"
alias hibernate='sudo sync && echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null && sudo systemctl hibernate'
alias grep="grep --color=auto"
alias tn="tmux new-session -s"
alias tl="tmux list-sessions"
alias tk="tmux kill-session"
alias ta="tmux attach-session"
unalias gf 2>/dev/null


# export PATH=$PATH:/home/pwn/go/bin
export GOPATH="$HOME/go"
export GOBIN="$GOPATH/bin"
export HYPR_PLUGIN_DIR="~/.local/share/hyprpm/plugins"
# [Ctrl-RightArrow] - move forward one word
# bindkey '^[[1;5C' forward-word
# # [Ctrl-LeftArrow] - move backward one word
# bindkey '^[[1;5D' backward-word


export XDG_CONFIG_HOME="$HOME/.config"
source /usr/share/nvm/init-nvm.sh
source /home/pwn/.gopass_zsh
export JELLYFIN_WEB_DIR=/usr/share/jellyfin/web
export GEM_HOME="$(gem env user_gemhome)"
export LC_ALL="en_US.UTF-8"
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
export DEBUGINFOD_URLS="https://debuginfod.archlinux.org"
# FIX FOR DISK EXCEEDED ERROR (CAUSED BY RUST PROJECTS)
export TMPDIR="$HOME/.cache/tmp"
export TMUX_TMPDIR="$HOME/.cache/tmux"

# Created by `pipx` on 2025-10-03 15:49:50
alias sou="systemctl --user restart wireplumber pipewire"
export yy="yazi"
alias df="df -h"
alias wpscan='BUNDLE_GEMFILE=/opt/wpscan/Gemfile bundle _2.7.2_ exec ruby /opt/wpscan/bin/wpscan'
source $GOPATH/src/github.com/tomnomnom/gf/gf-completion.zsh
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

export EDITOR=nvim

export PATH=$PATH:/home/pwn/.spicetify

# opencode
export PATH=/home/pwn/.opencode/bin:$PATH

# REA reverse-engineering MCP/CLI needs to find Ghidra. It does not auto-detect,
# and the MCP registration carries this too, so CLI calls from subagents work.
export GHIDRA_INSTALL_DIR=/opt/ghidra

#compdef dawn

autoload -U is-at-least

_dawn() {
    typeset -A opt_args
    typeset -a _arguments_options
    local ret=1

    if is-at-least 5.2; then
        _arguments_options=(-s -S -C)
    else
        _arguments_options=(-s -C)
    fi

    local context curcontext="$curcontext" state line
    _arguments "${_arguments_options[@]}" : \
'(-t --theme)-c+[Read this config file instead of the discovered one]:PATH:_files' \
'(-t --theme)--config=[Read this config file instead of the discovered one]:PATH:_files' \
'-t+[Load an installed theme bundle by id]:ID:_default' \
'--theme=[Load an installed theme bundle by id]:ID:_default' \
'(-y --tty -k --check-config)-s+[Render one frame to a PNG and exit]:PATH:_files' \
'(-y --tty -k --check-config)--screenshot=[Render one frame to a PNG and exit]:PATH:_files' \
'-z+[Screenshot size, for example 1920x1080]:WxH:_default' \
'--size=[Screenshot size, for example 1920x1080]:WxH:_default' \
'-d[Fake authentication; any non-empty password works]' \
'--dry-run[Fake authentication; any non-empty password works]' \
'-y[Use the terminal fallback instead of a window]' \
'--tty[Use the terminal fallback instead of a window]' \
'-k[Validate config, sessions, and plugins, then exit]' \
'--check-config[Validate config, sessions, and plugins, then exit]' \
'-g[List GPU adapters and the one this config selects]' \
'--list-gpus[List GPU adapters and the one this config selects]' \
'-f[Force a fullscreen window (overrides config)]' \
'--fullscreen[Force a fullscreen window (overrides config)]' \
'-v[Debug logging]' \
'--verbose[Debug logging]' \
'-h[Print help (see more with '\''--help'\'')]' \
'--help[Print help (see more with '\''--help'\'')]' \
'-V[Print version]' \
'--version[Print version]' \
":: :_dawn_commands" \
"*::: :->dawn" \
&& ret=0
    case $state in
    (dawn)
        words=($line[1] "${words[@]}")
        (( CURRENT += 1 ))
        curcontext="${curcontext%:*:*}:dawn-command-$line[1]:"
        case $line[1] in
            (use)
_arguments "${_arguments_options[@]}" : \
'-c+[Edit this config instead of the discovered one]:PATH:_files' \
'--config=[Edit this config instead of the discovered one]:PATH:_files' \
'-h[Print help]' \
'--help[Print help]' \
':id -- Theme id, as shown by `dawn list`:_default' \
&& ret=0
;;
(list)
_arguments "${_arguments_options[@]}" : \
'-h[Print help]' \
'--help[Print help]' \
&& ret=0
;;
(add)
_arguments "${_arguments_options[@]}" : \
'-F[Replace an installed theme with the same id]' \
'--force[Replace an installed theme with the same id]' \
'(--system)-u[Install into the user store instead of the system store]' \
'(--system)--user[Install into the user store instead of the system store]' \
'--system[Install into /usr/share/dawn/themes (the default)]' \
'--migrate[Upgrade a revision 1 bundle to DSB-2 before installing it]' \
'-h[Print help]' \
'--help[Print help]' \
'*::paths -- Theme bundle directories:_files' \
&& ret=0
;;
(check)
_arguments "${_arguments_options[@]}" : \
'-h[Print help]' \
'--help[Print help]' \
':path -- Bundle directory to validate:_files' \
&& ret=0
;;
(new)
_arguments "${_arguments_options[@]}" : \
'--id=[Bundle id and folder name (default\: the name in lowercase with dashes)]:ID:_default' \
'-p+[Folder that will contain the new bundle]:DIR:_files' \
'--parent=[Folder that will contain the new bundle]:DIR:_files' \
'-h[Print help]' \
'--help[Print help]' \
':name -- Display name for the theme, for example "Crimson Stage":_default' \
&& ret=0
;;
(dev)
_arguments "${_arguments_options[@]}" : \
'()--theme=[Load an installed theme bundle by id]:ID:_default' \
'--size=[Window size, for example 1280x800]:WxH:_default' \
'--no-hud[Start with the HUD hidden]' \
'-h[Print help]' \
'--help[Print help]' \
'::path -- Config file or DSB bundle directory to watch:_files' \
&& ret=0
;;
(remove)
_arguments "${_arguments_options[@]}" : \
'(--system)-u[Remove from the user store instead of the system store]' \
'(--system)--user[Remove from the user store instead of the system store]' \
'--system[Remove from /usr/share/dawn/themes (the default)]' \
'-h[Print help]' \
'--help[Print help]' \
':id -- Theme id, as shown by `dawn list`:_default' \
&& ret=0
;;
(init)
_arguments "${_arguments_options[@]}" : \
'-c+[Write this path instead of /etc/dawn/config.toml]:PATH:_files' \
'--config=[Write this path instead of /etc/dawn/config.toml]:PATH:_files' \
'-F[Overwrite an existing config file]' \
'--force[Overwrite an existing config file]' \
'-h[Print help]' \
'--help[Print help]' \
&& ret=0
;;
(rituals)
_arguments "${_arguments_options[@]}" : \
'-h[Print help]' \
'--help[Print help]' \
":: :_dawn__subcmd__rituals_commands" \
"*::: :->rituals" \
&& ret=0

    case $state in
    (rituals)
        words=($line[1] "${words[@]}")
        (( CURRENT += 1 ))
        curcontext="${curcontext%:*:*}:dawn-rituals-command-$line[1]:"
        case $line[1] in
            (status)
_arguments "${_arguments_options[@]}" : \
'-h[Print help]' \
'--help[Print help]' \
&& ret=0
;;
(reset)
_arguments "${_arguments_options[@]}" : \
'-h[Print help]' \
'--help[Print help]' \
&& ret=0
;;
(help)
_arguments "${_arguments_options[@]}" : \
":: :_dawn__subcmd__rituals__subcmd__help_commands" \
"*::: :->help" \
&& ret=0

    case $state in
    (help)
        words=($line[1] "${words[@]}")
        (( CURRENT += 1 ))
        curcontext="${curcontext%:*:*}:dawn-rituals-help-command-$line[1]:"
        case $line[1] in
            (status)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(reset)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(help)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
        esac
    ;;
esac
;;
        esac
    ;;
esac
;;
(completions)
_arguments "${_arguments_options[@]}" : \
'()-s+[Shell to generate completions for (flag form)]:SHELL:(bash elvish fish powershell zsh)' \
'()--shell=[Shell to generate completions for (flag form)]:SHELL:(bash elvish fish powershell zsh)' \
'-h[Print help]' \
'--help[Print help]' \
'::shell -- Shell to generate completions for:(bash elvish fish powershell zsh)' \
&& ret=0
;;
(help)
_arguments "${_arguments_options[@]}" : \
":: :_dawn__subcmd__help_commands" \
"*::: :->help" \
&& ret=0

    case $state in
    (help)
        words=($line[1] "${words[@]}")
        (( CURRENT += 1 ))
        curcontext="${curcontext%:*:*}:dawn-help-command-$line[1]:"
        case $line[1] in
            (use)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(list)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(add)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(check)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(new)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(dev)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(remove)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(init)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(rituals)
_arguments "${_arguments_options[@]}" : \
":: :_dawn__subcmd__help__subcmd__rituals_commands" \
"*::: :->rituals" \
&& ret=0

    case $state in
    (rituals)
        words=($line[1] "${words[@]}")
        (( CURRENT += 1 ))
        curcontext="${curcontext%:*:*}:dawn-help-rituals-command-$line[1]:"
        case $line[1] in
            (status)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(reset)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
        esac
    ;;
esac
;;
(completions)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
(help)
_arguments "${_arguments_options[@]}" : \
&& ret=0
;;
        esac
    ;;
esac
;;
        esac
    ;;
esac
}

(( $+functions[_dawn_commands] )) ||
_dawn_commands() {
    local commands; commands=(
'use:Switch the theme the next login uses' \
'list:List installed theme bundles' \
'add:Install one bundle or a directory of bundles' \
'check:Validate a DSB-2 bundle tree without installing it' \
'new:Create a minimal DSB-2 bundle' \
'dev:Run a windowed dry-run greeter that reloads a theme when it changes' \
'remove:Remove an installed theme bundle' \
'init:Write a commented first-run config' \
'rituals:Show or reset the local ritual state' \
'completions:Print a shell completion script to stdout' \
'help:Print this message or the help of the given subcommand(s)' \
    )
    _describe -t commands 'dawn commands' commands "$@"
}
(( $+functions[_dawn__subcmd__add_commands] )) ||
_dawn__subcmd__add_commands() {
    local commands; commands=()
    _describe -t commands 'dawn add commands' commands "$@"
}
(( $+functions[_dawn__subcmd__check_commands] )) ||
_dawn__subcmd__check_commands() {
    local commands; commands=()
    _describe -t commands 'dawn check commands' commands "$@"
}
(( $+functions[_dawn__subcmd__completions_commands] )) ||
_dawn__subcmd__completions_commands() {
    local commands; commands=()
    _describe -t commands 'dawn completions commands' commands "$@"
}
(( $+functions[_dawn__subcmd__dev_commands] )) ||
_dawn__subcmd__dev_commands() {
    local commands; commands=()
    _describe -t commands 'dawn dev commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help_commands] )) ||
_dawn__subcmd__help_commands() {
    local commands; commands=(
'use:Switch the theme the next login uses' \
'list:List installed theme bundles' \
'add:Install one bundle or a directory of bundles' \
'check:Validate a DSB-2 bundle tree without installing it' \
'new:Create a minimal DSB-2 bundle' \
'dev:Run a windowed dry-run greeter that reloads a theme when it changes' \
'remove:Remove an installed theme bundle' \
'init:Write a commented first-run config' \
'rituals:Show or reset the local ritual state' \
'completions:Print a shell completion script to stdout' \
'help:Print this message or the help of the given subcommand(s)' \
    )
    _describe -t commands 'dawn help commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__add_commands] )) ||
_dawn__subcmd__help__subcmd__add_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help add commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__check_commands] )) ||
_dawn__subcmd__help__subcmd__check_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help check commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__completions_commands] )) ||
_dawn__subcmd__help__subcmd__completions_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help completions commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__dev_commands] )) ||
_dawn__subcmd__help__subcmd__dev_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help dev commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__help_commands] )) ||
_dawn__subcmd__help__subcmd__help_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help help commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__init_commands] )) ||
_dawn__subcmd__help__subcmd__init_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help init commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__list_commands] )) ||
_dawn__subcmd__help__subcmd__list_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help list commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__new_commands] )) ||
_dawn__subcmd__help__subcmd__new_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help new commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__remove_commands] )) ||
_dawn__subcmd__help__subcmd__remove_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help remove commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__rituals_commands] )) ||
_dawn__subcmd__help__subcmd__rituals_commands() {
    local commands; commands=(
'status:Print the streak, best streak, and unlocked achievements' \
'reset:Remove the local ritual state file' \
    )
    _describe -t commands 'dawn help rituals commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__rituals__subcmd__reset_commands] )) ||
_dawn__subcmd__help__subcmd__rituals__subcmd__reset_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help rituals reset commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__rituals__subcmd__status_commands] )) ||
_dawn__subcmd__help__subcmd__rituals__subcmd__status_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help rituals status commands' commands "$@"
}
(( $+functions[_dawn__subcmd__help__subcmd__use_commands] )) ||
_dawn__subcmd__help__subcmd__use_commands() {
    local commands; commands=()
    _describe -t commands 'dawn help use commands' commands "$@"
}
(( $+functions[_dawn__subcmd__init_commands] )) ||
_dawn__subcmd__init_commands() {
    local commands; commands=()
    _describe -t commands 'dawn init commands' commands "$@"
}
(( $+functions[_dawn__subcmd__list_commands] )) ||
_dawn__subcmd__list_commands() {
    local commands; commands=()
    _describe -t commands 'dawn list commands' commands "$@"
}
(( $+functions[_dawn__subcmd__new_commands] )) ||
_dawn__subcmd__new_commands() {
    local commands; commands=()
    _describe -t commands 'dawn new commands' commands "$@"
}
(( $+functions[_dawn__subcmd__remove_commands] )) ||
_dawn__subcmd__remove_commands() {
    local commands; commands=()
    _describe -t commands 'dawn remove commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals_commands] )) ||
_dawn__subcmd__rituals_commands() {
    local commands; commands=(
'status:Print the streak, best streak, and unlocked achievements' \
'reset:Remove the local ritual state file' \
'help:Print this message or the help of the given subcommand(s)' \
    )
    _describe -t commands 'dawn rituals commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__help_commands] )) ||
_dawn__subcmd__rituals__subcmd__help_commands() {
    local commands; commands=(
'status:Print the streak, best streak, and unlocked achievements' \
'reset:Remove the local ritual state file' \
'help:Print this message or the help of the given subcommand(s)' \
    )
    _describe -t commands 'dawn rituals help commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__help__subcmd__help_commands] )) ||
_dawn__subcmd__rituals__subcmd__help__subcmd__help_commands() {
    local commands; commands=()
    _describe -t commands 'dawn rituals help help commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__help__subcmd__reset_commands] )) ||
_dawn__subcmd__rituals__subcmd__help__subcmd__reset_commands() {
    local commands; commands=()
    _describe -t commands 'dawn rituals help reset commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__help__subcmd__status_commands] )) ||
_dawn__subcmd__rituals__subcmd__help__subcmd__status_commands() {
    local commands; commands=()
    _describe -t commands 'dawn rituals help status commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__reset_commands] )) ||
_dawn__subcmd__rituals__subcmd__reset_commands() {
    local commands; commands=()
    _describe -t commands 'dawn rituals reset commands' commands "$@"
}
(( $+functions[_dawn__subcmd__rituals__subcmd__status_commands] )) ||
_dawn__subcmd__rituals__subcmd__status_commands() {
    local commands; commands=()
    _describe -t commands 'dawn rituals status commands' commands "$@"
}
(( $+functions[_dawn__subcmd__use_commands] )) ||
_dawn__subcmd__use_commands() {
    local commands; commands=()
    _describe -t commands 'dawn use commands' commands "$@"
}

if [ "$funcstack[1]" = "_dawn" ]; then
    _dawn "$@"
else
    compdef _dawn dawn
fi

