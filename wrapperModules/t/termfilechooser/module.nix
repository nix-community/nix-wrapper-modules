{
  wlib,
  lib,
  pkgs,
  config,
  ...
}:
{
  imports = [ wlib.modules.default ];
  options = {
    settings = lib.mkOption {
      type =
        with lib.types;
        attrsOf (oneOf [
          int
          wlib.types.stringable
          (listOf wlib.types.stringable)
        ]);
      default = { };
      example = lib.literalExpression ''
        {
          cmd = "yazi-wrapper.sh";
          # cmd = ./custom-wrapper.sh;
          create_help_file = 0;
          default_dir = "$HOME";
          env = [
            "TERMCMD=foot"
            "EDITOR=nvim"
          ];
          open_mode = "suggested";
          save_mode = "last";
        }
      '';
      description = ''
        Configuration of xdg-desktop-portal-termfilechooser.
        See {manpage}`xdg-desktop-portal-termfilechooser(5)`
      '';
    };
  };

  config = {
    package = lib.mkDefault pkgs.xdg-desktop-portal-termfilechooser;

    binDir = "libexec";
    exePath = "libexec/xdg-desktop-portal-termfilechooser";

    filesToPatch = [
      "share/systemd/user/*.service"
      "share/dbus-1/services/*.service"
    ];

    flags."-c" = config.constructFiles.generatedConfig.path;

    constructFiles.generatedConfig = {
      relPath = "${config.binName}-config";
      content = lib.generators.toINI { listsAsDuplicateKeys = true; } { filechooser = config.settings; };
    };

    meta.maintainers = [ wlib.maintainers.yushisora ];
    meta.platforms = lib.platforms.linux;
    meta.description = ''
      Wrapper module for [xdg-desktop-portal-termfilechooser](https://github.com/hunkyburrito/xdg-desktop-portal-termfilechooser).

      To set termfilechooser as the preferred file chooser, either set it up on NixOS module or home-manager module.

      ```nix
      { config, ... }: {
        xdg.portal = {
          enable = true;
          extraPortals = [
            config.wrappers.termfilechooser.wrapper
          ];
          config = {
            <de_or_wm>."org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
          };
        };
      }
      ```
      where `<de_or_wm>` is the name of the current desktop environment or window manager.
    '';
  };
}
