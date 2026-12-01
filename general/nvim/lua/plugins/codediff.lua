local group = vim.api.nvim_create_augroup("codediff_buffers", { clear = true })

-- Per tab, the buffers that were added there and not visited from another tab
local added = {} ---@type table<integer, table<integer, true>>

vim.api.nvim_create_autocmd("BufAdd", {
  group = group,
  callback = function(args)
    local tab = vim.api.nvim_get_current_tabpage()
    added[tab] = added[tab] or {}
    added[tab][args.buf] = true
  end,
})
vim.api.nvim_create_autocmd("BufEnter", {
  group = group,
  callback = function(args)
    local tab = vim.api.nvim_get_current_tabpage()
    for other, bufs in pairs(added) do
      if other ~= tab then
        bufs[args.buf] = nil
      end
    end
  end,
})
-- CodeDiff leaves every file it showed in the buffer list, so drop them when it
-- closes. Files with unsaved changes or still visible in a window stay.
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "CodeDiffClose",
  callback = vim.schedule_wrap(function(args)
    for buf in pairs(added[args.data.tabpage] or {}) do
      if vim.api.nvim_buf_is_valid(buf) and not vim.bo[buf].modified and #vim.fn.win_findbuf(buf) == 0 then
        vim.api.nvim_buf_delete(buf, {})
      end
    end
    added[args.data.tabpage] = nil
  end),
})

-- Switching buffers inside CodeDiff breaks its panes, so do nothing there
local function outside_codediff(rhs)
  return function()
    return vim.t.codediff_open and "<Ignore>" or rhs
  end
end

return {
  {
    "esmuellert/codediff.nvim",
    cmd = "CodeDiff",
    keys = { { "<leader>gv", "<cmd>CodeDiff<cr>", desc = "Review Changes" } },
    -- Its default, <leader>b, takes over the first two keys of <leader>bd and
    -- the rest would then run as commands on the file.
    opts = { keymaps = { view = { toggle_explorer = "<leader>ge" } } },
  },
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        custom_filter = function()
          return not vim.t.codediff_open
        end,
      },
    },
    keys = {
      { "<S-h>", outside_codediff("<cmd>BufferLineCyclePrev<cr>"), expr = true, desc = "Prev Buffer" },
      { "<S-l>", outside_codediff("<cmd>BufferLineCycleNext<cr>"), expr = true, desc = "Next Buffer" },
      { "[b", outside_codediff("<cmd>BufferLineCyclePrev<cr>"), expr = true, desc = "Prev Buffer" },
      { "]b", outside_codediff("<cmd>BufferLineCycleNext<cr>"), expr = true, desc = "Next Buffer" },
    },
  },
  {
    -- CodeDiff names the old version of a file after its repository path and
    -- commit, so show only the file name.
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      local component = opts.sections.lualine_c[4]
      local pretty_path = component[1]
      component[1] = function(self)
        local name = vim.api.nvim_buf_get_name(0)
        if vim.startswith(name, "codediff://") then
          return vim.fs.basename(name)
        end
        return pretty_path(self)
      end
    end,
  },
}
