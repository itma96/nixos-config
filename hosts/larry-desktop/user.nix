# hosts/larry-desktop/user.nix - User identity for the original desktop owner.
# Concrete values for the schema in modules/user.nix; read via config.user.*
# (system) and osConfig.user.* (home-manager).
{
  user = {
    username = "lrabbets";
    fullName = "Lawrence Rabbets";
    email = "lawrab@users.noreply.github.com";
  };
}
