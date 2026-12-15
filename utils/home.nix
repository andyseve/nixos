{ lib, ... }:
{
  mkHomeConfigurations =
    home-manager: hostConfigs:
    lib.concatMapAttrs (
      name: systemConfig:
      let
        hostConfig = hostConfigs.${name} or hostConfigs.${lib.removeSuffix "-wsl" name};
      in
      lib.mergeAttrsList (
        map (
          username:
          let
            user = import ../users/${username}.nix { inherit lib hostConfig; };
          in
          lib.optionalAttrs (user ? homeModules) {
            "${user.username}@${name}" = home-manager.lib.homeManagerConfiguration {
              inherit (systemConfig) pkgs;
              extraSpecialArgs = { inherit hostConfig; };
              modules = user.homeModules ++ [
                {
                  home.username = user.username;
                  home.homeDirectory = systemConfig.config.users.users.${user.username}.home;
                }
              ];
            };
          }
        ) hostConfig.users
      )
    );
}
