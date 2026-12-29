<div align="center">

# NixOS Configuration with Hyprland

This repository is the living blueprint of my desktops, crafted with [NixOS](https://nixos.org/) and [Hyprland](https://hyprland.org/). It's a constantly evolving, **multi-host** flake designed for a lightweight, keyboard-driven, and visually cohesive Wayland desktop experience with Home Manager, comprehensive dotfiles, and a clean capability-based architecture.

</div>

<div align="center">

[![NixOS](https://img.shields.io/badge/NixOS-26.11-blue?logo=nixos&style=for-the-badge)](https://nixos.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-Window%20Manager-8c8cff?logo=linux&style=for-the-badge)](https://hyprland.org/)
[![Flakes](https://img.shields.io/badge/Nix-Flakes-blueviolet?logo=nixos&style=for-the-badge)](https://nixos.wiki/wiki/Flakes)
[![Home Manager](https://img.shields.io/badge/Home%20Manager-Enabled-brightgreen?logo=nixos&style=for-the-badge)](https://github.com/nix-community/home-manager)
[![Catppuccin](https://img.shields.io/badge/Catppuccin-Mocha-f5c2e7?logo=catppuccin&style=for-the-badge)](https://catppuccin.com/)

</div>

> **A Friendly Disclaimer:**  
> I'm a NixOS and Linux customisation enthusiast, not an expert. This setup is my learning playground and is guaranteed to contain experiments, quirks, and maybe even a few dragons. Please use it as inspiration, but always double-check before adopting anything critical for your own system!

---

## Table of Contents
- [What's Inside? A Look at the Tech Stack](#-whats-inside-nixos-hyprland-tech-stack)
- [Blueprint: How It's All Organised](#️-nixos-configuration-structure--organization)
- [Multi-Host Architecture: `host.*` & `user.*`](#-multi-host-architecture-host--user)
- [Project-Based Development Workflow](#-project-based-development-workflow)
- [Configuration Documentation](#-configuration-documentation)
- [The Heart of the Look: Theming](#-the-heart-of-the-look-official-catppuccin-theming)
- [Package Management Strategy](#-package-management-strategy)
- [Secrets Management](#-secrets-management)
- [GPU Configuration](#️-gpu-configuration)
- [Installation Guide](#-installation-guide)
- [Adapting This Repo to a New Host](#-adapting-this-repo-to-a-new-host)
- [Troubleshooting & FAQ](#-troubleshooting--faq)
- [A Glimpse of the Desktop](#-a-glimpse-of-the-desktop)
- [Acknowledgements](#-acknowledgements)
- [Licence](#-licence)

---

## ✨ What's Inside? NixOS Hyprland Tech Stack

This NixOS configuration brings together carefully chosen tools to create a seamless Wayland desktop environment optimised for developers and power users.

| Category          | Component                                                                                              |
| ----------------- | ------------------------------------------------------------------------------------------------------ |
| **Core System**   | **OS:** [NixOS](https://nixos.org/) 26.11 │ **WM:** [Hyprland](./home/hyprland.nix)
| **Login**         | **Display Manager:** [SDDM](./modules/sddm.nix) (Wayland/kwin greeter, Catppuccin Mocha) |
| **Visuals**       | **Bar:** [Waybar](./home/waybar.nix) │ **Lock Screen:** [Hyprlock](./home/hyprlock.nix) │ **Wallpaper:** [awww](./home/service.nix) (animated) |
| **Terminal & Shell** | **Terminal:** [Kitty](./home/kitty.nix) │ **Shell:** [Zsh](./home/shell.nix) + [Oh My Zsh](https://ohmyz.sh/) │ **Prompt:** [Starship](https://starship.rs/) |
| **Tooling**       | **Launcher:** [Wofi](./home/wofi.nix) │ **Power Menu:** [wlogout](./home/wlogout.nix) │ **Notifications:** [Mako](https://github.com/emersion/mako) │ **File Manager:** [Thunar](https://docs.xfce.org/xfce/thunar/start) |
| **Apps**          | **Editors:** [Neovim](./home/neovim.nix), [VS Code](./home/vscode.nix) │ **Browsers:** [Brave & Firefox](./home/browsers.nix) │ **Notes:** Obsidian │ **Passwords:** 1Password, Bitwarden │ **Media:** VLC, Loupe |
| **Per-Host Profiles** | **Gaming** (Steam, Proton, gamescope) and **Development** (toolchains, AWS and Kubernetes CLIs, AI CLIs) toggled per machine via `host.gaming` / `host.development` |

*...plus custom scripts (screenshot, keyboard-layout indicator, wallpaper rotation, temperature sensors), hand-picked fonts, and countless quality-of-life tweaks!*

---

## 🗺️ NixOS Configuration Structure & Organization

This flake is structured as a **multi-host** configuration: shared logic lives in `modules/`, each machine declares only what makes it unique under `hosts/<name>/`, and all user-level dotfiles live in `home/`.

```
.
├── flake.nix                    # ❄️ Entrypoint: inputs + nixosConfigurations
│
├── modules/                     # 🧩 Shared, host-agnostic system modules
│   ├── common.nix               # ⚙️ The base everything imports: Nix, networking, audio,
│   │                            #     Hyprland, graphics, fonts, Home Manager wiring
│   ├── host.nix                 # 🏷️ `host.*` options schema (machine capabilities)
│   ├── user.nix                 # 👤 `user.*` options schema (identity / git)
│   ├── sddm.nix                 # 🔐 SDDM display manager + Catppuccin greeter
│   ├── snap.nix                 # 📦 Snap support (nix-snapd)
│   └── flatpak.nix              # 📦 Flatpak support
│
├── hosts/                       # 💻 Per-machine configuration
│   ├── thinpad/                 #     Lenovo ThinkPad T450s (UEFI, systemd-boot, Intel); same files as thiccpad
│   └── thiccpad/                #     Lenovo ThinkPad X230 (coreboot+SeaBIOS, GRUB legacy, Intel)
│       ├── configuration.nix    #     Machine-unique: bootloader, TLP/thermald, firewall
│       ├── host.nix             #     Concrete host.* values (intel, dev profile, gb,us layout)
│       ├── user.nix             #     Concrete user.* values (identity)
│       ├── system-packages.nix  #     Extra system packages unique to this host
│       ├── hardware-configuration.nix  # 🛠️ Auto-generated by NixOS
│       └── home/                #     (optional) Host-specific home-manager modules, auto-imported
│
├── home/                        # 🧑‍💻 User-specific application configs (dotfiles)
│   ├── hyprland.nix             # 🪟 Window manager rules and keybindings
│   ├── waybar.nix               # 📊 Status bar modules and styling
│   ├── packages.nix             # 📦 User packages (capability-gated via osConfig.host.*)
│   ├── scripts.nix              # 📜 Custom shell scripts (screenshot, kb-layout, dev-init…)
│   ├── shell.nix / git.nix / direnv.nix
│   ├── kitty.nix / vscode.nix / neovim.nix / browsers.nix
│   ├── 1password.nix / bitwarden.nix / pyprland.nix
│   ├── wofi.nix / wlogout.nix / hyprlock.nix / service.nix / theme.nix
│   └── environment.nix / default-apps.nix
│
├── dev-templates/               # 🚀 Project-specific development environments
│   ├── python-ml/  python-web/  nodejs/
│
├── theme/theme.nix              # 🎨 Fallback colours for non-Catppuccin apps
└── wallpapers/                  # 🖼️ Wallpapers (also feeds the SDDM background)
```

---

## 🧱 Multi-Host Architecture: `host.*` & `user.*`

The core idea behind this fork is that **shared modules should never hardcode a hostname, username, or hardware assumption**. Instead, two small typed option schemas describe each machine, and the shared modules branch on those values.

### `host.*` — what the machine *is* ([`modules/host.nix`](./modules/host.nix))

| Option | Type | Purpose |
|--------|------|---------|
| `hostname` | str | `networking.hostName` |
| `timezone` / `locale` | str | `time.timeZone` / `i18n.defaultLocale` |
| `keyboardLayout` / `keyboardVariant` | str | Single source of truth for XKB — feeds X/XWayland, the SDDM greeter, **and** Hyprland (`input.kb_layout`). Supports comma-separated lists (e.g. `"gb,us"`). |
| `consoleKeyMap` | str | TTY keymap (naming differs from XKB) |
| `gpu` | enum `intel`/`amd`/`nvidia` | Selects VAAPI driver + GPU monitoring tool |
| `gaming` | bool | Enables Steam/Proton/gamescope and friends |
| `development` | bool | Enables language toolchains + AWS and Kubernetes CLIs + AI coding CLIs |
| `stateVersion` | str | Pinned at install time — do not change casually |

### `user.*` — *who* uses it ([`modules/user.nix`](./modules/user.nix))

`username`, `group`, `homeDirectory`, `fullName`, `email` — the last two also drive the git identity.

### How it's consumed

- **System / NixOS modules** read these via `config.host.*` / `config.user.*`.
- **Home Manager modules** read the *same* system values via `osConfig.host.*` / `osConfig.user.*` (Home Manager runs as a NixOS module, so the system config is threaded in as `osConfig`).

So a host file is tiny and declarative — e.g. [`hosts/thiccpad/host.nix`](./hosts/thiccpad/host.nix):

```nix
host = {
  hostname = "thiccpad";
  timezone = "Europe/Bucharest";
  keyboardLayout = "gb,us";
  consoleKeyMap = "uk";
  gpu = "intel";
  development = true;
  stateVersion = "26.05";
};
```

Everything else (Hyprland, Waybar, audio, fonts, Nix settings, Home Manager imports) comes from [`modules/common.nix`](./modules/common.nix) for free.

### Host-Specific Home Modules

For host-specific home-manager configuration that doesn't belong in the shared `home/` directory, you can create a `home/` directory inside your host folder:

```
hosts/thiccpad/
├── configuration.nix
├── host.nix
├── user.nix
└── home/                    # optional, auto-discovered
    ├── icloud.nix          # auto-imported
    └── work-vpn.nix        # auto-imported
```

Any `.nix` file dropped into `hosts/<hostname>/home/` is automatically imported as a home-manager module — no declaration needed. This keeps host-specific customizations (work tools, hardware-specific apps, etc.) separate from the shared base configuration.

---

## 🚀 Project-Based Development Workflow

This configuration favours **project-specific, reproducible development environments** over heavy system-wide package installation, using Nix flakes and direnv. Global tooling is deliberately lightweight; per-project flakes carry the heavy dependencies.

> The system-wide development toolchain (Python, Node, Go, Rust, compilers, AWS and Kubernetes CLIs, AI coding CLIs) is itself gated behind `host.development` — it only installs on machines that opt in.

**Benefits:**
- ✅ **Faster system rebuilds** — only essential tools installed globally
- ✅ **Project isolation** — each project has its own environment
- ✅ **Reproducible environments** — exact dependencies defined per project
- ✅ **Instant environment switching** — automatic loading via direnv
- ✅ **Shareable setups** — collaborators get identical environments

### Development Templates

Pre-configured environments live in [`dev-templates/`](./dev-templates):

| Template | Use Case | Included Packages |
|----------|----------|-------------------|
| **python-ml** | Machine Learning | numpy, pandas, scikit-learn, matplotlib, jupyter, opencv |
| **python-web** | Web Development | flask, django, fastapi, sqlalchemy, postgresql, redis |
| **nodejs** | JavaScript/TypeScript | nodejs, typescript, eslint, prettier, yarn, pnpm |

### The `dev-init` Workflow

```bash
# Create a new project
mkdir my-ml-project && cd my-ml-project

# Initialize with a template
dev-init python-ml

# direnv loads the environment automatically on cd
python -c "import numpy; print('NumPy ready!')"
```

`dev-init` copies the template's `flake.nix`, writes an `.envrc`, and runs `direnv allow`. Entering the directory loads the environment; leaving it unloads it. VS Code (with the direnv extension) picks the environment up automatically.

The templates are also exposed as **flake templates**, so they work on any machine with Nix — no clone of this repo needed:

```bash
nix flake init -t github:itma96/nixos-config#python-ml
echo "use flake" > .envrc && direnv allow
```

### Creating Custom Templates

```bash
mkdir ~/nixos-config/dev-templates/my-template
$EDITOR ~/nixos-config/dev-templates/my-template/flake.nix   # define devShells.default
sudo nixos-rebuild switch --flake ~/nixos-config   # templates ship with the system
dev-init my-template
```

> `dev-init` and `wallpaper-rotate` read their assets from the built system
> (Nix store), not from the git checkout — so changes to `dev-templates/` or
> `wallpapers/` take effect after a rebuild.

---

## 📚 Configuration Documentation

All configuration files include comprehensive inline documentation to help you understand NixOS-specific patterns and quirks.

### Core System Files
- **[`flake.nix`](./flake.nix)** — inputs (nixpkgs 26.11, nixpkgs-unstable, home-manager, catppuccin) and the `nixosConfigurations` for each host
- **[`modules/common.nix`](./modules/common.nix)** — the shared system base: Nix settings, networking, PipeWire, Hyprland, portals, graphics, fonts, virtualisation, and the Home Manager block
- **[`modules/host.nix`](./modules/host.nix)** / **[`modules/user.nix`](./modules/user.nix)** — the option schemas described above
- **[`modules/sddm.nix`](./modules/sddm.nix)** — SDDM display manager with the Catppuccin Mocha greeter

### Key User Configuration Files
- **[`home/hyprland.nix`](./home/hyprland.nix)** — window rules, keybindings, and laptop Fn/media keys
- **[`home/waybar.nix`](./home/waybar.nix)** — status bar modules (brightness, battery, keyboard-layout indicator, power button…)
- **[`home/packages.nix`](./home/packages.nix)** — user packages by category, capability-gated through `osConfig.host.*`
- **[`home/shell.nix`](./home/shell.nix)** — Zsh with Oh My Zsh, aliases, and shell integrations
- **[`home/theme.nix`](./home/theme.nix)** — GTK/Qt theming and dark-mode preferences

The documentation focuses on **why** things are configured a certain way rather than just **what** each option does, making it easier for others to understand and adapt the configuration.

---

## 🎨 The Heart of the Look: Official Catppuccin Theming

This configuration uses the **official [Catppuccin/nix](https://github.com/catppuccin/nix) modules** for consistent theming across all supported applications.

### Official Catppuccin Integration
- **Centralized theming** via the `catppuccin/nix` flake input
- **System-wide Catppuccin Mocha** (mauve accent) applied consistently
- **Native module support** for Kitty, Neovim, Waybar, Firefox, bat, btop, fzf, and more
- **SDDM greeter** themed with `catppuccin-mocha-mauve`

### Fallback Theme System
[`theme/theme.nix`](./theme/theme.nix) serves as a **fallback** palette for applications without official Catppuccin/nix module support (wofi, etc.). It contains the official Catppuccin Mocha colour definitions for manual theming.

### Global Theme Configuration
Theming is enabled in [`modules/common.nix`](./modules/common.nix)'s Home Manager block:

```nix
catppuccin = {
  enable = true;
  flavor = "mocha";    # Dark theme
};
```

This ensures perfect colour consistency across the entire desktop using the official Catppuccin specifications.

---

## 📦 Package Management Strategy

This configuration uses a **three-tier** approach that balances stability, flexibility, and performance.

#### Tier 1: Essential System Packages (Stable, 26.11)
**Location:** [`modules/common.nix`](./modules/common.nix) and [`home/packages.nix`](./home/packages.nix)
Core desktop functionality and utilities pulled from the stable channel for reliability (file manager, CLI tools, fonts, system services).

#### Tier 2: Applications & Tools (Unstable Channel)
**Location:** [`home/packages.nix`](./home/packages.nix)
Desktop applications that benefit from the latest features (discord, obsidian, screenshot tools, media apps).

#### Tier 3: Development Environments (Project-Specific Flakes)
**Location:** [`dev-templates/`](./dev-templates) and individual projects
Isolated, reproducible per-project dependencies (numpy, pandas, node, etc.).

### Channel Strategy

The flake defines two package sources:
- **`pkgs`** — stable packages from **NixOS 26.11** (system reliability)
- **`pkgs-unstable`** — latest packages from nixos-unstable (features & security), threaded into Home Manager via `extraSpecialArgs`

### Adding Packages

```nix
# In home/packages.nix - add to the appropriate section
(with pkgs; [
  your-stable-package    # Stable channel
]) ++
(with pkgs-unstable; [
  your-latest-package    # Unstable channel
])
```

For development packages, prefer a project-specific flake (`dev-init <template>`) over global installation.

---

## 🔒 Secrets Management

This configuration supports managing sensitive information like API keys through a simple `~/.env` file that the shell sources on startup (bash and zsh).

### Setting Up Secrets

1. **Build your system first** (see the Installation Guide), then create the env file using the helper script:
   ```bash
   create-env
   ```
   This interactive script prompts for each supported variable and only writes the ones you provide.

2. **Or create the file manually:**
   ```bash
   nano ~/.env
   chmod 600 ~/.env
   source ~/.env
   ```
   ```bash
   # ~/.env - User environment variables
   export ANTHROPIC_API_KEY="your-actual-api-key-here"
   ```

### Security Notes
- The `.env` file lives in your writable home directory, **not** in the git repository
- Only variables you explicitly set are included
- `create-env` backs up any existing file before recreating it
- The system works perfectly without the file if you don't need secrets

---

## 🖥️ GPU Configuration

GPU handling is driven by the `host.gpu` enum (`intel` / `amd` / `nvidia`) so each machine gets the right setup without touching shared code:

- **intel** — `modules/common.nix` installs the i965 VAAPI driver (`intel-vaapi-driver`, `libvdpau-va-gl`) and sets `LIBVA_DRIVER_NAME=i965`. Works out of the box.
- **amd** — works out of the box via mesa; no extra config needed.
- **nvidia** — the proprietary driver stack lives in the host's **own** `configuration.nix`, not in shared modules.

`host.gpu` also selects the matching GPU monitor (`nvtopPackages.<gpu>`).

> For non-Intel machines, put the vendor-specific driver stack (e.g. the NVIDIA proprietary driver, 32-bit support, any undervolting service) in that host's own `configuration.nix` — keep it out of the shared modules.

---

## 🚀 Installation Guide

> **Prerequisite:** A running NixOS system with flakes enabled.

### Step 1: Clone the Repository

```bash
git clone https://github.com/itma96/nixos-config.git ~/nixos-config
cd ~/nixos-config
```

### Step 2: Provide Your Hardware Config

Each host needs a `hardware-configuration.nix` generated for *your* machine:

```bash
sudo nixos-generate-config --show-hardware-config > hosts/<your-host>/hardware-configuration.nix
```

(See [Adapting This Repo to a New Host](#-adapting-this-repo-to-a-new-host) for the full set of files.)

### Step 3: Rebuild the System

Build a host by name (e.g `thiccpad`):

```bash
sudo nixos-rebuild switch --flake ~/nixos-config#thiccpad
```

> Prefer pointing `--flake` at the repo path rather than symlinking `/etc/nixos`, so the cloned folder stays the single source of truth.

### Step 4: Configure Environment Variables (Optional)

After the first build, set up secrets if you need them:

```bash
create-env          # interactive helper
# or: nano ~/.env && chmod 600 ~/.env && source ~/.env
```

### Step 5: Test the Development Workflow (if `host.development` is enabled)

```bash
dev-init                          # list available templates
mkdir ~/test-ml && cd ~/test-ml
dev-init python-ml
python -c "import numpy, pandas; print('✅ ML environment working!')"
```

---

## 🧩 Adapting This Repo to a New Host

Because all machine-specific facts live in `host.*` / `user.*`, adding a machine is mechanical:

1. **Create the host directory** `hosts/<name>/` with:
   - `hardware-configuration.nix` — generated by `nixos-generate-config`
   - `host.nix` — your `host.*` values (hostname, gpu, layout, profiles, `stateVersion`)
   - `user.nix` — your `user.*` values (username, full name, email)
   - `configuration.nix` — imports the four files above **plus** `../../modules/common.nix`, then adds only machine-unique bits (bootloader, drivers, firewall ports)
   - `system-packages.nix` — extra packages (can be empty)
   - `home/` — (optional) host-specific home-manager modules, auto-imported

2. **Register it in [`flake.nix`](./flake.nix)** under `nixosConfigurations`:
   ```nix
   <name> = nixpkgs.lib.nixosSystem {
     inherit system;
     specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
     modules = [
       ./hosts/<name>/configuration.nix
       home-manager.nixosModules.home-manager
       catppuccin.nixosModules.catppuccin
       inputs.nix-snapd.nixosModules.default
     ];
   };
   ```

3. **Build:** `sudo nixos-rebuild switch --flake ~/nixos-config#<name>`

The `thiccpad` host is the minimal, known-good reference to copy from.

---

## ❔ Troubleshooting & FAQ

### Common Issues

- **"flakes are not enabled" error:** Add to your system configuration:
  ```nix
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  ```
- **`nixos-rebuild` fails:** Carefully read the error output — it usually points to the exact problem (a missing option, a typo, or an evaluation error in a host file).
- **`insufficient permission for .git/objects`:** Running `sudo nixos-rebuild --flake .` makes git touch the tree as root. Fix ownership with:
  ```bash
  sudo chown -R "$(id -un):$(id -gn)" ~/nixos-config/.git
  ```

### Environment & Development

- **Environment variables not available:** Ensure `~/.env` exists with your keys and re-`source` it (or restart the shell).
- **`dev-init` / `create-env` not found:** Rebuild the system to install the scripts (and ensure `host.development = true` for the dev toolchain).
- **direnv not loading automatically:** `direnv allow` in the project, then restart the shell. Verify `.envrc` exists.

### System Management
```bash
# Apply configuration changes (primary method)
sudo nixos-rebuild switch

# Apply with explicit flake path
sudo nixos-rebuild switch --flake ~/nixos-config#thiccpad

# Test changes without applying
sudo nixos-rebuild dry-build

# Build without switching
sudo nixos-rebuild build
```

### Development Workflow
```bash
# Update flake dependencies
nix flake update

# Check flake configuration
nix flake check

# Show flake structure
nix flake show
```

### Maintenance
```bash
# List all system generations (builds)
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system

# Delete specific generations (e.g., 1, 2, 3)
sudo nix-env --delete-generations 1 2 3 --profile /nix/var/nix/profiles/system

# Delete all but current and previous generation
sudo nix-env --delete-generations +2 --profile /nix/var/nix/profiles/system

# Manual cleanup
sudo nix-collect-garbage -d        # System-wide
nix-collect-garbage -d             # User environment

# Force scheduled services
sudo systemctl start nix-gc.service
```

### Files You Can Safely Modify
- `~/.env` — your personal environment variables
- `hosts/<host>/host.nix` / `user.nix` — per-machine capabilities and identity
- `wallpapers/` — add your own (rebuild to pick them up)
- `theme/theme.nix` — fallback colours
- Anything in `home/` — application settings
- `dev-templates/` — your own development environment templates (rebuild to pick them up)

### Files You Should Be Careful With
- `hosts/<host>/hardware-configuration.nix` — generated, specific to your hardware
- `flake.lock` — pins dependency versions; let Nix manage it

---

## 📸 A Glimpse of the Desktop

![A clean desktop layout showing a terminal, a status bar, and a code editor, all consistently themed.](./screenshots/hyprland-layout.png)

---

## 🙏 Acknowledgements

This setup began as a fork of [lawrab/nixos-config](https://github.com/lawrab/nixos-config) before being reworked into a multi-host flake.

---

## 📜 Licence

This configuration is released under the [MIT Licence](./LICENSE). Feel free to fork, adapt, and learn from it, but please do so at your own risk!

<div align="center">

**Happy Hacking!**

</div>
