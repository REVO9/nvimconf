return {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
        {
            "L3MON4D3/LuaSnip",
            dependencies = "rafamadriz/friendly-snippets",
            opts = { history = true, updateevents = "TextChanged,TextChangedI" },
            config = function()
                require("luasnip.loaders.from_vscode").lazy_load();
                require("luasnip.loaders.from_lua").lazy_load({ paths = "~/.config/nvim/lua/revo/snippets/" })
            end
        },

        -- autopairing of (){}[] etc
        {
            "windwp/nvim-autopairs",
            opts = {
                fast_wrap = {},
                disable_filetype = { "TelescopePrompt", "vim" },
            },
            config = function(_, opts)
                require("nvim-autopairs").setup(opts)

                -- setup cmp for autopairs
                local cmp_autopairs = require "nvim-autopairs.completion.cmp"
                require("cmp").event:on("confirm_done", cmp_autopairs.on_confirm_done())
            end,
        },

        -- cmp sources plugins
        {
            "saadparwaiz1/cmp_luasnip",
            "hrsh7th/cmp-nvim-lua",
            "hrsh7th/cmp-nvim-lsp",
            "hrsh7th/cmp-buffer",
            "hrsh7th/cmp-path",
            "hrsh7th/cmp-calc",
            "zjp-CN/nvim-cmp-lsp-rs",
        },
    },

    opts = function()
        local cmp = require "cmp"

        local function border(hl_name)
            return {
                { "╭", hl_name },
                { "─", hl_name },
                { "╮", hl_name },
                { "│", hl_name },
                { "╯", hl_name },
                { "─", hl_name },
                { "╰", hl_name },
                { "│", hl_name },
            }
        end

        local options = {
            completion = {
                completeopt = "menu,menuone",
            },

            window = {
                completion = {
                    scrollbar = false,
                    winhighlight = "Normal:CmpDoc",
                },
                documentation = {
                    border = border "CmpDocBorder",
                    winhighlight = "Normal:CmpDoc",
                },
            },
            snippet = {
                expand = function(args)
                    require("luasnip").lsp_expand(args.body)
                end,
            },

            formatting = formatting_style,

            mapping = {
                ["<C-p>"] = cmp.mapping.select_prev_item(),
                ["<C-n>"] = cmp.mapping.select_next_item(),
                ["<C-d>"] = cmp.mapping.scroll_docs(-4),
                ["<C-f>"] = cmp.mapping.scroll_docs(4),
                ["<C-Space>"] = cmp.mapping.complete(),
                ["<C-e>"] = cmp.mapping.close(),
                ["<CR>"] = cmp.mapping.confirm {
                    behavior = cmp.ConfirmBehavior.Insert,
                    select = true,
                },
                ["<Tab>"] = cmp.mapping(function(fallback)
                    if require("luasnip").expandable() then
                        require("luasnip").expand()
                    else
                        fallback()
                    end
                end, {
                    "i",
                    "s",
                }),
                ["<S-Tab>"] = cmp.mapping(function(fallback)
                    if require("luasnip").expandable() then
                        require("luasnip").expand()
                        if require("luasnip").jumpable(1) then
                            vim.fn.feedkeys(vim.api.nvim_replace_termcodes("<Plug>luasnip-jump-next", true, true, true),
                                "")
                        end
                    else
                        fallback()
                    end
                end, {
                    "i",
                    "s",
                }),
                ["<A-j>"] = cmp.mapping(function(fallback)
                    if require("luasnip").jumpable(1) then
                        vim.fn.feedkeys(vim.api.nvim_replace_termcodes("<Plug>luasnip-jump-next", true, true, true), "")
                    else
                        fallback()
                    end
                end, {
                    "i",
                    "s",
                }),
                ["<A-k>"] = cmp.mapping(function(fallback)
                    if require("luasnip").jumpable(-1) then
                        vim.fn.feedkeys(vim.api.nvim_replace_termcodes("<Plug>luasnip-jump-prev", true, true, true), "")
                    else
                        fallback()
                    end
                end, {
                    "i",
                    "s",
                }),
            },
            sources = {
                { name = "nvim_lsp" },
                { name = "luasnip" },
                {
                    name = "buffer",
                    option = {
                        keyword_pattern = [[\k\+]],
                    }
                },
                { name = "nvim_lua" },
                { name = "path" },
                { name = "calc" },
                { name = "cmp_lsp_rs" },
            },
        }

        options.window.completion.border = border "CmpBorder"

        return options
    end,

    config = function(_, opts)
        require("cmp").setup(opts)
    end,
}
