# hosts/thiccpad/user.nix - User identity for this host.
# Concrete values for the schema in modules/user.nix; read via config.user.*
# (system) and osConfig.user.* (home-manager).
{
  user = {
    username = "andrei";
    fullName = "Andrei Ionescu-Tautu";          # also git user.name
    email = "andrei.ionescu.tautu@gmail.com";   # also git user.email
  };
}
