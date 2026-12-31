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
    # Renamed to match cli.json in OpenCode v2
    (lib.mkRenamedOptionModule [ "tui-settings" ] [ "cli" ])
  ];

  options = {
    settings = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      example = {
        "$schema" = "https://opencode.ai/config.json";
      };
      description = ''
        Main OpenCode settings, written to `opencode.json` in the wrapper's configuration directory.
        Use it for models, providers, agents, permissions, MCP servers, and other core behavior.

        The wrapper points `OPENCODE_CONFIG_DIR` to that directory by default (unless `OPENCODE_CONFIG_DIR`
        is already set in your environment), so OpenCode loads this file as its global configuration
        instead of reading global settings from `~/.config/opencode`. Project-level `opencode.json`
        files and `OPENCODE_CONFIG` can still override these values.

        See the [OpenCode configuration docs](https://opencode.ai/docs/config/) for available options.
      '';
    };
    cli = lib.mkOption {
      type = wlib.types.structuredValueWith { typeName = "JSON"; };
      default = { };
      example = {
        "$schema" = "https://opencode.ai/v2/cli.json";
      };
      description = ''
        Terminal interface (CLI/TUI) settings, written to `cli.json` in the wrapper's configuration directory.
        Use it for themes, keybindings, scrolling, mouse behavior, and other interface preferences.

        The wrapper points `OPENCODE_CONFIG_DIR` to that directory by default (unless `OPENCODE_CONFIG_DIR`
        is already set in your environment), so OpenCode loads this file as its global `cli.json`.
        OpenCode does not support project-local `cli.json` files.

        Renamed from `tui-settings` to match OpenCode v2's `cli.json`, which replaces v1's `tui.json`
        (`OPENCODE_TUI_CONFIG` is no longer supported). `tui-settings` is still accepted as a deprecated alias.

        See the [OpenCode CLI settings docs](https://opencode.ai/docs/cli/config/) for available options.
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
