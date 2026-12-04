{
  config,
  pkgs,
  lib,
  ...
}:
with lib;
let
  cfg = config.my.neovim;
  pathsCfg = config.my.paths;
  # Nix is the single source for the Tree-sitter parsers and queries on runtimepath.
  treeSitterLanguages = [
    "bash"
    "c"
    "comment"
    "css"
    "c_sharp"
    "cue"
    "dockerfile"
    "fish"
    "fsharp"
    "gitignore"
    "go"
    "gomod"
    "gotmpl"
    "graphql"
    "gleam"
    "templ"
    "hcl"
    "hjson"
    "html"
    "http"
    "java"
    "javascript"
    "json"
    "json5"
    "jsonnet"
    "kotlin"
    "lua"
    "make"
    "markdown"
    "markdown_inline"
    "nu"
    "nix"
    "python"
    "query"
    "regex"
    "rego"
    "rust"
    "sql"
    "svelte"
    "terraform"
    "toml"
    "tsx"
    "typescript"
    "vim"
    "vimdoc"
    "yaml"
    "zig"
  ];
  treeSitterPlugins =
    let
      inherit (pkgs.vimPlugins.nvim-treesitter) grammarPlugins queries;
    in
    lib.unique (
      lib.concatMap (language: [
        grammarPlugins.${language}
        queries.${language}
      ]) treeSitterLanguages
    );
in
{
  options.my.neovim = {
    enable = mkEnableOption "Neovim text editor" // {
      default = true;
    };

    withNodeJs = mkOption {
      type = types.bool;
      default = false;
      description = "Enable Node.js support in Neovim";
    };

    withPython3 = mkOption {
      type = types.bool;
      default = true;
      description = "Enable Python 3 support in Neovim";
    };

    extraPackages = mkOption {
      type = types.listOf types.package;
      default = [ ];
      description = "Additional packages to make available to Neovim";
    };
  };

  config = mkIf cfg.enable {
    editorconfig = {
      enable = true;
      settings = {
        "*" = {
          indent_size = 2;
          indent_style = "space";
          end_of_line = "lf";
          trim_trailing_whitespace = true;
          insert_final_newline = true;
        };
        "*.md" = {
          trim_trailing_whitespace = false;
        };
        "*.{fs,cs}" = {
          indent_size = 4;
        };
        "*.{csproj,vcxproj,vcxproj.user}" = {
          indent_style = "space";
          indent_size = 2;
        };
        "*.{yml,yaml}" = {
          indent_style = "space";
          indent_size = 2;
        };
        "{Makefile,*.mak}" = {
          indent_style = "tab";
        };
        "*.py" = {
          indent_style = "space";
          indent_size = 4;
          trim_trailing_spaces = true;
        };
        "*.{zig,zon}" = {
          indent_style = "space";
          indent_size = 4;
        };
      };
    };

    xdg.configFile = {
      # Link NVIM lua config
      "nvim/lua" = {
        source = pathsCfg.mkDotFileLink "config/nvim/lua";
        recursive = true;
      };
      # Link lock file
      "nvim/lazy-lock.json" = {
        source = pathsCfg.mkDotFileLink "config/nvim/lazy-lock.json";
        recursive = true;
      };
      "nvim/queries" = {
        source = pathsCfg.mkDotFileLink "config/nvim/queries";
        recursive = true;
      };
    };

    assertions = [
      {
        assertion = lib.versionAtLeast pkgs.neovim.version "0.12";
        message = "Native Tree-sitter configuration requires Neovim 0.12 or later.";
      }
    ];

    programs.neovim = {
      enable = true;
      viAlias = true;
      vimAlias = true;
      vimdiffAlias = true;
      inherit (cfg) withNodeJs withPython3;
      withRuby = true;

      plugins =
        treeSitterPlugins
        ++ (with pkgs.vimPlugins; [
          {
            plugin = lazy-nvim;
            type = "lua";
            config = ''
              require("config")
              require("config.lazy")
            '';
          }
        ]);

      extraPackages =
        with pkgs;
        [
          # NodeJS (for plugins)
          nodejs

          # Formatters and Linters
          selene
          shfmt
          nufmt
          stylua

          # LSPs
          jdt-language-server
          # kotlin-language-server
          vscode-langservers-extracted
          yaml-language-server
          dockerfile-language-server
          bash-language-server
          lua-language-server
        ]
        ++ cfg.extraPackages;
    };
  };
}
