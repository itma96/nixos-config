# hosts/thiccpad/home/herdr.nix - Herdr agent multiplexer.
#
# Herdr is a terminal-based multiplexer for AI coding agents (Claude Code,
# Codex, etc.), allowing you to run multiple agents in parallel sessions.
# https://github.com/ogulcancelik/herdr
{ inputs, ... }:

{
  home.packages = [ inputs.herdr.packages.x86_64-linux.default ];
}
