{ pkgs, lib, ... }:
{
  appName = "gerg";

  providers = {
    ruby.enable = true;
    python3.enable = true;
    nodeJs.enable = true;
    perl.enable = true;
  };
  initLua = lib.mkBefore ''
    vim.g.mapleader = " "
  '';

  desktopEntry = false;

  decPlugin = {
    plugin = {
      "null" = null;
      "gerg.lua" = ''
        print('it worky')
      '';
      "not-gerg.lua" = pkgs.writeText "not-gerg.lua" ''
        print('it worky derivation')
      '';

    };
  };

  lz-n.specs = {
    #    oil = {
    #      lznOpts.after = "-- do nothing";
    #      package = pkgs.vimPlugins.oil-nvim;
    #    };
    fzf-lua = {
      # oil is a bad example here
      #loadBefore = [ "oil" ];
      package = pkgs.vimPlugins.fzf-lua;
      lznOpts = {
        #  beforeAll = "--";
        #  before = "--";
        #  # setting after overrides the default
        #  #after = "";
        event = "DeferredUIEnter";
        #  ft = "nix";
        #colorscheme = "blue";
        lazy = true;
        #  priority = 50;
        cmd = "FzfLua";
        keys = [
          [
            "<Leader>ff"
            (lib.mkLuaInline "function() FzfLua.files() end")
            { desc = "fzf files"; }
          ]
        ];
      };

      setupOpts = [
        "telescope"
        "hide"
      ];
    };
  };

  ordered = {
    a = {
      text = "print('this is a')";
    };
    b = {
      order = d: d.before [ "a" ];
      text = "print('this is b')";
    };
    c = {
      order = d: d.between [ "a" ] [ "b" ];
      text = "print('this is c')";
    };
  };

}
