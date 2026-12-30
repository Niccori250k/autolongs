#!/usr/bin/env texlua
-- samples/build-samples.lua
-- Cross-platform build script for the autolongs Cormorant Garamond sample PDFs.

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

local script_path = norm_path(arg[0] or "samples/build-samples.lua")
if not is_abs(script_path) then
    script_path = norm_path(lfs.currentdir()) .. "/" .. script_path
end
local script_dir = dirname(script_path)
local repo_root = dirname(script_dir)

local sep = (os.type == "windows") and ";" or ":"
os.setenv("TEXINPUTS", repo_root .. sep .. (os.getenv("TEXINPUTS") or ""))
os.setenv("LUAINPUTS", repo_root .. sep .. (os.getenv("LUAINPUTS") or ""))

local samples = {
    "sample-english-18c",
    "sample-english-17c",
    "sample-multilingual",
}

local aux_exts = { ".aux", ".log", ".out" }

for _, name in ipairs(samples) do
    local tex_file = script_dir .. "/" .. name .. ".tex"
    print("=== Compiling " .. name .. ".tex ===")
    io.stdout:flush()
    local rc, err = os.spawn({
        "lualatex",
        "--interaction=nonstopmode",
        "--halt-on-error",
        "--output-directory=" .. script_dir,
        tex_file,
    })
    if rc ~= 0 then
        if rc == nil then
            io.stderr:write("Failed to execute lualatex for " .. name .. ".tex: " .. tostring(err) .. "\n")
            os.exit(1)
        end
        io.stderr:write("Failed to compile " .. name .. ".tex (exit code " .. tostring(rc) .. ").\n")
        os.exit(rc)
    end
    for _, ext in ipairs(aux_exts) do
        os.remove(script_dir .. "/" .. name .. ext)
    end
end

print("=== All sample PDFs built cleanly. ===")
