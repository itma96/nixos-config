# thiccpad NixOS Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn this single-host NVIDIA/UEFI desktop config into a multi-host flake that boots and runs a lean Hyprland daily driver on a corebooted (SeaBIOS, legacy boot) ThinkPad X230, while relocating the original `larry-desktop` config into `hosts/larry-desktop/` (content preserved, imports fixed).

**Architecture:** A new `thiccpad` host in `hosts/thiccpad/` plus a shared, parametrized `modules/common.nix`, both reusing the existing `home/` user modules. The original config moves into `hosts/larry-desktop/` with its relative imports re-pointed; the shared `sddm.nix` moves to `modules/`. Host differences (bootloader, GPU, power, locale) live only in each host file; shared system/home config lives in `modules/common.nix` and the unchanged `home/` leaves.

**Tech Stack:** NixOS 25.05 (flakes), home-manager 25.05, Hyprland, Catppuccin, GRUB (legacy/BIOS), Intel i915 + i965 VAAPI, TLP.

---

## Verification Model (read first)

**Builds cannot be verified in this workspace** — it is WSL2 with no Nix installed, not the target machine. Therefore:

- All `nix`/`nixos-rebuild` verification runs **on the ThinkPad**, performed by the user, who reports the output back. Claude iterates on failures before advancing.
- Claude never claims a phase "works" — only that the code is ready to build.
- Safe build escalation on the ThinkPad, in order, reporting after each:
  1. `sudo nixos-rebuild build --flake .#thiccpad` — builds only, changes nothing.
  2. `sudo nixos-rebuild test --flake .#thiccpad` — activates runtime config **without** touching the bootloader; a reboot fully reverts it. Safe to try the desktop.
  3. `sudo nixos-rebuild boot --flake .#thiccpad` then reboot — writes the GRUB bootloader and activates on next boot. This is the only step that can affect bootability.
- Optional speed-up (not required): install Nix in this WSL via the Determinate installer to run `nix flake check`/`nix eval` for fast syntax/eval checks before pushing. Skipped by default.

## File Structure

**Target layout after this plan:**
```
flake.nix
hosts/
  thiccpad/
    configuration.nix            # NEW: GRUB-legacy, Intel gfx, TLP, timezone, swap
    hardware-configuration.nix   # NEW: generated on the ThinkPad
  larry-desktop/                 # MOVED from repo root, imports fixed
    configuration.nix
    hardware-configuration.nix
    home.nix
    system-packages.nix
    mounts.nix
    ollama.nix
modules/
  common.nix                     # NEW: shared system + home-manager wiring
  sddm.nix                       # MOVED from root (shared by both hosts)
home/                            # SHARED leaves (unchanged except packages.nix)
theme/ hyprlock/ swww/ wallpapers/ dev-templates/   # SHARED, unchanged
```

**Modified files:** `flake.nix`; `home/packages.nix` (host-conditional gaming/GPU-monitor, default preserves `larry-desktop`); `hosts/larry-desktop/configuration.nix` + `hosts/larry-desktop/home.nix` (import-path fixes only).

---

## Phase 0 — Repo setup (DONE)

- [x] Renamed `origin`→`upstream`, created private `github.com/itma96/nixos-config`, pushed `main`, configured `gh auth setup-git`. Spec committed.

---

## Task 1: Gather ThinkPad hardware facts (USER action)

**Files:** none (information gathering). Unblocks Tasks 6, 7.

- [ ] **Step 1: Clone your repo on the ThinkPad**

Run on the ThinkPad:
```bash
nix-shell -p git --run 'git clone https://github.com/itma96/nixos-config ~/nixos-config'
```
Expected: repo cloned to `~/nixos-config`.

- [ ] **Step 2: Capture disk + filesystem layout**

Run on the ThinkPad and report the full output:
```bash
lsblk -f
ls /sys/firmware/efi 2>/dev/null && echo "EFI MODE" || echo "LEGACY BIOS MODE"
free -h
nproc
```
Expected: `LEGACY BIOS MODE` (confirms SeaBIOS legacy boot). Note the disk node holding `/` (e.g. `sda` or `nvme0n1`) — this becomes the GRUB device.

- [ ] **Step 3: Capture the installer-generated configs**

Run on the ThinkPad and report both files verbatim:
```bash
cat /etc/nixos/hardware-configuration.nix
cat /etc/nixos/configuration.nix
```
These reveal the exact `fileSystems`, whether a swap partition exists, and the installer's bootloader settings.

- [ ] **Step 4: Report back**

Paste Steps 2–3 output into the session. No commit.

---

## Task 2: Relocate `larry-desktop` into `hosts/larry-desktop/`

**Files:**
- Move: root `configuration.nix`, `home.nix`, `system-packages.nix`, `mounts.nix`, `ollama.nix`, `hardware-configuration.nix` → `hosts/larry-desktop/`
- Move: root `sddm.nix` → `modules/sddm.nix`
- Modify: `hosts/larry-desktop/configuration.nix`, `hosts/larry-desktop/home.nix` (import paths only)

- [ ] **Step 1: Create directories and move files with git**

```bash
mkdir -p hosts/larry-desktop modules
git mv configuration.nix hosts/larry-desktop/configuration.nix
git mv home.nix hosts/larry-desktop/home.nix
git mv system-packages.nix hosts/larry-desktop/system-packages.nix
git mv mounts.nix hosts/larry-desktop/mounts.nix
git mv ollama.nix hosts/larry-desktop/ollama.nix
git mv hardware-configuration.nix hosts/larry-desktop/hardware-configuration.nix
git mv sddm.nix modules/sddm.nix
```

- [ ] **Step 2: Fix the `sddm` import in `hosts/larry-desktop/configuration.nix`**

In its `imports` list, change:
```nix
    ./sddm.nix # SDDM display manager with Catppuccin theme
```
to:
```nix
    ../../modules/sddm.nix # SDDM display manager with Catppuccin theme
```
(All other imports — `./hardware-configuration.nix`, `./system-packages.nix`, `./mounts.nix`, `./home.nix`, and the commented `# ./ollama.nix` — stay as-is; those files moved alongside.)

- [ ] **Step 3: Fix the home-module import paths in `hosts/larry-desktop/home.nix`**

The home-manager `imports` list uses repo-root-relative paths that are now two levels up. Apply these literal replacements throughout the file:
- `./home/` → `../../home/`
- `./swww/` → `../../swww/`
- `./hyprlock/` → `../../hyprlock/`

After editing, the list reads (catppuccin module line unchanged):
```nix
      catppuccin.homeModules.catppuccin
      ../../home/hyprland.nix
      ../../home/waybar.nix
      ../../home/wofi.nix
      ../../home/wlogout.nix
      ../../swww/swww.nix
      ../../hyprlock/hyprlock.nix
      ../../home/packages.nix
      # ../../home/python.nix
      ../../home/cli-tools.nix
      ../../home/browsers.nix
      ../../home/vscode.nix
      ../../home/neovim.nix
      ../../home/kitty.nix
      ../../home/1password.nix
      ../../home/shell.nix
      ../../home/git.nix
      ../../home/scripts.nix
      ../../home/direnv.nix
      ../../home/environment.nix
      ../../home/default-apps.nix
      ../../home/service.nix
      ../../home/theme.nix
```

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "Relocate larry-desktop into hosts/larry-desktop; move sddm to modules; fix imports"
```

Note: `larry-desktop` is not wired into the flake until Task 3; its evaluation is verified only if/when someone builds it (out of scope here). The moves are content-preserving aside from the listed import-path edits.

---

## Task 3: Rewrite `flake.nix` for multi-host

**Files:**
- Modify: `flake.nix`

- [ ] **Step 1: Replace `flake.nix` with the multi-host version**

```nix
{
  description = "andrei's NixOS configuration (multi-host)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin.url = "github:catppuccin/nix/d75e3fe67f49728cb5035bc791f4b9065ff3a2c9";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, catppuccin, ... }@inputs:
    let
      theme = import ./theme/theme.nix;
      system = "x86_64-linux";
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      nixosConfigurations = {
        # --- Lenovo ThinkPad X230 (coreboot + SeaBIOS, legacy boot) ---
        thiccpad = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs pkgs-unstable theme catppuccin;
            hostname = "thiccpad";
            username = "andrei";
          };
          modules = [
            ./hosts/thiccpad/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
          ];
        };

        # --- Original desktop config: parked (NVIDIA/UEFI), relocated ---
        larry-desktop = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
          modules = [
            ./hosts/larry-desktop/configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
          ];
        };
      };
    };
}
```

Note: the original `nixConfig` CUDA binary-cache block is dropped (no CUDA on either active build path). If `larry-desktop`'s `ollama.nix` is ever enabled and built, re-add it then.

- [ ] **Step 2: Commit**

```bash
git add flake.nix
git commit -m "flake: multi-host (thiccpad + relocated larry-desktop)"
```

---

## Task 4: Create `modules/common.nix`

**Files:**
- Create: `modules/common.nix`

- [ ] **Step 1: Write `modules/common.nix`**

```nix
# modules/common.nix - Shared system + home-manager config, parametrized per host.
{ config, pkgs, pkgs-unstable, theme, catppuccin, username, hostname, ... }:

{
  imports = [
    ./sddm.nix   # SDDM display manager (shared, host-agnostic)
  ];

  networking.hostName = hostname;

  # Networking
  networking.networkmanager.enable = true;
  networking.networkmanager.plugins = with pkgs; [
    networkmanager-openvpn
    networkmanager-openconnect
  ];
  networking.enableIPv6 = false;        # Prevent VPN leaks
  networking.firewall.enable = true;    # Per-host ports added in host files

  services.resolved.enable = true;
  services.upower.enable = true;

  # Locale (timezone is set per-host)
  i18n.defaultLocale = "en_GB.UTF-8";
  console.keyMap = "us";

  # Audio via PipeWire
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # User account (username comes from the flake)
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [ "networkmanager" "wheel" "video" ];
    shell = pkgs.zsh;
  };

  programs.zsh.enable = true;
  programs.ssh.startAgent = false;      # Using 1Password SSH agent

  # Home Manager
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = { inherit pkgs-unstable theme hostname; };
    users.${username} = {
      imports = [
        catppuccin.homeModules.catppuccin
        ../home/hyprland.nix
        ../home/waybar.nix
        ../home/wofi.nix
        ../home/wlogout.nix
        ../swww/swww.nix
        ../hyprlock/hyprlock.nix
        ../home/packages.nix
        ../home/cli-tools.nix
        ../home/browsers.nix
        ../home/vscode.nix
        ../home/neovim.nix
        ../home/kitty.nix
        ../home/1password.nix
        ../home/shell.nix
        ../home/git.nix
        ../home/scripts.nix
        ../home/direnv.nix
        ../home/environment.nix
        ../home/default-apps.nix
        ../home/service.nix
        ../home/theme.nix
      ];
      catppuccin = {
        enable = true;
        flavor = "mocha";
      };
      home.stateVersion = "25.05";
    };
  };

  # Nix configuration
  nix.settings.trusted-users = [ "root" username ];
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.download-buffer-size = 134217728;
  nix.settings.keep-outputs = true;
  nix.settings.keep-derivations = true;
  nix.settings.auto-optimise-store = true;
  nixpkgs.config.allowUnfree = true;

  nix.gc = {
    automatic = true;
    dates = "daily";
    options = "--delete-older-than 7d";   # Less aggressive than the desktop's 3d
  };
  systemd.user.services.nix-gc-user = {
    description = "Nix Garbage Collector (User)";
    script = "${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 7d";
    serviceConfig = { Type = "oneshot"; User = username; };
  };
  systemd.user.timers.nix-gc-user = {
    description = "Nix Garbage Collection Timer (User)";
    wantedBy = [ "timers.target" ];
    timerConfig = { OnCalendar = "daily"; RandomizedDelaySec = "1800"; Persistent = true; };
  };

  system.autoUpgrade.enable = false;

  # Hyprland (Wayland)
  programs.hyprland.enable = true;
  programs.hyprland.xwayland.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = "*";
  };

  security.pam.services.hyprlock = {};
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  services.fstrim.enable = true;

  # Shared graphics enablement (drivers chosen per-host)
  hardware.graphics.enable = true;

  # Lean system packages (no NAS/printing) + fonts
  environment.systemPackages = with pkgs; [
    wireguard-tools
    networkmanagerapplet
    podman
    podman-tui
    podman-compose
    brightnessctl
    git
    wget
    vim
  ];
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  fonts = {
    enableDefaultPackages = true;
    fontconfig = {
      enable = true;
      antialias = true;
      hinting = { enable = true; style = "slight"; };
      subpixel = { rgba = "rgb"; lcdfilter = "default"; };
      defaultFonts = {
        monospace = [ "JetBrainsMono Nerd Font" "JetBrains Mono" ];
        sansSerif = [ "Inter" "DejaVu Sans" ];
        serif = [ "DejaVu Serif" ];
      };
    };
    packages = with pkgs; [
      inter
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-emoji
      source-han-sans
      source-han-serif
    ];
  };

  system.stateVersion = "25.05";
}
```

- [ ] **Step 2: Commit**

```bash
git add modules/common.nix
git commit -m "modules: add shared parametrized common.nix"
```

---

## Task 5: Make `home/packages.nix` host-aware

**Files:**
- Modify: `home/packages.nix`

Goal: gaming + NVIDIA-monitor packages only on `larry-desktop`; Intel GPU monitor on `thiccpad`. A default of `"larry-desktop"` keeps the desktop's behavior identical even though it does not pass `hostname`.

- [ ] **Step 1: Change the module signature**

Replace the first line:
```nix
{pkgs, pkgs-unstable, ...}:
```
with:
```nix
{pkgs, pkgs-unstable, lib, hostname ? "larry-desktop", ...}:

let
  isDesktop = hostname == "larry-desktop";
in
```

- [ ] **Step 2: Make the GPU monitor conditional**

In the "Core System Utilities (Stable)" block, replace:
```nix
      lm_sensors         # Hardware sensors
      nvtopPackages.nvidia # GPU monitoring for btop
    ]) ++
```
with:
```nix
      lm_sensors         # Hardware sensors
    ]) ++
    (with pkgs; lib.optionals isDesktop [ nvtopPackages.nvidia ]) ++   # desktop GPU monitor
    (with pkgs; lib.optionals (!isDesktop) [ nvtopPackages.intel ]) ++ # laptop GPU monitor
```

- [ ] **Step 3: Make the gaming block conditional**

Replace:
```nix
    # Gaming (Unstable - Latest Compatibility)
    (with pkgs-unstable; [
      steam              # Gaming platform
```
with:
```nix
    # Gaming (Unstable) - desktop only
    (with pkgs-unstable; lib.optionals isDesktop [
      steam              # Gaming platform
```
(The closing `]) ++` of that block is unchanged; only the opening line gains `lib.optionals isDesktop`.)

- [ ] **Step 4: Commit**

```bash
git add home/packages.nix
git commit -m "home/packages: host-conditional gaming + GPU monitor (default preserves larry-desktop)"
```

---

## Task 6: Add `hosts/thiccpad/hardware-configuration.nix`

**Files:**
- Create: `hosts/thiccpad/hardware-configuration.nix`

Depends on Task 1 Step 3 output.

- [ ] **Step 1: Create the file from the ThinkPad's generated config**

```bash
mkdir -p hosts/thiccpad
```
Paste the exact contents of the ThinkPad's `/etc/nixos/hardware-configuration.nix` (from Task 1) into `hosts/thiccpad/hardware-configuration.nix`, unmodified. It will contain the real `fileSystems."/"` UUID, any swap partition, and `boot.initrd.availableKernelModules` for this machine.

- [ ] **Step 2: Note the swap situation**

If the file contains a `swapDevices = [ ... ]` entry, the machine has a swap partition — Task 7 leaves swap to this file. If it has no swap, Task 7 adds a swapfile.

- [ ] **Step 3: Commit**

```bash
git add hosts/thiccpad/hardware-configuration.nix
git commit -m "hosts/thiccpad: add hardware-configuration from ThinkPad"
```

---

## Task 7: Create `hosts/thiccpad/configuration.nix`

**Files:**
- Create: `hosts/thiccpad/configuration.nix`

Depends on Task 1 (GRUB device, swap presence).

- [ ] **Step 1: Write the host config**

```nix
# hosts/thiccpad/configuration.nix - Lenovo ThinkPad X230
# coreboot + SeaBIOS payload => legacy/BIOS boot => GRUB on the disk MBR.
{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/common.nix
  ];

  # --- Bootloader: GRUB in legacy/BIOS mode ---
  # SeaBIOS loads the bootloader from the disk's MBR, so GRUB installs to the
  # WHOLE DISK (not a partition). Set this to the disk node holding "/" from
  # Task 1's `lsblk` output (commonly /dev/sda on an X230 SATA SSD).
  boot.loader.grub = {
    enable = true;
    device = "/dev/sda";   # <-- CONFIRM/ADJUST from Task 1
    useOSProber = false;
  };

  # --- Graphics: Intel HD 4000 (Ivy Bridge) ---
  # i915 auto-loads; add VAAPI for hardware video decode.
  hardware.graphics.extraPackages = with pkgs; [
    intel-vaapi-driver     # i965 driver, correct for Ivy Bridge
    libvdpau-va-gl
  ];
  environment.variables.LIBVA_DRIVER_NAME = "i965";

  # --- Locale ---
  time.timeZone = "Europe/Bucharest";

  # --- Power management (ThinkPad) ---
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      # Battery longevity: stop charging at 80%, resume below 75%.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;
    };
  };
  services.thermald.enable = true;
  powerManagement.enable = true;

  # --- Firewall: no extra ports (desktop's Minecraft ports intentionally omitted) ---
  networking.firewall.allowedTCPPorts = [ ];
  networking.firewall.allowedUDPPorts = [ ];

  # --- Swap ---
  # If hardware-configuration.nix already defines a swap partition, DELETE the
  # block below. If there is NO swap, keep it to create an 8GB swapfile.
  swapDevices = [{
    device = "/var/lib/swapfile";
    size = 8 * 1024;  # 8 GB
  }];
}
```

- [ ] **Step 2: Reconcile swap with Task 6**

If `hosts/thiccpad/hardware-configuration.nix` already lists a `swapDevices` partition, remove the `swapDevices = [{ ... }];` block above to avoid a double definition.

- [ ] **Step 3: Commit**

```bash
git add hosts/thiccpad/configuration.nix
git commit -m "hosts/thiccpad: add X230 host config (GRUB-legacy, Intel, TLP)"
```

---

## Task 8: Push the scaffold

**Files:** none.

- [ ] **Step 1: Push**

```bash
git push origin main
```
Expected: all commits land on `github.com/itma96/nixos-config`.

---

## Task 9: First build on the ThinkPad (USER action, iterative)

**Files:** none (verification + fixups).

- [ ] **Step 1: Pull on the ThinkPad**

```bash
cd ~/nixos-config && git pull
```

- [ ] **Step 2: Build only (safe)**

```bash
sudo nixos-rebuild build --flake .#thiccpad
```
Expected: completes with no error and a `./result` symlink. **Report any error verbatim.** Claude fixes; you re-pull/rebuild before continuing.

- [ ] **Step 3: Test activation (safe, no bootloader change)**

```bash
sudo nixos-rebuild test --flake .#thiccpad
```
Expected: activates; SDDM may start. A reboot would fully revert this. **Report result.**

- [ ] **Step 4: Commit the bootloader (the only bootability-affecting step)**

```bash
sudo nixos-rebuild boot --flake .#thiccpad
sudo reboot
```
Expected: GRUB installs to the disk; on reboot the X230 boots via SeaBIOS→GRUB. **Report whether it boots.** If not, recover by selecting the previous generation in GRUB (or boot a USB and re-run with a corrected `device`), then report.

---

## Task 10: Post-boot verification checklist (USER action)

**Files:** none.

- [ ] **Step 1: Run checks and report each result**

```bash
# Desktop: did you reach SDDM and log into Hyprland?  (visual confirm)
nmcli device status                                  # network
wpctl status                                          # audio sinks
brightnessctl info                                    # backlight
sudo tlp-stat -b | grep -i charge                     # battery thresholds (expect 75/80)
nix-shell -p libva-utils --run vainfo 2>&1 | head -20 # Intel VAAPI
```
Expected: Hyprland loads; network managed; audio sinks present; backlight controllable; thresholds 75/80; `vainfo` reports `i965` with H264 profiles. **Report anything that fails.**

---

## Task 11: Targeted fixups (Claude, iterative — apply only what Task 9/10 reports)

**Files:** `hosts/thiccpad/configuration.nix` (most likely).

Apply only what the reports require; each is a concrete known remedy, not a placeholder.

- [ ] **A: GRUB device wrong / install failed.** Set `boot.loader.grub.device` to the correct whole-disk node from `lsblk` (e.g. `/dev/nvme0n1`), re-commit, re-`boot`.

- [ ] **B: Charge thresholds not applied.** Add the `acpi_call` module so TLP can write thresholds:
```nix
  boot.extraModulePackages = [ config.boot.kernelPackages.acpi_call ];
  boot.kernelModules = [ "acpi_call" ];
```

- [ ] **C: Double swap definition.** Remove the `swapDevices` block from `hosts/thiccpad/configuration.nix` (the partition in `hardware-configuration.nix` wins).

- [ ] **D: VAAPI driver mismatch.** Drop `environment.variables.LIBVA_DRIVER_NAME` (auto-select), or switch to `intel-media-driver` with `LIBVA_DRIVER_NAME = "iHD"`; re-test `vainfo`.

- [ ] **E: Commit + push each fix**
```bash
git add -A && git commit -m "thiccpad: <fix>" && git push origin main
```

---

## Task 12: Stabilize

**Files:** `docs/superpowers/specs/2026-06-16-thiccpad-nixos-migration-design.md`.

- [ ] **Step 1: Promote the tested config**

After Task 10 passes, on the ThinkPad run `sudo nixos-rebuild switch --flake .#thiccpad` and confirm success.

- [ ] **Step 2: Update spec status + push**

Set the spec's `Status:` to `Phase 1–5 complete (daily driver booting)`; then:
```bash
git add -A && git commit -m "docs: mark NixOS migration daily-driver milestone complete" && git push origin main
```

---

## Out of scope (separate session)

**Phase 6 — coreboot reflash** is intentionally excluded; execute it later in a dedicated session against a separately-cloned coreboot repo, using the "coreboot Reflash" guidance section of the spec.

---

## Self-Review Notes

- **Spec coverage:** multi-host (Tasks 3,4,7) ✓; larry relocated + imports fixed (Task 2) ✓; sddm → modules (Task 2) ✓; fork topology (Phase 0) ✓; GRUB legacy (Task 7) ✓; NVIDIA removed — `thiccpad` never imports NVIDIA config, Intel added (Task 7) ✓; gaming/AI/NAS/printing excluded via `common.nix` + conditional `home/packages.nix` (Tasks 4,5) ✓; TLP/power (Task 7) ✓; identity/locale (Tasks 3,4,7) ✓; verification model (Tasks 9,10) ✓; coreboot deferred ✓.
- **Type/name consistency:** `username`/`hostname` specialArgs produced in `flake.nix` (Task 3), consumed in `common.nix` (Task 4) and `home/packages.nix` `hostname` arg (Task 5) — names match. `isDesktop` defined and used within Task 5 only.
- **External-fact placeholders:** `grub.device` and swap presence depend on Task 1 machine output; both have explicit confirm/adjust steps rather than guessed-final values.
- **Import-path correctness:** larry moves down two levels → `../../` for `modules/`, `home/`, `swww/`, `hyprlock/`; sibling files (`hardware-configuration.nix`, `system-packages.nix`, `mounts.nix`, `home.nix`) keep `./` (Task 2).
```
