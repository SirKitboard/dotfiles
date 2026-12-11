# ── Powerlevel10k instant prompt (must be first) ──────────────────────────────
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ── Oh My Zsh ─────────────────────────────────────────────────────────────────
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(git)
source $ZSH/oh-my-zsh.sh

# ── PATH ──────────────────────────────────────────────────────────────────────
export PATH="$HOME/.local/bin:$PATH"

# ── pyenv ─────────────────────────────────────────────────────────────────────
eval "$(pyenv init -)"
if which pyenv-virtualenv-init > /dev/null; then eval "$(pyenv virtualenv-init -)"; fi

# ── Volta (Node) ──────────────────────────────────────────────────────────────
# Picks the Node a project pins (package.json "volta"), else the default.
# Machine-local config that prepends other bins should re-prepend this after.
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

# ── Shell enhancements ────────────────────────────────────────────────────────
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source <(fzf --zsh)
eval "$(zoxide init zsh)"

# ── Carapace (completions) ────────────────────────────────────────────────────
export CARAPACE_BRIDGES='zsh,fish,bash,inshellisense'
zstyle ':completion:*' format $'\e[2;37mCompleting %d\e[m'
source <(carapace _carapace)

# ── Atuin (shell history) ─────────────────────────────────────────────────────
# Only needed for script-based installs; Homebrew installs skip this file
[[ -f "$HOME/.atuin/bin/env" ]] && source "$HOME/.atuin/bin/env"
eval "$(atuin init zsh)"

# ── Cloudflare CLI completions ────────────────────────────────────────────────
[[ -f "$HOME/.config/cf/completions/_cf.zsh" ]] && source "$HOME/.config/cf/completions/_cf.zsh"

# ── Aliases ───────────────────────────────────────────────────────────────────
alias vi='nvim'
alias vim='nvim'

# ── Options ───────────────────────────────────────────────────────────────────
# A stray Ctrl+D (EOF) on an empty prompt doesn't close the shell; type `exit`.
setopt IGNORE_EOF

# ── Powerlevel10k config ──────────────────────────────────────────────────────
[[ -f ~/.p10k.zsh ]] && source ~/.p10k.zsh
