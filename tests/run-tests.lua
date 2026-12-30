#!/usr/bin/env texlua
-- tests/run-tests.lua
-- Cross-platform test runner for the autolongs LuaLaTeX package.

local lfs = require("lfs")

local function norm_path(p)
    return (p:gsub("\\", "/"):gsub("/+$", ""))
end

local function is_abs(p)
    return p:sub(1, 1) == "/" or p:match("^%a:/") ~= nil
end

local function dirname(p)
    local dir = norm_path(p):match("^(.*)/[^/]+$")
    return dir or "."
end

local script_path = norm_path(arg[0] or "tests/run-tests.lua")
if not is_abs(script_path) then
    script_path = norm_path(lfs.currentdir()) .. "/" .. script_path
end
local script_dir = dirname(script_path)
local repo_root = dirname(script_dir)

local sep = (os.type == "windows") and ";" or ":"
os.setenv("TEXINPUTS", repo_root .. sep .. (os.getenv("TEXINPUTS") or ""))
os.setenv("LUAINPUTS", repo_root .. sep .. (os.getenv("LUAINPUTS") or ""))

local out_dir = script_dir .. "/build"
local attr = lfs.attributes(out_dir)
if not attr then
    local ok, err = lfs.mkdir(out_dir)
    if not ok then
        io.stderr:write("Failed to create build directory '" .. out_dir .. "': " .. tostring(err) .. "\n")
        os.exit(1)
    end
end

local tests = {
    "test-rules.tex",
    "test-babel.tex",
    "test-polyglossia.tex",
}

for _, name in ipairs(tests) do
    local tex_file = script_dir .. "/" .. name
    print("=== Running " .. name .. " ===")
    io.stdout:flush()
    local rc, err = os.spawn({
        "lualatex",
        "--interaction=nonstopmode",
        "--halt-on-error",
        "--output-directory=" .. out_dir,
        tex_file,
    })
    if rc ~= 0 then
        if rc == nil then
            io.stderr:write("Failed to execute lualatex for " .. name .. ": " .. tostring(err) .. "\n")
            os.exit(1)
        end
        io.stderr:write("autolongs test " .. name .. " failed with exit code " .. tostring(rc) .. ".\n")
        os.exit(rc)
    end
end

print("=== All autolongs test suites passed. ===")
