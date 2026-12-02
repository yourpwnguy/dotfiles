. "$HOME/.cargo/env"

typeset -U PATH path   # this single line removes all PATH duplicates forever

path=(
  "$GEM_HOME/bin"
  $GOBIN
  $HOME/.spicetify
  $HOME/.local/bin
  $HOME/.config/.foundry/bin/
  $path
)


