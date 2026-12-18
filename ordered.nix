mnwLib:
{
  lib,
  config,
  ...
}:
let
  dagLocation = lib.mkOptionType {
    name = "dagLocation";
    description = "a DAG location with no data";
    check =
      x:
      (builtins.isAttrs x)
      && (
        builtins.attrNames x == [
          "after"
          "before"
        ]
      )
      && (builtins.isList x.after)
      && !(builtins.any (y: !builtins.isString y) x.after)
      && (builtins.isList x.before)
      && !(builtins.any (y: !builtins.isString y) x.before);
    merge = lib.options.mergeEqualOption;
  };
in
{
  options = {
    ordered = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { name, ... }: {
            options = {
              name = lib.mkOption {
                type = lib.types.str;
                default = name;
              };
              order = lib.mkOption {
                type = lib.types.either dagLocation (lib.types.functionTo dagLocation);
                default = {
                  after = [ ];
                  before = [ ];
                };
              };
              text = lib.mkOption {
                type = lib.types.lines;
                default = "";
              };
            };
          }
        )
      );
      default = { };
    };
  };

  config = lib.mkIf (config.ordered != { }) ({
    initLua = mnwLib.dag.resolveDag {
      name = "";
      dag = lib.mapAttrs' (_: v: {
        name = v.name;
        value = (if lib.isFunction v.order then v.order mnwLib.dag else v.order) // {
          data = "require('ordered.${v.name}')";
        };
      }) config.ordered;
      mapResult = result: lib.concatLines (builtins.catAttrs "data" result);
    };

    decPlugin.lua.ordered = lib.mapAttrs' (_: v: {
      name = "${v.name}.lua";
      value = v.text;
    }) config.ordered;
  });
}
