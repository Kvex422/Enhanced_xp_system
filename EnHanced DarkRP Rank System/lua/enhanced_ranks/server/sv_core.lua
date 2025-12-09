-- Enhanced DarkRP Rank System - Server Core
-- lua/enhanced_ranks/server/sv_core.lua

util.AddNetworkString("EnhancedRanks_SyncData")
util.AddNetworkString("EnhancedRanks_UpdateRank")
util.AddNetworkString("EnhancedRanks_UpdateXP")
util.AddNetworkString("EnhancedRanks_Notification")
util.AddNetworkString("EnhancedRanks_OpenMenu")
util.AddNetworkString("EnhancedRanks_UpdatePlayerList")
util.AddNetworkString("EnhancedRanks_RankHistory")
util.AddNetworkString("EnhancedRanks_RequestData")
util.AddNetworkString("EnhancedRanks_Promote")
util.AddNetworkString("EnhancedRanks_Demote")
util.AddNetworkString("EnhancedRanks_Reset")
util.AddNetworkString("EnhancedRanks_RequestHistory")
util.AddNetworkString("EnhancedRanks_ToggleHUD")

ENHANCED_RANKS.PlayerData = ENHANCED_RANKS.PlayerData or {}

-- ════════════════════════════════════════════
-- PLAYER DATA INITIALIZATION
-- ════════════════════════════════════════════

function ENHANCED_RANKS:InitPlayerData(ply)
    if not self:ValidatePlayer(ply) then return end
    
    local sid64 = ply:SteamID64()
    local team = ply:Team()
    
    if not self.PlayerData[team] then
        self.PlayerData[team] = {}
    end
    
    if not self.PlayerData[team][sid64] then
        self.PlayerData[team][sid64] = {
            rank = 0,
            xp = 0,
            playtime = 0,
            last_promotion = 0,
            join_time = os.time(),
            total_promotions = 0,
            total_demotions = 0
        }
    end
    
    return self.PlayerData[team][sid64]
end

function ENHANCED_RANKS:GetPlayerData(ply)
    if not self:ValidatePlayer(ply) then return nil end
    
    local sid64 = ply:SteamID64()
    local team = ply:Team()
    
    if self.PlayerData[team] and self.PlayerData[team][sid64] then
        return self.PlayerData[team][sid64]
    end
    
    return self:InitPlayerData(ply)
end

-- ════════════════════════════════════════════
-- RANK MANAGEMENT
-- ════════════════════════════════════════════

function ENHANCED_RANKS:SetPlayerRank(ply, newRank, promoter, reason)
    if not self:ValidatePlayer(ply) then return false end
    if not self:ValidateRank(newRank) then return false end
    
    local team = ply:Team()
    if not self:IsValidRank(team, newRank) then
        self:LogError("Invalid rank", newRank, "for team", team)
        return false
    end
    
    local data = self:GetPlayerData(ply)
    local oldRank = data.rank
    
    if oldRank == newRank then return false end
    
    data.rank = newRank
    data.last_promotion = os.time()
    
    local isPromotion = newRank > oldRank
    if isPromotion then
        data.total_promotions = (data.total_promotions or 0) + 1
    else
        data.total_demotions = (data.total_demotions or 0) + 1
    end
    
    -- Save to database
    self:SavePlayerData(ply)
    
    -- Add to history
    self:AddRankHistory(ply, isPromotion and "Promoted" or "Demoted", oldRank, newRank, promoter, reason)
    
    -- Sync to client
    self:SyncPlayerRank(ply)
    
    -- Notifications
    local rankInfo = self:GetRankInfo(team, newRank)
    if rankInfo then
        if isPromotion then
            self:NotifyPlayer(ply, "You have been promoted to " .. rankInfo.name .. "!", 1, rankInfo.color)
            
            if IsValid(promoter) and promoter:IsPlayer() then
                self:NotifyPlayer(promoter, "Promoted " .. ply:Nick() .. " to " .. rankInfo.name, 1, rankInfo.color)
            end
        else
            self:NotifyPlayer(ply, "You have been demoted to " .. rankInfo.name, 2, rankInfo.color)
            
            if IsValid(promoter) and promoter:IsPlayer() then
                self:NotifyPlayer(promoter, "Demoted " .. ply:Nick() .. " to " .. rankInfo.name, 2, rankInfo.color)
            end
        end
    end
    
    -- Call hooks
    if isPromotion then
        hook.Run("EnhancedRanks_PlayerPromoted", ply, oldRank, newRank, promoter)
    else
        hook.Run("EnhancedRanks_PlayerDemoted", ply, oldRank, newRank, promoter)
    end
    
    self:Log(ply:Nick(), isPromotion and "promoted to" or "demoted to", "rank", newRank)
    
    return true
end

function ENHANCED_RANKS:PromotePlayer(ply, promoter, specificRank)
    if not self:ValidatePlayer(ply) then return false end
    
    local data = self:GetPlayerData(ply)
    local currentRank = data.rank
    local newRank = specificRank or (currentRank + 1)
    
    return self:SetPlayerRank(ply, newRank, promoter, "Manual promotion")
end

function ENHANCED_RANKS:DemotePlayer(ply, promoter, specificRank)
    if not self:ValidatePlayer(ply) then return false end
    
    local data = self:GetPlayerData(ply)
    local currentRank = data.rank
    
    if currentRank <= 0 then
        if IsValid(promoter) then
            self:NotifyPlayer(promoter, "Player is already at the lowest rank!", 0, Color(255, 100, 100))
        end
        return false
    end
    
    local newRank = specificRank or (currentRank - 1)
    
    return self:SetPlayerRank(ply, newRank, promoter, "Manual demotion")
end

function ENHANCED_RANKS:ResetPlayerRank(ply, promoter)
    if not self:ValidatePlayer(ply) then return false end
    
    return self:SetPlayerRank(ply, 0, promoter, "Rank reset")
end

-- ════════════════════════════════════════════
-- PERMISSION CHECKS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CanPromote(promoter, target)
    if not self:ValidatePlayer(promoter) then return false end
    if not self:ValidatePlayer(target) then return false end
    
    -- Superadmin bypass
    if self.Config.SuperAdminBypass and promoter:IsSuperAdmin() then
        return true
    end
    
    -- CAMI check
    if CAMI and CAMI.PlayerHasAccess then
        if CAMI.PlayerHasAccess(promoter, "EnhancedRanks.Promote", nil) then
            return true
        end
    end
    
    -- Rank requirement check
    if self.Config.RequireRankToPromote then
        local promoterData = self:GetPlayerData(promoter)
        local targetData = self:GetPlayerData(target)
        local minRank = self.Config.MinRankToPromote or 3
        
        if promoterData.rank >= minRank and promoterData.rank > targetData.rank then
            return true
        end
    end
    
    return false
end

function ENHANCED_RANKS:CanDemote(promoter, target)
    if not self:ValidatePlayer(target) then return false end
    
    local targetData = self:GetPlayerData(target)
    if targetData.rank <= 0 then return false end
    
    return self:CanPromote(promoter, target)
end

-- ════════════════════════════════════════════
-- SALARY HOOKS
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config.ApplySalaryMultipliers then
    hook.Add("playerGetSalary", "EnhancedRanks_Salary", function(ply, amount)
        if not IsValid(ply) then return end
        
        local data = ENHANCED_RANKS:GetPlayerData(ply)
        if not data then return end
        
        local multiplier = ENHANCED_RANKS:GetSalaryMultiplier(ply:Team(), data.rank)
        if multiplier > 1 then
            return amount * multiplier
        end
    end)
end

-- ════════════════════════════════════════════
-- PLAYER SPAWN/DISCONNECT HOOKS
-- ════════════════════════════════════════════

hook.Add("PlayerInitialSpawn", "EnhancedRanks_PlayerSpawn", function(ply)
    timer.Simple(1, function()
        if not IsValid(ply) then return end
        
        ENHANCED_RANKS:LoadPlayerData(ply)
        ENHANCED_RANKS:SyncAllData(ply)
    end)
end)

hook.Add("PlayerDisconnected", "EnhancedRanks_Disconnect", function(ply)
    if ENHANCED_RANKS.Config.SaveOnDisconnect then
        ENHANCED_RANKS:SavePlayerData(ply)
    end
end)

hook.Add("OnPlayerChangedTeam", "EnhancedRanks_TeamChange", function(ply, oldTeam, newTeam)
    timer.Simple(0.5, function()
        if not IsValid(ply) then return end
        
        ENHANCED_RANKS:LoadPlayerData(ply)
        ENHANCED_RANKS:SyncAllData(ply)
    end)
end)

-- ════════════════════════════════════════════
-- AUTO-SAVE TIMER
-- ════════════════════════════════════════════

timer.Create("EnhancedRanks_AutoSave", ENHANCED_RANKS.Config.SaveInterval or 300, 0, function()
    for _, ply in ipairs(player.GetAll()) do
        ENHANCED_RANKS:SavePlayerData(ply)
    end
    
    ENHANCED_RANKS:Log("Auto-saved all player data")
end)

-- ════════════════════════════════════════════
-- RANK HISTORY
-- ════════════════════════════════════════════

ENHANCED_RANKS.RankHistory = ENHANCED_RANKS.RankHistory or {}

function ENHANCED_RANKS:AddRankHistory(ply, action, oldRank, newRank, by, reason)
    if not self:ValidatePlayer(ply) then return end
    
    local sid64 = ply:SteamID64()
    if not self.RankHistory[sid64] then
        self.RankHistory[sid64] = {}
    end
    
    local entry = {
        action = action,
        old_rank = oldRank,
        new_rank = newRank,
        by = IsValid(by) and by:Nick() or "System",
        by_sid64 = IsValid(by) and by:SteamID64() or nil,
        reason = reason or "No reason specified",
        timestamp = os.time(),
        team = ply:Team()
    }
    
    table.insert(self.RankHistory[sid64], 1, entry)
    
    -- Limit history to 50 entries
    if #self.RankHistory[sid64] > 50 then
        table.remove(self.RankHistory[sid64])
    end
    
    -- Save history
    self:SaveRankHistory()
end

function ENHANCED_RANKS:GetRankHistory(ply, limit)
    if not self:ValidatePlayer(ply) then return {} end
    
    local sid64 = ply:SteamID64()
    if not self.RankHistory[sid64] then return {} end
    
    limit = limit or 20
    local history = {}
    
    for i = 1, math.min(limit, #self.RankHistory[sid64]) do
        table.insert(history, self.RankHistory[sid64][i])
    end
    
    return history
end

-- ════════════════════════════════════════════
-- NOTIFICATION SYSTEM
-- ════════════════════════════════════════════

function ENHANCED_RANKS:NotifyPlayer(ply, message, msgType, color)
    if not self:ValidatePlayer(ply) then return end
    
    net.Start("EnhancedRanks_Notification")
    net.WriteUInt(msgType or 0, 4)
    net.WriteString(message)
    net.WriteColor(color or Color(255, 255, 255))
    net.Send(ply)
end

function ENHANCED_RANKS:NotifyAll(message, msgType, color)
    net.Start("EnhancedRanks_Notification")
    net.WriteUInt(msgType or 0, 4)
    net.WriteString(message)
    net.WriteColor(color or Color(255, 255, 255))
    net.Broadcast()
end

-- ════════════════════════════════════════════
-- CONSOLE COMMANDS
-- ════════════════════════════════════════════

concommand.Add("erank_debug_server", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    
    print("=== Enhanced Ranks Server Debug ===")
    print("Player Data:", util.TableToJSON(ENHANCED_RANKS.PlayerData, true))
    print("Active Players:", #player.GetAll())
end)

concommand.Add("erank_reload_config", function(ply)
    if IsValid(ply) and not ply:IsSuperAdmin() then return end
    
    include("enhanced_ranks/shared/sh_config.lua")
    
    if IsValid(ply) then
        ENHANCED_RANKS:NotifyPlayer(ply, "Configuration reloaded!", 0, Color(100, 255, 100))
    else
        print("[Enhanced Ranks] Configuration reloaded")
    end
end)

print("[Enhanced Ranks] Server core loaded")