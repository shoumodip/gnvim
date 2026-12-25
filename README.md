# GNvim
A GUI for [Neovim](https://neovim.io/) written in [Glos](https://github.com/glos-lang/glos).

## Quick Start
Depends on GLFW, OpenGL, FreeType, HarfBuzz, and FontConfig.

```console
$ glos .
$ ./gnvim
```

## Font
The default fonts are `Iosevka Nerd Font` for the text, and `Roboto` for the
UI. Change them in [`config.glos`](config.glos) if you want.

## Special Keybindings
| Key | Description |
| --- | ----------- |
| <kbd>C-+</kbd> | Increase the font size |
| <kbd>C--</kbd> | Decrease the font size |
| <kbd>C-=</kbd> | Reset the font size to the default |
