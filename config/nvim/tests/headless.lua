local repo_root = vim.fn.getcwd()
vim.opt.rtp:prepend(repo_root .. "/config/nvim")

-- Exercise startup modules without installing or loading user plugins.
require("config")

package.preload["schemastore"] = function()
  return {
    json = { schemas = function() return {} end },
    yaml = { schemas = function() return {} end },
  }
end

local lsp_spec = dofile(repo_root .. "/config/nvim/lua/plugins/lsp.lua")[1]
local opts = lsp_spec.opts()

assert(opts.servers.cuepls.root_markers[1] == ".git")
assert(opts.servers.helm_ls.root_markers[1] == "Chart.yaml")
assert(opts.servers.gopls.settings.gopls.analyses.unreachable)
assert(opts.servers.gopls.analyses == nil)

vim.lsp.config("cuepls", opts.servers.cuepls)
vim.lsp.config("helm_ls", opts.servers.helm_ls)
vim.lsp.config("gopls", opts.servers.gopls)
assert(vim.lsp.config.cuepls.root_markers[1] == ".git")
assert(vim.lsp.config.helm_ls.root_markers[1] == "Chart.yaml")
assert(vim.lsp.config.gopls.settings.gopls.analyses.unreachable)

lsp_spec.init()
local buffer = vim.api.nvim_get_current_buf()
local format_calls = {}
local clients = {
  { id = 1, name = "vtsls", supports_method = function() return true end },
  { id = 2, name = "null-ls", supports_method = function() return true end },
}
vim.lsp.get_clients = function() return clients end
vim.lsp.buf.format = function(format_opts) format_calls[#format_calls + 1] = format_opts end

vim.api.nvim_exec_autocmds("BufWritePre", { buffer = buffer })
assert(#format_calls == 1 and format_calls[1].id == 2, "prefer none-ls formatting")

clients = { { id = 3, name = "vtsls", supports_method = function() return true end } }
vim.api.nvim_exec_autocmds("BufWritePre", { buffer = buffer })
assert(#format_calls == 2 and format_calls[2].id == 3, "fall back to one LSP formatter")

clients = {}
vim.api.nvim_exec_autocmds("BufWritePre", { buffer = buffer })
assert(#format_calls == 2, "skip formatting when no client supports it")

print("Neovim headless config checks passed")
