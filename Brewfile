tap "homebrew/bundle"
brew "mas"                  # Mac App Store CLI
cask "syncthing-app"        # P2P file sync (saves + secrets), menu bar app

# --- Shell & Terminal ---
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"
brew "fzf"
brew "zoxide"           # smarter cd
brew "tmux"             # terminal multiplexer (style: tmux/style.conf)
brew "atuin"            # shell history sync
brew "carapace"         # multi-shell completions

# --- Prompt ---
# powerlevel10k installed via oh-my-zsh plugin, but font via cask below

# --- Version Managers ---
brew "volta"            # Node + global JS tools; follows each project's pinned version
brew "pyenv"
brew "pyenv-virtualenv"

# --- Core Dev Tools ---
brew "git"
brew "gh"               # GitHub CLI
brew "neovim"
brew "jq"
brew "tree"
brew "ncdu"             # disk usage
brew "wget"
brew "pv"               # pipe viewer
brew "rename"
brew "coreutils"
brew "p7zip"
brew "cmake"
brew "ninja"
brew "deno"
brew "cocoapods"
brew "ghidra"           # reverse engineering

# --- Network / Cloud ---
brew "nmap"
brew "wireshark"

# --- Media / Utilities ---
brew "ffmpeg"
brew "imagemagick"
brew "yt-dlp"

# --- Languages / Runtimes ---
brew "lua"
brew "luajit"
brew "ruby"
brew "gradle"

# --- Java ---
brew "openjdk"
brew "openjdk@21"

# --- Containers / Infrastructure ---
brew "docker"
brew "docker-completion"
brew "caddy"

# ============================================================
# Casks — GUI Applications
# ============================================================

# --- Terminal ---
cask "iterm2"

# --- Editors / IDEs ---
cask "visual-studio-code"
cask "cursor"
cask "claude-code"          # Claude Code CLI

# --- Dev Tools ---
cask "docker"
cask "postman"
cask "tableplus"
cask "dbeaver-community" # universal DB GUI
cask "github-desktop"
cask "gitkraken"

# --- Productivity / Utilities ---
cask "rectangle"        # window manager
cask "itsycal"          # menu-bar calendar
cask "keepingyouawake"  # prevent sleep
cask "the-unarchiver"
cask "google-drive"
cask "logi-options-plus" # Logitech mouse/keyboard config
cask "raspberry-pi-imager"

# --- VPN / Network ---
cask "nordvpn"
cask "tailscale"
cask "wireguard"        # also available on App Store

# --- Browsers ---
cask "firefox"
cask "google-chrome"

# --- Communication ---
cask "discord"
cask "spotify"

# --- Media ---
cask "vlc"

# --- Creative / Maker ---
cask "blender"
cask "gimp"
cask "inkscape"
cask "prusaslicer"
cask "openscad"

# --- Networking / Security ---
cask "wireshark"

# --- Fonts (for Powerlevel10k / Nerd Fonts) ---
cask "font-meslo-lg-nerd-font"

# ============================================================
# Mac App Store (requires: mas, and being signed into App Store)
# ============================================================
# Skipped when HOMEBREW_DOTFILES_SKIP_MAS is set (install.sh asks), e.g. on machines
# where the App Store is unavailable or managed.
unless ENV["HOMEBREW_DOTFILES_SKIP_MAS"]
  mas "iMovie",      id: 408981434
  mas "Keynote",     id: 409183694
  mas "Pages",       id: 409201541
  mas "Numbers",     id: 409203825
  mas "GarageBand",  id: 682658836
  mas "Xcode",       id: 497799835
  mas "Developer",   id: 640199958
end
