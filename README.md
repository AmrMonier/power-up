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

In the menu, type numbers and ranges such as `1 3 5-8`, `a` for all, or `q` to quit.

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
| 8 | Laravel | Development | [php.new](https://php.new): latest PHP, Composer and the Laravel installer |
| 9 | Docker Engine | Development | Docker apt repo (Engine, Buildx, Compose) |
| 10 | Docker Desktop | Development | Latest `.deb` from docker.com |
| 11 | Postman | Development | Latest tarball, installed to `/opt/Postman` |
| 12 | DBeaver CE | Database | DBeaver apt repo |
| 13 | VS Code | Editors | Latest `.deb` + Microsoft apt repo |
| 14 | Sublime Text | Editors | Sublime HQ apt repo |
| 15 | Slack | Communication | Latest `.deb` from Slack |
| 16 | Mailspring | Communication | Latest `.deb` from Mailspring |
| 17 | VLC | Media | Ubuntu archive |
| 18 | Shell aliases | Config | `clr` → `clear` |

## Layout

Each package has its own script, grouped by category. You can also run any
script on its own, for example `bash scripts/dev/rust.sh`.

```
power-up.sh                 menu + runner (the software list lives here)
scripts/lib/common.sh       shared helpers (colours, apt, .deb install, rc files)
scripts/core/               essential packages
scripts/browsers/           chrome, brave
scripts/terminal/           ghostty, zsh
scripts/dev/                nodejs, claude-code, rust, laravel, docker-*, postman
scripts/database/           dbeaver
scripts/editors/            vscode, sublime-text
scripts/communication/      slack, mailspring
scripts/media/              vlc
scripts/config/             aliases
```

To add software, write a script in the right folder (start it with
`source "$(dirname "$0")/../lib/common.sh"`) and add a line to the `SOFTWARE`
list in `power-up.sh`.
