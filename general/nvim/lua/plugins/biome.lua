-- Biome checks a project only when the project chose it: a biome.json, or
-- Biome in package.json. Elsewhere its defaults are not the project's rules,
-- and ESLint or Prettier (the LazyVim extras) start from their own configs.
local function project_uses_biome(root)
  if vim.uv.fs_stat(root .. "/biome.json") or vim.uv.fs_stat(root .. "/biome.jsonc") then
    return true
  end
  local ok, package_json = pcall(vim.fn.readfile, root .. "/package.json")
  return ok and table.concat(package_json, "\n"):find('"@biomejs/biome"', 1, true) ~= nil
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        biome = {
          -- Already installed with Homebrew; don't let Mason add a second copy
          mason = false,
          root_dir = function(bufnr, on_dir)
            local markers = { { "biome.json", "biome.jsonc" }, { "package.json" }, { ".git" } }
            local root = vim.fs.root(bufnr, markers)
            if root and project_uses_biome(root) then
              on_dir(root)
            end
          end,
        },
      },
    },
  },
}
