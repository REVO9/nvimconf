local function get_paths_from_buf(figure_name, buf_path)
    local path = vim.fn.fnamemodify(buf_path, ":h")
    local figures_path = path .. "/figures/"
    vim.fn.mkdir(figures_path, "p")
    local rnote_template_path = vim.fn.stdpath('config') .. "/lua/revo/assets/template.rnote"
    return {
        root = path,
        figures_path = figures_path,
        rnote = figures_path .. figure_name .. ".rnote",
        svg = figures_path .. figure_name .. ".svg",
        template = rnote_template_path
    }
end

local function get_paths(figure_name)
    local buf_path = vim.api.nvim_buf_get_name(0)
    return get_paths_from_buf(figure_name, buf_path)
end

local function compile_figure(paths)
    vim.fn.jobstart({
        "rnote-cli",
        "export", "selection",
        "-b",
        "--on-conflict", "overwrite",
        "-o", paths.svg,
        "all",
        paths.rnote,
    }, {
        stdout_buffered = true,
        stderr_buffered = true,
        on_exit = function(ev)
        end
    })
end

local function list_figures()
    local buf_path = vim.api.nvim_buf_get_name(0)
    local path = vim.fn.fnamemodify(buf_path, ":h") .. "/figures/"
    local files = vim.fn.glob(path .. "*.rnote", false, true)
    local names = {}
    for _, f in ipairs(files) do
        table.insert(names, vim.fn.fnamemodify(f, ":t:r"))
    end
    return names
end

local function compile_all_figures()
    for _, value in ipairs(list_figures()) do
        compile_figure(get_paths(value));
    end
end

local function figure_str(file_name)
    return "#image(width: 50%, \"figures/" .. file_name .. "\")"
end

function FigureNew(opts)
    local name = opts.fargs[1]
    if name == nil then
        local index = 1;
        while true do
            name = "UnnamedFigure" .. tostring(index)
            local paths = get_paths(name);
            if vim.fn.filereadable(paths.rnote) == 0 then
                break;
            end
            index = index + 1;
        end
    end
    local paths = get_paths(name)
    if vim.fn.filereadable(paths.rnote) == 0 then
        vim.fn.system({ "cp", paths.template, paths.rnote })
        while vim.fn.filereadable(paths.rnote) == 0 do

        end
        print("compiling")
        compile_figure(paths)
    end
    vim.api.nvim_paste("\n" .. figure_str(name .. ".svg") .. "\n", false, -1)
    FigureEdit({ fargs = { name } })
end

function FigureEdit(opts)
    local name = opts.fargs[1]
    local paths = get_paths(name)
    if vim.fn.filereadable(paths.rnote) == 0 then
        error("Figure does not exist: " .. name)
    end
    vim.fn.jobstart({ "rnote", paths.rnote }, { detach = true })
end

function FigureRename(opts)
    local current_name = opts.fargs[1]
    local new_name = opts.fargs[2]
    local current_paths = get_paths(current_name);
    local new_paths = get_paths(new_name);
    if vim.fn.filereadable(current_paths.rnote) == 0 then
        error("Figure does not exist: " .. current_name)
    end
    if vim.fn.filereadable(new_paths.rnote) == 1 then
        error("Figure already exists: " .. new_name)
    end
    vim.fn.system{"mv", current_paths.rnote, new_paths.rnote};
    if vim.fn.filereadable(current_paths.svg) then
        vim.fn.system{"mv", current_paths.svg, new_paths.svg};
    end

    vim.cmd("vimgrep /figures/".. current_name .."/j " .. current_paths.root .. "/**/*.typ")
    vim.cmd("cfdo %s/figures\\/" .. current_name .. "/figures\\/" .. new_name .. "/ge | update")
end

function FigureUpdate(opts)
    local name = opts.fargs[1]
    local paths = get_paths(name)
    if vim.fn.filereadable(paths.rnote) == 0 then
        print("Figure does not exist: " .. name)
        return
    end
    compile_figure(paths)
end

function FigureUpdateAll(opts)
    compile_all_figures()
end

local function figure_complete(arg_lead, _, _)
    local names = list_figures()
    local matches = {}
    for _, n in ipairs(names) do
        if n:match("^" .. vim.pesc(arg_lead)) then
            table.insert(matches, n)
        end
    end
    return matches
end

vim.api.nvim_create_autocmd({ "BufAdd" }, {
    pattern = { '*.tex', '*.typ' },
    callback = function(ev)
        local fwatch = require("fwatch")
        local debounce_timers = {}

        fwatch.watch("figures", {
            on_event = function(filename, events, unwatch)
                local figure_name = vim.fn.fnamemodify(filename, ":t:r")
                local extension = vim.fn.fnamemodify(filename, ":t:e")

                if extension ~= "rnote" then
                    return
                end

                if debounce_timers[filename] then
                    debounce_timers[filename]:stop()
                    debounce_timers[filename]:close()
                end

                local timer = vim.loop.new_timer()
                debounce_timers[filename] = timer

                timer:start(300, 0, function()
                    vim.schedule(function()
                        print("figure " .. figure_name .. " was changed, recompiling")
                        compile_figure(get_paths_from_buf(figure_name, ev.filename))
                    end)
                    timer:stop()
                    timer:close()
                    debounce_timers[filename] = nil
                end)
            end
        })
    end
})

vim.api.nvim_create_user_command("FigureNew", FigureNew, { nargs = "?" })
vim.api.nvim_create_user_command("FigureEdit", FigureEdit, { nargs = 1, complete = figure_complete })
vim.api.nvim_create_user_command("FigureRename", FigureRename, { nargs = "*", complete = figure_complete })
vim.api.nvim_create_user_command("FigureUpdate", FigureUpdate, { nargs = 1, complete = figure_complete })
vim.api.nvim_create_user_command("FigureUpdateAll", FigureUpdateAll, { nargs = 0 })
