# luxuling/dotfiles

Arch Linux and Hyprland, in a monochrome GrokNight look. The bar is a [Quickshell](https://quickshell.org/) notch. Claude Code and Grok Build show their sessions there.

[![License: MIT](https://img.shields.io/badge/license-MIT-111111?style=flat-square)](./LICENSE)
[![Arch Linux](https://img.shields.io/badge/Arch_Linux-1793D1?style=flat-square&logo=archlinux&logoColor=white)](https://archlinux.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-00AAAE?style=flat-square&logo=hyprland&logoColor=white)](https://hyprland.org/)
[![Stars](https://img.shields.io/github/stars/luxuling/dotfiles?style=flat-square&label=stars)](https://github.com/luxuling/dotfiles/stargazers)

![Desktop](https://raw.githubusercontent.com/luxuling/dotfiles/refs/heads/main/assets/ss.png)

## Stack

Configs live in `packages/`. Each folder is a [GNU Stow](https://www.gnu.org/software/stow/) package.

| Package | What it is |
|---|---|
| `hypr` | [Hyprland](https://hyprland.org/) (Lua config), hyprpaper, [hyprlock](https://github.com/hyprwm/hyprlock) |
| `quickshell` | Notch: notifications, launcher, project picker, settings drawer, reminders, media, coding agents |
| `ghostty` | [Ghostty](https://ghostty.org/) with blur and shaders |
| `zsh`, `starship` | Zsh and the [Starship](https://starship.rs/) prompt |
| `tmux` | [tmux](https://github.com/tmux/tmux), no plugins |
| `nvim` | [Neovim](https://neovim.io/) |
| `wallpapers` | Files in `~/.local/share/wallpapers` |
| `icons` | Every SVG icon once, in `~/.local/share/dotfiles/icons` (Untitled UI, Iconsax, brand marks). The notch loads them from there, and the Bulk icon theme for Dolphin and KDE apps links to them (inherits WhiteSur-dark) |
| `scripts` | `coding` (one tmux session per project) and `mf-recording.sh` |
| `gtk` | Orchis-Grey, retrosmart cursor |
| `kde` | GrokNight color scheme for Dolphin and other KDE apps, qt6ct palette and fonts, KDE file picker (needs `qt6ct`, `xdg-desktop-portal-kde`) |
| `helium` | [Helium](https://helium.computer/) browser flags |
| `git` | Git config and a global ignore |
| `fastfetch` | [fastfetch](https://github.com/fastfetch-cli/fastfetch) |
| `feh`, `mpv` | Shrink big images and videos to fit, never enlarge small ones |

The font is [Maple Mono NF CN](https://github.com/subframe7536/maple-font).

## Keys

The modifier is ALT.

| Key | Action |
|---|---|
| ALT+Return | Ghostty |
| ALT+E | Dolphin |
| ALT+Q | Close the window |
| ALT+Tab | Jump between floating and tiled windows |
| ALT+Ctrl+H/J/K/L | Resize the window |
| ALT+Space | App launcher |
| ALT+T | Project picker |
| ALT+U | Utils menu (clipboard, wallpaper, color picker, keybinds, power) |
| ALT+C | Clipboard history |
| ALT+W | Wallpaper picker |
| ALT+Shift+C | Color picker |
| ALT+/ | Keybinds |
| ALT+Shift+E | Power menu (lock, restart, shut down) |
| ALT+N | Notifications |
| ALT+A | Coding agents |
| ALT+D | Calendar and weather |
| ALT+B | Media player |
| ALT+R | Reminders |
| ALT+I | System stats |
| ALT+O | Sound |
| ALT+Shift+L | Lock |
| ALT+Ctrl+R | Screen recording |
| Print | Region screenshot |
| ALT+Shift+R | Reload the notch and hyprpaper |

Hyprland starts the notch with `qs -c notch`.

## Install

You need `git` and `stow` (`pacman -S git stow`). [`install`](./install) links `packages/` into your home directory.

On a fresh machine, this clones the repo to `~/dotfiles` and links it:

```bash
curl -fsSL https://raw.githubusercontent.com/luxuling/dotfiles/main/install | sh
```

Set `DOTFILES` to clone somewhere else:

```bash
curl -fsSL https://raw.githubusercontent.com/luxuling/dotfiles/main/install | DOTFILES=~/code/dotfiles sh
```

To read the script before it runs, clone first. The directory can have any path and any name:

```bash
git clone https://github.com/luxuling/dotfiles.git /path/to/dotfiles
sh /path/to/dotfiles/install
```

From inside that directory, `./install` does the same thing.

Running `install` again does not clone a second copy and does not pull. After you move the checkout, run it from the new path and it relinks home to that location. It will not replace a real file. When Orchis-Grey is already installed, it also points `~/.config/gtk-4.0/assets` at that theme.

To pick up new commits, pull, then link again. Use your own clone path if it is not `~/dotfiles`:

```bash
git -C ~/dotfiles pull
sh ~/dotfiles/install
```

### Not in the repo

- Zsh plugins, cloned to `~/.zsh/zsh-autosuggestions` and `~/.zsh/zsh-syntax-highlighting`
- Orchis-Grey, and the retrosmart cursor in `~/.local/share/icons`
- Notch tools: `mpg123`, `pw-play`, `cava`, `hyprpicker`, `hyprshot`, `cliphist`, `curl`
- Secrets in `~/.secrets.zsh`, which is git-ignored

### Wallpapers

Drop a file in `packages/wallpapers/.local/share/wallpapers/`. It shows up in the picker right away, because `~/.local/share/wallpapers` links to that folder. hyprpaper and hyprlock read `~/.config/hypr/wallpaper.jpg`, and the picker repoints that link. A first install points it at `default.jpg`. `personal.jpg` in that folder is git-ignored.

## Coding agents

The notch tracks Claude Code sessions and plays a chime when an agent finishes. For Claude Code permission prompts, questions, and plan approval, add this to `~/.claude/settings.json`.

```json
"hooks": {
  "SessionStart": [{ "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "Stop": [{ "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "Notification": [{ "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "SessionEnd": [{ "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "PostToolUse": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "PostToolUseFailure": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 5 }] }],
  "PermissionRequest": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 3600 }] }],
  "PreToolUse": [{ "matcher": "AskUserQuestion|ask_user_question|ExitPlanMode", "hooks": [{ "type": "command", "command": "~/.config/quickshell/notch/agent-hook", "timeout": 3600 }] }]
}
```

For Claude usage in the agent list, set `display.externalUsageWritePath` in `~/.claude/plugins/claude-hud/config.json` to the absolute path of `~/.cache/claude-usage.json`.

### From your phone

Run `/remote-control` in a session, or set `"remoteControlAtStartup": true` in `~/.claude/settings.json`, then open the session in the Claude app under Code. The notch holds permission prompts and questions until you answer them on the desktop, so press `Alt Shift A` (or run `away`) before you leave. Prompts then go straight to the session and reach your phone. Toggle it again when you are back.

For a terminal, enable Tailscale SSH once with `sudo tailscale set --ssh`. From Termux on the phone, run `ssh <user>@<host>`, then `coding <project-dir>` to attach the running tmux session.

## License

MIT. See [LICENSE](./LICENSE).
