# Function definition to define users
# Reads settings from ../users/${username}.nix file to generate a nixos module
{ lib, ... }:
{
  mkHomeConfigurations =
    inputs: hostname: hostConfig: pkgs:
    lib.mergeAttrsList (
      map (
        username:
        let
          user = import ../users/${username}.nix { inherit lib hostConfig; };
        in
        lib.optionalAttrs (user ? standaloneHomeModules) {
          "${user.username}@${hostname}" = inputs.home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            extraSpecialArgs = {
              inherit hostConfig;
              upkgs = import inputs.unstable {
                inherit (hostConfig) system;
                config.allowUnfree = hostConfig.unfree;
              };
            };
            modules = user.standaloneHomeModules inputs.home-config ++ [
              {
                home.username = lib.mkForce user.username;
                home.homeDirectory = lib.mkForce (
                  if pkgs.stdenv.isDarwin then "/Users/${user.username}" else "${user.home}/${user.username}"
                );
              }
            ];
          };
        }
      ) hostConfig.users
    );

  mkUser =
    hostConfig: username:
    let
      userConfig = import ../users/${username}.nix { inherit lib hostConfig; };
      mkDefaultUserConfig =
        userConfig:
        {
          isDarwin,
          isNixos,
          pkgs,
          ...
        }:
        {
          users.users.${userConfig.username} = {
            description = userConfig.name;
            shell = pkgs.${userConfig.shell};
            home =
              if isDarwin then "/Users/${userConfig.username}" else "${userConfig.home}/${userConfig.username}";
            packages = [ pkgs.home-manager ];
          }
          // (
            if isNixos then
              {
                isNormalUser = true;
                extraGroups = [ "wheel" ];
              }
            else
              { }
          );
        };
    in
    [
      (if userConfig ? userConfig then userConfig.userConfig else mkDefaultUserConfig userConfig)
      (
        if
          (userConfig ? homeConfig && userConfig ? home-manager-module && userConfig.home-manager-module)
        then
          userConfig.homeConfig
        else
          { }
      )
    ];
}
