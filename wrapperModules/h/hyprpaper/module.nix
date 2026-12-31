{
  config,
  wlib,
  lib,
  pkgs,
  ...
}:
{
  imports = [ wlib.modules.default ];

  options = {
    settings = lib.mkOption {
      type = wlib.types.hyprConfValue;

      default = { };

      description = ''
        Configuration for Hyprpaper.
        See <https://wiki.hypr.land/hypr-ecosystem/user/hyprpaper>
      '';

      example = lib.literalExpression ''
        wallpaper = [
          {
            monitor = "DP-3";
            path = "~/wallpapers/";
            fit_mode = "cover";
            timeout = 300;
            order = "ascending";
          }
          {
            monitor = "DP-2";
            path = "~/myFile2.jxl";
            fit_mode = "cover";
          }
          {
            monitor = "";
            path = "~/fallback.jxl";
            fit_mode = "cover";
          }
        ];
      '';
    };

    "hyprpaper.conf" = lib.mkOption {
      type = wlib.types.file {
        path = lib.mkOptionDefault config.constructFiles.generatedConfig.path;

        content = (
          lib.optionalString (config.settings != { }) (
            wlib.generators.toHyprconf {
              attrs = config.settings;

              importantPrefixes = [ "monitor" ];
            }
          )
        );
      };

      default = { };

      description = "Hyprpaper configuration file.";

      example = lib.literalExpression ''
        wallpaper {
          monitor = DP-3
          path = ~/wallpapers/
          fit_mode = cover
          timeout = 300
          order = ascending
        }

        wallpaper {
          monitor = DP-2
          path = ~/myFile2.jxl
          fit_mode = cover
        }

        wallpaper {
          monitor =
          path = ~/fallback.jxl
          fit_mode = cover
        }
      '';
    };
  };

  config = {
    package = lib.mkDefault pkgs.hyprpaper;

    constructFiles.generatedConfig = {
      content = config."hyprpaper.conf".content;
      relPath = "${config.binName}.conf";
    };

    flags = {
      "--config" = config.constructFiles.generatedConfig.path;
    };

    meta = {
      maintainers = [ wlib.maintainers.leafayon ];
      platforms = lib.platforms.linux;
    };
  };
}
