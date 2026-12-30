--
-- This is file `autolongs.lua',
-- generated with the docstrip utility.
--
-- The original source files were:
--
-- autolongs.dtx  (with options: `lua')
-- 
-- This is a generated file.
-- 
-- Copyright 2026 autolongs contributors
-- 
-- This file may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3c of this license or (at your option) any later
-- version.  The latest version of this license is in
-- 
--    https://www.latex-project.org/lppl.txt
-- 
-- and version 1.3c or later is part of all distributions of
-- LaTeX version 2009/09/24 or later.
-- 
-- autolongs.lua
-- Automatic contextual long s (U+017F) via LuaTeX / luaotfload GSUB injection.
-- Part of the autolongs LaTeX package.

local M = {}

local utf8_codes = utf8.codes
local type = type
local next = next
local tostring = tostring
local lower = string.lower
local concat = table.concat
local sort = table.sort

------------------------------------------------------------------------
-- Logging helpers
------------------------------------------------------------------------

local function warn(msg)
    if luatexbase and luatexbase.module_warning then
        luatexbase.module_warning("autolongs", msg)
    elseif texio and texio.write_nl then
        texio.write_nl("term and log", "Package autolongs Warning: " .. msg)
    end
end
------------------------------------------------------------------------
-- Unicode Latin lowercase & accented vowel classification
------------------------------------------------------------------------

local LATIN_RANGES = {
    { 0x0061, 0x007A }, -- Basic Latin lowercase a-z
    { 0x00DF, 0x00F6 }, -- Latin-1 Supplement lowercase
    { 0x00F8, 0x00FF },
    { 0x0100, 0x024F }, -- Latin Extended-A & Extended-B
    { 0x1E00, 0x1EFF }, -- Latin Extended Additional
    { 0x2C60, 0x2C7F }, -- Latin Extended-C
    { 0xA720, 0xA7FF }, -- Latin Extended-D
}

local EXTRA_LOWER = {
    0x00DF, -- sharp s (U+00DF)
    0x0131, -- dotless i (U+0131)
    0x0133, -- ij (U+0133)
    0x0138, -- kra (U+0138)
    0x0149, -- n preceded by apostrophe (U+0149)
    0x0153, -- oe (U+0153)
    0x017F, -- long s (U+017F)
    0x0237, -- dotless j (U+0237)
}

local VOWEL_BASES = {
    [0x0061] = true, -- a
    [0x0065] = true, -- e
    [0x0069] = true, -- i
    [0x006F] = true, -- o
    [0x0075] = true, -- u
    [0x0079] = true, -- y
}

local STATIC_ACCENTED_LOWER_VOWELS = {
    -- Latin-1 Supplement (a/e/i/o/u/y with diacritics)
    0x00E0, 0x00E1, 0x00E2, 0x00E3, 0x00E4, 0x00E5,
    0x00E8, 0x00E9, 0x00EA, 0x00EB,
    0x00EC, 0x00ED, 0x00EE, 0x00EF,
    0x00F2, 0x00F3, 0x00F4, 0x00F5, 0x00F6,
    0x00F9, 0x00FA, 0x00FB, 0x00FC,
    0x00FD, 0x00FF,
    -- Latin Extended-A
    0x0101, 0x0103, 0x0105,
    0x0113, 0x0115, 0x0117, 0x0119, 0x011B,
    0x0129, 0x012B, 0x012D, 0x012F,
    0x014D, 0x014F, 0x0151,
    0x0169, 0x016B, 0x016D, 0x016F, 0x0171, 0x0173,
    0x0177,
    -- Latin Extended-B accented and caron vowels
    0x01CE, 0x01D0, 0x01D2, 0x01D4,
    0x01D6, 0x01D8, 0x01DA, 0x01DC,
    0x01DF, 0x01E1, 0x01EB, 0x01ED,
    0x01FB, 0x01FD, 0x01FF,
    0x0201, 0x0203, 0x0205, 0x0207, 0x0209, 0x020B,
    0x020D, 0x020F, 0x0215, 0x0217,
    0x0227, 0x0229, 0x022B, 0x022D, 0x022F, 0x0231, 0x0233,
}

local I_CLASS = {
    0x0069, -- i
    0x00EC, -- i grave
    0x00ED, -- i acute
    0x00EE, -- i circumflex
    0x00EF, -- i diaeresis
    0x0129, -- i tilde
    0x012B, -- i macron
    0x012D, -- i breve
    0x012F, -- i ogonek
    0x0131, -- dotless i
    0x01D0, -- i caron
    0x1EC9, -- i hook above
    0x1ECB, -- i dot below
}

local F_GLYPHS = {
    0x0066, -- f
    0xFB00, -- ff ligature (U+FB00)
    0xFB01, -- fi ligature (U+FB01)
    0xFB02, -- fl ligature (U+FB02)
    0xFB03, -- ffi ligature (U+FB03)
    0xFB04, -- ffl ligature (U+FB04)
}
local function build_char_classes()
    local all_lower_set = {}
    local accented_vowel_set = {}

    -- Always populate Basic Latin a-z and Latin-1 Supplement lowercase
    for cp = 0x0061, 0x007A do all_lower_set[cp] = true end
    for cp = 0x00DF, 0x00F6 do all_lower_set[cp] = true end
    for cp = 0x00F8, 0x00FF do all_lower_set[cp] = true end
    for i = 1, #EXTRA_LOWER do all_lower_set[EXTRA_LOWER[i]] = true end

    -- Supplement with luaotfload-unicode if available
    local ok_uni, uni = pcall(require, "luaotfload-unicode")
    if ok_uni and type(uni) == "table" and uni.casemapping then
        local cased = uni.casemapping.cased
        local lowercase = uni.casemapping.lowercase
        if cased and lowercase then
            for r = 1, #LATIN_RANGES do
                local lo, hi = LATIN_RANGES[r][1], LATIN_RANGES[r][2]
                for cp = lo, hi do
                    if cased[cp] and not lowercase[cp] then
                        all_lower_set[cp] = true
                    end
                end
            end
        end
    else
        -- Fallback: Latin Extended-A odd codepoints are generally lowercase
        for cp = 0x0101, 0x0177, 2 do
            if cp ~= 0x0138 and cp ~= 0x0149 then
                all_lower_set[cp] = true
            end
        end
        for cp = 0x017A, 0x017E, 2 do
            all_lower_set[cp] = true
        end
    end

    -- Static accented vowel baseline
    for i = 1, #STATIC_ACCENTED_LOWER_VOWELS do
        accented_vowel_set[STATIC_ACCENTED_LOWER_VOWELS[i]] = true
    end

    -- Augment accented vowels using NFD decomposition if available
    local ok_norm, norm = pcall(require, "lua-uni-normalize")
    if ok_norm and type(norm) == "table" and type(norm.NFD) == "function" then
        local nfd = norm.NFD
        for cp in next, all_lower_set do
            if cp >= 0x00C0 then
                local ok_d, dec = pcall(nfd, utf8.char(cp))
                if ok_d and dec and #dec > 0 then
                    local len = utf8.len(dec)
                    if len and len > 1 then
                        local first = utf8.codepoint(dec, 1)
                        if VOWEL_BASES[first] then
                            accented_vowel_set[cp] = true
                        end
                    end
                end
            end
        end
    end

    local all_lower = {}
    for cp in next, all_lower_set do
        all_lower[#all_lower + 1] = cp
    end
    sort(all_lower)

    return all_lower, all_lower_set, accented_vowel_set
end

local ALL_LOWER, ALL_LOWER_SET, ACCENTED_LOWER_VOWELS = build_char_classes()
------------------------------------------------------------------------
-- Presets & configuration schema
------------------------------------------------------------------------

local VALID_ENUMS = {
    medial_ss       = { ["long-short"] = true, ["long-long"] = true, ["before-i-short"] = true },
    final_ss        = { ["long-short"] = true, ["short-short"] = true },
    before_f        = { ["short"] = true, ["long"] = true },
    after_f         = { ["short"] = true, ["long"] = true },
    before_b        = { ["short"] = true, ["long"] = true },
    before_k        = { ["short"] = true, ["long"] = true },
    before_h        = { ["short"] = true, ["long"] = true },
    before_accented = { ["short"] = true, ["long"] = true },
    before_hyphen   = { ["short"] = true, ["long"] = true },
}

local BUILTIN_PRESETS = {
    english = {
        medial_ss       = "long-short",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "short",
        before_b        = "short",
        before_k        = "short",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    ["english-late"] = {
        medial_ss       = "long-short",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "short",
        before_b        = "long",
        before_k        = "long",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    ["english-17c"] = {
        medial_ss       = "long-long",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "short",
        before_b        = "short",
        before_k        = "short",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    ["english-italic"] = {
        medial_ss       = "long-long",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "short",
        before_b        = "long",
        before_k        = "long",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    continental = {
        medial_ss       = "long-long",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "long",
        before_b        = "long",
        before_k        = "long",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    french = {
        medial_ss       = "long-long",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "long",
        before_b        = "short",
        before_k        = "short",
        before_h        = "short",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    italian = {
        medial_ss       = "before-i-short",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "long",
        before_b        = "short",
        before_k        = "long",
        before_h        = "long",
        before_accented = "short",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    spanish = {
        medial_ss       = "before-i-short",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "long",
        before_b        = "short",
        before_k        = "long",
        before_h        = "short",
        before_accented = "short",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
    minimal = {
        medial_ss       = "long-long",
        final_ss        = "long-short",
        before_f        = "short",
        after_f         = "long",
        before_b        = "long",
        before_k        = "long",
        before_h        = "long",
        before_accented = "long",
        before_hyphen   = "short",
        protect_before  = "",
        protect_after   = "",
    },
}

local PRESET_ALIASES = {
    ["english-18c"] = "english",
    ["latin"]       = "continental",
}

local function copy_cfg(src)
    return {
        medial_ss       = src.medial_ss,
        final_ss        = src.final_ss,
        before_f        = src.before_f,
        after_f         = src.after_f,
        before_b        = src.before_b,
        before_k        = src.before_k,
        before_h        = src.before_h,
        before_accented = src.before_accented,
        before_hyphen   = src.before_hyphen,
        protect_before  = src.protect_before or "",
        protect_after   = src.protect_after or "",
    }
end
-- Extract sorted unique UTF-8 codepoints from a string, ignoring spaces/commas.
local function parse_char_list(str)
    if not str or str == "" then return {} end
    local seen = {}
    local out = {}
    for _, cp in utf8_codes(str) do
        -- Ignore ASCII space, tab, newline, comma
        if cp ~= 0x20 and cp ~= 0x09 and cp ~= 0x0A and cp ~= 0x0D and cp ~= 0x2C then
            if not seen[cp] then
                seen[cp] = true
                out[#out + 1] = cp
            end
        end
    end
    sort(out)
    return out
end

local function normalize_char_list_str(str)
    local cps = parse_char_list(str)
    if #cps == 0 then return "" end
    local buf = {}
    for i = 1, #cps do
        buf[i] = string.format("%X", cps[i])
    end
    return concat(buf, ",")
end

local function canonical_key(cfg)
    return concat({
        cfg.medial_ss,
        cfg.final_ss,
        cfg.before_f,
        cfg.after_f,
        cfg.before_b,
        cfg.before_k,
        cfg.before_h,
        cfg.before_accented,
        cfg.before_hyphen,
        normalize_char_list_str(cfg.protect_before),
        normalize_char_list_str(cfg.protect_after),
    }, "|")
end
------------------------------------------------------------------------
-- Profile registry & GSUB feature builder
------------------------------------------------------------------------

local presets = {}         -- name (lowercase) -> cfg
local preset_ids = {}      -- name (lowercase) -> profile.id
local profiles_by_key = {} -- canonical_key -> profile
local profiles_by_id = {}  -- profile.id -> profile
local next_profile_num = 0
local default_profile = nil

local LIGATURE_FEATURES = {
    liga = true,
    clig = true,
    hlig = true,
    dlig = true,
    rlig = true,
    calt = true,
}

local PRE_FEATURES = {
    ccmp  = true,
    locl  = true,
    smcp  = true,
    c2sc  = true,
    pcap  = true,
    c2pc  = true,
    unic  = true,
    case  = true,
    upper = true,
    lower = true,
}

local function has_valid_longs(data)
    local descriptions = data and data.descriptions
    return descriptions ~= nil
       and descriptions[0x0073] ~= nil
       and descriptions[0x017F] ~= nil
end
local function make_initializer(tag)
    return function(specification, data)
        local resources = data and data.resources
        local sequences = resources and resources.sequences
        if not sequences then
            specification.position = 1
            return true
        end

        local first_gsub = nil
        local first_lig = nil
        local after_pre = nil

        for i = 1, #sequences do
            local seq = sequences[i]
            local t = seq.type
            if t and t:sub(1, 4) == "gsub" then
                if not first_gsub then
                    first_gsub = i
                end
                local feats = seq.features
                if feats then
                    if not first_lig then
                        for k in next, feats do
                            if LIGATURE_FEATURES[k] then
                                first_lig = i
                                break
                            end
                        end
                    end
                    for k in next, feats do
                        if PRE_FEATURES[k] or k == tag then
                            after_pre = i + 1
                            break
                        end
                    end
                end
            end
        end

        if first_lig then
            specification.position = first_lig
        else
            specification.position = after_pre or first_gsub or 1
        end

        -- Must return true so this initializer runs on every font (not cleared).
        return true
    end
end

local function filter_to_font(list, descriptions)
    local out = {}
    for i = 1, #list do
        local cp = list[i]
        if descriptions[cp] then
            out[#out + 1] = cp
        end
    end
    return out
end
local function build_spec(tag, cfg)
    local init_fn = make_initializer(tag)
    local protect_before_cps = parse_char_list(cfg.protect_before)
    local protect_after_cps = parse_char_list(cfg.protect_after)

    local dataset = {
        -- Stage 1: contextual s (U+0073) -> long s (U+017F)
        {
            name       = tag,
            type       = "chainsubstitution",
            flags      = { false, false, false, false },
            valid      = has_valid_longs,
            initialize = init_fn,
            lookups    = {
                [1] = {
                    type = "substitution",
                    data = { [0x0073] = 0x017F },
                },
                -- Explicit identity sublookup: never use `false`, because
                -- fontloader-font-otc.lua hassteps() silently drops rules
                -- without active sublookup steps.
                [2] = {
                    type = "substitution",
                    data = { [0x0073] = 0x0073 },
                },
            },
            data = function(fontdata)
                local descriptions = fontdata.descriptions

                -- Build excluded-after set
                local excluded_after = {}
                if cfg.before_f == "short" then
                    for i = 1, #F_GLYPHS do
                        excluded_after[F_GLYPHS[i]] = true
                    end
                end
                if cfg.before_b == "short" then excluded_after[0x0062] = true end
                if cfg.before_k == "short" then excluded_after[0x006B] = true end
                if cfg.before_h == "short" then excluded_after[0x0068] = true end
                if cfg.before_accented == "short" then
                    for cp in next, ACCENTED_LOWER_VOWELS do
                        excluded_after[cp] = true
                    end
                end
                for i = 1, #protect_before_cps do
                    excluded_after[protect_before_cps[i]] = true
                end

                local allowed_after = {}
                for i = 1, #ALL_LOWER do
                    local cp = ALL_LOWER[i]
                    if descriptions[cp] and not excluded_after[cp] then
                        allowed_after[#allowed_after + 1] = cp
                    end
                end
                if cfg.before_hyphen == "long" and descriptions[0x002D] then
                    allowed_after[#allowed_after + 1] = 0x002D
                end

                -- Build protect-after (preceding glyph) set
                local protect_after_set = {}
                if cfg.after_f == "short" then
                    protect_after_set[0x0066] = true -- f
                    protect_after_set[0xFB00] = true -- ff ligature (U+FB00)
                end
                for i = 1, #protect_after_cps do
                    protect_after_set[protect_after_cps[i]] = true
                end
                local protect_after = {}
                for cp in next, protect_after_set do
                    if descriptions[cp] then
                        protect_after[#protect_after + 1] = cp
                    end
                end
                sort(protect_after)

                local rules = {}
                if #protect_after > 0 then
                    rules[#rules + 1] = {
                        before  = { protect_after },
                        current = { { 0x0073 } },
                        lookups = { 2 },
                    }
                end

                if cfg.final_ss == "short-short" then
                    local allowed_after_no_s = {}
                    for i = 1, #allowed_after do
                        local cp = allowed_after[i]
                        if cp ~= 0x0073 and cp ~= 0x017F then
                            allowed_after_no_s[#allowed_after_no_s + 1] = cp
                        end
                    end
                    if #allowed_after > 0 then
                        rules[#rules + 1] = {
                            current = { { 0x0073 } },
                            after   = { { 0x0073 }, allowed_after },
                            lookups = { 1 },
                        }
                    end
                    if #allowed_after_no_s > 0 then
                        rules[#rules + 1] = {
                            current = { { 0x0073 } },
                            after   = { allowed_after_no_s },
                            lookups = { 1 },
                        }
                    end
                else
                    if #allowed_after > 0 then
                        rules[#rules + 1] = {
                            current = { { 0x0073 } },
                            after   = { allowed_after },
                            lookups = { 1 },
                        }
                    end
                end

                return { rules = rules }
            end,
        },
    }

    -- Stage 2: refine medial double long s (only when needed)
    if cfg.medial_ss == "long-short" then
        dataset[#dataset + 1] = {
            name       = tag,
            type       = "chainsubstitution",
            flags      = { false, false, false, false },
            valid      = has_valid_longs,
            initialize = init_fn,
            lookups    = {
                [1] = {
                    type = "substitution",
                    data = { [0x017F] = 0x0073 },
                },
            },
            data = function()
                return {
                    rules = {
                        {
                            before  = { { 0x017F } },
                            current = { { 0x017F } },
                            lookups = { 1 },
                        },
                    },
                }
            end,
        }
    elseif cfg.medial_ss == "before-i-short" then
        dataset[#dataset + 1] = {
            name       = tag,
            type       = "chainsubstitution",
            flags      = { false, false, false, false },
            valid      = has_valid_longs,
            initialize = init_fn,
            lookups    = {
                [1] = {
                    type = "substitution",
                    data = { [0x017F] = 0x0073 },
                },
            },
            data = function(fontdata)
                local i_class = filter_to_font(I_CLASS, fontdata.descriptions)
                if #i_class == 0 then
                    return { rules = {} }
                end
                return {
                    rules = {
                        {
                            before  = { { 0x017F } },
                            current = { { 0x017F } },
                            after   = { i_class },
                            lookups = { 1 },
                        },
                    },
                }
            end,
        }
    end

    return {
        name    = tag,
        dataset = dataset,
    }
end
local function normalize_opts(opts, base)
    local cfg = copy_cfg(base or (default_profile and default_profile.cfg) or BUILTIN_PRESETS.english)
    if type(opts) == "table" then
        if opts.preset and opts.preset ~= "" then
            local pname = lower(tostring(opts.preset))
            pname = PRESET_ALIASES[pname] or pname
            local pcfg = presets[pname]
            if pcfg then
                cfg = copy_cfg(pcfg)
            else
                warn("Unknown preset '" .. tostring(opts.preset) .. "', ignoring.")
            end
        end
        for k, allowed in next, VALID_ENUMS do
            local v = opts[k]
            if v ~= nil and v ~= "" then
                v = lower(tostring(v))
                if allowed[v] then
                    cfg[k] = v
                else
                    warn("Invalid value '" .. v .. "' for option '" .. k .. "', keeping '" .. cfg[k] .. "'.")
                end
            end
        end
        if opts.protect_before ~= nil then
            cfg.protect_before = tostring(opts.protect_before)
        end
        if opts.protect_after ~= nil then
            cfg.protect_after = tostring(opts.protect_after)
        end
    end
    return cfg
end

local function register_profile_cfg(cfg)
    local key = canonical_key(cfg)
    local existing = profiles_by_key[key]
    if existing then
        return existing
    end
    next_profile_num = next_profile_num + 1
    local id = "p" .. tostring(next_profile_num)
    local tag = "als_" .. id
    local profile = {
        id   = id,
        tag  = tag,
        key  = key,
        cfg  = copy_cfg(cfg),
        spec = build_spec(tag, cfg),
    }
    profiles_by_key[key] = profile
    profiles_by_id[id] = profile
    return profile
end
------------------------------------------------------------------------
-- Public API
------------------------------------------------------------------------

function M.has_preset(name)
    if type(name) ~= "string" then return false end
    local k = lower(name)
    k = PRESET_ALIASES[k] or k
    return presets[k] ~= nil
end

function M.get_preset_id(name)
    if type(name) ~= "string" then return nil end
    local k = lower(name)
    k = PRESET_ALIASES[k] or k
    return preset_ids[k]
end

function M.get_default_id()
    return default_profile and default_profile.id or "p1"
end

function M.resolve_profile(opts)
    local cfg = normalize_opts(opts, default_profile and default_profile.cfg or BUILTIN_PRESETS.english)
    local profile = register_profile_cfg(cfg)
    return profile.id
end

function M.set_default(opts)
    local cfg = normalize_opts(opts, default_profile and default_profile.cfg or BUILTIN_PRESETS.english)
    local profile = register_profile_cfg(cfg)
    default_profile = profile
    return profile.id
end

function M.define_preset(name, opts)
    if type(name) ~= "string" or name == "" then
        warn("Preset name must be a non-empty string.")
        return nil
    end
    local k = lower(name)
    local cfg = normalize_opts(opts, default_profile and default_profile.cfg or BUILTIN_PRESETS.english)
    local profile = register_profile_cfg(cfg)
    presets[k] = copy_cfg(cfg)
    preset_ids[k] = profile.id
    return profile.id
end

-- Helper for LaTeX: emit preset config or resolve safely
function M.get_preset_cfg(name)
    if type(name) ~= "string" then return nil end
    local k = lower(name)
    k = PRESET_ALIASES[k] or k
    return presets[k]
end

-- Initialize built-in presets and default
for name, cfg in next, BUILTIN_PRESETS do
    local p = register_profile_cfg(cfg)
    presets[name] = copy_cfg(cfg)
    preset_ids[name] = p.id
end
for alias, target in next, PRESET_ALIASES do
    preset_ids[alias] = preset_ids[target]
end
default_profile = profiles_by_id[preset_ids.english]
------------------------------------------------------------------------
-- luaotfload feature registration
------------------------------------------------------------------------

local function resolve_value_to_profile(value)
    if value == true or value == "on" or value == "true" or value == "default" or value == "" then
        return default_profile
    end
    if type(value) ~= "string" then
        return default_profile
    end
    local k = lower(value)
    if profiles_by_id[k] then
        return profiles_by_id[k]
    end
    local aliased = PRESET_ALIASES[k] or k
    local pid = preset_ids[aliased]
    if pid and profiles_by_id[pid] then
        return profiles_by_id[pid]
    end
    -- Also allow passing raw tag "als_p1"
    if k:sub(1, 4) == "als_" and profiles_by_id[k:sub(5)] then
        return profiles_by_id[k:sub(5)]
    end
    return nil
end

local function init_node(tfmdata, value)
    if not value or value == "off" or value == "false" or value == "none" then
        return
    end
    local shared = tfmdata.shared
    local features = shared and shared.features
    if not features then
        return
    end
    -- Automatically suppress long s for SmallCaps, Unicase, and Uppercase
    if features.smcp or features.c2sc or features.pcap or features.unic or features.upper then
        return
    end

    local profile = resolve_value_to_profile(value)
    if not profile then
        warn("Unknown AutoLongS profile '" .. tostring(value) .. "'.")
        return
    end

    local rawdata = shared.rawdata
    if not rawdata then
        return
    end

    -- Lazily inject GSUB lookups (idempotent via rawdata.resources.alreadydone)
    if fonts and fonts.handlers and fonts.handlers.otf and fonts.handlers.otf.enhancers then
        fonts.handlers.otf.enhancers.addfeature(rawdata, profile.tag, profile.spec)
        features[profile.tag] = true
    end
end

local function make_unsupported_init(mode_name)
    return function(tfmdata, value)
        if not value or value == "off" or value == "false" or value == "none" then
            return
        end
        warn("autolongs requires Renderer=Node (mode=node); ignoring in " .. mode_name .. " mode.")
    end
end

if fonts and fonts.handlers and fonts.handlers.otf and fonts.handlers.otf.features then
    fonts.handlers.otf.features.register {
        name         = "autolongs",
        description  = "Contextual historical long s substitution",
        initializers = {
            node = init_node,
            base = make_unsupported_init("base"),
            harf = make_unsupported_init("harf"),
        },
    }
end

_G.autolongs = M
return M
