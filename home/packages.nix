# osConfig is the NixOS system config, passed to home modules by home-manager
# when it runs as a NixOS module. host.* is declared in modules/host.nix.
{pkgs, pkgs-unstable, lib, osConfig, ...}:

{
  home.packages =
    # Core System Utilities (Stable)
    (with pkgs; [
      libnotify          # Desktop notifications
      pwvucontrol        # PipeWire volume control
      btop               # System monitor
      lm_sensors         # Hardware sensors
    ]) ++
    (with pkgs; [ nvtopPackages.${osConfig.host.gpu} ]) ++   # GPU monitor matching host.gpu

    # File Manager (Stable)
    (with pkgs; [
      thunar                 # GUI file manager with drag-and-drop
      thunar-volman          # Automatic device management
      thunar-archive-plugin  # Archive file support
      gnome-text-editor      # Simple GUI text editor
    ]) ++
    
    # CLI Tools (Stable) - themed with Catppuccin
    (with pkgs; [
      eza                # Modern 'ls' replacement
      bat                # Modern 'cat' with syntax highlighting
      fzf                # Fuzzy finder
      zoxide             # Smart 'cd' command
      ripgrep            # Fast grep replacement (rg)
      fd                 # Fast find replacement
      jq                 # JSON processor
      yq                 # YAML processor
      htop               # Interactive process viewer
      tree               # Directory tree visualization
      ncdu               # Disk usage analyzer (interactive)
      tldr               # Simplified man pages
      hyperfine          # CLI benchmarking tool
      gh                 # GitHub CLI
    ]) ++

    # File Management (Stable)
    (with pkgs; [
      unzip              # ZIP archive extraction
      p7zip              # 7-Zip archive support
      rsync              # Efficient file sync
    ]) ++

    # Networking & Debugging (Stable)
    (with pkgs; [
      curl               # HTTP client
      httpie             # Modern HTTP client with better UX
      dnsutils           # DNS tools (dig, nslookup)
      nmap               # Network scanner
      tcpdump            # Packet capture
      mtr                # Network diagnostics (traceroute + ping)
    ]) ++

    # Wayland Utilities (Stable)
    (with pkgs; [
      wev                # Wayland event viewer (debug keybindings)
      wlr-randr          # Display configuration for wlroots
      wdisplays          # GUI for display configuration
      awww               # Animated wallpaper daemon (controlled via CLI)
    ]) ++
    
    # Fonts and Themes (Stable)
    (with pkgs; [
      nerd-fonts.jetbrains-mono  # Programming font with icons
      # papirus-icon-theme - provided by Catppuccin
      libsForQt5.qtstyleplugin-kvantum # Qt theme engine for Catppuccin
      qt6Packages.qtstyleplugin-kvantum # Qt6 theme engine
    ]) ++
    
    # Development Tools (Unstable) - only when host.development is enabled
    (with pkgs-unstable; lib.optionals osConfig.host.development [
      # AI coding assistants
      claude-code        # Anthropic Claude CLI
      codex              # OpenAI Codex CLI

      # Languages & runtimes
      python3            # Python interpreter
      uv                 # Python tool runner (pipx alternative)
      nodejs             # JavaScript runtime
      go                 # Go compiler
      gopls              # Go language server
      delve              # Go debugger
      golangci-lint      # Go linter
      rustup             # Rust toolchain manager (rustc, cargo)
      jdk                # Java Development Kit

      # Cloud & Kubernetes
      awscli2            # AWS CLI (aws command)
      kubectl            # Kubernetes CLI

      # C/C++ toolchain
      gcc                # GNU C/C++ compiler
      gnumake            # Build automation
      cmake              # Cross-platform build system
      pkg-config         # Library discovery helper
    ]) ++

    # Media and Screenshot Tools (Unstable)
    (with pkgs-unstable; [
      grim               # Wayland screenshot tool
      slurp              # Screen area selection
      wl-clipboard       # Wayland clipboard
      cliphist           # Clipboard history manager
      loupe              # Image viewer
    ]) ++
    
    # Gaming (Unstable) - only when host.gaming is enabled
    (with pkgs-unstable; lib.optionals osConfig.host.gaming [
      steam              # Gaming platform
      protonup-qt        # Proton version manager
      gamemode           # Game performance optimization
      gamescope          # Gaming compositor
      vulkan-tools       # Graphics debugging tools
      prismlauncher      # Minecraft launcher (maintained alternative)
      wowup-cf           # World of Warcraft addon manager (CurseForge)
    ]) ++
    
    # Productivity Applications (Unstable)
    (with pkgs-unstable; [
      obsidian
    ]) ++
    
    # Communication (Unstable)
    (with pkgs-unstable; [
      discord            # Voice and text chat
    ]) ++
    
    # Audio Tools (Mixed)
    (with pkgs; [
      alsa-utils         # ALSA utilities (PipeWire compatible)
    ]) ++
    (with pkgs-unstable; [
      ffmpeg-full        # Comprehensive media conversion
      vlc                # Media player with codec support
    ]);
}