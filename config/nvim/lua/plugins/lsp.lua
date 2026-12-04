return {
  -- LSP Config
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "b0o/schemastore.nvim",
      {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
          library = {
            { path = "${3rd}/luv/library", words = { "vim%.uv" } },
            { path = vim.fn.expand("$HOME/.hammerspoon/Spoons/EmmyLua.spoon/annotations"), words = { "hs" } },
          },
        },
      },
    },
    init = function()
      vim.filetype.add({ extension = { templ = "templ", zon = "zig", fs = "fsharp", fsx = "fsharp", fsi = "fsharp" } })
      local format_group = vim.api.nvim_create_augroup("lsp_format_on_save", { clear = true })
      local function get_formatter(bufnr)
        local fallback
        for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
          if client:supports_method("textDocument/formatting", bufnr) then
            -- Prefer none-ls formatters (for example, Prettier) over server formatting.
            if client.name == "null-ls" then return client end
            fallback = fallback or client
          end
        end
        return fallback
      end
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = format_group,
        callback = function(event)
          local client = get_formatter(event.buf)
          if not client then return end
          local ok, err = pcall(
            function()
              vim.lsp.buf.format({
                bufnr = event.buf,
                id = client.id,
                async = false,
                timeout_ms = 10000,
              })
            end
          )
          if not ok then vim.notify(("LSP: format failed (%s)"):format(err), vim.log.levels.WARN) end
        end,
      })

      local hover_group = vim.api.nvim_create_augroup("lsp_hover_diagnostics", { clear = true })
      local function map_buffer_keys(bufnr)
        local function nmap(keys, func, desc)
          if desc then desc = "LSP: " .. desc end
          vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
        end
        nmap("<leader>rn", vim.lsp.buf.rename, "Rename")
        nmap("<leader>ca", vim.lsp.buf.code_action, "Code Action")
        nmap("<C-k>", vim.lsp.buf.signature_help, "Signature Documentation")
        nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "Add Workspace Folder")
        nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "Remove Workspace Folder")
        nmap(
          "<leader>wl",
          function() print(vim.inspect(vim.lsp.buf.list_workspace_folders())) end,
          "List Workspace Folders"
        )
      end
      local function enable_inlay_hints(client, bufnr)
        if not client or not client.server_capabilities or not client.server_capabilities.inlayHintProvider then
          return
        end
        -- Neovim 0.11+ has simplified inlay hint API
        vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
      end
      vim.api.nvim_create_autocmd("LspAttach", {
        desc = "LSP actions",
        callback = function(event)
          local bufnr = event.buf
          local client = vim.lsp.get_client_by_id(event.data.client_id)
          map_buffer_keys(bufnr)
          enable_inlay_hints(client, bufnr)
          vim.api.nvim_clear_autocmds({ group = hover_group, buffer = bufnr })
          vim.api.nvim_create_autocmd("CursorHold", {
            group = hover_group,
            buffer = bufnr,
            callback = function()
              local opts = {
                focusable = false,
                close_events = { "BufLeave", "CursorMoved", "InsertEnter", "FocusLost" },
                source = "always",
                prefix = " ",
                scope = "cursor",
              }
              vim.diagnostic.open_float(bufnr, opts)
            end,
          })
        end,
      })
    end,
    opts = function()
      return {
        -- LSP Server Settings
        ---@type lspconfig.options
        servers = {
          cuepls = {
            cmd = { "cuepls" },
            root_markers = { ".git" },
            filetypes = { "cue" },
          },
          lua_ls = {
            settings = {
              Lua = {
                format = {
                  enable = false,
                },
                workspace = {
                  ignoreSubmodules = true,
                  checkThirdParty = false,
                },
                completion = {
                  callSnippet = "Replace",
                },
                diagnostics = { globals = { "hs" } },
                -- Do not send telemetry data containing a randomized but unique identifier
                telemetry = {
                  enable = false,
                },
              },
            },
          },
          gopls = {
            settings = {
              -- See https://go.dev/gopls/settings
              gopls = {
                analyses = {
                  unreachable = true,
                  nilness = true,
                  unusedparams = true,
                  useany = true,
                  unusedwrite = true,
                  ST1003 = true,
                  undeclaredname = true,
                  fillreturns = true,
                  nonewvars = true,
                  fieldalignment = false,
                  shadow = true,
                  unused = true,
                },
                codelenses = {
                  generate = true, -- show the `go generate` lens.
                  gc_details = true, -- Show a code lens toggling the display of gc's choices.
                  test = true,
                  tidy = true,
                  vendor = true,
                  regenerate_cgo = true,
                  upgrade_dependency = true,
                },
                usePlaceholders = true,
                completeUnimported = true,
                staticcheck = true,
                matcher = "Fuzzy",
                diagnosticsDelay = "500ms",
                symbolMatcher = "fuzzy",
                buildFlags = { "-tags", "integration" },
                hints = {
                  assignVariableTypes = true,
                  compositeLiteralFields = true,
                  compositeLiteralTypes = true,
                  constantValues = true,
                  functionTypeParameters = true,
                  parameterNames = true,
                  rangeVariableTypes = true,
                },
              },
            },
          },
          templ = {},
          jsonls = {
            settings = {
              json = {
                schemas = require("schemastore").json.schemas(),
                validate = { enable = true },
              },
            },
          },
          yamlls = {
            settings = {
              yaml = {
                format = { enable = true },
                keyOrdering = false,
                schemaStore = {
                  -- You must disable built-in schemaStore support if you want to use
                  -- this plugin and its advanced options like `ignore`.
                  enable = false,
                  -- Avoid TypeError: Cannot read properties of undefined (reading 'length')
                  url = "",
                },
                schemas = require("schemastore").yaml.schemas(),
              },
            },
          },
          cssls = {},
          clangd = {},
          gleam = {},
          zls = {},
          html = {},
          nixd = {},
          svelte = {},
          -- tailwindcss = {},
          -- Infra
          bashls = {},
          ansiblels = {},
          helm_ls = {
            filetypes = { "gotmpl" },
            root_markers = { "Chart.yaml" },
          },
          terraformls = {},
          dockerls = {},
          -- JVM
          java_language_server = {},
          kotlin_language_server = {},
          -- .NET
          fsautocomplete = {
            on_attach = function(client, _)
              -- fsautocomplete 0.83.0 returns invalid semantic token data that
              -- spins nvim's offset conversion at 100% CPU (ionide/FsAutoComplete#1534)
              client.server_capabilities.semanticTokensProvider = nil
            end,
            settings = {
              FSharp = {
                keywordsAutocomplete = true,
                ExternalAutocomplete = false,
                Linter = true,
                UnionCaseStubGeneration = true,
                UnionCaseStubGenerationBody = 'failwith "Not Implemented"',
                RecordStubGeneration = true,
                RecordStubGenerationBody = 'failwith "Not Implemented"',
                InterfaceStubGeneration = true,
                InterfaceStubGenerationObjectIdentifier = "this",
                InterfaceStubGenerationMethodBody = 'failwith "Not Implemented"',
                UnusedOpensAnalyzer = true,
                UnusedDeclarationsAnalyzer = true,
                UseSdkScripts = true,
                SimplifyNameAnalyzer = true,
                ResolveNamespaces = true,
                EnableReferenceCodeLens = true,
              },
            },
          },
          -- TS
          -- denols = {
          --   root_dir = root_pattern("deno.json", "deno.jsonc", "deno.lock"),
          --   workspace_required = true,
          -- },
          vtsls = {},
          -- ts_ls = {
          --   eslint = {},
          --   root_dir = root_pattern("tsconfig.json", "package.json", "jsconfig.json"),
          --   workspace_required = true,
          -- },
          -- Python
          pyright = {},
          ruff = {
            on_attach = function(client, _) client.server_capabilities.hoverProvider = false end,
          },
        },
        setup = {},
      }
    end,
    config = function(_, opts)
      local servers = opts.servers or {}

      -- Nvim 0.12's make_client_capabilities() already includes what completion
      -- engines need (snippetSupport, insertReplaceSupport, resolveSupport).
      local capabilities =
        vim.tbl_deep_extend("force", vim.lsp.protocol.make_client_capabilities(), opts.capabilities or {})

      capabilities.textDocument = capabilities.textDocument or {}
      capabilities.textDocument.foldingRange = {
        dynamicRegistration = false,
        lineFoldingOnly = true,
      }

      capabilities.workspace = capabilities.workspace or {}
      capabilities.workspace.didChangeWatchedFiles = capabilities.workspace.didChangeWatchedFiles or {}
      capabilities.workspace.didChangeWatchedFiles.dynamicRegistration = false

      if opts.diagnostics then vim.diagnostic.config(vim.deepcopy(opts.diagnostics)) end

      local setup_handlers = opts.setup or {}
      local lsp_configs = require("lspconfig.configs")

      local function server_executable(server, server_opts)
        local cmd = server_opts.cmd
        if cmd == nil and lsp_configs[server] and lsp_configs[server].default_config then
          cmd = lsp_configs[server].default_config.cmd
        end
        if type(cmd) == "string" then return cmd end
        if type(cmd) == "table" then return cmd[1] end
      end

      local function is_executable(cmd)
        if cmd == nil or cmd == "" then return true end
        return vim.fn.executable(cmd) == 1
      end

      local function setup(server, server_opts)
        local config = vim.tbl_deep_extend("force", {}, server_opts or {})
        config.capabilities = vim.tbl_deep_extend("force", vim.deepcopy(capabilities), config.capabilities or {})

        local executable = server_executable(server, config)
        if not is_executable(executable) then
          if vim.g.lsp_notify_skipped_servers then
            vim.notify(("LSP: skipping %s, executable not found: %s"):format(server, executable), vim.log.levels.INFO)
          end
          return
        end

        local handler = setup_handlers[server] or setup_handlers["*"]
        if handler and handler(server, config) then return end

        vim.lsp.config(server, config)
        vim.lsp.enable(server)
      end

      for server, server_opts in pairs(servers) do
        if server_opts then setup(server, server_opts) end
      end
    end,
  },
}
