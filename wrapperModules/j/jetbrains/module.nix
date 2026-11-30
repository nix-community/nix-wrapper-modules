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
    jetbrainsIDE = lib.mkOption {
      type = lib.types.package;
      description = ''
        The JetBrains IDE package to use.
      '';
      example = lib.literalExpression "pkgs.intellij-idea";
    };

    plugins = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = ''
        A list of JetBrains plugin packages to install.

        Nixpkgs does not package JetBrains plugins, however you can use
        third-party sources, such as [nix-jetbrains-plugins](https://github.com/nix-community/nix-jetbrains-plugins).
      '';
    };

    ideaVim = {
      enable = lib.mkEnableOption "the IdeaVim plugin";

      package = lib.mkPackageOption null "IdeaVim" {
        nullable = true;
        default = null;
      };

      ideaVimRC = lib.mkOption {
        type = wlib.types.file {
          path = lib.mkOptionDefault config.constructFiles.ideaVimRC.path;
        };
        description = ''
          The IdeaVim config file.
        '';
      };
    };
  };

  config.package =
    let
      mkIDEWithPlugins = pkgs.jetbrains.plugins.addPlugins;
    in
    mkIDEWithPlugins config.jetbrainsIDE config.plugins;

  config.plugins =
    let
      cond = config.ideaVim.package != null;
      mesg = ''
        `ideaVim.package` must be set when `ideaVim.enable` is true.
      '';
    in
    lib.mkIf config.ideaVim.enable [
      (
        assert lib.assertMsg cond mesg;
        config.ideaVim.package
      )
    ];

  config.constructFiles.ideaVimRC = lib.mkIf config.ideaVim.enable {
    relPath = "ideaVimRC";
    content = config.ideaVim.ideaVimRC.content;
  };

  config.env = lib.mkIf config.ideaVim.enable {
    IDEA_VIM_CUSTOM_VIMRC = config.constructFiles.ideaVimRC.path;
  };

  meta.maintainers = [ wlib.maintainers.ameer ];
}
