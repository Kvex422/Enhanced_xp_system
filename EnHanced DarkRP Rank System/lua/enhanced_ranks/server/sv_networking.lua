-- Enhanced DarkRP Rank System - Server Networking
-- lua/enhanced_ranks/server/sv_networking.lua

-- ════════════════════════════════════════════
-- SYNC DATA TO CLIENT
-- ════════════════════════════════════════════

function ENHANCED_RANKS:SyncAllData(ply)
    if not self:ValidatePlayer(ply) then return end
    
    net.Start("EnhancedRanks_SyncData")
    net.WriteTable(self.PlayerData)
    net.Send(ply)
    
    self:Log("Synced all data to", ply:Nick())
end

function ENHANCED_RANKS:SyncPlayerRank(ply)
    if not self:ValidatePlayer(ply) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    net.Start("EnhancedRanks_UpdateRank")
    net.WriteUInt(data.rank, 8)
    net.WriteUInt(ply:Team(), 16)
    net.WriteBool(true) -- is promotion (updated in SetPlayerRank)
    net.Send(ply)
end

function ENHANCED_RANKS:SyncPlayerXP(ply, gainedXP)
    if not self:ValidatePlayer(ply) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    local nextXP = self:GetNextRankXP(ply:Team(), data.rank) or data.xp
    
    net.Start("EnhancedRanks_UpdateXP")
    net.WriteUInt(data.xp, 32)
    net.WriteUInt(nextXP, 32)
    net.WriteInt(gainedXP or 0, 16)
    net.Send(ply)
end

-- ════════════════════════════════════════════
-- RECEIVE CLIENT REQUESTS
-- ════════════════════════════════════════════

net.Receive("EnhancedRanks_RequestData", function(len, ply)
    ENHANCED_RANKS:SyncAllData(ply)
end)

net.Receive("EnhancedRanks_Promote", function(len, ply)
    local target = net.ReadEntity()
    local hasSpecificRank = net.ReadBool()
    local specificRank = hasSpecificRank and net.ReadUInt(8) or nil
    
    if not IsValid(target) or not target:IsPlayer() then
        ENHANCED_RANKS:NotifyPlayer(ply, "Invalid target player!", 0, Color(255, 100, 100))
        return
    end
    
    if not ENHANCED_RANKS:CanPromote(ply, target) then
        ENHANCED_RANKS:NotifyPlayer(ply, "You don't have permission to promote this player!", 0, Color(255, 100, 100))
        return
    end
    
    local success = ENHANCED_RANKS:PromotePlayer(target, ply, specificRank)
    
    if not success then
        ENHANCED_RANKS:NotifyPlayer(ply, "Failed to promote player!", 0, Color(255, 100, 100))
    end
end)

net.Receive("EnhancedRanks_Demote", function(len, ply)
    local target = net.ReadEntity()
    local hasSpecificRank = net.ReadBool()
    local specificRank = hasSpecificRank and net.ReadUInt(8) or nil
    
    if not IsValid(target) or not target:IsPlayer() then
        ENHANCED_RANKS:NotifyPlayer(ply, "Invalid target player!", 0, Color(255, 100, 100))
        return
    end
    
    if not ENHANCED_RANKS:CanDemote(ply, target) then
        ENHANCED_RANKS:NotifyPlayer(ply, "You don't have permission to demote this player!", 0, Color(255, 100, 100))
        return
    end
    
    local success = ENHANCED_RANKS:DemotePlayer(target, ply, specificRank)
    
    if not success then
        ENHANCED_RANKS:NotifyPlayer(ply, "Failed to demote player!", 0, Color(255, 100, 100))
    end
end)

net.Receive("EnhancedRanks_Reset", function(len, ply)
    local target = net.ReadEntity()
    
    if not IsValid(target) or not target:IsPlayer() then
        ENHANCED_RANKS:NotifyPlayer(ply, "Invalid target player!", 0, Color(255, 100, 100))
        return
    end
    
    -- Only admins can reset
    if not ply:IsAdmin() then
        ENHANCED_RANKS:NotifyPlayer(ply, "Only admins can reset ranks!", 0, Color(255, 100, 100))
        return
    end
    
    local success = ENHANCED_RANKS:ResetPlayerRank(target, ply)
    
    if success then
        ENHANCED_RANKS:NotifyPlayer(ply, "Reset " .. target:Nick() .. " to rank 0", 0, Color(100, 255, 100))
    else
        ENHANCED_RANKS:NotifyPlayer(ply, "Failed to reset player rank!", 0, Color(255, 100, 100))
    end
end)

net.Receive("EnhancedRanks_OpenMenu", function(len, ply)
    local target = net.ReadEntity()
    
    if not IsValid(target) or not target:IsPlayer() then return end
    
    local canPromote = ENHANCED_RANKS:CanPromote(ply, target)
    local canDemote = ENHANCED_RANKS:CanDemote(ply, target)
    
    net.Start("EnhancedRanks_OpenMenu")
    net.WriteEntity(target)
    net.WriteBool(canPromote)
    net.WriteBool(canDemote)
    net.Send(ply)
end)

net.Receive("EnhancedRanks_RequestHistory", function(len, ply)
    local target = net.ReadEntity()
    
    if not IsValid(target) or not target:IsPlayer() then return end
    
    local history = ENHANCED_RANKS:GetRankHistory(target, 20)
    
    net.Start("EnhancedRanks_RankHistory")
    net.WriteTable(history)
    net.Send(ply)
end)

net.Receive("EnhancedRanks_ToggleHUD", function(len, ply)
    -- Store HUD preference (optional)
    ply.EnhancedRanksHUDEnabled = not ply.EnhancedRanksHUDEnabled
end)

-- ════════════════════════════════════════════
-- BROADCAST FUNCTIONS
-- ════════════════════════════════════════════

function ENHANCED_RANKS:BroadcastRankChange(ply, oldRank, newRank, isPromotion)
    if not self:ValidatePlayer(ply) then return end
    
    local rankInfo = self:GetRankInfo(ply:Team(), newRank)
    if not rankInfo then return end
    
    local message = string.format(
        "%s has been %s to %s!",
        ply:Nick(),
        isPromotion and "promoted" or "demoted",
        rankInfo.name
    )
    
    self:NotifyAll(message, isPromotion and 1 or 2, rankInfo.color)
end

-- ════════════════════════════════════════════
-- ADMIN COMMANDS FOR TESTING
-- ════════════════════════════════════════════

concommand.Add("erank_promote", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 1 then
        print("Usage: erank_promote <player> [rank]")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local specificRank = args[2] and tonumber(args[2]) or nil
    
    local success = ENHANCED_RANKS:PromotePlayer(target, ply, specificRank)
    
    if success then
        print("Promoted " .. target:Nick())
    else
        print("Failed to promote player")
    end
end)

concommand.Add("erank_demote", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 1 then
        print("Usage: erank_demote <player> [rank]")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local specificRank = args[2] and tonumber(args[2]) or nil
    
    local success = ENHANCED_RANKS:DemotePlayer(target, ply, specificRank)
    
    if success then
        print("Demoted " .. target:Nick())
    else
        print("Failed to demote player")
    end
end)

concommand.Add("erank_setrank", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 2 then
        print("Usage: erank_setrank <player> <rank>")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local rank = tonumber(args[2])
    if not rank then
        print("Invalid rank number!")
        return
    end
    
    local success = ENHANCED_RANKS:SetPlayerRank(target, rank, ply, "Set by admin")
    
    if success then
        print("Set " .. target:Nick() .. " to rank " .. rank)
    else
        print("Failed to set rank")
    end
end)

concommand.Add("erank_reset", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 1 then
        print("Usage: erank_reset <player>")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local success = ENHANCED_RANKS:ResetPlayerRank(target, ply)
    
    if success then
        print("Reset " .. target:Nick() .. " to rank 0")
    else
        print("Failed to reset rank")
    end
end)

print("[Enhanced Ranks] Server networking loaded")