{
  pkgs,
  self,
  tlib,
}:

let
  contentWrapper = self.wrappers.nushell.wrap {
    inherit pkgs;
    "env.nu".content = "print env";
    "config.nu".content = "print config";
  };
  pathWrapper = self.wrappers.nushell.wrap {
    inherit pkgs;
    "env.nu".path = pkgs.writeText "env.nu" "print env";
    "config.nu".path = pkgs.writeText "config.nu" "print config";
  };
in
tlib.test { wrapper = "nushell"; } {
  "nushell wrapper should be created" = ''
    "${contentWrapper}/bin/nu" --version | grep -q "${contentWrapper.version}"
  '';

  "login shell should load config files from content" = ''
    [ "$("${contentWrapper}/bin/nu" --login --commands "")" = "$(printf 'env\nconfig')" ]
  '';

  "login shell should load config files from path" = ''
    [ "$("${pathWrapper}/bin/nu" --login --commands "")" = "$(printf 'env\nconfig')" ]
  '';

  "commands should not load config files" = ''
    [ "$("${contentWrapper}/bin/nu" --commands "print command")" = command ]
  '';

  "scripts should not load config files" = ''
    printf 'print script' > script.nu
    [ "$("${contentWrapper}/bin/nu" script.nu)" = script ]
  '';
}
