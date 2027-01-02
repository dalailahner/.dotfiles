### ZSH CONFIG


## ENVIRONMENT VARIABLES
if (( $+commands[fresh] )); then
  export EDITOR="fresh"
  export VISUAL="fresh"
else
  export EDITOR="nano"
  export VISUAL="nano"
fi
# for winapps (actually for libvirt)
export LIBVIRT_DEFAULT_URI="qemu:///system"
eval "$(dircolors --bourne-shell ~/.config/zsh/.dir_colors)"
if [[ "$TERM_PROGRAM" != "vscode" ]]; then
  export STARSHIP_CONFIG="$HOME/.config/starship/starship_default.toml"
else
  export STARSHIP_CONFIG="$HOME/.config/starship/starship_mini.toml"
fi


## COMPLETIONS
if [[ -f /usr/share/zsh/plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh ]]; then
  zstyle ':autocomplete:*' delay 0.1
  source /usr/share/zsh/plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh

  # Workaround for zsh-autocomplete SIGHUP / unsetparam_pm segfault (GitHub issue #902)
  _patch_autocomplete_async() {
    zmodload -F zsh/parameter +p:functions
    setopt localoptions extendedglob
    local pat='[$]hooks\[@\][[:space:]]#[(][)][[:space:]]#[{][[:space:]]#:[[:space:];]#[}]'
    local repl='builtin unfunction $hooks[@] 2>/dev/null'
    local fn found=0
    for fn in .autocomplete:async:start:inner .autocomplete:async:start; do
      if (( $+functions[$fn] )); then
        found=1
        if [[ $functions[$fn] == *${~pat}* ]]; then
          functions[$fn]=${functions[$fn]//${~pat}/$repl}
        fi
      fi
    done
    if (( found )) || [[ $1 != init ]]; then
      autoload -Uz add-zsh-hook
      add-zsh-hook -d precmd _patch_autocomplete_async 2>/dev/null
      unfunction _patch_autocomplete_async 2>/dev/null
      return 0
    fi
    return 1
  }
  if ! _patch_autocomplete_async init; then
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _patch_autocomplete_async
  fi
fi

zstyle ':completion:*:warnings' format ''
zstyle ':completion:*' file-sort name
zstyle ':completion:*' ignore-parents parent ..
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' list-suffixes true
zstyle ':completion:*' matcher-list '+m:{[:lower:][:upper:]}={[:upper:][:lower:]}' '+r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*' original false
zstyle ':completion:*' preserve-prefix '//[^/]##/'
zstyle :compinstall filename "$ZDOTDIR/.zshrc"


## HISTORY
HISTFILE=~/.cache/zsh/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt SHARE_HISTORY
setopt appendhistory
setopt histignorespace


## MISC SETTINGS
setopt autocd
setopt ignore_eof
setopt extended_glob
setopt interactive_comments
unsetopt beep
bindkey -e


## KEYBINDINGS
# create a zkbd compatible hash;
# to add other keys to this hash, see: man 5 terminfo
typeset -g -A key

key[Home]="${terminfo[khome]}"
key[End]="${terminfo[kend]}"
key[Insert]="${terminfo[kich1]}"
key[Backspace]="${terminfo[kbs]}"
key[Delete]="${terminfo[kdch1]}"
key[Up]="${terminfo[kcuu1]}"
key[Down]="${terminfo[kcud1]}"
key[Left]="${terminfo[kcub1]}"
key[Right]="${terminfo[kcuf1]}"
key[PageUp]="${terminfo[kpp]}"
key[PageDown]="${terminfo[knp]}"
key[Shift-Tab]="${terminfo[kcbt]}"
key[Control-Left]="${terminfo[kLFT5]}"
key[Control-Right]="${terminfo[kRIT5]}"

# setup key accordingly
[[ -n "${key[Home]}"          ]] && bindkey -- "${key[Home]}"          beginning-of-line
[[ -n "${key[End]}"           ]] && bindkey -- "${key[End]}"           end-of-line
[[ -n "${key[Insert]}"        ]] && bindkey -- "${key[Insert]}"        overwrite-mode
[[ -n "${key[Backspace]}"     ]] && bindkey -- "${key[Backspace]}"     backward-delete-char
[[ -n "${key[Delete]}"        ]] && bindkey -- "${key[Delete]}"        delete-char
[[ -n "${key[Left]}"          ]] && bindkey -- "${key[Left]}"          backward-char
[[ -n "${key[Right]}"         ]] && bindkey -- "${key[Right]}"         forward-char
[[ -n "${key[PageUp]}"        ]] && bindkey -- "${key[PageUp]}"        beginning-of-buffer-or-history
[[ -n "${key[PageDown]}"      ]] && bindkey -- "${key[PageDown]}"      end-of-buffer-or-history
[[ -n "${key[Shift-Tab]}"     ]] && bindkey -- "${key[Shift-Tab]}"     reverse-menu-complete
[[ -n "${key[Control-Left]}"  ]] && bindkey -- "${key[Control-Left]}"  backward-word
[[ -n "${key[Control-Right]}" ]] && bindkey -- "${key[Control-Right]}" forward-word

# Finally, make sure the terminal is in application mode, when zle is
# active. Only then are the values from $terminfo valid.
if (( ${+terminfo[smkx]} && ${+terminfo[rmkx]} )); then
  autoload -Uz add-zle-hook-widget
  function zle_application_mode_start { echoti smkx }
  function zle_application_mode_stop { echoti rmkx }
  add-zle-hook-widget -Uz zle-line-init zle_application_mode_start
  add-zle-hook-widget -Uz zle-line-finish zle_application_mode_stop
fi


## PLUGINS & TOOLS
autoload -Uz zmv

ZSH_AUTOSUGGEST_STRATEGY=(history)
[[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

export FZF_CTRL_T_OPTS="--walker-skip .git,node_modules,.cache,.wine,.steam,.local/share/Steam"
source <(fzf --zsh)
bindkey -r '^T'
bindkey '^F' fzf-file-widget
bindkey '^D' fzf-cd-widget

eval "$(zoxide init zsh)"
eval "$(starship init zsh)"
eval "$(mcfly init zsh)"

# gpg keys for git
export GPG_TTY=$TTY

# yazi
function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
    builtin cd -- "$cwd"
  fi
  rm -f -- "$tmp"
}

# fnm
FNM_PATH="/home/$USER/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="/home/$USER/.local/share/fnm:$PATH"
  eval "$(fnm env --shell zsh --use-on-cd --version-file-strategy=recursive)"
fi

# pnpm
export PNPM_HOME="/home/$USER/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# compdef pnpm
if type compdef &>/dev/null; then
  _pnpm_completion () {
    local reply
    local si=$IFS

    IFS=$'\n' reply=($(COMP_CWORD="$((CURRENT-1))" COMP_LINE="$BUFFER" COMP_POINT="$CURSOR" SHELL=zsh pnpm completion-server -- "${words[@]}"))
    IFS=$si

    if [ "$reply" = "__tabtab_complete_files__" ]; then
      _files
    else
      _describe 'values' reply
    fi
  }
  # When called by the Zsh completion system, this will end with
  # "loadautofunc" when initially autoloaded and "shfunc" later on, otherwise,
  # the script was "eval"-ed so use "compdef" to register it with the
  # completion system
  if [[ $zsh_eval_context == *func ]]; then
    _pnpm_completion "$@"
  else
    compdef _pnpm_completion pnpm
  fi
fi

# zsh-syntax-highlighting
[[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh


## ALIASES

# colored grep
alias grep='grep --color=auto'
# colored diff
alias diff='diff --color'
# interactive and verbose copy
alias cp='cp -iv'
# interactive and verbose move
alias mv='mv -iv'
# use eza instead of ls
alias ls='eza'
# cleanup script
alias cleanup="$HOME/.dotfiles/scripts/cleanupSystem.sh"
# run background process (also works for firejail sandboxes)
function runbg() {
  {
    "$@" > /dev/null 2>&1 &
  } &
}
# fnm
function fnm() {
  if [[ "$1" == "ls-all" ]]; then
    echo "- remote:\n..." && fnm ls-remote | tail -n 20 && echo "\n- local:" && fnm ls
  else
    command fnm "$@"
  fi
}
# pnpm
alias pn='pnpm'
alias pnx='pnpx'
# lazygit
alias lg='lazygit'


## STARTUP

# set wallpaper artist as env variable (for fastfetch)
if [[ "$XDG_CURRENT_DESKTOP" == *"KDE"* ]] && command -v qdbus6 >/dev/null 2>&1; then
  wallpaper_uri=$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.wallpaper 0 2>/dev/null | grep -oP 'file://\S+')
  wallpaper_basename=$(basename "${wallpaper_uri#file://}")
  wallpaper_artist=$(echo "$wallpaper_basename" | sed -nE 's/.+[^[:alnum:]]by[^[:alnum:]]([^.]+)\..+/\1/p')
  if [[ -n "$wallpaper_artist" ]]; then
    export WALLPAPER_ARTIST="${wallpaper_artist//_/ }"
  else
    export WALLPAPER_ARTIST="unknown"
  fi
else
  export WALLPAPER_ARTIST="unknown"
fi

# fastfetch
function fastfetch () {
  local logo_width=$(( ${COLUMNS:-$(tput cols)} / 2 - 2 ))
  command fastfetch --logo-width "$logo_width" "$@"
}

if [[ -n "$WSL_DISTRO_NAME" ]]; then
  fastfetch --logo-type "sixel"
else
  if [[ "$TERM_PROGRAM" != "vscode" ]]; then
    fastfetch
  fi
fi
