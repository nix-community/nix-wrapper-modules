{
  pkgs,
  self,
  ...
}:

let
  # Fake IDE that reports the `IDEA_VIM_CUSTOM_VIMRC` env var's value.
  fakeIDE =
    (pkgs.writeShellApplication {
      name = "fake-ide";
      runtimeInputs = [ pkgs.coreutils ];
      derivationArgs.version = "fake";
      meta.mainProgram = "fake-ide";
      text = ''
        echo "''${IDEA_VIM_CUSTOM_VIMRC:-UNSET}"
      '';
    }).overrideAttrs
      (old: {
        buildCommand = old.buildCommand + ''
          mkdir -p "$out/fake-ide/plugins"
        '';
      });

  fakeIdeaVim = pkgs.runCommand "fake-ideavim" { } ''
    mkdir -p "$out/lib"
    touch "$out/lib/IdeaVIM-2.49.1.jar"
  '';

  fakeIDEWrappedDefault = self.wrappers.jetbrains.wrap {
    inherit pkgs;
    jetbrainsIDE = fakeIDE;
  };

  fakeIDEWrappedWithIdeaVim = fakeIDEWrappedDefault.wrap {
    ideaVim = {
      enable = true;
      package = fakeIdeaVim;
      ideaVimRC.content = "set relativenumber";
    };
  };

  fakeIDEWrappedWithIdeaVimPluginMissing = fakeIDEWrappedDefault.wrap {
    ideaVim = {
      enable = true;
      ideaVimRC.content = "set relativenumber";
    };
  };

  pluginMissingFails = !(builtins.tryEval fakeIDEWrappedWithIdeaVimPluginMissing.drvPath).success;
in

assert pkgs.lib.assertMsg pluginMissingFails
  "Enabling IdeaVim without `ideaVim.package` should fail evaluation.";

pkgs.runCommand "jetbrains-test" { } ''
  res=$('${fakeIDEWrappedDefault}/bin/fake-ide')

  if ! echo "''${res}" | grep -q 'UNSET'; then
    echo '`IDEA_VIM_CUSTOM_VIMRC` must not be set by default.'
    touch $out
    exit 1
  fi

  res=$('${fakeIDEWrappedWithIdeaVim}/bin/fake-ide')

  if ! cat "''${res}" | grep -q 'set relativenumber'; then
    echo '`IDEA_VIM_CUSTOM_VIMRC` must be set correctly.'
    touch $out
    exit 1
  fi

  touch $out
''
