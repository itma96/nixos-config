# thiccpad NixOS Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn this single-host NVIDIA/UEFI desktop config into a multi-host flake that boots and runs a lean Hyprland daily driver on a corebooted (SeaBIOS, legacy boot) ThinkPad X230, while leaving the original `larry-desktop` config untouched.

**Architecture:** Add a new `thiccpad` host in `hosts/thiccpad/` plus a shared, parametrized `modules/common.nix`, both reusing the existing `home/` user modules. The original root files (`configuration.nix`, `home.nix`, etc.) stay in place and continue to define `larry-desktop`. Host differences (bootloader, GPU, power, locale) live only in each host file; shared system/home config lives in `modules/common.nix` and the unchanged `home/` leaves.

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

**New files:**
- `hosts/thiccpad/configuration.nix` — X230 host specifics: GRUB-legacy bootloader, Intel graphics, TLP power, timezone, swap, firewall.
- `hosts/thiccpad/hardware-configuration.nix` — generated **on the ThinkPad**, pasted in.
- `modules/common.nix` — shared system + home-manager wiring, parametrized by `username` and `hostname`.

**Modified files:**
- `flake.nix` — add `nixosConfigurations.thiccpad`; keep `larry-desktop` pointing at the untouched root files.
- `home/packages.nix` — make gaming/GPU-monitor packages host-conditional, defaulting to the desktop set so `larry-desktop` behavior is unchanged.

**Untouched (define `larry-desktop`):** root `configuration.nix`, `home.nix`, `system-packages.nix`, `mounts.nix`, `ollama.nix`, `hardware-configuration.nix`.

**Shared leaves reused by both hosts (unchanged):** everything in `home/` (except the conditional edit to `packages.nix`), `sddm.nix`, `theme/`, `hyprlock/`, `swww/`, `wallpapers/`, `dev-templates/`.

---

## Phase 0 — Repo setup (DONE)

- [x] Renamed `origin`→`upstream`, created private `github.com/itma96/nixos-config`, pushed `main`, configured `gh auth setup-git`. Spec committed (`9ebaa5a`).

---

## Task 1: Gather ThinkPad hardware facts (USER action)

**Files:** none (information gathering). Unblocks Tasks 5, 6.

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
These tell us the exact `fileSystems`, whether a swap partition exists, and the installer's current bootloader settings.

- [ ] **Step 4: Report back**

Paste Steps 2–3 output into the session. No commit.

---

## Task 2: Rewrite `flake.nix` for multi-host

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

        # --- Original desktop config: parked, untouched (NVIDIA/UEFI) ---
        larry-desktop = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs pkgs-unstable theme catppuccin; };
          modules = [
            ./configuration.nix
            home-manager.nixosModules.home-manager
            catppuccin.nixosModules.catppuccin
          ];
        };
      };
    };
}
```

Note: the original `nixConfig` CUDA binary-cache block is dropped (no CUDA on either active build path). If `larry-desktop`'s `ollama.nix` is ever enabled and built, re-add it then.

- [ ] **Step 2: Verify (deferred to Task 8 build)**

No local Nix; evaluation is checked during the Task 8 build on the ThinkPad.

- [ ] **Step 3: Commit**

```bash
git add flake.nix
git commit -m "flake: add thiccpad host alongside parked larry-desktop"
```

---

## Task 3: Create `modules/common.nix`

**Files:**
- Create: `modules/common.nix`

- [ ] **Step 1: Write `modules/common.nix`**

```nix
# modules/common.nix - Shared system + home-manager config, parametrized per host.
{ config, pkgs, pkgs-unstable, theme, catppuccin, username, hostname, ... }:

{
  imports = [
    ../sddm.nix   # SDDM display manager (shared, host-agnostic)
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
        ../home/gtk.nix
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

## Task 4: Make `home/packages.nix` host-aware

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

Replace this line in the "Core System Utilities" block:
```nix
      nvtopPackages.nvidia # GPU monitoring for btop
```
with:
```nix
    ]) ++
    (with pkgs; lib.optionals isDesktop [ nvtopPackages.nvidia ]) ++  # desktop GPU monitor
    (with pkgs; lib.optionals (!isDesktop) [ nvtopPackages.intel ]) ++ # laptop GPU monitor
    (with pkgs; [
```
(This splits the original `(with pkgs; [ ... ])` block; ensure the result is `libnotify pwvucontrol btop lm_sensors` in the first list, then the two conditional lists, then the File Manager block continues unchanged.)

- [ ] **Step 3: Make the gaming block conditional**

Replace:
```nix
    # Gaming (Unstable - Latest Compatibility)
    (with pkgs-unstable; [
      steam              # Gaming platform
      protonup-qt        # Proton version manager
      gamemode           # Game performance optimization
      gamescope          # Gaming compositor
      vulkan-tools       # Graphics debugging tools
      prismlauncher      # Minecraft launcher (maintained alternative)
      wowup-cf           # World of Warcraft addon manager (CurseForge)
      r2modman           # Thunderstore mod manager (Risk of Rain 2, Lethal Company, etc.)
    ]) ++
```
with:
```nix
    # Gaming (Unstable) - desktop only
    (with pkgs-unstable; lib.optionals isDesktop [
      steam              # Gaming platform
      protonup-qt        # Proton version manager
      gamemode           # Game performance optimization
      gamescope          # Gaming compositor
      vulkan-tools       # Graphics debugging tools
      prismlauncher      # Minecraft launcher (maintained alternative)
      wowup-cf           # World of Warcraft addon manager (CurseForge)
      r2modman           # Thunderstore mod manager (Risk of Rain 2, Lethal Company, etc.)
    ]) ++
```

- [ ] **Step 4: Commit**

```bash
git add home/packages.nix
git commit -m "home/packages: host-conditional gaming + GPU monitor (default preserves larry-desktop)"
```

---

## Task 5: Add `hosts/thiccpad/hardware-configuration.nix`

**Files:**
- Create: `hosts/thiccpad/hardware-configuration.nix`

Depends on Task 1 Step 3 output.

- [ ] **Step 1: Create the file from the ThinkPad's generated config**

Paste the exact contents of the ThinkPad's `/etc/nixos/hardware-configuration.nix` (from Task 1) into `hosts/thiccpad/hardware-configuration.nix`, unmodified. It will contain the real `fileSystems."/"` UUID, any swap partition, and `boot.initrd.availableKernelModules` for this machine.

- [ ] **Step 2: Note the swap situation**

If the file contains a `swapDevices = [ ... ]` entry, the machine has a swap partition — Task 6 leaves swap to this file. If it has no swap, Task 6 adds a swapfile.

- [ ] **Step 3: Commit**

```bash
git add hosts/thiccpad/hardware-configuration.nix
git commit -m "hosts/thiccpad: add hardware-configuration from ThinkPad"
```

---

## Task 6: Create `hosts/thiccpad/configuration.nix`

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

- [ ] **Step 2: Reconcile swap with Task 5**

If `hosts/thiccpad/hardware-configuration.nix` already lists a `swapDevices` partition, remove the `swapDevices = [{ ... }];` block above to avoid a double definition.

- [ ] **Step 3: Commit**

```bash
git add hosts/thiccpad/configuration.nix
git commit -m "hosts/thiccpad: add X230 host config (GRUB-legacy, Intel, TLP)"
```

---

## Task 7: Push the scaffold

**Files:** none.

- [ ] **Step 1: Push**

```bash
git push origin main
```
Expected: all commits land on `github.com/itma96/nixos-config`.

---

## Task 8: First build on the ThinkPad (USER action, iterative)

**Files:** none (verification + fixups).

- [ ] **Step 1: Pull on the ThinkPad**

```bash
cd ~/nixos-config && git pull
```

- [ ] **Step 2: Build only (safe)**

```bash
sudo nixos-rebuild build --flake .#thiccpad
```
Expected: completes with no error and a `./result` symlink. **Report any error verbatim.** Claude fixes and you re-pull/rebuild before continuing.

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
Expected: GRUB installs to the disk; on reboot the X230 boots the new system via SeaBIOS→GRUB. **Report whether it boots.** If it does not boot, recover by selecting the previous generation in GRUB (or boot a USB and re-run with a corrected `device`), then report.

---

## Task 9: Post-boot verification checklist (USER action)

**Files:** none.

- [ ] **Step 1: Run checks and report each result**

```bash
# Desktop: did you reach SDDM and log into Hyprland?  (visual confirm)
# Network:
nmcli device status
# Audio (should list PipeWire sinks):
wpctl status
# Backlight keys / control:
brightnessctl info
# Battery charge thresholds applied:
sudo tlp-stat -b | grep -i charge
# Intel VAAPI working:
nix-shell -p libva-utils --run vainfo 2>&1 | head -20
```
Expected: Hyprland desktop loads; network device managed; audio sinks present; backlight controllable; charge thresholds show 75/80; `vainfo` reports the `i965`/iHD driver with H264 profiles. **Report anything that fails.**

---

## Task 10: Targeted fixups (Claude, iterative — apply only what Task 8/9 reports)

**Files:** `hosts/thiccpad/configuration.nix` (most likely).

Apply only the items the reports actually require; each is a concrete known remedy, not a placeholder.

- [ ] **A: GRUB device wrong / install failed.** Symptom: `nixos-rebuild boot` errors installing GRUB, or machine won't boot. Fix: set `boot.loader.grub.device` to the correct whole-disk node from `lsblk` (e.g. `/dev/nvme0n1` or the actual SATA node), re-commit, re-`boot`.

- [ ] **B: Charge thresholds not applied.** Symptom: `tlp-stat -b` shows thresholds unset/unsupported. Fix: add the `acpi_call` kernel module so TLP can write thresholds:
```nix
  boot.extraModulePackages = [ config.boot.kernelPackages.acpi_call ];
  boot.kernelModules = [ "acpi_call" ];
```

- [ ] **C: Double swap definition.** Symptom: build error about `swapDevices` defined twice. Fix: remove the `swapDevices` block from `hosts/thiccpad/configuration.nix` (the partition in `hardware-configuration.nix` wins).

- [ ] **D: VAAPI driver mismatch.** Symptom: `vainfo` fails to load `i965`. Fix: drop `environment.variables.LIBVA_DRIVER_NAME` (let it auto-select), or switch the package to `intel-media-driver` with `LIBVA_DRIVER_NAME = "iHD"`. Re-test `vainfo`.

- [ ] **E: Commit + push each fix**
```bash
git add -A && git commit -m "thiccpad: <fix>" && git push origin main
```

---

## Task 11: Stabilize

**Files:** `docs/superpowers/specs/2026-06-16-thiccpad-nixos-migration-design.md`.

- [ ] **Step 1: Tag the first working generation**

After Task 9 passes, on the ThinkPad confirm `sudo nixos-rebuild switch --flake .#thiccpad` (promote the tested config) succeeds.

- [ ] **Step 2: Update spec status**

Set the spec's `Status:` to `Phase 1–5 complete (daily driver booting)`; commit and push:
```bash
git add -A && git commit -m "docs: mark NixOS migration daily-driver milestone complete" && git push origin main
```

---

## Out of scope (separate session)

**Phase 6 — coreboot reflash** is intentionally excluded; execute it later in a dedicated session against a separately-cloned coreboot repo, using the "coreboot Reflash" guidance section of the spec.

---

## Self-Review Notes

- **Spec coverage:** multi-host (Tasks 2,3,6) ✓; fork topology (Phase 0) ✓; GRUB legacy (Task 6) ✓; NVIDIA removal — `thiccpad` simply never imports NVIDIA config, and Intel is added (Task 6) ✓; gaming/AI/NAS/printing excluded — `common.nix` omits them and `home/packages.nix` gates gaming (Tasks 3,4) ✓; TLP/power (Task 6) ✓; identity/locale (Tasks 2,3,6) ✓; larry-desktop preserved (left at root, Task 2) ✓; verification model (Tasks 8,9) ✓; coreboot deferred ✓.
- **Deviation from spec layout:** `larry-desktop` kept at repo root (untouched) instead of moved to `hosts/larry-desktop/`; documented at top of plan.
- **Type/name consistency:** `username`/`hostname` specialArgs are produced in `flake.nix` (Task 2) and consumed in `common.nix` (Task 3) and `home/packages.nix` `hostname` arg (Task 4) — names match.
- **External-fact placeholders:** `grub.device` and swap presence depend on Task 1 machine output; both have explicit confirm/adjust steps rather than guessed-final values.
