{
  pkgs,
  self,
  tlib,
  ...
}:

let
  inherit (tlib)
    areEqual
    fileContains
    isFile
    notFileContains
    test
    ;

  wrapWith =
    module:
    self.wrappers.lazygit.wrap {
      imports = [ module ];
      inherit pkgs;
    };
in
test { wrapper = "lazygit"; } {
  "settings are rendered to YAML and passed to lazygit" =
    let
      wrapper = wrapWith {
        settings = {
          gui.showIcons = true;
          customCommands = [
            {
              key = "C";
              command = "git cz";
              context = "files";
            }
          ];
        };
      };
      configFile = "${wrapper}/lazygit-config.yaml";
    in
    [
      (isFile configFile)
      (fileContains configFile "showIcons: true")
      (fileContains configFile "command: git cz")
      (fileContains "${wrapper}/bin/lazygit" "--use-config-file.*${configFile}")
    ];

  "LG_CONFIG_FILE is appended to the config files" =
    let
      wrapper = wrapWith { settings.gui.showIcons = true; };
      configFile = "${wrapper}/lazygit-config.yaml";
    in
    [
      (fileContains "${wrapper}/bin/lazygit" "${configFile}\\$\\{LG_CONFIG_FILE:\\+,\\$LG_CONFIG_FILE\\}")
    ];

  "without settings no config flag is passed" =
    let
      wrapper = wrapWith { };
    in
    [
      (areEqual [ ] wrapper.configuration.configFiles)
      (notFileContains "${wrapper}/bin/lazygit" "--use-config-file")
    ];

  "configFiles are ordered: settings, user entries, mutable config" =
    let
      wrapper = wrapWith {
        settings.gui.showIcons = true;
        configFiles = [ "/work.yml" ];
        mutableConfig = true;
      };
      cfg = wrapper.configuration;
    in
    [
      (areEqual [
        cfg.constructFiles.generatedConfig.path
        "/work.yml"
        cfg.mutableConfigPath
      ] cfg.configFiles)
    ];

  "configFiles can be fully overridden with mkForce" =
    let
      wrapper = wrapWith (
        { config, lib, ... }:
        {
          settings.gui.showIcons = true;
          mutableConfig = true;
          configFiles = lib.mkForce [
            config.mutableConfigPath
            config.constructFiles.generatedConfig.path
          ];
        }
      );
      cfg = wrapper.configuration;
    in
    [
      (areEqual [
        cfg.mutableConfigPath
        cfg.constructFiles.generatedConfig.path
      ] cfg.configFiles)
    ];
}
