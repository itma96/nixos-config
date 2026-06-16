# thiccpad NixOS + Hyprland Migration — Design

- **Date:** 2026-06-16
- **Status:** Approved (pending spec review)
- **Author:** andrei (`itma96`)
- **Repo:** `github.com/itma96/nixos-config` (private) — fork of `lawrab/nixos-config`

## Goal & Context

Adapt this NixOS + Hyprland configuration (originally a desktop config, host
`larry-desktop`) to run as a **daily-driver laptop config** on a corebooted
Lenovo ThinkPad **X230** (Ivy Bridge, Intel HD 4000, ≤16 GB RAM), currently
running the **SeaBIOS** coreboot payload in **legacy/BIOS boot mode**.

Two parallel, decoupled workstreams:

1. **NixOS config migration** — rebase the config onto X230 hardware and turn it
   into a multi-host flake.
2. **coreboot reflash** — rebuild and reflash a newer coreboot with a curated set
   of payloads/features. Independent timeline; never breaks the OS as long as a
   SeaBIOS payload remains.

The user freshly installed NixOS on the X230 (no graphical environment yet) and
is working on the repo from a **WSL2 environment** (not the target machine).
GitHub user is `itma96`; target username `andrei`, hostname & flake output
`thiccpad`.

## Scope

**In scope:** lean daily driver for light/medium programming — legacy GRUB boot,
Intel graphics, Hyprland desktop, networking, audio, ThinkPad power management,
theming, dev tooling (direnv, dev-templates, editors), multi-host flake refactor,
fork/remote topology, coreboot reflash plan.

**Out of scope (dropped/deferred):** NVIDIA (all of it), gaming/Steam/ProtonUp,
ollama/local AI, Minecraft server firewall, GPU undervolting, NAS/NFS-SMB mounts,
network printer drivers. Full-disk encryption and security-attestation firmware
(Heads / GRUB-in-flash + LUKS / TPM measured boot) are documented as future
options only.

## Decisions Made

- **Structure:** multi-host flake on `main` of the user's fork (not a per-machine
  git branch). Machines distinguished by folder + host name, not by branch.
- **Fork topology:** `origin` = `itma96/nixos-config` (private), `upstream` =
  `lawrab/nixos-config` (for occasional cherry-picks of shared additions). Real
  updates come from `nix flake update`, not upstream merges.
- **Boot:** keep SeaBIOS legacy boot; NixOS boots via GRUB in legacy/BIOS mode.
- **coreboot:** decoupled later phase; reflashed image keeps SeaBIOS so the OS
  keeps booting unchanged.
- **Identity/locale:** user `andrei`, hostname/flake `thiccpad`, timezone
  `Europe/Bucharest`, locale `en_GB.UTF-8`, keymap `us`.
- **Relocate `larry-desktop`** into `hosts/larry-desktop/` with only import-path
  fixes (content otherwise preserved) as a low-conflict anchor for upstream
  merges (never built). Shared `sddm.nix` moves to `modules/`.

## Target Repository Layout

```
flake.nix                       # nixosConfigurations.thiccpad AND .larry-desktop
flake.lock
hosts/
  thiccpad/
    configuration.nix           # X230: GRUB-legacy, Intel gfx, TLP, hostname, user
    hardware-configuration.nix  # generated ON the ThinkPad, pasted in
  larry-desktop/                # original config, moved here, import paths fixed
    configuration.nix
    hardware-configuration.nix
    home.nix
    system-packages.nix         # larry-specific (NAS/printing) — stays with larry
    mounts.nix
    ollama.nix
modules/
  common.nix                    # SHARED system + home-manager wiring (parametrized)
  sddm.nix                      # display manager (shared by both hosts)
home/                           # SHARED home-manager user modules — largely unchanged
  hyprland.nix, waybar.nix, wofi.nix, kitty.nix, neovim.nix, vscode.nix, …
theme/ hyprlock/ swww/ wallpapers/ dev-templates/   # SHARED assets — unchanged
```

**Shared vs host-specific split** of today's tangled `configuration.nix`:

| Shared → `modules/common.nix`            | Host-specific → `hosts/*/configuration.nix` |
|------------------------------------------|---------------------------------------------|
| Nix settings, GC, auto-optimise          | Bootloader (GRUB-legacy vs systemd-boot)    |
| pipewire/audio, rtkit                     | Graphics drivers (Intel vs NVIDIA)          |
| `programs.hyprland.enable`, xdg portal    | hostname, swap, user account                |
| zsh, fonts, gnome-keyring, theming        | TLP/thinkfan (X230 only)                     |
| home-manager glue                         | hardware-configuration.nix                  |

## Phase Plan

**Phase 0 — Repo setup** *(done)*
- Renamed `origin`→`upstream`, created private `itma96/nixos-config`, pushed `main`.

**Phase 1 — Multi-host scaffold + bootable base**
- Reorganize into `hosts/` + `modules/`; define both `nixosConfigurations`.
- Move original config untouched into `hosts/larry-desktop/`.
- Create `hosts/thiccpad/configuration.nix`: GRUB legacy bootloader (device =
  the X230's disk, confirmed from hardware config), identity/locale, swap
  reconciliation.
- Paste `hardware-configuration.nix` generated on the ThinkPad.
- Goal: boots to TTY with networking.

**Phase 2 — Graphics (Intel, NVIDIA removed)**
- Strip all NVIDIA (`videoDrivers`, `hardware.nvidia.*`, Coolbits/screenSection,
  nvidia udev rules, `gpu-undervolt` service).
- Intel: rely on auto-loaded `i915`; add VAAPI via `intel-vaapi-driver` (i965,
  correct for Ivy Bridge HD 4000).

**Phase 3 — Desktop**
- Bring up Hyprland + SDDM + audio + theming via shared modules.
- Goal: graphical daily driver.

**Phase 4 — Dev environment**
- direnv, dev-templates, neovim, vscode, git, CLI tools (shared, mostly as-is).

**Phase 5 — ThinkPad power polish**
- `services.tlp.enable` with battery charge thresholds (~start 75% / stop 80%).
- `powerManagement.enable`, keep `fstrim`. Optional `thinkfan`. `brightnessctl`.

**Phase 6 — coreboot reflash** *(OUT of this implementation plan)*
- Handled in a **dedicated separate session** against a separately-cloned
  coreboot repo, not as part of the NixOS implementation plan. Retained below as
  standalone **guidance** only.

**Trim pass** (applied across phases): remove Minecraft firewall ports,
`mounts.nix`, printer drivers + `avahi`; trim `system-packages.nix`
(`nfs-utils`/`cifs-utils`, ghostscript/poppler); grep `home/packages.nix` for
Steam/gaming/ProtonUp and remove. Keep `podman`, NetworkManager, fonts.

## Deploy Workflow

Edit in WSL → `git push` → on the ThinkPad `git pull` →
`sudo nixos-rebuild switch --flake .#thiccpad`. One-time on the ThinkPad: run
`nixos-generate-config` and paste its `hardware-configuration.nix` into
`hosts/thiccpad/`.

## Verification Model

Builds **cannot be verified in the working environment** (WSL2, not the target
machine; no coreboot toolchain run here). The loop for every phase is:

1. Claude generates/edits the Nix code and pushes.
2. The user pulls on the ThinkPad and runs the build
   (`sudo nixos-rebuild switch --flake .#thiccpad`, or `... build`/`... test`
   first for safety).
3. The user **reports the output back** (success, errors, runtime behavior).
4. Claude iterates on failures before moving to the next phase.

Implications: prefer **small, independently buildable increments**; surface
likely-fragile spots (bootloader device, hardware config specifics) early; never
claim a phase "works" — only that it's ready for the user to build and report.

## coreboot Reflash (Phase 6) — Guidance Only

> Not part of the NixOS implementation plan. To be executed later in a dedicated
> session against a separately-cloned coreboot repo. Captured here so that
> session starts with full context.

Guiding principle: **never lose a working boot path.** The reflashed image keeps
a SeaBIOS payload, so legacy-GRUB NixOS keeps booting regardless.

Hardware: X230 has two SPI chips (4 MB + 8 MB = 12 MB).

Procedure:
1. **Back up twice & verify** the current 12 MB flash with `flashrom`; the two
   reads must match. This is the recovery image — nothing proceeds without it.
2. **Build coreboot from source** (Ivy Bridge target) in a Nix dev shell with the
   coreboot toolchain. Extract proprietary blobs (IFD, ME, VGA BIOS) from the
   user's own dump.
3. **Flash internally** if the IFD is unlocked (typical on corebooted X230s).
   Keep an external SPI programmer (CH341A clip / Raspberry Pi) as recovery path.

**Approved build configuration:**
- **Default payload:** SeaBIOS (preserves working legacy boot).
- **Secondary payloads:** edk2/Tianocore (try UEFI) + Memtest86+.
- **Build features:** `libgfxinit` (native graphics init, drops VGA BIOS blob),
  `me_cleaner` (neuter Intel ME), custom bootsplash logo.

**Optional UEFI switch (later):** boot the edk2 payload, then flip
`hosts/thiccpad/` from GRUB-legacy to systemd-boot/UEFI — an isolated, revertible
change because it lives in the host file only.

## Deferred Decisions / Open Questions

- coreboot: exact version/release to target; `me_cleaner` aggressiveness; internal
  vs external flashing decided after inspecting IFD lock state; whether to keep
  edk2 long-term.
- Whether to adopt full-disk encryption later (would unlock GRUB-in-flash + LUKS
  and Heads/TPM measured-boot options).
- Swap sizing: reconcile the repo's 8 GB swapfile vs. any swap partition created
  by the fresh install (decide once the ThinkPad's hardware config is in hand).
- Exact GRUB `device` (disk node) — confirmed from the generated hardware config.

## Success Criteria

- `sudo nixos-rebuild switch --flake .#thiccpad` builds and boots on the X230.
- Boots via SeaBIOS→GRUB legacy; reaches Hyprland via SDDM.
- Networking, audio, backlight, and battery charge thresholds work.
- No NVIDIA/gaming/AI/NAS/printer code remains in the thiccpad path.
- `larry-desktop` host still evaluates (relocated, import paths fixed) for clean
  upstream merges.
- coreboot phase documented and ready to execute independently.
