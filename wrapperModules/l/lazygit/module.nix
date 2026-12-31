{
  config,
  pkgs,
  wlib,
  lib,
  ...
}:
let
  types = lib.types;
in
{
  imports = [ wlib.modules.default ];
  options = {
    settings = lib.mkOption {
      type = wlib.types.yamlValue;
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

        These settings in it take precedence
        over `settings` and any other entries in `configFiles`.
        This allows changing options on the fly, e.g. via `e` in lazygit's status panel.
        The file is created empty if it does not exist yet.

        Changes are picked up when the terminal regains focus.
      '';
    };
    mutableConfigPath = lib.mkOption {
      type = types.str;
      default =
        let
          configHome =
            if pkgs.stdenv.hostPlatform.isDarwin then "$HOME/Library/Application Support" else "$HOME/.config";
        in
        "\${CONFIG_DIR:-\${XDG_CONFIG_HOME:-${configHome}}/lazygit}/config.yml";
      defaultText = lib.literalMD ''
        `''${CONFIG_DIR:-''${XDG_CONFIG_HOME:-$HOME/.config}/lazygit}/config.yml`,
        with `$HOME/Library/Application Support` instead of `$HOME/.config` on macOS
      '';
      example = "$HOME/.config/lazygit/config.yml";
      description = ''
        Path of the mutable config file used when `mutableConfig` is enabled.

        Expanded at runtime, so environment variables can be used.
        The default mirrors the location where lazygit creates its own config file.
      '';
    };
    configFiles = lib.mkOption {
      type = types.listOf wlib.types.stringable;
      default = [ ];
      example = [ "$HOME/.config/lazygit/work.yml" ];
      description = ''
        Config files passed to lazygit via `--use-config-file`, in this order.
        lazygit merges them, later files taking precedence.

        By default, this list contains:
        - the file generated from `settings` (if non-empty), added via `lib.mkBefore`
        - your own definitions
        - `mutableConfigPath` (if `mutableConfig` is enabled), added via `lib.mkAfter`

        Use `lib.mkForce` to take full control over the list and its order, e.g.:

        ```nix
        configFiles = lib.mkForce [
          config.mutableConfigPath
          config.constructFiles.generatedConfig.path
          "$HOME/my-custom-mutable-config.yaml"
          ./my-custom-in-store-config.yaml
        ];
        ```

        Paths must not contain commas, as lazygit splits the list on them.
        Every file must exist, otherwise lazygit will refuse to start.

        If `LG_CONFIG_FILE` is set at runtime, its files are appended after these,
        so they take precedence. Without this, lazygit would ignore `LG_CONFIG_FILE`
        whenever `--use-config-file` is passed.
        Passing `--use-config-file` on the command line replaces the whole list.
      '';
    };
  };
  config = {
    package = lib.mkDefault pkgs.lazygit;
    configFiles = lib.mkMerge [
      (lib.mkIf (config.settings != { }) (lib.mkBefore [ config.constructFiles.generatedConfig.path ]))
      (lib.mkIf config.mutableConfig (lib.mkAfter [ config.mutableConfigPath ]))
    ];
    flags."--use-config-file" = lib.mkIf (config.configFiles != [ ]) {
      # the flag overrides LG_CONFIG_FILE, so append its files (if set at runtime) instead of dropping them
      data = lib.concatStringsSep "," config.configFiles + "\${LG_CONFIG_FILE:+,$LG_CONFIG_FILE}";
      esc-fn = wlib.escapeShellArgWithEnv;
    };
    # lazygit errors on missing files passed via --use-config-file, so create it if needed
    runShell = lib.mkIf config.mutableConfig [
      ''
        mutable_config=${wlib.escapeShellArgWithEnv config.mutableConfigPath}
        if [ ! -e "$mutable_config" ]; then
          mkdir -p "$(dirname "$mutable_config")" && touch "$mutable_config"
        fi
        unset mutable_config
      ''
    ];
    constructFiles.generatedConfig = {
      format = "yaml";
      value = config.settings;
      relPath = "${config.binName}-config.yaml";
    };
    meta.maintainers = [ wlib.maintainers.allen-liaoo ];
  };
}
