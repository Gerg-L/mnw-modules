mnwLib:
{
  lib,
  config,
  ...
}:
{

  options = {
    newFormat = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule (
          { config, name, ... }: {
            options = {
              name = lib.mkOption {
                type = lib.types.str;
                default = name;
              };
              order = lib.mkOption {
                type = lib.types.either (mnwLib.types.dagLocation) (
                  lib.types.functionTo (mnwLib.types.dagLocation)
                );
                default = {
                  after = [ ];
                  before = [ ];
                };
              };
              text = lib.mkOption {
                type = lib.types.lines;
                default = "";
              };

              textOutput = lib.mkOption {
                type = lib.types.lines;
                readOnly = true;
              };
              dagOutput = lib.mkOption {
                type = lib.types.attrsOf lib.types.raw;
                readOnly = true;
              };

            };
            config = {
              textOutput = config.text;
              dagOutput =
                (if builtins.isFunction config.order then config.order mnwLib.dag else config.order)
                // {
                  data = "require('newFormat.${config.name}')";
                };
            };
          }
        )
      );
    };
  };

  config = {
    initLua = mnwLib.dag.resolveDag {
      name = "";
      dag = lib.mapAttrs' (_: v: {
        name = v.name;
        value = v.dagOutput;
      }) config.newFormat;
      mapResult = result: lib.concatLines (map (x: x.data) result);
    };

    decPlugin.lua.newFormat = lib.mapAttrs' (_: v: {
      name = "${v.name}.lua";
      value = v.textOutput;
    }) config.newFormat;
  };
}
