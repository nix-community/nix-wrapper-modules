{
  wlib,
  lib,
  pkgs,
  config,
  ...
}:
{
  imports = [ wlib.modules.default ];
  options =
    let
      # In this scenario i can't use wlib.types.file because path can also be null
      fileWithOptionalPath = { _prefix, ... }: {
        options = {
          content = lib.mkOption {
            type = lib.types.lines;
            default = "";
            description = ''
              Content of the file specified by `${lib.options.showOption _prefix}`.
              This is a multi-line string that will be written to the Nix store.
            '';
          };
          path = lib.mkOption {
            type = lib.types.nullOr lib.types.path;
            default = null;
            description = ''
              The path to the file specified by `${lib.options.showOption _prefix}`
            '';
          };
        };
      };
    in
    {
      fonts = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = ''
          List of font packages to make available to labwc. The wrapper generates a
          fontconfig configuration file from these packages and sets
          `FONTCONFIG_FILE` so that labwc and the applications it launches can find
          the fonts.
        '';
        example = lib.literalExpression ''
          [
            pkgs.cascadia-code
            pkgs.overpass
          ]'';
      };
      cursor = lib.mkOption {
        type = lib.types.submodule {
          options = {
            path = lib.mkOption {
              type = lib.types.nullOr lib.types.path;
              default = null;
              description = ''
                Path containing one or more cursor theme directories.
                For cursor packages from nixpkgs, this is usually
                `"''${pkgs.somepackage}/share/icons"`.
              '';
              example = lib.literalExpression ''"''${pkgs.oreo-cursors-plus}/share/icons"'';
            };
            theme = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = ''
                Name of the cursor theme to use. It must match a theme in the
                directory configured by `cursor.path`, or a theme already
                installed on your system (not recommended).
              '';
              example = "oreo_blue_cursors";
            };
            size = lib.mkOption {
              type = lib.types.nullOr lib.types.ints.positive;
              default = null;
              description = ''
                Cursor size in pixels.
              '';
              example = 30;
            };
          };
        };
        description = ''
          Cursor settings exported to labwc through the `XCURSOR_PATH`,
          `XCURSOR_THEME`, and `XCURSOR_SIZE` environment variables.
        '';
      };
      labwc-tweaks = lib.mkOption {
        type = lib.types.submodule {
          options = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = ''
                Enable the `labwc-tweaks` GUI labwc config manager.

                This feature is opt-in and disabled by default. See the `labwc-tweaks`
                option description before enabling it.
              '';
            };
            LABWC_CONFIG_DIR = lib.mkOption {
              type = lib.types.addCheck (lib.types.nullOr lib.types.path) (
                x:
                (config.labwc-tweaks.enable -> x != null)
                || throw "`labwc-tweaks.LABWC_CONFIG_DIR` must be set when `labwc-tweaks.enable` is `true`."
              );
              default = null;
              example = lib.literalExpression ''"/home/user/nix-config/labwc"'';
              description = ''
                Directory used by `labwc-tweaks` through its `LABWC_CONFIG_DIR`
                environment variable. It must be an absolute path to an existing,
                writable directory containing labwc config files. `labwc-tweaks` reads
                and writes `rc.xml` and `environment` in this directory.

                This variable is read by `labwc-tweaks` only. Labwc itself does not
                read it.
                To configure `labwc`, use `configFiles."rc.xml".path` and `configFiles."menu.xml".path` options,
                or `configFiles.customConfigPath` option.

                This option must be set when `labwc-tweaks.enable` is `true`.
              '';
            };
          };
        };
        description = ''
          Options for [labwc-tweaks](https://github.com/labwc/labwc-tweaks), the official
          GUI settings application for labwc.

          **This option is disabled by default, read the description before enabling**

          `labwc-tweaks` is designed to read and write labwc config files.
          That means that in order for `labwc-tweaks` to work correctly,
          you need to create your labwc configuration outside of Nix
          and provide it for `labwc` and `labwc-tweaks`.
          Keep in mind that `labwc` and `labwc-tweaks` read config
          files with different methods, and must match with each other.

          For `labwc` you can use one of two methods:
          1. Passing relative paths to `rc.xml` and `menu.xml`
          with `configFiles."rc.xml".path` and `configFiles."menu.xml".path`
          2. Passing path with entire `labwc` config directory using `configFiles.customConfigPath`.

          For `labwc-tweaks` you need to set `labwc-tweaks.LABWC_CONFIG_DIR`
          and pass the **absolute path** that contains config files that you specified for `labwc`

          For example, assuming that your package is in `/home/user/nix-config`
          and your labwc config is in `/home/user/nix-config/labwc`.
          Method 1:
          ```
          configFiles = {
            "rc.xml".path = ./labwc/rc.xml;
            "menu.xml".path = ./labwc/menu.xml;
          };
          labwc-tweaks.LABWC_CONFIG_DIR = "/home/user/nix-config/labwc";
          ```
          Method 2:
          ```
          configFiles.customConfigPath = ./labwc;
          labwc-tweaks.LABWC_CONFIG_DIR = "/home/user/nix-config/labwc";
          ```

          Known issues:
          - Environment variables are managed by the wrapper through `env` option (`env = { ... }`)
            and not through `environment` labwc config file.
            
            When using method 1, you have to mirror changes made in environment file onto that option.
            
            When using method 2, automatically created `environment` file will get loaded, but i still
            don't recommend using it, as it can lead to errors.
        '';
      };
      configFiles = {
        "rc.xml" = lib.mkOption {
          type = lib.types.submodule fileWithOptionalPath;
          default = { };
          description = ''
            The main labwc configuration file. It controls window rules,
            keybindings, themes, and other compositor behavior. Create this file
            with Nix using `content`, or use `path` to point to an existing file.

            For more details, see [all supported configuration elements and attributes](https://github.com/labwc/labwc/blob/master/docs/rc.xml.all) and the [labwc-config man page](https://labwc.github.io/labwc-config.5.html).
          '';
        };
        "menu.xml" = lib.mkOption {
          type = lib.types.submodule fileWithOptionalPath;
          default = { };
          description = ''
            The menu definition used by labwc. It describes the root menu and its
            submenus. Create this file with Nix using `content`, or use `path` to
            point to an existing file.

            For more details, see the [labwc-menu man page](https://labwc.github.io/labwc-menu.5.html) and the [reference file](https://github.com/labwc/labwc/blob/master/docs/menu.xml).
          '';
        };
        autostart = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Commands to run when labwc starts. The wrapper writes them to the generated `autostart` script, separating entries with `&`.";
          example = lib.literalExpression ''
            [
              "''${lib.getExe pkgs.swaybg} -c '#334455'"
              "''${lib.getExe pkgs.kitty} --hold ''${lib.getExe pkgs.fastfetch}"
            ]'';
        };
        shutdown = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Commands to run when labwc exits. The wrapper writes them to the generated `shutdown` script, separating entries with `&`.";
        };
        customConfigPath = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          example = lib.literalExpression "/home/user/nix-config/labwc";
          description = "Custom path to the labwc configuration directory. Setting this option makes labwc ignore files generated by the other `configFiles` options.";
        };
      };
    };

  config = {
    package = lib.mkDefault pkgs.labwc;
    meta.description.pre = ''
      Labwc is a [wlroots](https://gitlab.freedesktop.org/wlroots/wlroots)-based stacking compositor for [Wayland](https://wayland.freedesktop.org/), inspired by [Openbox](https://openbox.org/).

      Labwc can be configured using configuration files stored in the `labwc_config/labwc` directory and loaded via `--config-dir`.
      The most common configuration files can be created through the `configFiles` options:

      - `configFiles."rc.xml"` is the main configuration file. It controls window rules, keybindings, themes, and other compositor behavior.
      - `configFiles."menu.xml"` defines the root menu and its submenus.
      - `configFiles.autostart` and `configFiles.shutdown` take lists of commands to run when labwc starts and exits.

      For configuration guides, see these useful resources:

      - [Getting started page](https://labwc.github.io/getting-started.html)
      - [Labwc man pages](https://labwc.github.io/manual.html)
      - Example configuration files for [rc.xml](https://github.com/labwc/labwc/blob/master/docs/rc.xml.all) and [menu.xml](https://github.com/labwc/labwc/blob/master/docs/menu.xml)

      Useful tips:

      - `configFiles."rc.xml"` and `configFiles."menu.xml"` can be created with Nix using the `content` option, or you can point to existing files using the `path` option.
      - To set environment variables instead of using the `environment` configuration file, use the `env` option (`env = { ... }`) provided by the wrapper.
      - If you ever need to create additional configuration files beyond those provided by `configFiles`, you can create them yourself using `constructFiles`:
      ```nix
      constructFiles.filename = {
        relPath = "labwc_config/labwc/filename";
        content = '''
          # Content
        ''';
      };
      ```
      - To apply changes to files generated by this wrapper you have to rebuild this package. This can be avoided by setting `configFiles.customConfigPath`
      to load an entire config directory from outside the Nix. Keep in mind that this will make `labwc` ignore files generated by `configFiles`.
    '';
    flags."--config-dir" =
      if (config.configFiles.customConfigPath != null) then
        config.configFiles.customConfigPath
      else
        "${placeholder config.outputName}/labwc_config/labwc";

    runtimePkgs = lib.mkIf config.labwc-tweaks.enable [ pkgs.labwc-tweaks ];
    env = {
      FONTCONFIG_FILE = pkgs.makeFontsConf {
        fontDirectories = config.fonts;
      };
      XCURSOR_PATH = lib.mkIf (config.cursor.path != null) config.cursor.path;
      XCURSOR_THEME = lib.mkIf (config.cursor.theme != null) config.cursor.theme;
      XCURSOR_SIZE = lib.mkIf (config.cursor.size != null) (toString config.cursor.size);
      LABWC_CONFIG_DIR = lib.mkIf config.labwc-tweaks.enable config.labwc-tweaks.LABWC_CONFIG_DIR;
    };
    constructFiles =
      let
        createConfigFile =
          { name, option }:
          {
            relPath = "labwc_config/labwc/${name}";
          }
          // (
            if option.path == null then
              {
                content = option.content;
              }
            else
              {
                builder = ''ln -s ${lib.escapeShellArg "${option.path}"} "$2"'';
              }
          );
      in
      {
        "rc.xml" = createConfigFile {
          name = "rc.xml";
          option = config.configFiles."rc.xml";
        };
        "menu.xml" = createConfigFile {
          name = "menu.xml";
          option = config.configFiles."menu.xml";
        };
        autostart = {
          relPath = "labwc_config/labwc/autostart";
          content = (lib.strings.join " & " config.configFiles.autostart);
        };
        shutdown = {
          relPath = "labwc_config/labwc/shutdown";
          content = (lib.strings.join " & " config.configFiles.shutdown);
        };
      };
    meta.maintainers = [ wlib.maintainers.lodwkobku ];
  };
}
