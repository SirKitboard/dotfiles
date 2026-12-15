#!/usr/bin/env bash
set -uo pipefail   # no -e: we track failures ourselves and always finish

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Colors ────────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; BLUE='\033[0;34m'; NC='\033[0m'
info()    { echo -e "${GREEN}  ✓${NC} $*"; }
warn()    { echo -e "${YELLOW}  !${NC} $*"; }
error()   { echo -e "${RED}  ✗${NC} $*"; }
skip()    { echo -e "${BLUE}  ↩${NC} $*"; }
section() { echo -e "\n${GREEN}══ $* ══${NC}"; }

# ── Failure tracking ──────────────────────────────────────────────────────────
FAILURES=()
fail() { FAILURES+=("$1"); error "$1"; }

# Runs a command, tracks pass/fail under a label.
track() {
  local label="$1"; shift
  echo -e "${BLUE}  →${NC} $label..."
  echo -e "    ${YELLOW}\$${NC} $*"
  if "$@"; then
    info "$label"
  else
    fail "$label"
  fi
}

# ── Helpers ───────────────────────────────────────────────────────────────────
backup_and_link() {
  local src="$1" dst="$2" label="${3:-$(basename "$dst")}"
  if [[ -e "$dst" && ! -L "$dst" ]]; then
    warn "Backing up $dst → $dst.bak"
    mv "$dst" "$dst.bak"
  fi
  mkdir -p "$(dirname "$dst")"
  if ln -sfn "$src" "$dst"; then
    info "Linked $label"
  else
    fail "Symlink $label"
  fi
}

# Makes $dst a real (untracked) file that includes the repo's config, so
# machine-specific additions (corp tooling, Ansible, dogbrew, `git config
# --global`, etc.) land in $dst instead of the repo. Existing content in $dst
# is preserved. Local settings always win over the repo's:
#   position=top    → include first, local after   (zsh, git: last value wins)
#   position=bottom → local first, include after   (ssh: first value wins)
#
# include_local_file DST LABEL POSITION MARKER_LINE INCLUDE_BLOCK
#   MARKER_LINE: exact line whose presence means the include is already there
include_local_file() {
  local dst="$1" label="$2" position="$3" marker="$4" block="$5"
  [[ -L "$dst" ]] && rm "$dst"   # old installs symlinked straight to the repo
  if grep -qxF "$marker" "$dst" 2>/dev/null; then
    skip "$label already includes repo config"
    return
  fi
  local existing=""
  if [[ -f "$dst" ]]; then
    cp "$dst" "$dst.bak" && warn "Backed up $dst → $dst.bak"
    existing=$(cat "$dst")
  fi
  mkdir -p "$(dirname "$dst")"
  if {
    echo "# Machine-local $label — not tracked. Shared config lives in the dotfiles repo."
    if [[ "$position" == "top" ]]; then
      echo "$block"
      echo ""
      echo "# ── Machine-specific config below ─────────────────────────────────────────────"
      if [[ -n "$existing" ]]; then echo "$existing"; fi
    else
      echo ""
      if [[ -n "$existing" ]]; then echo "$existing"; echo ""; fi
      echo "# ── Shared config from the dotfiles repo (keep last: ssh uses first match) ────"
      echo "$block"
    fi
  } > "$dst.tmp" && mv "$dst.tmp" "$dst"; then
    info "$label includes repo config"
  else
    fail "$label include"
  fi
}

# Deep-merges repo JSON $src into a real (untracked) $dst. Keys the repo sets
# win; anything else in $dst (added by apps or the machine) is kept. Re-run
# install.sh to apply later repo changes.
merge_json_into() {
  local src="$1" dst="$2" label="${3:-$(basename "$dst")}"
  [[ -L "$dst" ]] && rm "$dst"   # old installs symlinked straight to the repo
  mkdir -p "$(dirname "$dst")"
  if [[ ! -f "$dst" ]]; then
    track "$label (new)" cp "$src" "$dst"
    return
  fi
  if ! command -v jq &>/dev/null; then
    fail "$label: jq not installed — can't merge"
    return
  fi
  if jq -s '.[0] * .[1]' "$dst" "$src" > "$dst.tmp"; then
    if cmp -s "$dst" "$dst.tmp"; then
      rm "$dst.tmp"; skip "$label already up to date"
    else
      cp "$dst" "$dst.bak" && mv "$dst.tmp" "$dst" && info "$label merged (backup: $dst.bak)"
    fi
  else
    rm -f "$dst.tmp"; fail "$label merge (invalid JSON?)"
  fi
}

prompt() {
  local var="$1" label="$2" default="${3:-}"
  local prompt_str
  [[ -n "$default" ]] && prompt_str="  $label [$default]: " || prompt_str="  $label: "
  read -r -p "$prompt_str" value
  [[ -z "$value" && -n "$default" ]] && value="$default"
  printf -v "$var" '%s' "$value"
}

# ── Step prompts ──────────────────────────────────────────────────────────────
# Pass -y / --yes to answer "yes" to every step prompt (input prompts like git
# name/email still ask).
ASSUME_YES=false
for arg in "$@"; do
  case "$arg" in
    -y|--yes) ASSUME_YES=true ;;
    -h|--help) echo "Usage: $0 [-y|--yes]"; exit 0 ;;
  esac
done

# ask "Question" [Y|N] — returns 0 for yes. Default (Enter) is Y unless "N" given.
ask() {
  local question="$1" default="${2:-Y}" reply hint
  [[ "$default" == "Y" ]] && hint="[Y/n]" || hint="[y/N]"
  if $ASSUME_YES; then
    echo -e "  ${question} ${hint} ${BLUE}(yes: --yes)${NC}"
    return 0
  fi
  read -r -p "  ${question} ${hint} " reply
  reply="${reply:-$default}"
  [[ "$reply" =~ ^[Yy] ]]
}

SKIPPED=()
# run_step "Title" fn — prints the section header, asks, then runs fn or skips.
run_step() {
  local title="$1" fn="$2"
  section "$title"
  if ask "Run \"$title\"?"; then
    "$fn"
  else
    SKIPPED+=("$title")
    skip "Skipped: $title"
  fi
}

# Defaults so later steps work even if "Personal Configuration" is skipped
GIT_NAME=""; GIT_EMAIL=""; SSH_HOST_1_ALIAS=""; SSH_HOST_2_ALIAS=""

# ══════════════════════════════════════════════════════════════════════════════
# Steps — each is run (or skipped) via run_step at the bottom of the file
# ══════════════════════════════════════════════════════════════════════════════

# ── 1. Personal Configuration ─────────────────────────────────────────────────
step_personal() {
  echo "  This info is written into your local config files only — not committed."
  echo ""

  local existing_name existing_email
  existing_name=$(git config --global user.name 2>/dev/null || true)
  existing_email=$(git config --global user.email 2>/dev/null || true)

  if [[ -n "$existing_name" && -n "$existing_email" ]]; then
    skip "Git identity already set ($existing_name <$existing_email>)"
  else
    prompt GIT_NAME  "Full name (for git commits)"
    prompt GIT_EMAIL "Email (for git commits)"
  fi

  echo ""
  echo "  SSH hosts (leave blank to skip):"
  prompt SSH_HOST_1_ALIAS "  Host alias (e.g. homeserver)"
  if [[ -n "$SSH_HOST_1_ALIAS" ]]; then
    prompt SSH_HOST_1_HOSTNAME "  HostName/IP for $SSH_HOST_1_ALIAS"
    prompt SSH_HOST_1_USER     "  User for $SSH_HOST_1_ALIAS" "root"
  fi
  prompt SSH_HOST_2_ALIAS "  Second host alias (leave blank to skip)"
  if [[ -n "$SSH_HOST_2_ALIAS" ]]; then
    prompt SSH_HOST_2_HOSTNAME "  HostName/IP for $SSH_HOST_2_ALIAS"
    prompt SSH_HOST_2_USER     "  User for $SSH_HOST_2_ALIAS" "root"
  fi
}

# ── 2. Xcode Command Line Tools ───────────────────────────────────────────────
step_xcode() {
  if xcode-select -p &>/dev/null; then
    skip "Xcode CLT already installed"
  else
    info "Installing Xcode Command Line Tools..."
    if xcode-select --install 2>&1; then
      until xcode-select -p &>/dev/null; do sleep 5; done
      info "Xcode CLT installed"
    else
      fail "Xcode CLT install"
    fi
  fi
}

# ── 3. Homebrew ───────────────────────────────────────────────────────────────
step_homebrew() {
  if command -v brew &>/dev/null; then
    skip "Homebrew already installed — updating..."
    track "Homebrew update" brew update
  else
    track "Homebrew install" \
      /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
}

# ── 4. Homebrew Packages ──────────────────────────────────────────────────────
step_brewfile() {
  if ask "Install Mac App Store apps (Xcode, iMovie, etc.)? Requires App Store sign-in."; then
    unset HOMEBREW_DOTFILES_SKIP_MAS
    warn "Make sure you are signed into the Mac App Store before continuing"
  else
    # Homebrew only passes HOMEBREW_* env vars through to the Brewfile
    export HOMEBREW_DOTFILES_SKIP_MAS=1
    skip "Mac App Store apps"
  fi

  # brew bundle continues past individual failures; we capture the exit code
  # and also parse output to surface which specific packages failed
  local output exit_code before=${#FAILURES[@]}
  output=$(brew bundle --file="$DOTFILES_DIR/Brewfile" --verbose 2>&1)
  exit_code=$?
  echo "$output"
  if [[ $exit_code -ne 0 ]]; then
    # Extract failed package names from brew bundle output
    while IFS= read -r line; do
      if [[ "$line" =~ ^(Installing|Cask).*failed ]] || [[ "$line" =~ Error ]]; then
        fail "brew: $line"
      fi
    done <<< "$output"
    # Fallback if parsing found nothing
    if [[ ${#FAILURES[@]} -eq $before ]]; then fail "brew bundle (check output above)"; fi
  fi
}

# ── 5. Oh My Zsh ─────────────────────────────────────────────────────────────
step_omz() {
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    skip "Oh My Zsh already installed"
  else
    track "Oh My Zsh install" \
      bash -c "RUNZSH=no CHSH=no sh -c \"\$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)\""
  fi
}

# ── 6. Powerlevel10k ──────────────────────────────────────────────────────────
step_p10k() {
  local p10k_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
  if [[ -d "$p10k_dir" ]]; then
    skip "Powerlevel10k already installed — pulling latest..."
    track "Powerlevel10k update" git -C "$p10k_dir" pull --ff-only
  else
    track "Powerlevel10k install" \
      git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$p10k_dir"
  fi
}

# ── 7. Atuin ─────────────────────────────────────────────────────────────────
step_atuin() {
  if command -v atuin &>/dev/null || [[ -f "$HOME/.atuin/bin/atuin" ]]; then
    skip "Atuin already installed"
  else
    track "Atuin install" \
      bash -c "bash <(curl --proto '=https' --tlsv1.2 -sSf https://setup.atuin.sh)"
  fi
}

# ── 8. Dotfile Symlinks ───────────────────────────────────────────────────────
step_dotfiles() {
  # Machine-local files that include the repo version (see include_local_file)
  local f
  for f in .zshrc .zprofile; do
    include_local_file "$HOME/$f" "$f" top \
      "source \"$DOTFILES_DIR/zsh/$f\"" \
      "source \"$DOTFILES_DIR/zsh/$f\""
  done
  include_local_file "$HOME/.gitconfig" ".gitconfig" top \
    "	path = $DOTFILES_DIR/git/.gitconfig" \
    "$(printf '[include]\n\tpath = %s' "$DOTFILES_DIR/git/.gitconfig")"
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  include_local_file "$HOME/.ssh/config" "ssh config" bottom \
    "Include $DOTFILES_DIR/ssh/config" \
    "$(printf 'Match all\nInclude %s' "$DOTFILES_DIR/ssh/config")"
  chmod 600 "$HOME/.ssh/config"
  merge_json_into "$DOTFILES_DIR/claude/settings.json" "$HOME/.claude/settings.json" "claude settings"

  # Straight symlinks (nothing else writes to these)
  backup_and_link "$DOTFILES_DIR/zsh/.p10k.zsh"          "$HOME/.p10k.zsh"         ".p10k.zsh"
  backup_and_link "$DOTFILES_DIR/nvim"                   "$HOME/.config/nvim"      "nvim config"
  backup_and_link "$DOTFILES_DIR/atuin/config.toml"     "$HOME/.atuin/config.toml"   "atuin config"
  backup_and_link "$DOTFILES_DIR/bin/jj-colocate"        "$HOME/.local/bin/jj-colocate" "jj-colocate"
  backup_and_link "$DOTFILES_DIR/bin/agents-rules"       "$HOME/.local/bin/agents-rules" "agents-rules"

  # tmux: keep whatever ~/.tmux.conf another tool wrote and source the style
  # from its end, so it overrides that file's own status bar settings.
  backup_and_link "$DOTFILES_DIR/tmux/style.conf" "$HOME/.config/tmux/style.conf" "tmux style"
  local tmux_line='source-file -q ~/.config/tmux/style.conf'
  touch "$HOME/.tmux.conf"
  if grep -qxF "$tmux_line" "$HOME/.tmux.conf"; then
    skip "~/.tmux.conf already sources the tmux style"
  elif printf '\n%s\n' "$tmux_line" >> "$HOME/.tmux.conf"; then
    info "~/.tmux.conf sources the tmux style"
  else
    fail "tmux style line"
  fi

  # Agent rules and skills. An optional overlay dir, named in $DOTFILES_OVERLAY or
  # ~/.config/dotfiles-overlay (one line, untracked), adds more without being in
  # this repo: .agents/rules.d/*.md, .agents/skills/<name>/, .config/jj/config.toml.
  # Skills go in ~/.agents/skills/<name>/ (read by Codex and pi) and are linked
  # again from ~/.claude/skills/<name> for Claude Code.
  mkdir -p "$HOME/.agents/rules.d" "$HOME/.agents/skills" "$HOME/.claude/skills"
  backup_and_link "$DOTFILES_DIR/agents/general.md" "$HOME/.agents/rules.d/10-general.md" "general agent rules"
  local overlay="${DOTFILES_OVERLAY:-$(cat "$HOME/.config/dotfiles-overlay" 2>/dev/null || true)}"
  overlay="${overlay/#\~/$HOME}"
  local skill_dirs=("$DOTFILES_DIR"/agents/skills/*/) rules_file
  if [[ -n "$overlay" && -d "$overlay" ]]; then
    for rules_file in "$overlay"/.agents/rules.d/*.md; do
      [[ -f "$rules_file" ]] && backup_and_link "$rules_file" "$HOME/.agents/rules.d/$(basename "$rules_file")" "agent rules $(basename "$rules_file")"
    done
    [[ -f "$overlay/.config/jj/config.toml" ]] &&
      backup_and_link "$overlay/.config/jj/config.toml" "$HOME/.config/jj/config.toml" "jj config"
    skill_dirs+=("$overlay"/.agents/skills/*/)
  else
    skip "No dotfiles overlay (set DOTFILES_OVERLAY or ~/.config/dotfiles-overlay)"
  fi
  local skill_dir skill
  for skill_dir in "${skill_dirs[@]}"; do
    [[ -f "$skill_dir/SKILL.md" ]] || continue
    skill="$(basename "$skill_dir")"
    backup_and_link "${skill_dir%/}" "$HOME/.agents/skills/$skill" "skill $skill"
    backup_and_link "$HOME/.agents/skills/$skill" "$HOME/.claude/skills/$skill" "Claude skill $skill"
  done
  # Drop links left by older layouts (ex: ~/.agents/guides, now skills).
  find "$HOME/.agents/guides" "$HOME/.agents/skills" "$HOME/.claude/skills" -maxdepth 1 -type l ! -exec test -e {} \; -delete 2>/dev/null || true
  track "Build agent rules" "$DOTFILES_DIR/bin/agents-rules"
  local agent_rules
  for agent_rules in .claude/CLAUDE.md .codex/AGENTS.md .pi/agent/AGENTS.md; do
    backup_and_link "$HOME/.agents/AGENTS.md" "$HOME/$agent_rules" "$agent_rules → agent rules"
  done

  # Apply personal config values
  if [[ -n "$GIT_NAME" ]];  then track "git user.name"  git config --global user.name  "$GIT_NAME";  fi
  if [[ -n "$GIT_EMAIL" ]]; then track "git user.email" git config --global user.email "$GIT_EMAIL"; fi

  local ssh_config="$HOME/.ssh/config" i alias_var host_var user_var alias_val host_val user_val
  for i in 1 2; do
    alias_var="SSH_HOST_${i}_ALIAS"; host_var="SSH_HOST_${i}_HOSTNAME"; user_var="SSH_HOST_${i}_USER"
    alias_val="${!alias_var:-}"; host_val="${!host_var:-}"; user_val="${!user_var:-}"
    if [[ -n "$alias_val" && -n "$host_val" ]]; then
      if grep -q "^Host $alias_val$" "$ssh_config" 2>/dev/null; then
        skip "SSH host '$alias_val' already in config"
      else
        printf '\nHost %s\n  HostName %s\n  User %s\n' "$alias_val" "$host_val" "$user_val" >> "$ssh_config"
        info "SSH host '$alias_val' added"
      fi
    fi
  done
}

# ── 9. VSCode ────────────────────────────────────────────────────────────────
step_vscode() {
  local vscode_user="$HOME/Library/Application Support/Code/User" ext
  if command -v code &>/dev/null || [[ -d "/Applications/Visual Studio Code.app" ]]; then
    mkdir -p "$vscode_user"
    backup_and_link "$DOTFILES_DIR/vscode/settings.json"    "$vscode_user/settings.json"    "vscode settings"
    backup_and_link "$DOTFILES_DIR/vscode/keybindings.json" "$vscode_user/keybindings.json" "vscode keybindings"

    while IFS= read -r ext; do
      [[ -z "$ext" ]] && continue
      if code --list-extensions 2>/dev/null | grep -qi "^${ext}$"; then
        skip "VSCode ext: $ext (already installed)"
      else
        track "VSCode ext: $ext" code --install-extension "$ext" --force
      fi
    done < "$DOTFILES_DIR/vscode/extensions.txt"
  else
    warn "VSCode not found — skipping"
  fi
}

# ── 10. macOS Defaults ───────────────────────────────────────────────────────
step_macos() {
  track "Keyboard: faster key repeat"   defaults write NSGlobalDomain KeyRepeat -int 2
  track "Keyboard: initial key repeat"  defaults write NSGlobalDomain InitialKeyRepeat -int 15
  track "Finder: show extensions"       defaults write NSGlobalDomain AppleShowAllExtensions -bool true
  track "Finder: show hidden files"     defaults write com.apple.finder AppleShowAllFiles -bool true
  track "Finder: show path bar"         defaults write com.apple.finder ShowPathbar -bool true
  track "Dock: auto-hide"               defaults write com.apple.dock autohide -bool true
  track "Dock: scale minimize"          defaults write com.apple.dock mineffect -string "scale"
  mkdir -p "$HOME/Screenshots"
  track "Screenshots: save to Screenshots"  defaults write com.apple.screencapture location -string "$HOME/Screenshots"
  track "Trackpad: tap to click"        defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
  track "Rectangle: launch on login"    defaults write com.knollsoft.Rectangle launchOnLogin -bool true
  track "Rectangle: allow any shortcut" defaults write com.knollsoft.Rectangle allowAnyShortcut -bool true
  local app
  for app in "Finder" "Dock" "SystemUIServer"; do killall "$app" &>/dev/null || true; done
}

# ── 11. Node & Python ────────────────────────────────────────────────────────
step_node() {
  # Volta comes from the Brewfile. It installs Node 24 as the default and the
  # global CLIs, each pinned to the Node it was installed with.
  export VOLTA_HOME="$HOME/.volta"; export PATH="$VOLTA_HOME/bin:$PATH"
  if ! command -v volta &>/dev/null; then
    fail "volta not available — run 'brew install volta', then re-run this step"
    return
  fi
  if [[ -n "$(volta list --default --format plain node 2>/dev/null)" ]]; then
    skip "Volta default Node already set"
  else
    track "Node 24 install" volta install node@24
  fi

  local pkg
  for pkg in "@google/gemini-cli" "cf"; do
    track "volta install: $pkg" volta install "$pkg"
  done
}

step_python() {
  if command -v pyenv &>/dev/null; then
    track "Python 3.13.3 install" pyenv install 3.13.3 --skip-existing
    track "Python 3.13.3 set global" pyenv global 3.13.3
  else
    fail "pyenv not available — run 'pyenv install 3.13.3 && pyenv global 3.13.3' after restarting"
  fi
}

# ── 12. Syncthing ────────────────────────────────────────────────────────────
step_syncthing() {
  mkdir -p "$HOME/Sync/secrets"
  if ! grep -qx ".DS_Store" "$HOME/Sync/.stignore" 2>/dev/null; then
    echo ".DS_Store" >> "$HOME/Sync/.stignore"
    info "Syncthing: added .DS_Store to .stignore"
  else
    skip "Syncthing: .stignore already configured"
  fi
  info "~/Sync structure ready"

  if [[ -f "$HOME/Sync/link-saves.sh" ]]; then
    if ask "Create game save symlinks (link-saves.sh)?"; then
      track "Game save symlinks" bash "$HOME/Sync/link-saves.sh"
    else
      skip "Game save symlinks"
    fi
  else
    warn "~/Sync/link-saves.sh not found — run it manually after Syncthing connects"
  fi

  info "Launch Syncthing from Applications to finish device pairing"
}

# ── 13. Optional Apps ────────────────────────────────────────────────────────
prompt_install_cask() {
  local cask="$1" label="$2"
  if ask "Install $label?" N; then
    track "Optional: $label" brew install --cask "$cask"
  else
    skip "$label"
  fi
}

step_optional_apps() {
  prompt_install_cask "ollama"             "Ollama (local LLM runner)"
  prompt_install_cask "epic-games"         "Epic Games Launcher"
  prompt_install_cask "altserver"          "AltServer (iOS sideloading)"
  prompt_install_cask "fontforge"          "FontForge (font editor)"
  prompt_install_cask "unraid-usb-creator" "Unraid USB Creator"
}

# ── 14. CLI Auth ──────────────────────────────────────────────────────────────
step_cli_auth() {
  if command -v gh &>/dev/null; then
    if gh auth status &>/dev/null; then
      skip "GitHub CLI already authenticated"
    elif ask "Log in to GitHub CLI?"; then
      track "GitHub CLI login" gh auth login
    else
      skip "GitHub CLI login"
    fi
  fi

  if command -v cf &>/dev/null; then
    if cf whoami &>/dev/null 2>&1; then
      skip "Cloudflare CLI already authenticated"
    elif ask "Log in to Cloudflare CLI?"; then
      if track "Cloudflare CLI login" cf login; then
        mkdir -p "$HOME/.config/cf/completions"
        track "Cloudflare CLI completions" \
          bash -c "cf completion zsh > \"$HOME/.config/cf/completions/_cf.zsh\""
      fi
    else
      skip "Cloudflare CLI login"
    fi
  fi

  local atuin_cmd
  atuin_cmd=$(command -v atuin 2>/dev/null || echo "$HOME/.atuin/bin/atuin")
  if [[ -x "$atuin_cmd" ]]; then
    if "$atuin_cmd" account info &>/dev/null 2>&1; then
      skip "Atuin already authenticated"
    elif ask "Log in to Atuin (history sync)?"; then
      track "Atuin login" "$atuin_cmd" login
    else
      skip "Atuin login"
    fi
  fi
}

# ══════════════════════════════════════════════════════════════════════════════
# Run
# ══════════════════════════════════════════════════════════════════════════════
run_step "Personal Configuration"       step_personal
run_step "Xcode Command Line Tools"     step_xcode
run_step "Homebrew"                     step_homebrew
run_step "Homebrew Packages (Brewfile)" step_brewfile
run_step "Oh My Zsh"                    step_omz
run_step "Powerlevel10k"                step_p10k
run_step "Atuin"                        step_atuin
run_step "Dotfile Symlinks"             step_dotfiles
run_step "VSCode Settings & Extensions" step_vscode
run_step "macOS Defaults"               step_macos
run_step "Node (Volta)"                 step_node
run_step "Python (pyenv)"               step_python
run_step "Syncthing"                    step_syncthing
run_step "Optional Apps"                step_optional_apps
run_step "CLI Auth"                     step_cli_auth

# ── Summary ───────────────────────────────────────────────────────────────────
section "Summary"
echo ""
if [[ ${#FAILURES[@]} -eq 0 ]]; then
  info "All steps completed successfully."
else
  error "${#FAILURES[@]} step(s) failed:"
  for f in "${FAILURES[@]}"; do
    echo -e "    ${RED}✗${NC} $f"
  done
  echo ""
  warn "Re-run install.sh to retry, or fix the above manually."
fi

if [[ ${#SKIPPED[@]} -gt 0 ]]; then
  echo ""
  skip "Skipped ${#SKIPPED[@]} step(s):"
  for s in "${SKIPPED[@]}"; do
    echo -e "    ${BLUE}↩${NC} $s"
  done
fi

echo ""
info "Manual steps remaining:"
echo "  • Generate SSH key: ssh-keygen -t ed25519 -C "your@email.com"
  •   Then add to GitHub: gh auth login (handles this) or paste ~/.ssh/id_ed25519.pub
  •   And add to any servers: ssh-copy-id user@host"
echo "  • iTerm2: Preferences → Profiles → Text → Font → MesloLGS NF"
echo "  • Sign in: Docker, NordVPN, Tailscale, Google Drive, GitHub Desktop,"
echo "             GitKraken, Spotify, Discord, Logi Options+"
echo "  • Syncthing: open app → add remote device → share ~/Sync folder"
echo "  • Neovim: run 'nvim' once to trigger lazy.nvim plugin install"
echo ""
