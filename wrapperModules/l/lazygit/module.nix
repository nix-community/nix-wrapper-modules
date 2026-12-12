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
    mutableConfig = lib.mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to also load a writable, out-of-store config file located at `mutableConfigPath`.

        It is added last, so settings in it take precedence over `settings` and `configs`.
        This allows changing options on the fly, e.g. via `e` in lazygit's status panel.
        The file is created empty if it does not exist yet.

        Changes are picked up when the terminal regains focus.
      '';
    };
    mutableConfigPath = lib.mkOption {
      type = types.str;
      default = "\${CONFIG_DIR:-\${XDG_CONFIG_HOME:-$HOME/.config}/lazygit}/config.yml";
      example = "$HOME/Library/Application Support/lazygit/config.yml";
      description = ''
        Path of the mutable config file used when `mutableConfig` is enabled.

        Expanded at runtime, so environment variables can be used.
        The default mirrors lazygit's own config location on Linux.
        On macOS, lazygit defaults to `~/Library/Application Support/lazygit/config.yml`
        unless `XDG_CONFIG_HOME` is set.
      '';
    };
    configs = lib.mkOption {
      type = types.listOf wlib.types.stringable;
      default = [ ];
      example = [ "$HOME/.config/lazygit/config.yml" ];
      description = ''
        Additional config files passed to lazygit via `--use-config-file`.

        lazygit merges all config files in order, later files taking precedence.
        The file generated from `settings` (if any) always comes first,
        followed by these files in the given order.

        Entries are expanded at runtime, so `$HOME` and other environment
        variables can be used to reference mutable, out-of-store configs.
        Use strings rather than path literals for those, as path literals are copied to the store.

        Every file must exist, otherwise lazygit will refuse to start.
      '';
    };
  };
  config = {
    package = lib.mkDefault pkgs.lazygit;
    flags."--use-config-file" =
      let
        configFiles =
          lib.optional (config.settings != { }) config.constructFiles.generatedConfig.path
          ++ config.configs
          ++ lib.optional config.mutableConfig config.mutableConfigPath;
      in
      lib.mkIf (configFiles != [ ]) {
        data = lib.concatStringsSep "," configFiles;
        esc-fn = wlib.escapeShellArgWithEnv;
      };
    # lazygit errors on missing files passed via --use-config-file, so create it if needed
    runShell = lib.mkIf config.mutableConfig [
      ''
        lazygit_mutable_config=${wlib.escapeShellArgWithEnv config.mutableConfigPath}
        if [ ! -e "$lazygit_mutable_config" ]; then
          mkdir -p "$(dirname "$lazygit_mutable_config")" && touch "$lazygit_mutable_config"
        fi
        unset lazygit_mutable_config
      ''
    ];
    constructFiles = {
      generatedConfig = {
        relPath = "${config.binName}-config.yaml";
        content = builtins.toJSON config.settings;
        builder = ''${pkgs.remarshal}/bin/json2yaml "$1" "$2"'';
      };
    };
    meta.maintainers = [ wlib.maintainers.allen-liaoo ];
  };
}
