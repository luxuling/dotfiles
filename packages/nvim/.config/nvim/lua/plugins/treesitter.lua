return {
	"nvim-treesitter/nvim-treesitter",
	branch = "main",
	lazy = false,
	build = ":TSUpdate",
	config = function()
		local ts = require("nvim-treesitter")

		ts.install({ "php", "php_only", "phpdoc", "blade", "html", "css", "javascript", "json", "lua" })

		-- The main branch does not start highlighting on its own, and only installs missing parsers on request.
		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
			callback = function(args)
				local lang = vim.treesitter.language.get_lang(args.match)
				if not lang or not vim.list_contains(ts.get_available(), lang) then
					return
				end

				if not vim.list_contains(ts.get_installed(), lang) then
					ts.install(lang)
					return
				end

				vim.treesitter.start(args.buf, lang)
				vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			end,
		})
	end,
}
