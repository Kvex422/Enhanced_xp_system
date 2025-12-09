-- Enhanced DarkRP Rank System - Client Networking
-- lua/enhanced_ranks/client/cl_networking.lua

ENHANCED_RANKS.ClientData = ENHANCED_RANKS.ClientData or {}

-- ════════════════════════════════════════════
-- RECEIVE DATA FROM SERVER
-- ════════════════════════════════════════════

net.Receive("EnhancedRanks_SyncData", function()
    local data = net.ReadTable()
    ENHANCED_RANKS.ClientData = data
    
    -- Update HUD if player has rank data
    local ply = LocalPlayer()
    if IsValid(ply) and data[ply:Team()] then
        local rankData = data[ply:Team()][ply:SteamID64()]
        if rankData then
            ENHANCED_RANKS.HUD.CurrentRank = rankData.rank or 0
            ENHANCED_RANKS.HUD.CurrentXP = rankData.xp or 0
            ENHANCED_RANKS.HUD.NeededXP = ENHANCED_RANKS:GetXPForNextRank(ply:Team(), rankData.rank or 0)
        end
    end
    
    hook.Run("EnhancedRanks_DataSynced", data)
end)

net.Receive("EnhancedRanks_UpdateRank", function()
    local rank = net.ReadUInt(8)
    local team = net.ReadUInt(16)
    local isPromotion = net.ReadBool()
    
    ENHANCED_RANKS.HUD.CurrentRank = rank
    
    -- Show rank up/down animation
    local rankInfo = ENHANCED_RANKS:GetRankInfo(team, rank)
    if rankInfo then
        if isPromotion then
            ENHANCED_RANKS:ShowRankUpNotification(rankInfo.name, rankInfo.color)
        else
            ENHANCED_RANKS:ShowRankDownNotification(rankInfo.name, rankInfo.color)
        end
    end
    
    -- Play sound effect
    if isPromotion then
        surface.PlaySound("buttons/button14.wav")
    else
        surface.PlaySound("buttons/button10.wav")
    end
    
    hook.Run("EnhancedRanks_RankChanged", rank, team, isPromotion)
end)

net.Receive("EnhancedRanks_UpdateXP", function()
    local xp = net.ReadUInt(32)
    local needed = net.ReadUInt(32)
    local gained = net.ReadInt(16)
    
    ENHANCED_RANKS.HUD.CurrentXP = xp
    ENHANCED_RANKS.HUD.NeededXP = needed
    
    -- Show XP gain notification if positive
    if gained > 0 then
        ENHANCED_RANKS:ShowXPGainNotification(gained)
    end
    
    hook.Run("EnhancedRanks_XPUpdated", xp, needed, gained)
end)

net.Receive("EnhancedRanks_Notification", function()
    local msgType = net.ReadUInt(4)
    local message = net.ReadString()
    local color = net.ReadColor()
    
    ENHANCED_RANKS:AddNotification(message, msgType, color)
end)

net.Receive("EnhancedRanks_OpenMenu", function()
    local target = net.ReadEntity()
    local canPromote = net.ReadBool()
    local canDemote = net.ReadBool()
    
    if IsValid(target) then
        ENHANCED_RANKS:OpenRankMenu(target, canPromote, canDemote)
    end
end)

net.Receive("EnhancedRanks_UpdatePlayerList", function()
    local playerData = net.ReadTable()
    
    if ENHANCED_RANKS.UI and ENHANCED_RANKS.UI.RankMenu and IsValid(ENHANCED_RANKS.UI.RankMenu) then
        ENHANCED_RANKS.UI.RankMenu:UpdatePlayerList(playerData)
    end
end)

net.Receive("EnhancedRanks_RankHistory", function()
    local history = net.ReadTable()
    
    if ENHANCED_RANKS.UI and ENHANCED_RANKS.UI.RankMenu and IsValid(ENHANCED_RANKS.UI.RankMenu) then
        ENHANCED_RANKS.UI.RankMenu:ShowHistory(history)
    end
end)

-- ════════════════════════════════════════════
-- SEND DATA TO SERVER
-- ════════════════════════════════════════════

function ENHANCED_RANKS:RequestRankData()
    net.Start("EnhancedRanks_RequestData")
    net.SendToServer()
end

function ENHANCED_RANKS:PromotePlayer(target, rankID)
    net.Start("EnhancedRanks_Promote")
    net.WriteEntity(target)
    if rankID then
        net.WriteBool(true)
        net.WriteUInt(rankID, 8)
    else
        net.WriteBool(false)
    end
    net.SendToServer()
end

function ENHANCED_RANKS:DemotePlayer(target, rankID)
    net.Start("EnhancedRanks_Demote")
    net.WriteEntity(target)
    if rankID then
        net.WriteBool(true)
        net.WriteUInt(rankID, 8)
    else
        net.WriteBool(false)
    end
    net.SendToServer()
end

function ENHANCED_RANKS:ResetPlayerRank(target)
    net.Start("EnhancedRanks_Reset")
    net.WriteEntity(target)
    net.SendToServer()
end

function ENHANCED_RANKS:RequestPlayerMenu(target)
    net.Start("EnhancedRanks_OpenMenu")
    net.WriteEntity(target)
    net.SendToServer()
end

function ENHANCED_RANKS:RequestHistory(target)
    net.Start("EnhancedRanks_RequestHistory")
    net.WriteEntity(target)
    net.SendToServer()
end

function ENHANCED_RANKS:ToggleHUD()
    net.Start("EnhancedRanks_ToggleHUD")
    net.SendToServer()
end

-- ════════════════════════════════════════════
-- CLIENT CACHE & HELPERS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:GetCachedRank(ply)
    if not IsValid(ply) then return 0 end
    
    local team = ply:Team()
    local sid64 = ply:SteamID64()
    
    if self.ClientData[team] and self.ClientData[team][sid64] then
        return self.ClientData[team][sid64].rank or 0
    end
    
    return 0
end

function ENHANCED_RANKS:GetCachedXP(ply)
    if not IsValid(ply) then return 0 end
    
    local team = ply:Team()
    local sid64 = ply:SteamID64()
    
    if self.ClientData[team] and self.ClientData[team][sid64] then
        return self.ClientData[team][sid64].xp or 0
    end
    
    return 0
end

function ENHANCED_RANKS:GetCachedData(ply)
    if not IsValid(ply) then return nil end
    
    local team = ply:Team()
    local sid64 = ply:SteamID64()
    
    if self.ClientData[team] and self.ClientData[team][sid64] then
        return self.ClientData[team][sid64]
    end
    
    return nil
end

-- ════════════════════════════════════════════
-- NOTIFICATION QUEUE SYSTEM
-- ════════════════════════════════════════════

ENHANCED_RANKS.NotificationQueue = ENHANCED_RANKS.NotificationQueue or {}
ENHANCED_RANKS.ActiveNotifications = ENHANCED_RANKS.ActiveNotifications or {}

function ENHANCED_RANKS:AddNotification(message, msgType, color)
    local notification = {
        message = message,
        type = msgType or 0,
        color = color or Color(255, 255, 255),
        time = CurTime(),
        duration = 5,
        alpha = 0
    }
    
    table.insert(self.NotificationQueue, notification)
end

function ENHANCED_RANKS:ShowRankUpNotification(rankName, rankColor)
    self:AddNotification(
        "Promoted to " .. rankName .. "!",
        1,
        rankColor or Color(100, 255, 100)
    )
end

function ENHANCED_RANKS:ShowRankDownNotification(rankName, rankColor)
    self:AddNotification(
        "Demoted to " .. rankName,
        2,
        rankColor or Color(255, 100, 100)
    )
end

function ENHANCED_RANKS:ShowXPGainNotification(amount)
    self:AddNotification(
        "+" .. amount .. " XP",
        3,
        Color(100, 200, 255)
    )
end

-- ════════════════════════════════════════════
-- AUTO-SYNC ON JOIN
-- ════════════════════════════════════════════

hook.Add("InitPostEntity", "EnhancedRanks_RequestData", function()
    timer.Simple(1, function()
        ENHANCED_RANKS:RequestRankData()
    end)
end)

-- Request data when changing jobs
hook.Add("OnPlayerChangedTeam", "EnhancedRanks_TeamChange", function(ply, oldTeam, newTeam)
    if ply == LocalPlayer() then
        timer.Simple(0.5, function()
            ENHANCED_RANKS:RequestRankData()
        end)
    end
end)

-- ════════════════════════════════════════════
-- DEBUG COMMANDS (CLIENT)
-- ════════════════════════════════════════════

concommand.Add("erank_debug_client", function()
    print("=== Enhanced Ranks Client Debug ===")
    print("Cached Data:", util.TableToJSON(ENHANCED_RANKS.ClientData, true))
    print("Current Rank:", ENHANCED_RANKS.HUD.CurrentRank or "N/A")
    print("Current XP:", ENHANCED_RANKS.HUD.CurrentXP or "N/A")
    print("Needed XP:", ENHANCED_RANKS.HUD.NeededXP or "N/A")
end)

concommand.Add("erank_test_notification", function()
    ENHANCED_RANKS:ShowRankUpNotification("Test Rank", Color(255, 200, 0))
end)

print("[Enhanced Ranks] Client networking initialized")