# home/bitwarden.nix - Bitwarden password manager with CLI and browser integration.
{ pkgs-unstable, ... }:

{
  home.packages = with pkgs-unstable; [
    bitwarden-desktop  # GUI password manager
    bitwarden-cli      # CLI for vault access (bw command)
  ];

  # Shell completions for the Bitwarden CLI.
  programs.zsh.initContent = ''
    # Bitwarden CLI completions
    eval "$(bw completion --shell zsh)"
  '';

  # Browser integration. When "Allow browser integration" is enabled in the
  # desktop app, it writes the native messaging manifests for Firefox, Chrome
  # and Chromium itself, so those must stay unmanaged. It does not know about
  # Brave, so that manifest is declared here (modelled on the app's own).
  # The extension must still be installed manually in the browser.
  xdg.configFile."BraveSoftware/Brave-Browser/NativeMessagingHosts/com.8bit.bitwarden.json".text =
    builtins.toJSON {
      name = "com.8bit.bitwarden";
      description = "Bitwarden desktop <-> browser bridge";
      path = "${pkgs-unstable.bitwarden-desktop}/libexec/desktop_proxy";
      type = "stdio";
      allowed_origins = [ "chrome-extension://nngceckbapebfimnlniiiahkandclblb/" ];
    };
}
