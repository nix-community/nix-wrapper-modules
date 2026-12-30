{
  config,
  pkgs,
  wlib,
  lib,
  ...
}:
let
  types = lib.types;
  yamlFmtType = wlib.types.structuredValueWith {
    nullable = false;
    typeName = "YAML";
  };
in
{
  imports = [ wlib.modules.default ];
  options = {
    settings = lib.mkOption {
      type = yamlFmtType;
      default = { };
      description = ''
        Content of lazygit's config.yml.
        See <https://github.com/jesseduffield/lazygit/blob/master/docs/Config.md>
      '';
    };
    configDrvOutput = lib.mkOption {
      type = types.str;
      default = config.outputName;
      description = ''
        The derivation output name the generated configuration will be output to.
      '';
    };
  };
  config = {
    package = lib.mkDefault pkgs.lazygit;
    flags = {
      "--use-config-file" = lib.mkIf (config.settings != { }) config.constructFiles.generatedConfig.path;
    };
    constructFiles = {
      generatedConfig = {
        relPath = "${config.binName}-config.yaml";
        content = builtins.toJSON config.settings;
        builder = ''${pkgs.remarshal}/bin/json2yaml "$1" "$2"'';
        output = config.configDrvOutput;
      };
    };
    meta.maintainers = [ wlib.maintainers.allen-liaoo ];
  };
}
