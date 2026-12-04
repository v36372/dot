# Neovim

Based on [craftzdog/dotfiles](https://github.com/craftzdog/dotfiles/tree/7c50fa72f64aada314c124cea005fd923e9f5c0f/dot_config/nvim),
with local changes under the `v36372` namespace.

Requires Neovim 0.12+, Git, a C compiler, tree-sitter CLI, Node.js, ripgrep,
fd, and a Nerd Font. Optional integrations use Fish and Lazygit.
Plugins use built-in `vim.pack`; Mason installs language tools.

From the dotfiles repo root:

```sh
dot stow
nvim --headless +MasonToolsInstallSync +qa
nvim --headless -u "${XDG_CONFIG_HOME:-$HOME/.config}/nvim/init.lua" -l tests/nvim-config.lua
```

Upstream bindings: `;f` files, `;r` grep, `sf` Oil explorer, `gd` definition,
`ss`/`sv` splits, `<Space>f` format, `<Space>i` toggle inlay hints.
Theme: Solarized Osaka (transparent).
Copilot requires your own authentication via `:Copilot auth`.
