-- Enhanced DarkRP Rank System - Loader
-- lua/autorun/sh_enhanced_ranks_loader.lua

ENHANCED_RANKS = ENHANCED_RANKS or {}

print("═══════════════════════════════════════════════════")
print("     Enhanced DarkRP Rank System - Loading...")
print("═══════════════════════════════════════════════════")

-- ════════════════════════════════════════════
-- SHARED FILES
-- ════════════════════════════════════════════

local function LoadShared(file)
    if SERVER then AddCSLuaFile("enhanced_ranks/shared/" .. file) end
    include("enhanced_ranks/shared/" .. file)
    print("[Enhanced Ranks] Loaded shared: " .. file)
end

LoadShared("sh_config.lua")
LoadShared("sh_core.lua")

-- ════════════════════════════════════════════
-- SERVER FILES
-- ════════════════════════════════════════════

if SERVER then
    local serverFiles = {
        "sv_core.lua",
        "sv_database.lua",
        "sv_networking.lua",
        "sv_xp.lua",
        "sv_commands.lua"
    }
    
    for _, file in ipairs(serverFiles) do
        include("enhanced_ranks/server/" .. file)
        print("[Enhanced Ranks] Loaded server: " .. file)
    end
end

-- ════════════════════════════════════════════
-- CLIENT FILES
-- ════════════════════════════════════════════

if CLIENT then
    local clientFiles = {
        "cl_networking.lua",
        "cl_hud.lua",
        "cl_ui.lua",
        "cl_helpers.lua"
    }
    
    for _, file in ipairs(clientFiles) do
        include("enhanced_ranks/client/" .. file)
        print("[Enhanced Ranks] Loaded client: " .. file)
    end
end

if SERVER then
    -- Add client files to download
    local clientFiles = {
        "cl_networking.lua",
        "cl_hud.lua",
        "cl_ui.lua",
        "cl_helpers.lua"
    }
    
    for _, file in ipairs(clientFiles) do
        AddCSLuaFile("enhanced_ranks/client/" .. file)
    end
end

-- ════════════════════════════════════════════
-- INITIALIZATION COMPLETE
-- ════════════════════════════════════════════

print("═══════════════════════════════════════════════════")
print("  Enhanced DarkRP Rank System - Loaded Successfully!")
print("  Version: 2.0.0 - Enhanced Remaster")
print("  Author: Enhanced by AI")
print("  Original: Giovanni DarkRP Rank System")
print("═══════════════════════════════════════════════════")

if SERVER then
    print("[Enhanced Ranks] Server initialized")
    print("[Enhanced Ranks] Use 'erank_debug_server' for debug info")
end

if CLIENT then
    print("[Enhanced Ranks] Client initialized")
    print("[Enhanced Ranks] Use 'erank_debug_client' for debug info")
end