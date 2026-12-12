# power-up

Set up a fresh Ubuntu (or Ubuntu-based) machine in one go. `power-up` shows a
menu of the available software, you pick what you want, and it installs the
latest version of each from the vendor's official source. Nothing is installed
through snap.

## Usage

```bash
git clone https://github.com/AmrMonier/power-up.git
cd power-up
./power-up.sh
```

Run it as your normal user, not with `sudo`. It asks for your password once
when it needs it.

| Command | What it does |
|---|---|
| `./power-up.sh` | Show the menu and install what you pick |
| `./power-up.sh --list` | Only print the available software |
| `./power-up.sh --all` | Install everything without asking |

The menu is an arrow-key checklist. Apps you already have are marked `(installed)`.

| Key | Action |
|---|---|
| ↑ / ↓ (or `j` / `k`) | Move |
| ← / → (or `h` / `l`) | Jump to the previous / next section |
| Space | Tick or untick an item |
| `a` / `n` | Select all / none |
| Enter | Confirm |
| `q` or Esc | Quit |

Every other question power-up asks uses the same kind of menu, for example
Node.js version, package managers, Laravel flavours, Docker or RGB choice, and
update / reinstall / skip.

Without an interactive terminal (for example when input is piped), power-up
falls back to typing numbers instead, such as `1 3 5-8`, or `a` for all.

## Available software

Essential packages are always installed: git, wget, curl, gpg, ca-certificates,
lsb-release, software-properties-common, apt-transport-https, jq and unzip.

| # | Software | Category | Source |
|---|---|---|---|
| 1 | Google Chrome | Browsers | Official `.deb` |
| 2 | Brave | Browsers | Brave apt repo |
| 3 | Ghostty | Terminal & Shell | Community `.deb` ([ghostty-ubuntu](https://github.com/mkasberg/ghostty-ubuntu), Ubuntu 24.04+) |
| 4 | Zsh + Oh My Zsh | Terminal & Shell | apt + Oh My Zsh installer |
| 5 | Node.js (NVM) | Development | Latest NVM. You choose LTS or Current, and any of **Yarn / pnpm / Bun**. nodemon and TypeScript are also installed |
| 6 | Claude Code | Development | Anthropic's native installer |
| 7 | Rust | Development | rustup (latest stable) |
| 8 | Go | Development | Latest release from go.dev, in `/usr/local/go` |
| 9 | Laravel | Development | You choose **PHP, Rust and/or Go**; see below |
| 10 | Docker Engine | Development | Docker apt repo (Engine, Buildx, Compose) |
| 11 | Docker Desktop | Development | Latest `.deb` from docker.com |
| 12 | Postman | Development | Latest tarball, installed to `/opt/Postman` |
| 13 | DBeaver CE | Database | DBeaver apt repo |
| 14 | VS Code | Editors | Latest `.deb` + Microsoft apt repo |
| 15 | VSCodium | Editors | Official VSCodium apt repo (open-source VS Code, no Microsoft telemetry) |
| 16 | Sublime Text | Editors | Sublime HQ apt repo |
| 17 | Obsidian | Productivity | Latest `.deb` from [obsidian-releases](https://github.com/obsidianmd/obsidian-releases/releases) |
| 18 | Slack | Communication | Latest `.deb` from Slack |
| 19 | Discord | Communication | Latest `.deb` from Discord |
| 20 | Mailspring | Communication | Latest `.deb` from Mailspring |
| 21 | Steam | Gaming | Valve's official `.deb` + Valve apt repo; enables 32-bit (i386) packages |
| 22 | VLC | Media | Ubuntu archive |
| 23 | OpenRGB | RGB Lighting | Latest AppImage from Codeberg, plus udev rules and the `i2c-dev` module |
| 24 | SignalRGB | RGB Lighting | Linux **beta**; SignalRGB's official installer + apt repo (x86_64 only) |
| 25 | Shell aliases | Config | `clr` → `clear` |

### Laravel

Pick one or more. Each installs only what it needs:

| Option | Installs |
|---|---|
| Laravel PHP | PHP, Composer and the Laravel CLI ([php.new](https://php.new)), plus Node.js |
| Laravel Rust (beta) | Rust ≥ 1.99, Node.js and the Laravel CLI |
| Laravel Go (beta) | Go ≥ 1.27, Node.js and the Laravel CLI |

A toolchain that is already installed is reused. If it's older than the
minimum version, it is updated.

### Docker Engine vs Docker Desktop

They don't conflict as packages, but they run **two separate Docker daemons**.
Images, containers and volumes are not shared, and the `docker` command talks
to one at a time (`docker context use default` or `docker context use desktop-linux`).
If you pick both, power-up asks whether you want Engine only, Desktop only, or both.

### OpenRGB vs SignalRGB

Both control the same RGB hardware, so only one should run at a time. If you
pick both, power-up asks which one you want: OpenRGB (open source, stable),
SignalRGB (Linux beta), or both (never run them at the same time).

## Already installed?

Before installing anything, power-up checks each item you picked. For
anything already installed, it shows the version and asks what to do:

- **Update** to the latest version, where that's possible
- **Remove & reinstall**
- **Skip** and leave it as it is

## Layout

Each package has its own script, grouped by category. You can also run any
script on its own, for example `bash scripts/dev/rust.sh`. It asks the same
"already installed?" question. You can also pass the action directly:
`install`, `update`, `reinstall`, `status` or `version`.

```
power-up.sh                 menu + runner (the software list lives here)
scripts/lib/common.sh       shared helpers (colours, apt, .deb install, rc files)
scripts/lib/menu.sh         arrow-key menus (choose_one / choose_many), no dependencies
scripts/core/               essential packages
scripts/browsers/           chrome, brave
scripts/terminal/           ghostty, zsh
scripts/dev/                nodejs, claude-code, rust, go, laravel, docker-*, postman
scripts/database/           dbeaver
scripts/editors/            vscode, vscodium, sublime-text
scripts/productivity/       obsidian
scripts/communication/      slack, discord, mailspring
scripts/gaming/             steam
scripts/media/              vlc
scripts/rgb/                openrgb, signalrgb
scripts/config/             aliases
```

To add software, copy a similar script, set `NAME` and define `do_install`.
You can also define `is_installed`, `current_version`, `do_update` and
`do_remove`. End the script with `run_installer "$@"`, then add a line to the
`SOFTWARE` list in `power-up.sh`.
