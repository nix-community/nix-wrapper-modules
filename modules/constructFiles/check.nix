{
  pkgs,
  lib,
  self,
  tlib,
  ...
}:

let
  inherit (tlib)
    areEqual
    fileContains
    notFileContains
    isFile
    test
    ;

  evalWith =
    extraConfig:
    (self.lib.evalModule [
      { inherit pkgs; }
      (
        { wlib, ... }:
        {
          imports = [ wlib.modules.default ];
          package = pkgs.hello;
        }
      )
      extraConfig
    ]).config;

  settings = {
    top = "level";
    section = {
      str = "hello";
      num = 42;
      bool = true;
      list = [
        "a"
        "b"
      ];
    };
  };

in
test "constructFiles" {
  "no format keeps the previous behaviour" =
    let
      wrapper =
        (evalWith {
          constructFiles.plain = {
            relPath = "plain.txt";
            content = "raw content";
          };
        }).wrapper;
    in
    [
      (isFile "${wrapper}/plain.txt")
      (fileContains "${wrapper}/plain.txt" "^raw content$")
    ];

  "format = toml generates TOML from value" =
    let
      wrapper =
        (evalWith {
          constructFiles.foo = {
            relPath = "cfg.toml";
            format = "toml";
            value = settings;
          };
        }).wrapper;
      file = "${wrapper}/cfg.toml";
    in
    [
      (isFile file)
      (fileContains file ''^top = "level"$'')
      (fileContains file ''^\[section\]$'')
      (fileContains file ''^str = "hello"$'')
      (fileContains file "^num = 42$")
      (fileContains file "^bool = true$")
      (fileContains file ''^list = \["a", "b"\]$'')
      (notFileContains file "[{}]")
    ];

  "format = yaml generates YAML from value" =
    let
      wrapper =
        (evalWith {
          constructFiles.foo = {
            relPath = "cfg.yaml";
            format = "yaml";
            value = settings;
          };
        }).wrapper;
      file = "${wrapper}/cfg.yaml";
    in
    [
      (isFile file)
      (fileContains file "^top: level$")
      (fileContains file "^section:$")
      (fileContains file "^ +num: 42$")
      (fileContains file "^ +- a$")
    ];

  "format = json writes the JSON as is" =
    let
      cfg = evalWith {
        constructFiles.foo = {
          relPath = "cfg.json";
          format = "json";
          value = settings;
        };
      };
      file = "${cfg.wrapper}/cfg.json";
    in
    [
      (areEqual (builtins.toJSON settings) cfg.constructFiles.foo.content)
      (isFile file)
      (fileContains file ''"num":42'')
    ];

  "placeholders in value resolve to the final wrapper" =
    let
      wrapper =
        (evalWith (
          { config, ... }:
          {
            constructFiles.foo = {
              relPath = "nested/dir/cfg.toml";
              format = "toml";
              value.some_file = "${placeholder config.outputName}/some/file";
            };
          }
        )).wrapper;
      file = "${wrapper}/nested/dir/cfg.toml";
    in
    [
      (isFile file)
      (fileContains file ''^some_file = "${wrapper}/some/file"$'')
    ];

  "content and builder can still be overridden" =
    let
      wrapper =
        (evalWith {
          constructFiles.foo = {
            relPath = "cfg.toml";
            format = "toml";
            value = settings;
            builder = ''echo overridden > "$2"'';
          };
        }).wrapper;
    in
    [
      (fileContains "${wrapper}/cfg.toml" "^overridden$")
    ];

  "value merges attrsets recursively and concatenates lists" =
    let
      cfg = evalWith {
        imports = [
          {
            constructFiles.foo = {
              relPath = "cfg.json";
              format = "json";
              value = {
                ui.sound.enabled = false;
                list = [ "a" ];
              };
            };
          }
          {
            constructFiles.foo.value = {
              ui.theme = "dark";
              list = [ "b" ];
            };
          }
        ];
      };
    in
    [
      (areEqual {
        ui = {
          sound.enabled = false;
          theme = "dark";
        };
        list = [
          "a"
          "b"
        ];
      } (builtins.fromJSON cfg.constructFiles.foo.content))
    ];

  "value rejects non-serializable values" =
    let
      cfg = evalWith {
        constructFiles.foo = {
          relPath = "cfg.json";
          format = "json";
          value.nested.fn = x: x;
        };
      };
    in
    [
      (areEqual false (builtins.tryEval cfg.constructFiles.foo.content).success)
    ];

  "format and value must be set together" =
    let
      evaluates =
        def:
        (builtins.tryEval
          (evalWith {
            constructFiles.foo = {
              relPath = "foo";
            }
            // def;
          }).constructFiles.foo.content
        ).success;
    in
    [
      # both set or neither set: ok
      (areEqual true (evaluates {
        format = "toml";
        value.key = "x";
      }))
      (areEqual true (evaluates { }))
      (areEqual false (evaluates {
        format = "toml";
      }))
      (areEqual false (evaluates {
        value.key = "x";
      }))
      # even a mkDefault definition counts as "set"
      (areEqual false (evaluates {
        value = lib.mkDefault { key = "x"; };
      }))
    ];

  "duplicate keys are made unique consistently in config.drv and the builder" =
    let
      check =
        {
          structuredAttrs,
          passAsContent,
        }:
        let
          cfg = evalWith {
            drv.__structuredAttrs = structuredAttrs;
            constructFiles."a.b" = {
              relPath = "one.txt";
              content = "one";
              inherit passAsContent;
            };
            constructFiles."a-b" = {
              relPath = "two.txt";
              content = "two";
              inherit passAsContent;
            };
          };
          wrapper = cfg.wrapper;
        in
        {
          "passAsContent == ${toString passAsContent} and __structuredAttrs == ${toString structuredAttrs}" =
            [
              # option values stay as provided by the user
              (areEqual "a.b" cfg.constructFiles."a.b".key)
              (areEqual "a-b" cfg.constructFiles."a-b".key)
              # generated drv attributes and passAsFile use the unique prefixed keys
              (areEqual "two" cfg.drv.constructFiles_a_b)
              (areEqual "one" cfg.drv.constructFiles_a_b_0)
              (areEqual [
                "constructFiles_a_b"
                "constructFiles_a_b_0"
              ] cfg.drv.passAsFile)
              (areEqual [
                "constructFiles_a_b"
                "constructFiles_a_b_0"
              ] (builtins.filter (lib.hasPrefix "constructFiles_") (builtins.attrNames cfg.drv)))
              (isFile "${wrapper}/one.txt")
              (fileContains "${wrapper}/one.txt" "^one$")
              (isFile "${wrapper}/two.txt")
              (fileContains "${wrapper}/two.txt" "^two$")
            ];
        };
    in
    check {
      structuredAttrs = false;
      passAsContent = false;
    }
    // check {
      structuredAttrs = true;
      passAsContent = false;
    }
    // check {
      structuredAttrs = false;
      passAsContent = true;
    }
    // check {
      structuredAttrs = true;
      passAsContent = true;
    };

  "passAsContent" =
    let
      constructsContent =
        {
          structuredAttrs,
          passAsContent,
        }:
        let
          wrapper =
            (evalWith {
              drv.__structuredAttrs = structuredAttrs;
              constructFiles.foo = {
                relPath = "foo.txt";
                content = "raw content";
                inherit passAsContent;
              };
            }).wrapper;
        in
        {
          "passAsContent == ${toString passAsContent} and __structuredAttrs == ${toString structuredAttrs}" =
            [
              (isFile "${wrapper}/foo.txt")
              (fileContains "${wrapper}/foo.txt" "^raw content$")
            ];
        };
    in
    constructsContent {
      structuredAttrs = false;
      passAsContent = false;
    }
    // constructsContent {
      structuredAttrs = true;
      passAsContent = false;
    }
    // constructsContent {
      structuredAttrs = false;
      passAsContent = true;
    }
    // constructsContent {
      structuredAttrs = true;
      passAsContent = true;
    };
}
