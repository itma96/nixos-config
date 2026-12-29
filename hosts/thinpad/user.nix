# hosts/thinpad/user.nix - User identity for this host.
# Overrides values in modules/user.nix; read via config.user.*
# (system) and osConfig.user.* (home-manager).
{
  user = {
    username = "andrei";
    fullName = "itma96";                        # also git user.name
    email = "andrei.ionescu.tautu@gmail.com";   # also git user.email
  };
}
