{ pkgs, lib, ... }:
{
  home.packages =
    import ./common.nix { inherit pkgs; }
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux (import ./linux.nix { inherit pkgs; });
}
