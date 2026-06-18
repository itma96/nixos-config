# modules/user.nix - User identity options schema (with sensible defaults).
#
# Declares the `user.*` namespace describing *who* uses the machine (login
# name, group, home, git identity). Separate from host.* (which describes what
# the machine *is*). Read by:
#   - system/NixOS modules via `config.user.*`
#   - home-manager modules via `osConfig.user.*`
#
# Each host supplies its concrete values in its own hosts/<name>/user.nix, e.g.:
#   user = { username = "andrei"; fullName = "Andrei"; email = "a@example.com"; };
{ config, lib, ... }:
{
  options.user = {
    username = lib.mkOption {
      type = lib.types.str;
      description = "Primary login user name (system account + home-manager).";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "users";
      description = "Primary group of the user account.";
    };

    homeDirectory = lib.mkOption {
      type = lib.types.str;
      default = "/home/${config.user.username}";
      description = "Home directory of the user.";
    };

    fullName = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Full/display name (GECOS); also used as git user.name.";
    };

    email = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Email address; used as git user.email.";
    };
  };
}
