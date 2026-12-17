lib:

lib.fix (mnwLib:

{
  toLuaObject = import ./toLuaObject.nix lib;
  dag = import ./dag.nix lib;
  types = import ./dagType.nix { inherit mnwLib lib; };

})
