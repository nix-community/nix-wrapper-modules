{
  pkgs,
  self,
  lib,
  tlib,
  ...
}:
let
  inherit (tlib) test fileContains;
  # Record arguments without starting a graphical terminal.
  stub = pkgs.writeShellScriptBin "kitty" ''
    printf '<%s>\n' "$KITTY_TEST_ENV" "$@"
  '';

  backendTests = lib.genAttrs [ "nix" "shell" "binary" ] (
    wrapperImplementation:
    let
      storeConfig = pkgs.writeText "custom-kitty.conf" "font_size 14";
      wrapper = self.wrappers.kitty.wrap {
        inherit pkgs wrapperImplementation;
        package = stub;
        settings.font_size = 14;
        env.KITTY_TEST_ENV = "preserved";
        wrapperVariants = {
          kitty-alias.exePath = "bin/kitty";
          custom = {
            exePath = "bin/kitty";
            flags."--config" = {
              data = [
                "a b.conf"
                "c'd.conf"
              ];
              esc-fn = arg: lib.escapeShellArg (if arg == "a b.conf" then "escaped path.conf" else arg);
            };
          };
          store-config = {
            exePath = "bin/kitty";
            flags."--config" = {
              data = storeConfig;
              esc-fn =
                arg:
                assert arg == "--config" || lib.isDerivation arg;
                lib.escapeShellArg arg;
            };
          };
          joined = {
            exePath = "bin/kitty";
            flagSeparator = "=";
            flags."--config" = [
              "first.conf"
              "second.conf"
            ];
          };
          no-config = {
            exePath = "bin/kitty";
            flags."--config" = false;
          };
          null-config = {
            exePath = "bin/kitty";
            flags."--config" = null;
          };
          implicit-order = {
            exePath = "bin/kitty";
            flags = {
              "--config" = "first.conf";
              "-c" = "second.conf";
            };
          };
          ordered = {
            exePath = "bin/kitty";
            flags = {
              "--config" = "custom.conf";
              "--title" = {
                data = "before";
                before = [ "--config" ];
              };
              "--class" = {
                data = "after";
                after = [ "--config" ];
              };
            };
          };
        };
      };
      customMain = self.wrappers.kitty.wrap {
        inherit pkgs wrapperImplementation;
        package = stub;
        env.KITTY_TEST_ENV = "preserved";
        flags."--config" = lib.mkForce "original.conf";
        escapingFunction =
          arg: lib.escapeShellArg (if arg == "original.conf" then "custom main.conf" else arg);
      };
      exe = lib.getExe wrapper;
      conf = "${wrapper}/kitty.conf";
      configArgs = [
        "--config"
        conf
      ];
      checkArgs = command: args: expected: {
        cond = ''
          actual=$(${command} ${lib.escapeShellArgs args}) &&
          expected=$(printf '<%s>\n' ${lib.escapeShellArgs ([ "preserved" ] ++ expected)}) &&
          [[ "$actual" == "$expected" ]]
        '';
        msg = "Unexpected arguments from Kitty wrapper (${wrapperImplementation})";
      };
    in
    {
      "generated configuration" = fileContains conf "font_size 14";
      "normal invocations" = [
        (checkArgs exe [ ] configArgs)
        (checkArgs exe [ "--class" "a b" "" ] (
          configArgs
          ++ [
            "--class"
            "a b"
            ""
          ]
        ))
        (checkArgs exe [ "--config" "NONE" ] (
          configArgs
          ++ [
            "--config"
            "NONE"
          ]
        ))
      ];
      "auxiliary invocations" = map (args: checkArgs exe args args) [
        [
          "+runpy"
          "print(1)"
        ]
        [
          "+"
          "runpy"
          "print(1)"
        ]
        [
          "+kitten"
          "icat"
        ]
        [
          "+complete"
          "setup"
          "zsh"
        ]
        [
          "+launch"
          "a b.py"
          ""
        ]
        [
          "+hold"
          "echo"
          "hello"
        ]
        [
          "+shebang"
          "script"
        ]
        [
          "@"
          "--help"
        ]
        [
          "icat"
          "image.png"
        ]
        [ "list-fonts" ]
      ];
      "open invocations" = [
        (checkArgs exe [ "+open" "a b.txt" ] ([ "+open" ] ++ configArgs ++ [ "a b.txt" ]))
        (checkArgs exe [ "+" "open" "a b.txt" ] (
          [
            "+"
            "open"
          ]
          ++ configArgs
          ++ [ "a b.txt" ]
        ))
      ];
      "mirrored variant" = checkArgs "${wrapper}/bin/kitty-alias" [ ] configArgs;
      "custom config flags" =
        let
          custom = "${wrapper}/bin/custom";
          customArgs = [
            "--config"
            "escaped path.conf"
            "--config"
            "c'd.conf"
          ];
        in
        [
          (checkArgs custom [ ] customArgs)
          (checkArgs custom [ "+open" "x.txt" ] ([ "+open" ] ++ customArgs ++ [ "x.txt" ]))
          (checkArgs custom [ "+runpy" "print(1)" ] [ "+runpy" "print(1)" ])
          (checkArgs "${wrapper}/bin/store-config" [ ] [ "--config" "${storeConfig}" ])
          (checkArgs "${wrapper}/bin/joined" [ ] [ "--config=first.conf" "--config=second.conf" ])
        ];
      "custom main config flag" = [
        (checkArgs (lib.getExe customMain) [ ] [ "--config" "custom main.conf" ])
        (checkArgs (lib.getExe customMain) [ "@" "--help" ] [ "@" "--help" ])
      ];
      "disabled config flags" = [
        (checkArgs "${wrapper}/bin/no-config" [ ] [ ])
        (checkArgs "${wrapper}/bin/no-config" [ "+open" "x.txt" ] [ "+open" "x.txt" ])
        (checkArgs "${wrapper}/bin/null-config" [ ] [ ])
      ];
      "implicit flag ordering" =
        checkArgs "${wrapper}/bin/implicit-order"
          [ ]
          [
            "--config"
            "first.conf"
            "-c"
            "second.conf"
          ];
      "config flag ordering" =
        checkArgs "${wrapper}/bin/ordered"
          [ ]
          [
            "--title"
            "before"
            "--config"
            "custom.conf"
            "--class"
            "after"
          ];
    }
  );

  kitty = self.wrappers.kitty.wrap { inherit pkgs; };
  exe = lib.getExe kitty;
in
test { wrapper = "kitty"; } (
  backendTests
  // {
    "actual Kitty entry points" = [
      ''${exe} --version | grep -q "kitty"''
      ''[[ "$(${exe} +runpy 'print("hello")')" == hello ]]''
      ''[[ "$(${exe} + runpy 'print("hello")')" == hello ]]''
      "${exe} @ --help | grep -q 'Usage:' "
      "${exe} icat --help | grep -q 'Usage:' "
      "${exe} +open --help | grep -q 'Usage:' "
      "${exe} + open --help | grep -q 'Usage:' "
    ];
  }
)
