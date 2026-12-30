{
  config,
  pkgs,
  wlib,
  lib,
  ...
}:
{
  imports = [
    wlib.modules.default
    (lib.mkRenamedOptionModule [ "tui-settings" ] [ "cli" ]) # Renamed option to match config filename
  ];

  options = {
    settings = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      example = {
        "$schema" = "https://opencode.ai/config.json";
      };
      description = ''
        Main configuration file, written to `opencode-config/opencode.json`, loaded via `OPENCODE_CONFIG_DIR`.
        See <https://opencode.ai/docs/config/> for the documentation.
      '';
    };
    cli = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      example = {
        "$schema" = "https://opencode.ai/v2/cli.json";
      };
      description = ''
        CLI-specific configuration file written to `opencode-config/cli.json`, loaded via `OPENCODE_CONFIG_DIR`.
        See <https://opencode.ai/v2/docs/cli/config> for the documentation.
      '';
    };
  };
  config = {
    meta.maintainers = [
      wlib.maintainers.birdee
      wlib.maintainers.lodwkobku
    ];
    package = lib.mkDefault pkgs.opencode;
    envDefault = {
      OPENCODE_CONFIG_DIR = "${placeholder config.outputName}/opencode-config";
    };
    constructFiles = {
      "opencode.json" = {
        relPath = "opencode-config/opencode.json";
        content = builtins.toJSON config.settings;
      };
      "cli.json" = {
        relPath = "opencode-config/cli.json";
        content = builtins.toJSON config.cli;
      };
    };
  };
}
