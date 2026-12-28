{ config, pkgs-unstable, ... }:
{
  home.packages = [
    # 1Password packages use underscores in Nix, not hyphens
    pkgs-unstable._1password-cli
    pkgs-unstable._1password-gui
  ];

  # Enable gnome-keyring for 1Password secret storage
  # Only using secrets component - 1Password SSH agent handles SSH keys
  services.gnome-keyring = {
    enable = true;
    components = [ "secrets" ];
  };

  # SSH configuration for 1Password integration
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    # Offer the keys held by the 1Password SSH agent. Do not add
    # IdentitiesOnly here: without a matching IdentityFile it stops ssh from
    # offering any agent key at all.
    settings."*".IdentityAgent = "~/.1password/agent.sock";
  };

  # For tools that talk to the agent directly (ssh-add, git signing). Session
  # variables are quoted, so "~" would not be expanded here.
  home.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/.1password/agent.sock";
}
