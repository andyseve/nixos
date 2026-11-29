{ lib, ... }:
{
  mkHomeConfigurations =
    inputs:
    {
      hostConfigs,
      nixosConfigurations,
      darwinConfigurations,
    }:
    let
      mkHostHomes =
        isDarwin: name: systemConfig:
        let
          # WSL outputs use a suffix while sharing the base host settings.
          hostConfig = hostConfigs.${name} or hostConfigs.${lib.removeSuffix "-wsl" name};
        in
        lib.optionalAttrs (lib.hasSuffix "-darwin" hostConfig.system == isDarwin) (
          lib.mergeAttrsList (
            map (
              username:
              let
                user = import ../users/${username}.nix { inherit lib hostConfig; };
                home = user.standaloneHome {
                  inherit inputs hostConfig systemConfig;
                  hostname = name;
                };
              in
              lib.optionalAttrs (user ? standaloneHome && home != null) {
                "${user.username}@${name}" = inputs.home-manager.lib.homeManagerConfiguration {
                  inherit (systemConfig) pkgs;
                  extraSpecialArgs = {
                    inherit hostConfig;
                    upkgs = import inputs.unstable {
                      inherit (hostConfig) system;
                      config.allowUnfree = hostConfig.unfree;
                    };
                  };
                  modules = home.modules ++ [
                    {
                      home.username = lib.mkForce user.username;
                      home.homeDirectory = lib.mkForce systemConfig.config.users.users.${user.username}.home;
                    }
                  ];
                };
              }
            ) hostConfig.users
          )
        );
    in
    lib.concatMapAttrs (mkHostHomes false) nixosConfigurations
    // lib.concatMapAttrs (mkHostHomes true) darwinConfigurations;
}
