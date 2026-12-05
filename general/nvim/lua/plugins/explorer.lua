-- The explorer's preview (P) fits in a small panel under the file list. Show it
-- over the editor area instead, so a file can be read without opening a buffer.
-- It stays off until P is pressed.
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        explorer = {
          layout = { preview = { main = true, enabled = false } },
        },
      },
    },
  },
}
