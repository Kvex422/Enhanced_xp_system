-- Enhanced DarkRP Rank System - Shared Core
-- lua/enhanced_ranks/shared/sh_core.lua

-- ════════════════════════════════════════════
-- SHARED UTILITY FUNCTIONS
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

function ENHANCED_RANKS:IsValidRank(team, rank)
    return rank >= 0 and rank <= self:GetMaxRank(team)
end

function ENHANCED_RANKS:GetXPForRank(team, rank)
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo and rankInfo.xp_required then
        return rankInfo.xp_required
    end
    return 0
end

function ENHANCED_RANKS:GetNextRankXP(team, currentRank)
    local nextRank = currentRank + 1
    if nextRank > self:GetMaxRank(team) then return nil end
    
    return self:GetXPForRank(team, nextRank)
end

function ENHANCED_RANKS:CanRankUp(team, currentRank, currentXP)
    local nextXP = self:GetNextRankXP(team, currentRank)
    if not nextXP then return false end
    
    return currentXP >= nextXP
end

-- ════════════════════════════════════════════
-- RANK PERMISSION HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetRankPermissions(team, rank)
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo and rankInfo.permissions then
        return rankInfo.permissions
    end
    return {}
end

function ENHANCED_RANKS:HasRankPermission(team, rank, permission)
    local perms = self:GetRankPermissions(team, rank)
    return table.HasValue(perms, permission)
end

-- ════════════════════════════════════════════
-- SALARY CALCULATIONS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetSalaryMultiplier(team, rank)
    if not self.Config.ApplySalaryMultipliers then return 1.0 end
    
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo and rankInfo.salary_multiplier then
        return rankInfo.salary_multiplier
    end
    return 1.0
end

function ENHANCED_RANKS:CalculateSalary(baseSalary, team, rank)
    local multiplier = self:GetSalaryMultiplier(team, rank)
    return math.floor(baseSalary * multiplier)
end

-- ════════════════════════════════════════════
-- RANK NAME FORMATTING
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetRankPrefix(team, rank)
    if not self.Config.ShowRankPrefixes then return "" end
    
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo and rankInfo.prefix then
        return rankInfo.prefix .. " "
    end
    
    return ""
end

function ENHANCED_RANKS:GetRankName(team, rank)
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo then
        return rankInfo.name
    end
    return "Unknown"
end

function ENHANCED_RANKS:GetRankColor(team, rank)
    local rankInfo = self:GetRankInfo(team, rank)
    if rankInfo and rankInfo.color then
        return rankInfo.color
    end
    return Color(255, 255, 255)
end

-- ════════════════════════════════════════════
-- STRING UTILITIES
-- ════════════════════════════════════════════

function ENHANCED_RANKS:FindPlayer(identifier)
    if not identifier or identifier == "" then return nil end
    
    identifier = string.lower(identifier)
    
    -- Try exact match first
    for _, ply in ipairs(player.GetAll()) do
        if string.lower(ply:Nick()) == identifier then
            return ply
        end
        if ply:SteamID() == identifier then
            return ply
        end
        if ply:SteamID64() == identifier then
            return ply
        end
    end
    
    -- Try partial match
    for _, ply in ipairs(player.GetAll()) do
        if string.find(string.lower(ply:Nick()), identifier, 1, true) then
            return ply
        end
    end
    
    return nil
end

function ENHANCED_RANKS:SteamIDToSteamID64(steamid)
    if not steamid then return nil end
    
    local parts = string.Explode(":", steamid)
    if #parts ~= 3 then return nil end
    
    local y = tonumber(parts[2])
    local z = tonumber(parts[3])
    
    if not y or not z then return nil end
    
    return tostring(76561197960265728 + z * 2 + y)
end

function ENHANCED_RANKS:FormatNumber(num)
    if num >= 1000000 then
        return string.format("%.1fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.1fK", num / 1000)
    end
    return tostring(num)
end

-- ════════════════════════════════════════════
-- TABLE UTILITIES
-- ════════════════════════════════════════════

function ENHANCED_RANKS:TableCopy(tbl)
    if not tbl then return {} end
    
    local copy = {}
    for k, v in pairs(tbl) do
        if type(v) == "table" then
            copy[k] = self:TableCopy(v)
        else
            copy[k] = v
        end
    end
    return copy
end

function ENHANCED_RANKS:TableMerge(target, source)
    if not source then return target end
    
    for k, v in pairs(source) do
        if type(v) == "table" and type(target[k]) == "table" then
            target[k] = self:TableMerge(target[k], v)
        else
            target[k] = v
        end
    end
    return target
end

-- ════════════════════════════════════════════
-- VALIDATION FUNCTIONS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:ValidateTeam(team)
    return team and isnumber(team) and team > 0
end

function ENHANCED_RANKS:ValidateRank(rank)
    return rank and isnumber(rank) and rank >= 0
end

function ENHANCED_RANKS:ValidateXP(xp)
    return xp and isnumber(xp) and xp >= 0
end

function ENHANCED_RANKS:ValidatePlayer(ply)
    return IsValid(ply) and ply:IsPlayer()
end

-- ════════════════════════════════════════════
-- DEBUGGING
-- ════════════════════════════════════════════

function ENHANCED_RANKS:Log(...)
    if not self.Config or not self.Config.Debug then return end
    
    local args = {...}
    local msg = "[Enhanced Ranks] "
    
    for i, v in ipairs(args) do
        msg = msg .. tostring(v)
        if i < #args then msg = msg .. " " end
    end
    
    print(msg)
end

function ENHANCED_RANKS:LogError(...)
    local args = {...}
    local msg = "[Enhanced Ranks ERROR] "
    
    for i, v in ipairs(args) do
        msg = msg .. tostring(v)
        if i < #args then msg = msg .. " " end
    end
    
    ErrorNoHalt(msg .. "\n")
end

-- ════════════════════════════════════════════
-- RANK COMPARISON
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CompareRanks(rank1, rank2)
    if rank1 > rank2 then return 1 end
    if rank1 < rank2 then return -1 end
    return 0
end

-- ════════════════════════════════════════════
-- TEAM NAME HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetTeamName(team)
    return team.GetName and team.GetName(team) or "Unknown Team"
end

function ENHANCED_RANKS:GetTeamColor(team)
    return team.GetColor and team.GetColor(team) or Color(255, 255, 255)
end

-- ════════════════════════════════════════════
-- INITIALIZATION CHECK
-- ════════════════════════════════════════════

function ENHANCED_RANKS:IsInitialized()
    return self.Config and self.Config.Ranks and true or false
end

function ENHANCED_RANKS:GetRankCount(team)
    local ranks = self:GetTeamRanks(team)
    return ranks and #ranks or 0
end

-- ════════════════════════════════════════════
-- PROGRESS CALCULATION
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetRankProgress(team, rank, xp)
    local currentXP = self:GetXPForRank(team, rank)
    local nextXP = self:GetNextRankXP(team, rank)
    
    if not nextXP then return 1.0 end -- Max rank
    if nextXP <= currentXP then return 1.0 end
    
    local xpIntoRank = xp - currentXP
    local xpNeeded = nextXP - currentXP
    
    return math.Clamp(xpIntoRank / xpNeeded, 0, 1)
end

print("[Enhanced Ranks] Shared core loaded")