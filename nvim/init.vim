" default
set tabstop=4
set shiftwidth=4

call plug#begin()

" lspconfig 설치
Plug 'neovim/nvim-lspconfig'

" one dark theme
Plug 'navarasu/onedark.nvim'
" tokyonight theme
Plug 'folke/tokyonight.nvim'
" kanagawa theme
Plug 'rebelot/kanagawa.nvim'
" catppuccin
Plug 'catppuccin/nvim', { 'as': 'catppuccin' }

" Snacks 파일 트리
Plug 'folke/snacks.nvim'
Plug 'nvim-tree/nvim-web-devicons'

" 자동완성
Plug 'hrsh7th/nvim-cmp'
Plug 'hrsh7th/cmp-nvim-lsp'
Plug 'hrsh7th/cmp-path'
Plug 'hrsh7th/cmp-cmdline'

" diff highlight
Plug 'lewis6991/gitsigns.nvim'

" java lsp
Plug 'mfussenegger/nvim-jdtls'

" add pictograms to lsp
Plug 'onsails/lspkind.nvim'

" discord presence
Plug 'andweeb/presence.nvim'

" github copilot
Plug 'github/copilot.vim'
" Mellum 로컬 자동완성 (Copilot 중복 제안 방지)
let g:copilot_enabled = 0
Plug 'milanglacier/minuet-ai.nvim'

" fzf
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'

" vim airline (화면 부가정보)
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'

" git 관련 기능
Plug 'tpope/vim-fugitive'

" 주석 기능
Plug 'preservim/nerdcommenter'

" 괄호사용관련
Plug 'tpope/vim-surround'

" treesitter
Plug 'nvim-treesitter/nvim-treesitter', {'do': ':TSUpdate'}

" indent line
Plug 'lukas-reineke/indent-blankline.nvim'

" highlighit log file
Plug 'mtdl9/vim-log-highlighting'

" markdown viewer
Plug 'toppair/peek.nvim'

" code format
Plug 'stevearc/conform.nvim'

" cursor animation
Plug 'sphamba/smear-cursor.nvim'
call plug#end()

" vim airline 설정
let g:airline_powerline_fonts = 1        " powerline 폰트 사용
let g:airline#extensions#tabline#enabled = 1    " 탭 라인 활성화
let g:airline#extensions#tabline#enabled = 1              " vim-airline 버퍼 목록 켜기
let g:airline#extensions#tabline#fnamemod = ':t'          " vim-airline 버퍼 목록 파일명만 출력
let g:airline#extensions#tabline#buffer_nr_show = 1       " buffer number를 보여준다
let g:airline#extensions#tabline#buffer_nr_format = '%s:' " buffer number format

" nerdcommenter 설정
let g:NERDCreateDefaultMappings = 0        " 기본 매핑 비활성화
let g:NERDToggleCheckAllLines = 1        " 주석 토글시 모든 라인 주석처리
nnoremap // <Plug>NERDCommenterToggle
vnoremap // <Plug>NERDCommenterToggle

" line number 설정
set nu
set relativenumber

" 공백 변환
set list

" width 80에 라인표시
set colorcolumn=80

" set theme
lua require('onedark').setup { style = 'darker' }
lua require('onedark').load()
"colorscheme onedark
"colorscheme tokyonight
"colorscheme tokyonight-storm
"colorscheme tokyonight-night
"colorscheme kanagawa
"colorscheme catppuccin-mocha

lua << EOF
-- Mellum: Ollama 로컬 FIM 자동완성
-- 설치 전에도 설정 파일을 읽을 수 있도록 보호
local minuet_ok, minuet = pcall(require, 'minuet')
if minuet_ok then
    -- 비동기로 서버/모델을 확인하고 5초간 결과를 재사용한다.
    -- Ollama 실행 파일이 없어도 로컬 서버에 연결할 수 있다.
    local ollama = { ready = false, checking = false, checked_at = nil }
    local function ollama_ready()
        local now = vim.uv.now()
        if ollama.checking then return false end
        if ollama.checked_at and now - ollama.checked_at < 5000 then
            return ollama.ready
        end
        ollama.ready = false
        ollama.checking = true
        local function finish(ready)
            ollama.ready = ready
            ollama.checking = false
            ollama.checked_at = vim.uv.now()
        end
        if vim.fn.executable('curl') ~= 1 then
            finish(false)
            return false
        end
        local started = pcall(vim.system, {
            'curl', '--silent', '--fail', '--noproxy', '*',
            '--connect-timeout', '1', '--max-time', '2',
            'http://localhost:11434/api/tags',
        }, { text = true }, vim.schedule_wrap(function(result)
            local ready = false
            if result.code == 0 then
                local ok, data = pcall(vim.json.decode, result.stdout or '')
                if ok and type(data) == 'table' and type(data.models) == 'table' then
                    for _, model in ipairs(data.models) do
                        if type(model) == 'table' then
                            local name = model.name or model.model
                            if name == 'JetBrains/Mellum-4b-sft-all'
                                or name == 'JetBrains/Mellum-4b-sft-all:latest' then
                                ready = true
                                break
                            end
                        end
                    end
                end
            end
            finish(ready)
        end))
        if not started then finish(false) end
        return false
    end
    ollama_ready()
    vim.api.nvim_create_autocmd('InsertEnter', {
        group = vim.api.nvim_create_augroup('MellumOllamaAvailability', { clear = true }),
        callback = function() ollama_ready() end,
    })
    minuet.setup({
        provider = 'openai_fim_compatible',
        enable_predicates = { ollama_ready },
        notify = false, -- 확인 직후 서버가 꺼져도 오류 알림을 표시하지 않음
        n_completions = 1,
        context_window = 8000, -- 문자 수 (토큰 수가 아님)
        debounce = 300,
        throttle = 1000,
        request_timeout = 10,
        virtualtext = {
            auto_trigger_ft = {
                'java', 'kotlin', 'lua', 'python', 'go', 'rust',
                'javascript', 'typescript', 'javascriptreact',
                'typescriptreact', 'vue', 'html', 'css', 'scss',
                'c', 'cpp', 'cs', 'php', 'ruby',
            },
            show_on_completion_menu = true,
            keymap = {
                accept = '<C-g>a',
                accept_line = '<C-g>l',
                dismiss = '<C-g>e',
            },
        },
        provider_options = {
            openai_fim_compatible = {
                name = 'Ollama',
                end_point = 'http://localhost:11434/v1/completions',
                api_key = function() return 'ollama' end,
                model = 'JetBrains/Mellum-4b-sft-all',
                optional = {
                    max_tokens = 128,
                    temperature = 0.2,
                    top_p = 0.9,
                },
            },
        },
    })
    -- 수동 요청은 Minuet의 enable_predicates를 우회하므로 별도로 확인한다.
    vim.keymap.set('i', '<C-g>n', function()
        if ollama_ready() then
            require('minuet.virtualtext').action.next()
        end
    end, { desc = 'Mellum: 서버 연결 시 제안 요청' })
end

-- Snacks 파일 트리
local snacks = require('snacks')
local explorer_tabs = setmetatable({}, { __mode = 'k' })
snacks.setup({
	explorer = { enabled = true },
	picker = {
		enabled = true,
		ui_select = false,
		sources = {
			explorer = {
				-- h는 숨김 파일, i는 Git에서 무시한 파일을 보여 준다는 표시다.
				hidden = true,
				ignored = true,
				-- 트리를 연 탭을 기록하고, 닫을 때 그 탭에 마지막 폴더를 저장한다.
				on_show = function(explorer)
					explorer_tabs[explorer] = vim.api.nvim_get_current_tabpage()
				end,
				on_close = function(explorer)
					local tab = explorer_tabs[explorer]
					if tab and vim.api.nvim_tabpage_is_valid(tab) then
						vim.t[tab].snacks_explorer_cwd = explorer:cwd()
					end
				end,
				-- 파일 목록이나 검색창에 있을 때도 Ctrl-t로 트리를 닫는다.
				win = {
					list = { keys = { ['<C-t>'] = 'close' } },
					input = { keys = { ['<C-t>'] = { 'close', mode = { 'n', 'i' } } } },
				},
			},
		},
	},
})
local function show_explorer(focus_only)
	local explorer = snacks.picker.get({ source = 'explorer' })[1]
	if not explorer then
		-- 이 탭에서 마지막으로 본 폴더가 있으면 그 위치에서 다시 연다.
		local cwd = vim.t.snacks_explorer_cwd
		snacks.explorer({ cwd = cwd and vim.fn.isdirectory(cwd) == 1 and cwd or nil })
	elseif focus_only then
		explorer:focus('list')
	else
		explorer:close()
	end
end
vim.keymap.set('n', '<C-t>', function()
	show_explorer(false)
end, { desc = '파일 트리 열기/닫기' })
vim.keymap.set('n', '<leader>t', function()
	show_explorer(true)
end, { desc = '파일 트리로 이동' })
vim.keymap.set('n', '<leader>e', '<C-w>p') -- 현재 창에서 이전 창으로 이동

vim.keymap.set('n', 'T', function()
	snacks.terminal()
end, { desc = '터미널 열기/닫기' })

vim.lsp.enable({
	'lua_ls', -- lua language server
	'gopls', -- go language server
	'jsonls', -- json language server
	'marksman', -- markdown language server
	'pyrefly', -- python language server
	'rust_analyzer', -- rust language server
	'yamlls', -- yaml language server
	'tombi', -- toml language server
	'jdtls', -- java language server
	-- vscode-langservers-extracted from
	'html',
	'cssls',
	'eslint',
	-- to
	'emmet_language_server', -- html/css abbreviation
	'tailwindcss',
})
vim.lsp.config('vtsls', {
	settings = {
		vtsls = {
			tsserver = {
				globalPlugins = {
					{
						name = '@vue/typescript-plugin',
						location = '/opt/homebrew/bin/vue-language-server',
						languages = { 'vue' },
						configNamespace = 'typescript',
					},
				},
			},
		},
	},
	filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
})
vim.lsp.enable({'vtsls', 'vue_ls'})


require('smear_cursor').enabled = true
require('smear_cursor').setup{
	cursor_color='#38E57B',
	stiffness = 0.8,
	trailing_stiffness = 0.5,
	never_draw_over_target = false,
	distance_stop_animating = 0.5,
	hide_target_hack = true,
    never_draw_over_target = true,
}

-- git diff highlight
require('gitsigns').setup({
	current_line_blame = true, -- 현재 라인에 대한 blame 정보 표시
	current_line_blame_opts = {
		delay = 500,
	},
	on_attach = function(bufnr)
		local gitsigns = require('gitsigns')

		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end
		
		-- key mappings
		map('n', '<leader>hp', gitsigns.preview_hunk, { buffer = bufnr, desc = 'Preview Hunk' })
	end
})

vim.diagnostic.config({
  virtual_text = true,      -- 라인 옆에 에러 메시지 출력
  signs = true,             -- gutter(좌측)에 아이콘 표시
  underline = true,         -- 에러난 부분 밑줄
  update_in_insert = false, -- 입력 중에도 실시간으로 업데이트할지
  severity_sort = true,     -- 심각도별 정렬
})


local capabilities = require('cmp_nvim_lsp').default_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = true

vim.o.completeopt = 'menu,menuone,noselect'
local cmp = require('cmp')
local lspkind = require('lspkind')
cmp.setup({
    sources = {
        { name = 'nvim_lsp' },
        { name = 'buffer' },
        { name = 'path' },
    },
    formatting = {
        format = lspkind.cmp_format(),
    },
    snippet = {
        expand = function(args)
            vim.snippet.expand(args.body)
        end,
    },
    window = {
        completion = cmp.config.window.bordered(),
        documentation = cmp.config.window.bordered(),
    },
    mapping = cmp.mapping.preset.insert({
        ['<C-n>'] = cmp.mapping(cmp.mapping.select_next_item(), {'i','c'}),
        ['<C-p>'] = cmp.mapping(cmp.mapping.select_prev_item() , {'i','c'}),
        -- Tab: Mellum 제안 수락, 제안이 없으면 기본 Tab 동작
        ['<Tab>'] = cmp.mapping(function(fallback)
            local ok, virtualtext = pcall(require, 'minuet.virtualtext')
            if ok and virtualtext.action.is_visible() then
                virtualtext.action.accept()
            else
                fallback()
            end
        end, { 'i' }),
        ['<CR>'] = cmp.mapping(cmp.mapping.confirm({ select = false })),
    })
})
cmp.setup.cmdline({'/', '?'}, {
    mapping = cmp.mapping.preset.cmdline(),
    sources = {
        { name = 'buffer' },
    },
})
cmp.setup.cmdline(':', {
    mapping = cmp.mapping.preset.cmdline(),
    sources = cmp.config.sources({
        { name = 'path' },
    }, {
        { name = 'cmdline' },
    }),
    matching = { disallow_symbol_nonprefix_matching = false }
})

-- treesitter 설정
require'nvim-treesitter'.setup {
    ensure_installed = {
        "bash",
        "css",
        "dockerfile",
        "csv",
        "html",
        "java",
        "javascript",
        "json",
        "kotlin",
        "markdown",
        "python",
        "scss",
        "typescript",
        "vim",
        "vue",
        "yaml",
        "go",
        "rust",
    },
    highlight = {
        enable = true,
        additional_vim_regex_highlighting = false,
    },
}

-- blankline
require("ibl").setup()

-- markdown preview
vim.api.nvim_create_user_command('PeekOpen', require('peek').open, {})
vim.api.nvim_create_user_command('PeekClose', require('peek').close, {})

-- formatter
local conform = require("conform")

-- 프로젝트에 Prettier 설정/의존성이 존재하는지 검사
local function project_has_prettier(dir)
	-- 설정 파일 탐색
	local cfg = vim.fs.find({
		".prettierrc",
		".prettierrc.json",
		".prettierrc.yaml",
		".prettierrc.yml",
		".prettierrc.js",
		".prettierrc.cjs",
		".prettierrc.ts",
		"prettier.config.js",
		"prettier.config.cjs",
		"prettier.config.ts",
	}, { upward = true, path = dir })[1]
	if cfg then return true end

	-- package.json에 prettier 필드가 있는 경우
	local pkg = vim.fs.find("package.json", { upward = true, path = dir })[1]
	if pkg then
		local ok, lines = pcall(vim.fn.readfile, pkg)
		if ok and lines then
			local content = table.concat(lines, "\n")
			-- package.json에 prettier 설정이 있는 경우
			if content:find([["prettier"%s*:]]) then
				return true
			end
			-- dependency에 prettier가 있는 경우
			if content:find([["prettier"%s*]]) then
				return true
			end
		end
	end

	-- 로컬 바이너리 존재 (node_modules/.bin/prettier)
	local bin = vim.fs.find("node_modules/.bin/prettier", { upward = true, path = dir })[1]
	if bin then return true end

	return false
end

-- 프로젝트에 Black 설정/의존성이 존재하는지 검사
local function project_has_black(dir)
	-- pyproject.toml의 [tool.black] 섹션
	local pyproj = vim.fs.find("pyproject.toml", { upward = true, path = dir })[1]
	if pyproj then
		local ok, lines = pcall(vim.fn.readfile, pyproj)
		if ok and lines then
			local content = table.concat(lines, "\n"):lower()
			if content:find("%[tool%.black%]") then
				return true
			end
		end
	end

	local depfile = vim.fs.find({ "requirements.txt" }, { upward = true, path = dir })[1]
	if depfile then
		local ok, lines = pcall(vim.fn.readfile, depfile)
		if ok and lines then
			for _, line in ipairs(lines) do
				local s = line:lower()
				-- 주석이나 빈 줄은 무시
				if not s:match("^%s*#") and s:match("%S") then
					-- black, black==..., black>=..., black[...] 모두 catch
					if s:match("^%s*black%s*$")               -- 그냥 black
						or s:match("^%s*black%s*[%[%]=~<>]")  -- 버전/extra 포함
					then
						return true
					end
				end
			end
		end
	end
	return false
end

conform.setup({
	formatters_by_ft = {
		javascript = { "prettier" },
		typescript  = { "prettier" },
		html        = { "prettier" },
		css         = { "prettier" },
		json        = { "prettier" },
		yaml        = { "prettier" },
		markdown    = { "prettier" },
		python      = { "black" },
	},
	-- 자동포맷 (조건부)
	format_on_save = function(bufnr)
		local ft = vim.bo[bufnr].filetype
		local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":h")

		if ft == "python" and not project_has_black(dir) then
			return nil
		end
		if (ft == "javascript" or ft == "typescript" or ft == "html"
			or ft == "css" or ft == "json" or ft == "yaml" or ft == "markdown")
			and not project_has_prettier(dir) then
			return nil
		end

		return {
			lsp_format = "fallback",
			timeout_ms = 500,
		}
	end,
})

-- 수동포맷 (항상 실행)
vim.api.nvim_create_user_command("Format", function(args)
	local range = nil
	if args.count ~= -1 then
		local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
		range = {
			start = { args.line1, 0 },
			["end"] = { args.line2, end_line:len() },
		}
	end
	require("conform").format({
		async = true,
		lsp_format = "fallback",
		range = range,
	})
end, { range = true })

-- custom keymap
vim.keymap.set({ "n", "v", "o" }, "<C-j>", "4j", { noremap = true, silent = true })
vim.keymap.set({ "n", "v", "o" }, "<C-k>", "4k", { noremap = true, silent = true })
vim.keymap.set({ "n", "v", "o" }, "<C-h>", "4h", { noremap = true, silent = true })
vim.keymap.set({ "n", "v", "o" }, "<C-l>", "4l", { noremap = true, silent = true })
vim.keymap.set("v", "<C-c>", '"+y', { noremap = true, silent = true })  -- 선택영역 복사

EOF

