# environment.nix - User environment variables and shell configuration
{ ... }:
{
  # Set session variables for user applications
  home.sessionVariables = {
    # Wayland compatibility
    MOZ_ENABLE_WAYLAND = "1";       # Firefox uses Wayland
    NIXOS_OZONE_WL = "1";           # Chromium/Electron use Wayland

    # Dark mode theming. GTK/Qt dark mode is configured declaratively in
    # home/gtk.nix -- do not set GTK_THEME/QT_STYLE_OVERRIDE here, they
    # override the Catppuccin/kvantum theming.
    BRAVE_FLAGS = "--enable-features=WebUIDarkMode --force-dark-mode";

    # UV Python configuration for NixOS compatibility
    UV_PYTHON_PREFERENCE = "only-system";

    # 1Password SSH agent configuration
    SSH_AUTH_SOCK = "~/.1password/agent.sock";
  };

  # Shell initialization for environment variables
  programs.bash.initExtra = ''
    # Source user environment variables if the file exists
    [ -f ~/.env ] && source ~/.env
  '';
  
  # Note: zsh initialization moved to shell.nix to avoid conflicts
}