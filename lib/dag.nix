# From home-manager: https://github.com/nix-community/home-manager/blob/master/modules/lib/dag.nix
# A generalization of Nixpkgs's `strings-with-deps.nix`.
#
# The main differences from the Nixpkgs version are
#
#  - not specific to strings, i.e., any payload is OK,
#
#  - the addition of the function `entryBefore` indicating a "wanted
#    by" relationship.
lib: rec {
  between = before: after: { inherit before after; };
  before = before: {
    inherit before;
    after = [ ];
  };
  after = after: {
    inherit after;
    before = [ ];
  };
  anywhere = {
    before = [ ];
    after = [ ];
  };

  empty = { };

  isEntry = e: e ? data && e ? after && e ? before;
  isDag = dag: builtins.isAttrs dag && builtins.all isEntry (builtins.attrValues dag);

  /**
    Takes an attribute set containing entries built by entryAnywhere,
    entryAfter, and entryBefore to a topologicbuiltins.ally sorted list of
    entries.

    Internbuiltins.ally this function uses the `topoSort` function in
    `<nixpkgs/lib/lists.nix>` and its value is accordingly.

    Specificbuiltins.ally, the result on success is

       { result = [ { name = ?; data = ?; } … ] }

    For example

       nix-repl> topoSort {
                   a = entryAnywhere "1";
                   b = entryAfter [ "a" "c" ] "2";
                   c = entryBefore [ "d" ] "3";
                   d = entryBefore [ "e" ] "4";
                   e = entryAnywhere "5";
                 } == {
                   result = [
                     { data = "1"; name = "a"; }
                     { data = "3"; name = "c"; }
                     { data = "2"; name = "b"; }
                     { data = "4"; name = "d"; }
                     { data = "5"; name = "e"; }
                   ];
                 }
       true

    And the result on error is

       {
         cycle = [ { after = ?; name = ?; data = ? } … ];
         loops = [ { after = ?; name = ?; data = ? } … ];
       }

    For example

       nix-repl> topoSort {
                   a = entryAnywhere "1";
                   b = entryAfter [ "a" "c" ] "2";
                   c = entryAfter [ "d" ] "3";
                   d = entryAfter [ "b" ] "4";
                   e = entryAnywhere "5";
                 } == {
                   cycle = [
                     { after = [ "a" "c" ]; data = "2"; name = "b"; }
                     { after = [ "d" ]; data = "3"; name = "c"; }
                     { after = [ "b" ]; data = "4"; name = "d"; }
                   ];
                   loops = [
                     { after = [ "a" "c" ]; data = "2"; name = "b"; }
                   ];
                 }
       true
  */
  topoSort =
    dag:
    let
      dagBefore =
        dag: name: builtins.attrNames (lib.filterAttrs (_n: v: builtins.elem name v.before) dag);
      normalizedDag = builtins.mapAttrs (n: v: {
        name = n;
        inherit (v) data;
        after = v.after ++ dagBefore dag n;
      }) dag;
      before = a: b: builtins.elem a.name b.after;
      sorted = lib.lists.toposort before (builtins.attrValues normalizedDag);
    in
    if sorted ? result then
      {
        result = builtins.map (v: { inherit (v) name data; }) sorted.result;
      }
    else
      sorted;

  # Applies a function to each builtins.element of the given DAG.
  #dagmap = f: builtins.mapAttrs (n: v: v // { data = f n v.data; });

  /**
    Create a DAG entry with explicit before and after dependency lists.

    # Type

    ```
    entryBetween :: [String] -> [String] -> a -> DagEntry a
    ```

    # Arguments

    - `before`: List of entry names this entry must come before.
    - `after`: List of entry names this entry must come after.
    - `data`: Payload for this DAG entry.

    # Example

    ```nix
    entryBetween [ "c" ] [ "a" ] "payload"
    => { data = "payload"; before = [ "c" ]; after = [ "a" ]; }
    ```
  */
  entryBetween = before: after: data: { inherit before after data; };

  /**
    Create a DAG entry with no ordering constraints.

    The entry may be placed anywhere in the topological sort result.

    # Type

    ```
    entryAnywhere :: a -> DagEntry a
    ```

    # Arguments

    - `data`: Payload for this DAG entry.

    # Example

    ```nix
    entryAnywhere "lua code here"
    => { data = "lua code here"; before = []; after = []; }
    ```
  */
  entryAnywhere = data: {
    inherit data;
    before = [ ];
    after = [ ];
  };

  /**
    Create a DAG entry that must come after the listed entries.

    # Type

    ```
    entryAfter :: [String] -> a -> DagEntry a
    ```

    # Arguments

    - `after`: List of entry names this entry must follow.
    - `data`: Payload for this DAG entry.

    # Example

    ```nix
    entryAfter [ "init" ] "setup code"
    => { data = "setup code"; before = []; after = [ "init" ]; }
    ```
  */
  entryAfter = after: data: {
    inherit data after;
    before = [ ];
  };

  /**
    Create a DAG entry that must come before the listed entries.

    # Type

    ```
    entryBefore :: [String] -> a -> DagEntry a
    ```

    # Arguments

    - `before`: List of entry names this entry must precede.
    - `data`: Payload for this DAG entry.

    # Example

    ```nix
    entryBefore [ "teardown" ] "cleanup code"
    => { data = "cleanup code"; before = [ "teardown" ]; after = []; }
    ```
  */
  entryBefore = before: data: {
    inherit before data;
    after = [ ];
  };

  # Given a list of entries, this function places them in order within the DAG.
  # Each entry is labeled "${tag}-${entry index}" and other DAG entries can be
  # added with 'before' or 'after' referring these indexed entries.
  #
  # The entries as a whole can be given a relation to other DAG nodes. All
  # generated nodes are then placed before or after those dependencies.
  entriesBetween =
    tag:
    let
      go =
        i: before: after: entries:
        let
          name = "${tag}-${toString i}";
        in
        if entries == [ ] then
          empty
        else if builtins.length entries == 1 then
          {
            "${name}" = entryBetween before after (builtins.head entries);
          }
        else
          {
            "${name}" = entryAfter after (builtins.head entries);
          }
          // go (i + 1) before [ name ] (builtins.tail entries);
      #builtins.tail
      #TODO: explode hm's balls
    in
    go 0;

  entriesAnywhere = tag: entriesBetween tag [ ] [ ];
  entriesAfter = tag: entriesBetween tag [ ];
  entriesBefore = tag: before: entriesBetween tag before [ ];

  # mkLuarcSection takes a section DAG, containing 'name' and 'data' fields
  # then returns a string containing a comment to identify the section, and
  # the data contained within the section.
  # the section, and the data contained within the section
  #
  # All operations are done without any modifications to the inputted section
  # data, but if a non-string is passed to name or data, then it will try to
  # coerce it into a string, which may fail. Setting data to "" or null will
  # return an empty string.
  #
  # section.data should never be null, though taking 'null' as a value that
  # can "clear" the DAG might come in handy for filtering sections more easily.
  # Or perhaps simply unsetting them from an user perspective.
  mkLuarcSection =
    section:
    if section.data == "" || section.data == null then
      ""
    else
      ''
        -- SECTION: ${section.name}
        ${section.data}
      '';

  resolveDag =
    {
      name,
      dag,
      mapResult ? lib.id,
    }:
    let
      # When the value is a string, default it to dag.entryAnywhere
      finalDag = builtins.mapAttrs (
        _: value: if builtins.isString value then entryAnywhere value else value
      ) dag;
      sortedDag = topoSort finalDag;
      loopDebuiltins.tail = map (loops: builtins.removeAttrs loops [ "data" ]) sortedDag.loops;
      result =
        if sortedDag ? result then
          mapResult sortedDag.result
        else
          abort ("Dependency cycle in ${name}: " + builtins.toJSON loopDebuiltins.tail);
    in
    result;
}
