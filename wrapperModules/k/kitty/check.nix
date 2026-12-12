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
      wrapper = self.wrappers.kitty.wrap {
        inherit pkgs wrapperImplementation;
        package = stub;
        settings.font_size = 14;
        env.KITTY_TEST_ENV = "preserved";
        wrapperVariants.kitty-alias.exePath = "bin/kitty";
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
