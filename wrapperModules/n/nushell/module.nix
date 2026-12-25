{
  config,
  lib,
  wlib,
  pkgs,
  ...
}:
{
  imports = [ wlib.modules.default ];
  options = {
    "env.nu" = lib.mkOption {
      type = wlib.types.file {
        path = lib.mkOptionDefault config.constructFiles.generatedEnv.path;
      };
      default = { };
      description = ''
        The Nushell environment configuration file.

        Provide either `.content` to inline the file contents or `.path` to reference an existing file.
        This file is placed in the directory passed to Nushell using `--config-home`, and is typically
        used to define environment variables or startup commands that apply to all shells.
      '';
    };
    "config.nu" = lib.mkOption {
      type = wlib.types.file {
        path = lib.mkOptionDefault config.constructFiles.generatedConfig.path;
      };
      default = { };
      description = ''
        The main Nushell configuration file.

        Provide either `.content` to inline the file contents or `.path` to reference an existing file.
        This file is placed in the directory passed to Nushell using `--config-home`, and controls
        general shell behavior, key bindings, and built-in command settings.
      '';
    };
  };

  config.flagSeparator = "=";
  config.flags."--config-home" = dirOf config.constructFiles.generatedConfig.path;
  config.constructFiles.generatedConfig = {
    content = config."config.nu".content;
    relPath = "${config.binName}-config/config.nu";
    builder = lib.mkIf (
      config."config.nu".path != config.constructFiles.generatedConfig.path
    ) ''ln -s ${lib.escapeShellArg "${config."config.nu".path}"} "$2"'';
  };
  config.constructFiles.generatedEnv = {
    content = config."env.nu".content;
    relPath = "${config.binName}-config/env.nu";
    builder = lib.mkIf (
      config."env.nu".path != config.constructFiles.generatedEnv.path
    ) ''ln -s ${lib.escapeShellArg "${config."env.nu".path}"} "$2"'';
  };
  config.passthru.shellPath = "/bin/nu";

  config.wrapperImplementation = "binary";

  config.package = lib.mkDefault pkgs.nushell;

  config.meta.maintainers = [ wlib.maintainers.birdee ];
  config.meta.description = ''
    The directory passed to Nushell using `--config-home` is read-only.
    Set `$env.config.history.path` to keep a command history,
    and set the `--plugin-config` flag to register plugins using `plugin add`.
  '';
}
