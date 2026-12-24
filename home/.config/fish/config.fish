if status is-interactive
    # Commands to run in interactive sessions can go here
    macchina
    fish_config theme choose solarized --color-theme=light
    set fish_greeting
end

set NPROC "$(sysctl -n hw.logicalcpu)"

set -gx EDITOR nvim


# add user installs to PATH
fish_add_path -g    \
    "$HOME/go/bin" "$HOME/.cargo/bin" "$HOME/.bun/bin"          \
    "$(brew --prefix rustup)/bin" "$(brew --prefix rsync)/bin"
fish_add_path -g "$HOME/.local/bin"  # but let `.local/bin` override them all

# https://github.com/fish-shell/fish-shell/issues/2090#issuecomment-421833616
set -q MANPATH || set MANPATH ''  # initializes MANPATH
set -gx MANPATH $MANPATH "$(brew --prefix rsync)/share/man"

# pyenv
set -gx PYENV_ROOT "$HOME/.pyenv"
fish_add_path -g "$PYENV_ROOT/bin"
pyenv init - fish | source
set -gx PYTHON_CONFIGURE_OPTS '--enable-optimizations --with-lto'
set -gx PYTHON_CFLAGS '-mcpu=native'
set -gx MAKE_OPTS "-j$NPROC"

# build parallelism
set -gx CMAKE_BUILD_PARALLEL_LEVEL "$NPROC"
set -gx MAKEFLAGS "-j$NPROC"

# build compile database
set -gx CMAKE_EXPORT_COMPILE_COMMANDS ON

# BATS
set -gx BATS_LIB_PATH /opt/homebrew/lib

# dynamic linker
set -gx DYLD_FALLBACK_LIBRARY_PATH "$HOME"/.local/lib
