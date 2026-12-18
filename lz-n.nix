mnwLib:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  config' = config;
  getName = x: lib.removePrefix "vimplugin-" (lib.getName x);
in
{
  options = {
    lz-n = {
      package = lib.mkPackageOption pkgs.vimPlugins "lz-n" {
        pkgsText = "pkgs.vimPlugins";
      };

      handlers = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
      specs = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule (
            { name, config, ... }:
            {
              options = {
                package = lib.mkOption {
                  type = lib.types.package;
                };

                enable = lib.mkOption {
                  type = lib.types.bool;
                  default = true;
                };
                name = lib.mkOption {
                  type = lib.types.str;
                  default = name;
                };

                setupOpts = lib.mkOption {
                  default = { };
                  type = lib.types.anything;
                };
                loadBefore = lib.mkOption {
                  default = [ ];
                  type = lib.types.listOf lib.types.str;
                };

                lznOpts = lib.mkOption {
                  type = lib.types.submodule {
                    options = {
                      enabled = lib.mkOption {
                        type = lib.types.oneOf [
                          lib.types.str
                          lib.types.bool
                        ];
                        default = "";
                      };
                      beforeAll = lib.mkOption {
                        type = lib.types.lines;
                        default = "";
                      };
                      before = lib.mkOption {
                        type = lib.types.lines;
                        default = "";
                      };
                      after = lib.mkOption {
                        type = lib.types.lines;
                        default = "require('${config.name}').setup(${mnwLib.toLuaObject config.setupOpts})";
                      };
                      event = lib.mkOption {
                        type = lib.types.oneOf [
                          (lib.types.listOf lib.types.str)
                          lib.types.str
                        ];
                        default = [ ];
                      };
                      cmd = lib.mkOption {
                        type = lib.types.oneOf [
                          (lib.types.listOf lib.types.str)
                          lib.types.str
                        ];
                        default = [ ];
                      };
                      ft = lib.mkOption {
                        type = lib.types.oneOf [
                          (lib.types.listOf lib.types.str)
                          lib.types.str
                        ];
                        default = [ ];
                      };
                      keys = lib.mkOption {
                        type = lib.types.listOf (
                          lib.types.oneOf [
                            (lib.types.listOf lib.types.anything)
                            lib.types.str
                          ]
                        );
                        default = [ ];
                      };
                      colorscheme = lib.mkOption {
                        type = lib.types.oneOf [
                          (lib.types.listOf lib.types.str)
                          lib.types.str
                        ];
                        default = [ ];
                      };
                      lazy = lib.mkOption {
                        type = lib.types.bool;
                        default = true;
                      };
                      priority = lib.mkOption {
                        type = lib.types.int;
                        default = 50;
                      };
                      load = lib.mkOption {
                        type = lib.types.lines;
                        default = "";
                      };
                    };
                  };
                };

                textOutput = lib.mkOption {
                  type = lib.types.lines;
                  readOnly = true;
                };
                objOutput = lib.mkOption {
                  type = lib.types.attrsOf lib.types.anything;
                  readOnly = true;
                };
              };
              config = {
                lznOpts.before = lib.mkIf (config.loadBefore != [ ]) (
                  lib.concatLines (
                    map (x: "LZN.trigger_load(\"${getName config'.lz-n.specs.${x}.package}\") ") config.loadBefore
                  )
                );

                objOutput =
                  let
                    cfg = config.lznOpts;
                    mkFunc =
                      string:
                      lib.mkLuaInline ''
                        function()
                          ${string}
                        end'';
                  in
                  {
                    "@1" = getName config.package;
                    enabled = lib.mkIf (cfg.enabled != "") (
                      if builtins.isBool cfg.enabled then cfg.enabled else mkFunc cfg.enabled
                    );
                    load = lib.mkIf (cfg.load != "") (
                      lib.mkLuaInline ''
                        function(name)
                          ${cfg.load}
                        end''
                    );
                    inherit (cfg)
                      lazy
                      priority
                      ;
                  }
                  // (lib.genAttrs [
                    "event"
                    "cmd"
                    "ft"
                    "keys"
                    "colorscheme"
                  ] (name: lib.mkIf (cfg.${name} != [ ]) cfg.${name}))
                  // (lib.genAttrs [
                    "beforeAll"
                    "before"
                    "after"
                  ] (name: lib.mkIf (cfg.${name} != "") (mkFunc cfg.${name})));

                textOutput = "return " + mnwLib.toLuaObject config.objOutput;
              };
            }
          )
        );
        default = { };
      };
    };
  };

  config =
    let
      enabledPlugins = lib.filterAttrs (_: value: value.enable) config.lz-n.specs;
    in
    lib.mkIf (enabledPlugins != { }) ({
      initLua = ''
        LZN = require("lz.n")
        ${lib.concatLines (map (x: "LZN.register_handler(${x})") config.lz-n.handlers)}
        LZN.load("mnw-lz-n")
      '';

      decPlugin.lua.mnw-lz-n = lib.mapAttrs' (_: attrs: {
        name = "${attrs.name}.lua";
        value = attrs.textOutput;
      }) enabledPlugins;

      plugins = {
        start = [ config.lz-n.package ];
        opt = lib.mapAttrsToList (_: value: value.package) enabledPlugins;
      };

    });
}
