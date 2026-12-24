#!/bin/bash

set -e

BREW_INSTALL_SH="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"


__brew_found() {
    [ -x "$(command -v brew)" ]
}


__pkg_found() {
    __brew_found && brew list --full-name | grep -q "^$1\$"
}


__fish_is_login() {
    [ "${SHELL##*/}" == "fish" ]
}


do_setup() {
    if ! {                                  \
            __brew_found &&                 \
           __pkg_found betterdisplay &&     \
           __pkg_found xquartz &&           \
           __fish_is_login;                 \
    }; then
        __launch_sudoloop_interactive
    fi

    if ! __brew_found; then
        NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL "$BREW_INSTALL_SH")" && \
            eval "$(/opt/homebrew/bin/brew shellenv)"
    else
        brew update
    fi
}


__launch_sudoloop_interactive() {
    sudo -v  # this is interactive, thereafter this function is non-interactive
    while true; do sleep 60; kill -0 $$ 2> /dev/null || exit; sudo -n -v; done &
}


do_root() {
    # add taps
    brew tap oven-sh/bun && brew trust oven-sh/bun
    brew tap bats-core/bats-core && brew trust bats-core/bats-core

    # install build dependencies with brew
    brew install -y \
        openssl@3 readline scdoc sqlite3 xz tcl-tk@8 libb2 zstd zlib pkgconfig

    # install runtime dependencies with brew
    brew install -y \
        bats-assert bats-file bats-support bun font-ia-writer-duo   \
        font-ia-writer-mono font-ia-writer-quattro                  \
        font-jetbrains-mono-nerd-font poppler tree-sitter-cli

    # install applications with brew
    brew install -y \
        audacity bats-core bitwarden-cli betterdisplay cmake claude         \
        dockutil claude-code@latest fd fish gawk gh gimp git-lfs            \
        google-chrome hf htop libreoffice macchina macs-fan-control         \
        markedit neovim netron ninja nrf-connect parallel pipx              \
        probe-rs-tools pyenv qdirstat segger-jlink tailscale-app telnet     \
        raspberry-pi-imager ripgrep rsync rumdl rust rustup windows-app     \
        wireshark-app xquartz yazi zotero

    __install_alacritty

    # set fish as login shell for user (needs sudo to be non-interactive)
    if ! __fish_is_login; then
        sudo chsh -s "$(command -v fish)" "$(id -un)"
    fi
}


__install_alacritty() (
    tmpdir=$(mktemp -d)
    cd "$tmpdir"
    git clone --depth 1 https://github.com/alacritty/alacritty.git
    cd alacritty
    make app
    cp -r target/release/osx/Alacritty.app /Applications/
)


do_user() {
    # install user-local applications
    pipx install compiledb huggingface-hub
    __source_pyenv && pyenv install --skip-existing \
        3.12 3.13 3.13t 3.14 3.14t 3.15 3.15t
    __bun_add_aot ccstatusline
    cargo install mcumgrctl
    gh extension install github/gh-stack

    mkdir -p ~/.cache/ssh  # make folder .ssh/config will expect

    # set up user config
    mkdir -p ~/.config && ln -s -f "$PWD"/home/.config/* ~/.config/
    mkdir -p ~/.ssh && ln -s -f "$PWD"/home/.ssh/* ~/.ssh/
    mkdir -p ~/.claude &&   \
        ln -s -f "$PWD"/home/.claude/CLAUDE.md ~/.claude/ &&    \
        ln -s -f "$PWD"/home/.claude/settings.json ~/.claude/
    mkdir -p ~/.claude/skills &&   \
        ln -s -f "$PWD"/home/.claude/skills/* ~/.claude/skills/
    mkdir -p ~/.pyenv && ln -s -f "$PWD"/home/.pyenv/version ~/.pyenv/

    # declare brew-managed rust to rustup and make it the default
    __source_rustup &&                                              \
        rustup toolchain link system "$(brew --prefix rust)" &&     \
        rustup default system

    # install git.yazi plugin (if not already installed)
    if [ ! -d "$PWD"/home/.config/yazi/plugins/git.yazi ]; then
        ya pkg add yazi-rs/plugins:git
    fi

    git lfs install

    # start with an empty dock
    dockutil --remove all
}


# assumes each package is a bare name and has an executable of the same name
__bun_add_aot() (
    bun add -g --ignore-scripts "$@"  # don't run packages' install scripts

    mkdir -p ~/.local/bin
    cd ~/.bun/install/global  # where bun compile can find the packages
    for pkg in "$@"; do
        bun compile "$pkg" --outfile ~/.local/bin/"$pkg"
    done
)


__source_pyenv() {
    export PYENV_ROOT="$HOME/.pyenv"
    if [ -d "$PYENV_ROOT/bin" ]; then
        export PATH="$PYENV_ROOT/bin:$PATH"
    fi
    eval "$(pyenv init - bash)"

    export PYTHON_CONFIGURE_OPTS='--enable-optimizations --with-lto'
    export PYTHON_CFLAGS='-mcpu=native'
    export MAKE_OPTS="-j$(sysctl -n hw.logicalcpu)"
}


__source_rustup() {
    export PATH="$(brew --prefix rustup)/bin:$PATH"
}


# check if pwd is ~/.dotfiles
if [ ! "$PWD" = "$HOME/.dotfiles" ]; then
    echo "Please run this script from the ~/.dotfiles directory."
    exit 1
fi

do_setup
do_root
do_user
