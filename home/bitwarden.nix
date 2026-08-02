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

  # Browser integration: Bitwarden native messaging host configuration.
  # This allows the browser extension to communicate with the desktop app.
  # The extension must still be installed manually in the browser.
  home.file.".mozilla/native-messaging-hosts/com.8bit.bitwarden.json".source =
    "${pkgs-unstable.bitwarden-desktop}/lib/mozilla/native-messaging-hosts/com.8bit.bitwarden.json";

  # Chromium-based browsers (Brave, Chrome, Chromium, Edge)
  home.file.".config/BraveSoftware/Brave-Browser/NativeMessagingHosts/com.8bit.bitwarden.json".source =
    "${pkgs-unstable.bitwarden-desktop}/etc/chromium/native-messaging-hosts/com.8bit.bitwarden.json";
  home.file.".config/google-chrome/NativeMessagingHosts/com.8bit.bitwarden.json".source =
    "${pkgs-unstable.bitwarden-desktop}/etc/chromium/native-messaging-hosts/com.8bit.bitwarden.json";
  home.file.".config/chromium/NativeMessagingHosts/com.8bit.bitwarden.json".source =
    "${pkgs-unstable.bitwarden-desktop}/etc/chromium/native-messaging-hosts/com.8bit.bitwarden.json";
}
