-- plugins are pinned by nix (startupPlugins in default.nix), these specs only configure them

return {
  -- `:Copilot auth` once to sign in, then completions reach nvim-cmp via copilot-cmp
  {
    'zbirenbaum/copilot.lua',
    cmd = 'Copilot',
    event = 'InsertEnter',
    keys = {
      {
        '<leader>tc',
        function()
          local client = require 'copilot.client'
          local command = require 'copilot.command'
          if client.is_disabled() then
            command.enable()
            vim.notify('Copilot: Enabled (global)', vim.log.levels.INFO, { title = 'Copilot' })
          else
            command.disable()
            vim.notify('Copilot: Disabled (global)', vim.log.levels.WARN, { title = 'Copilot' })
          end
        end,
        desc = '[T]oggle [C]opilot (Global on/off)',
      },
      {
        '<leader>tb',
        function()
          local client = require 'copilot.client'
          local command = require 'copilot.command'
          command.toggle()
          if client.buf_is_attached(0) then
            vim.notify('Copilot: Attached to buffer', vim.log.levels.INFO, { title = 'Copilot' })
          else
            vim.notify('Copilot: Detached from buffer', vim.log.levels.WARN, { title = 'Copilot' })
          end
        end,
        desc = '[T]oggle Copilot in current [B]uffer',
      },
    },
    opts = {
      suggestion = { enabled = false },
      panel = { enabled = false },
    },
  },

  {
    'kdheepak/lazygit.nvim',
    cmd = { 'LazyGit', 'LazyGitConfig', 'LazyGitCurrentFile', 'LazyGitFilter', 'LazyGitFilterCurrentFile' },
    dependencies = { 'nvim-lua/plenary.nvim' },
    keys = {
      { '<leader>gg', '<cmd>LazyGit<cr>', desc = '[G]it: lazy[g]it' },
    },
  },

  {
    'NakLast/antigravity-cli.nvim',
    cmd = 'Antigravity',
    keys = {
      { '<leader>ag', '<cmd>Antigravity<cr>', desc = '[A]ntigravity: toggle [g]UI' },
      { '<leader>aa', '<cmd>Antigravity<cr>', desc = '[A]ntigravity: toggle sidebar chat' },
      {
        '<leader>as',
        function()
          require('antigravity').ask_selection()
        end,
        mode = { 'n', 'v' },
        desc = '[A]ntigravity: ask [s]election',
      },
    },
    opts = {
      cmd = 'agy',
      width_ratio = 0.38,
      border = 'rounded',
      style = 'vsplit',
    },
  },

  {
    'olimorris/codecompanion.nvim',
    cmd = { 'CodeCompanion', 'CodeCompanionChat', 'CodeCompanionActions', 'CodeCompanionCmd' },
    keys = {
      { '<leader>cc', '<cmd>CodeCompanionChat Toggle<cr>', desc = '[C]odeCompanion: toggle [c]hat sidebar' },
      { '<leader>cp', '<cmd>CodeCompanionActions<cr>', mode = { 'n', 'v' }, desc = '[C]odeCompanion: actions [p]alette' },
      { '<leader>ci', '<cmd>CodeCompanion<cr>', mode = { 'n', 'v' }, desc = '[C]odeCompanion: [i]nline assistant' },
    },
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-treesitter/nvim-treesitter',
    },
    opts = {
      interactions = {
        chat = {
          adapter = 'copilot',
          roles = {
            llm = 'CodeCompanion (Copilot)',
            user = 'You',
          },
        },
        inline = {
          adapter = 'copilot',
        },
      },
      display = {
        chat = {
          window = {
            layout = 'vertical',
            width = 0.38,
          },
        },
        diff = {
          provider = 'mini_diff',
        },
      },
    },
  },

  -- cs"' changes " to ', ysiw" surrounds a word, ds( deletes parens
  {
    'kylechui/nvim-surround',
    event = 'VeryLazy',
    opts = {},
  },

  {
    'folke/trouble.nvim',
    cmd = 'Trouble',
    keys = {
      { '<leader>xx', '<cmd>Trouble diagnostics toggle<cr>', desc = 'Diagnostics (Trouble)' },
      { '<leader>xX', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>', desc = 'Buffer Diagnostics (Trouble)' },
      { '<leader>cs', '<cmd>Trouble symbols toggle focus=false<cr>', desc = 'Symbols (Trouble)' },
      { '<leader>cl', '<cmd>Trouble lsp toggle focus=false win.position=right<cr>', desc = 'LSP Definitions/References (Trouble)' },
      { '<leader>xL', '<cmd>Trouble loclist toggle<cr>', desc = 'Location List (Trouble)' },
      { '<leader>xQ', '<cmd>Trouble qflist toggle<cr>', desc = 'Quickfix List (Trouble)' },
    },
    opts = {},
  },

  {
    'folke/flash.nvim',
    event = 'VeryLazy',
    opts = {},
    keys = {
      {
        's',
        mode = { 'n', 'x', 'o' },
        function()
          require('flash').jump()
        end,
        desc = 'Flash Jump',
      },
      {
        'S',
        mode = { 'n', 'x', 'o' },
        function()
          require('flash').treesitter()
        end,
        desc = 'Flash Treesitter',
      },
    },
  },

  {
    'windwp/nvim-ts-autotag',
    event = { 'BufReadPre', 'BufNewFile' },
    opts = {},
  },

  {
    'chomosuke/typst-preview.nvim',
    ft = 'typst',
    cmd = { 'TypstPreview', 'TypstPreviewToggle', 'TypstPreviewUpdate', 'TypstPreviewSyncCursor', 'TypstPreviewStop' },
    keys = {
      { '<leader>tp', '<cmd>TypstPreviewToggle<cr>', desc = '[T]ypst: toggle [p]review' },
      { '<leader>ts', '<cmd>TypstPreviewSyncCursor<cr>', desc = '[T]ypst: [s]ync cursor' },
    },
    opts = {
      dependencies_bin = {
        ['tinymist'] = 'tinymist',
        ['websocat'] = 'websocat',
      },
    },
  },
}
