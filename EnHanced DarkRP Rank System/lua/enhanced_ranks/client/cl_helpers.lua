-- Enhanced DarkRP Rank System - Client Helpers
-- lua/enhanced_ranks/client/cl_helpers.lua

-- ════════════════════════════════════════════
-- RANK INFO RETRIEVAL
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetRankInfo(team, rank)
    if not self.Config or not self.Config.Ranks then return nil end
    if not self.Config.Ranks[team] then return nil end
    
    return self.Config.Ranks[team][rank + 1]
end

function ENHANCED_RANKS:GetTeamRanks(team)
    if not self.Config or not self.Config.Ranks then return nil end
    return self.Config.Ranks[team]
end

function ENHANCED_RANKS:GetMaxRank(team)
    local ranks = self:GetTeamRanks(team)
    if not ranks then return 0 end
    return #ranks - 1
end

function ENHANCED_RANKS:GetXPForNextRank(team, currentRank)
    local nextRankInfo = self:GetRankInfo(team, currentRank + 1)
    if nextRankInfo and nextRankInfo.xp_required then
        return nextRankInfo.xp_required
    end
    return 100
end

-- ════════════════════════════════════════════
-- PLAYER RANK QUERIES
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetPlayerRankName(ply)
    if not IsValid(ply) then return "Unknown" end
    
    local rank = self:GetCachedRank(ply)
    local rankInfo = self:GetRankInfo(ply:Team(), rank)
    
    if rankInfo then
        return rankInfo.name
    end
    
    return "Recruit"
end

function ENHANCED_RANKS:GetPlayerRankColor(ply)
    if not IsValid(ply) then return Color(255, 255, 255) end
    
    local rank = self:GetCachedRank(ply)
    local rankInfo = self:GetRankInfo(ply:Team(), rank)
    
    if rankInfo and rankInfo.color then
        return rankInfo.color
    end
    
    return Color(100, 150, 255)
end

function ENHANCED_RANKS:GetPlayerProgress(ply)
    if not IsValid(ply) then return 0 end
    
    local xp = self:GetCachedXP(ply)
    local needed = self:GetXPForNextRank(ply:Team(), self:GetCachedRank(ply))
    
    return math.Clamp(xp / needed, 0, 1)
end

-- ════════════════════════════════════════════
-- PERMISSION CHECKS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CanPromote(ply, target)
    if not IsValid(ply) or not IsValid(target) then return false end
    
    -- Superadmin can always promote
    if ply:IsSuperAdmin() then return true end
    
    -- Check CAMI permissions
    if CAMI and CAMI.PlayerHasAccess then
        if CAMI.PlayerHasAccess(ply, "EnhancedRanks.Promote", nil) then
            return true
        end
    end
    
    -- Check rank requirement
    if self.Config and self.Config.RequireRankToPromote then
        local myRank = self:GetCachedRank(ply)
        local targetRank = self:GetCachedRank(target)
        local requiredRank = self.Config.MinRankToPromote or 3
        
        return myRank >= requiredRank and myRank > targetRank
    end
    
    return false
end

function ENHANCED_RANKS:CanDemote(ply, target)
    if not IsValid(ply) or not IsValid(target) then return false end
    
    -- Can't demote below rank 0
    local targetRank = self:GetCachedRank(target)
    if targetRank <= 0 then return false end
    
    -- Same logic as promote
    return self:CanPromote(ply, target)
end

-- ════════════════════════════════════════════
-- FORMATTING HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:FormatXP(xp)
    if xp >= 1000000 then
        return string.format("%.1fM", xp / 1000000)
    elseif xp >= 1000 then
        return string.format("%.1fK", xp / 1000)
    end
    return tostring(xp)
end

function ENHANCED_RANKS:FormatTime(seconds)
    local days = math.floor(seconds / 86400)
    local hours = math.floor((seconds % 86400) / 3600)
    local mins = math.floor((seconds % 3600) / 60)
    
    if days > 0 then
        return string.format("%dd %dh", days, hours)
    elseif hours > 0 then
        return string.format("%dh %dm", hours, mins)
    else
        return string.format("%dm", mins)
    end
end

function ENHANCED_RANKS:GetRankPrefix(ply)
    if not IsValid(ply) then return "" end
    if not self.Config or not self.Config.ShowRankPrefixes then return "" end
    
    local rankInfo = self:GetRankInfo(ply:Team(), self:GetCachedRank(ply))
    if rankInfo and rankInfo.prefix then
        return rankInfo.prefix .. " "
    end
    
    return ""
end

-- ════════════════════════════════════════════
-- CHAT TAG INTEGRATION
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config and ENHANCED_RANKS.Config.ShowRankInChat then
    hook.Add("OnPlayerChat", "EnhancedRanks_ChatTags", function(ply, text, team, dead)
        if not IsValid(ply) then return end
        
        local rankInfo = ENHANCED_RANKS:GetRankInfo(ply:Team(), ENHANCED_RANKS:GetCachedRank(ply))
        if not rankInfo then return end
        
        local parts = {}
        
        -- Dead tag
        if dead then
            table.insert(parts, Color(255, 100, 100))
            table.insert(parts, "*DEAD* ")
        end
        
        -- Team tag
        if team then
            table.insert(parts, Color(100, 255, 100))
            table.insert(parts, "(TEAM) ")
        end
        
        -- Rank tag
        table.insert(parts, rankInfo.color or Color(100, 150, 255))
        table.insert(parts, "[" .. rankInfo.name .. "] ")
        
        -- Player name
        table.insert(parts, team.GetColor(ply:Team()) or Color(255, 255, 255))
        table.insert(parts, ply:Nick())
        
        -- Message
        table.insert(parts, Color(255, 255, 255))
        table.insert(parts, ": " .. text)
        
        chat.AddText(unpack(parts))
        
        return true
    end)
end

-- ════════════════════════════════════════════
-- SCOREBOARD INTEGRATION
-- ════════════════════════════════════════════

hook.Add("ScoreboardPlayerRankIcon", "EnhancedRanks_Scoreboard", function(ply)
    if not IsValid(ply) then return end
    
    local rankInfo = ENHANCED_RANKS:GetRankInfo(ply:Team(), ENHANCED_RANKS:GetCachedRank(ply))
    if rankInfo then
        return rankInfo.name, rankInfo.color or Color(100, 150, 255)
    end
end)

-- ════════════════════════════════════════════
-- TAB COMPLETION FOR COMMANDS
-- ════════════════════════════════════════════

local function GetPlayerNames()
    local names = {}
    for _, ply in ipairs(player.GetAll()) do
        table.insert(names, ply:Nick())
    end
    return names
end

-- ════════════════════════════════════════════
-- COLOR UTILITIES
-- ════════════════════════════════════════════

function ENHANCED_RANKS:LerpColor(fraction, from, to)
    return Color(
        Lerp(fraction, from.r, to.r),
        Lerp(fraction, from.g, to.g),
        Lerp(fraction, from.b, to.b),
        Lerp(fraction, from.a or 255, to.a or 255)
    )
end

function ENHANCED_RANKS:ColorToHex(color)
    return string.format("#%02X%02X%02X", color.r, color.g, color.b)
end

function ENHANCED_RANKS:HexToColor(hex)
    hex = hex:gsub("#", "")
    return Color(
        tonumber("0x" .. hex:sub(1, 2)),
        tonumber("0x" .. hex:sub(3, 4)),
        tonumber("0x" .. hex:sub(5, 6))
    )
end

-- ════════════════════════════════════════════
-- PROGRESS BAR HELPER
-- ════════════════════════════════════════════

function ENHANCED_RANKS:DrawProgressBar(x, y, w, h, progress, text, color)
    -- Background
    draw.RoundedBox(4, x, y, w, h, Color(40, 40, 50, 200))
    
    -- Fill
    local fillW = w * math.Clamp(progress, 0, 1)
    if fillW > 0 then
        draw.RoundedBox(4, x, y, fillW, h, color or Color(100, 200, 255))
    end
    
    -- Border
    surface.SetDrawColor(60, 60, 70)
    surface.DrawOutlinedRect(x, y, w, h, 2)
    
    -- Text
    if text then
        draw.SimpleText(
            text,
            "DermaDefault",
            x + w/2,
            y + h/2,
            Color(255, 255, 255),
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER
        )
    end
end

-- ════════════════════════════════════════════
-- CONTEXT MENU INTEGRATION
-- ════════════════════════════════════════════

hook.Add("OnContextMenuOpen", "EnhancedRanks_ContextMenu", function()
    local ply = LocalPlayer()
    local trace = ply:GetEyeTrace()
    
    if IsValid(trace.Entity) and trace.Entity:IsPlayer() then
        local target = trace.Entity
        
        -- Store target for context menu
        ENHANCED_RANKS.ContextTarget = target
    end
end)

-- ════════════════════════════════════════════
-- PLAYER NAME OVERRIDE (Optional)
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config and ENHANCED_RANKS.Config.ShowRankInPlayerNames then
    local oldGetName = _R.Player.Nick
    
    function _R.Player:Nick()
        local name = oldGetName(self)
        if not IsValid(self) then return name end
        
        local prefix = ENHANCED_RANKS:GetRankPrefix(self)
        if prefix and prefix != "" then
            return prefix .. name
        end
        
        return name
    end
end

-- ════════════════════════════════════════════
-- RANK COMPARISON
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CompareRanks(ply1, ply2)
    if not IsValid(ply1) or not IsValid(ply2) then return 0 end
    
    local rank1 = self:GetCachedRank(ply1)
    local rank2 = self:GetCachedRank(ply2)
    
    if rank1 > rank2 then return 1 end
    if rank1 < rank2 then return -1 end
    return 0
end

function ENHANCED_RANKS:IsHigherRank(ply1, ply2)
    return self:CompareRanks(ply1, ply2) > 0
end

-- ════════════════════════════════════════════
-- SOUND HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:PlayPromotionSound()
    surface.PlaySound("buttons/button14.wav")
end

function ENHANCED_RANKS:PlayDemotionSound()
    surface.PlaySound("buttons/button10.wav")
end

function ENHANCED_RANKS:PlayXPSound()
    surface.PlaySound("buttons/button17.wav")
end

function ENHANCED_RANKS:PlayErrorSound()
    surface.PlaySound("buttons/button11.wav")
end

-- ════════════════════════════════════════════
-- DEBUG HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:DebugPrint(...)
    if not self.Config or not self.Config.Debug then return end
    
    local args = {...}
    local str = "[Enhanced Ranks Debug] "
    
    for i, v in ipairs(args) do
        str = str .. tostring(v)
        if i < #args then
            str = str .. " "
        end
    end
    
    print(str)
end

function ENHANCED_RANKS:DumpPlayerData(ply)
    if not IsValid(ply) then return end
    
    local data = self:GetCachedData(ply)
    print("=== Player Data: " .. ply:Nick() .. " ===")
    print("Rank:", self:GetCachedRank(ply))
    print("XP:", self:GetCachedXP(ply))
    print("Full Data:", util.TableToJSON(data or {}, true))
end

print("[Enhanced Ranks] Client helpers initialized")