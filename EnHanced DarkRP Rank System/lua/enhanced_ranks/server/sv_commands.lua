-- Enhanced DarkRP Rank System - Chat Commands
-- lua/enhanced_ranks/server/sv_commands.lua

-- ════════════════════════════════════════════
-- CHAT COMMAND HANDLER
-- ════════════════════════════════════════════

hook.Add("PlayerSay", "EnhancedRanks_Commands", function(ply, text, team)
    if not IsValid(ply) then return end
    
    local args = string.Explode(" ", text)
    local cmd = string.lower(args[1])
    
    -- Remove command from args
    table.remove(args, 1)
    
    -- Commands
    if cmd == "!promote" or cmd == "/promote" then
        return ENHANCED_RANKS:CommandPromote(ply, args)
    elseif cmd == "!demote" or cmd == "/demote" then
        return ENHANCED_RANKS:CommandDemote(ply, args)
    elseif cmd == "!setrank" or cmd == "/setrank" then
        return ENHANCED_RANKS:CommandSetRank(ply, args)
    elseif cmd == "!resetrank" or cmd == "/resetrank" then
        return ENHANCED_RANKS:CommandResetRank(ply, args)
    elseif cmd == "!rankinfo" or cmd == "/rankinfo" then
        return ENHANCED_RANKS:CommandRankInfo(ply, args)
    elseif cmd == "!myrank" or cmd == "/myrank" then
        return ENHANCED_RANKS:CommandMyRank(ply, args)
    elseif cmd == "!ranks" or cmd == "/ranks" then
        return ENHANCED_RANKS:CommandRankList(ply, args)
    elseif cmd == "!givexp" or cmd == "/givexp" then
        return ENHANCED_RANKS:CommandGiveXP(ply, args)
    end
end)

-- ════════════════════════════════════════════
-- PROMOTE COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandPromote(ply, args)
    if #args < 1 then
        self:NotifyPlayer(ply, "Usage: !promote <player> [rank]", 0, Color(255, 200, 100))
        return ""
    end
    
    local target = self:FindPlayer(args[1])
    if not IsValid(target) then
        self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
        return ""
    end
    
    if not self:CanPromote(ply, target) then
        self:NotifyPlayer(ply, "You don't have permission to promote this player!", 0, Color(255, 100, 100))
        return ""
    end
    
    local specificRank = args[2] and tonumber(args[2]) or nil
    local success = self:PromotePlayer(target, ply, specificRank)
    
    if not success then
        self:NotifyPlayer(ply, "Failed to promote player!", 0, Color(255, 100, 100))
    end
    
    return ""
end

-- ════════════════════════════════════════════
-- DEMOTE COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandDemote(ply, args)
    if #args < 1 then
        self:NotifyPlayer(ply, "Usage: !demote <player> [rank]", 0, Color(255, 200, 100))
        return ""
    end
    
    local target = self:FindPlayer(args[1])
    if not IsValid(target) then
        self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
        return ""
    end
    
    if not self:CanDemote(ply, target) then
        self:NotifyPlayer(ply, "You don't have permission to demote this player!", 0, Color(255, 100, 100))
        return ""
    end
    
    local specificRank = args[2] and tonumber(args[2]) or nil
    local success = self:DemotePlayer(target, ply, specificRank)
    
    if not success then
        self:NotifyPlayer(ply, "Failed to demote player!", 0, Color(255, 100, 100))
    end
    
    return ""
end

-- ════════════════════════════════════════════
-- SET RANK COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandSetRank(ply, args)
    if #args < 2 then
        self:NotifyPlayer(ply, "Usage: !setrank <player> <rank>", 0, Color(255, 200, 100))
        return ""
    end
    
    local target = self:FindPlayer(args[1])
    if not IsValid(target) then
        self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
        return ""
    end
    
    if not self:CanPromote(ply, target) and not ply:IsAdmin() then
        self:NotifyPlayer(ply, "You don't have permission to set ranks!", 0, Color(255, 100, 100))
        return ""
    end
    
    local rank = tonumber(args[2])
    if not rank then
        self:NotifyPlayer(ply, "Invalid rank number!", 0, Color(255, 100, 100))
        return ""
    end
    
    local success = self:SetPlayerRank(target, rank, ply, "Set by " .. ply:Nick())
    
    if not success then
        self:NotifyPlayer(ply, "Failed to set rank!", 0, Color(255, 100, 100))
    end
    
    return ""
end

-- ════════════════════════════════════════════
-- RESET RANK COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandResetRank(ply, args)
    if not ply:IsAdmin() then
        self:NotifyPlayer(ply, "Only admins can reset ranks!", 0, Color(255, 100, 100))
        return ""
    end
    
    if #args < 1 then
        self:NotifyPlayer(ply, "Usage: !resetrank <player>", 0, Color(255, 200, 100))
        return ""
    end
    
    local target = self:FindPlayer(args[1])
    if not IsValid(target) then
        self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local success = self:ResetPlayerRank(target, ply)
    
    if success then
        self:NotifyPlayer(ply, "Reset " .. target:Nick() .. " to rank 0", 0, Color(100, 255, 100))
    else
        self:NotifyPlayer(ply, "Failed to reset rank!", 0, Color(255, 100, 100))
    end
    
    return ""
end

-- ════════════════════════════════════════════
-- RANK INFO COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandRankInfo(ply, args)
    local target = ply
    
    if #args >= 1 then
        target = self:FindPlayer(args[1])
        if not IsValid(target) then
            self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
            return ""
        end
    end
    
    local data = self:GetPlayerData(target)
    if not data then
        self:NotifyPlayer(ply, "No rank data found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local rankInfo = self:GetRankInfo(target:Team(), data.rank)
    if not rankInfo then
        self:NotifyPlayer(ply, "No rank info found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local nextXP = self:GetNextRankXP(target:Team(), data.rank)
    local xpDisplay = nextXP and (data.xp .. "/" .. nextXP) or (data.xp .. " (Max Rank)")
    
    DarkRP.notify(ply, 0, 8, "═══════════════════════════════")
    DarkRP.notify(ply, 0, 8, target:Nick() .. "'s Rank Info:")
    DarkRP.notify(ply, 0, 8, "Rank: " .. rankInfo.name .. " (Rank " .. (data.rank + 1) .. ")")
    DarkRP.notify(ply, 0, 8, "XP: " .. xpDisplay)
    DarkRP.notify(ply, 0, 8, "Playtime: " .. math.floor((data.playtime or 0) / 3600) .. " hours")
    DarkRP.notify(ply, 0, 8, "Promotions: " .. (data.total_promotions or 0))
    DarkRP.notify(ply, 0, 8, "═══════════════════════════════")
    
    return ""
end

-- ════════════════════════════════════════════
-- MY RANK COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandMyRank(ply, args)
    local data = self:GetPlayerData(ply)
    if not data then
        self:NotifyPlayer(ply, "No rank data found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local rankInfo = self:GetRankInfo(ply:Team(), data.rank)
    if not rankInfo then
        self:NotifyPlayer(ply, "No rank info found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local nextXP = self:GetNextRankXP(ply:Team(), data.rank)
    local nextRankInfo = self:GetRankInfo(ply:Team(), data.rank + 1)
    
    local message = string.format(
        "You are %s (Rank %d) with %d XP",
        rankInfo.name,
        data.rank + 1,
        data.xp
    )
    
    if nextXP and nextRankInfo then
        message = message .. string.format(
            ". Next: %s at %d XP (%d needed)",
            nextRankInfo.name,
            nextXP,
            nextXP - data.xp
        )
    else
        message = message .. " (Max Rank)"
    end
    
    self:NotifyPlayer(ply, message, 0, rankInfo.color)
    
    return ""
end

-- ════════════════════════════════════════════
-- RANK LIST COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandRankList(ply, args)
    local team = ply:Team()
    local ranks = self:GetTeamRanks(team)
    
    if not ranks then
        self:NotifyPlayer(ply, "No ranks configured for your job!", 0, Color(255, 100, 100))
        return ""
    end
    
    local data = self:GetPlayerData(ply)
    local currentRank = data and data.rank or 0
    
    DarkRP.notify(ply, 0, 10, "═══════════════════════════════")
    DarkRP.notify(ply, 0, 10, "Available Ranks for " .. team.GetName(team) .. ":")
    
    for i, rank in ipairs(ranks) do
        local isCurrent = (i - 1) == currentRank
        local prefix = isCurrent and "► " or "  "
        local xpReq = rank.xp_required or 0
        
        DarkRP.notify(ply, 0, 10, string.format(
            "%s%d. %s (%d XP)%s",
            prefix,
            i,
            rank.name,
            xpReq,
            isCurrent and " [CURRENT]" or ""
        ))
    end
    
    DarkRP.notify(ply, 0, 10, "═══════════════════════════════")
    
    return ""
end

-- ════════════════════════════════════════════
-- GIVE XP COMMAND
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CommandGiveXP(ply, args)
    if not ply:IsAdmin() then
        self:NotifyPlayer(ply, "Only admins can give XP!", 0, Color(255, 100, 100))
        return ""
    end
    
    if #args < 2 then
        self:NotifyPlayer(ply, "Usage: !givexp <player> <amount>", 0, Color(255, 200, 100))
        return ""
    end
    
    local target = self:FindPlayer(args[1])
    if not IsValid(target) then
        self:NotifyPlayer(ply, "Player not found!", 0, Color(255, 100, 100))
        return ""
    end
    
    local amount = tonumber(args[2])
    if not amount then
        self:NotifyPlayer(ply, "Invalid amount!", 0, Color(255, 100, 100))
        return ""
    end
    
    self:AddXP(target, amount, "Admin command by " .. ply:Nick())
    self:NotifyPlayer(ply, "Gave " .. amount .. " XP to " .. target:Nick(), 0, Color(100, 255, 100))
    
    return ""
end

-- ════════════════════════════════════════════
-- ULX INTEGRATION (Optional)
-- ════════════════════════════════════════════

if ulx then
    
    function ulx.promote(calling_ply, target_ply)
        if not ENHANCED_RANKS:CanPromote(calling_ply, target_ply) then
            ULib.tsayError(calling_ply, "You don't have permission to promote this player!")
            return
        end
        
        local success = ENHANCED_RANKS:PromotePlayer(target_ply, calling_ply)
        
        if success then
            ulx.fancyLogAdmin(calling_ply, "#A promoted #T", target_ply)
        else
            ULib.tsayError(calling_ply, "Failed to promote player!")
        end
    end
    local promote = ulx.command("Ranks", "ulx promote", ulx.promote, "!promote")
    promote:addParam{type=ULib.cmds.PlayerArg}
    promote:defaultAccess(ULib.ACCESS_ADMIN)
    promote:help("Promote a player to the next rank")
    
    function ulx.demote(calling_ply, target_ply)
        if not ENHANCED_RANKS:CanDemote(calling_ply, target_ply) then
            ULib.tsayError(calling_ply, "You don't have permission to demote this player!")
            return
        end
        
        local success = ENHANCED_RANKS:DemotePlayer(target_ply, calling_ply)
        
        if success then
            ulx.fancyLogAdmin(calling_ply, "#A demoted #T", target_ply)
        else
            ULib.tsayError(calling_ply, "Failed to demote player!")
        end
    end
    local demote = ulx.command("Ranks", "ulx demote", ulx.demote, "!demote")
    demote:addParam{type=ULib.cmds.PlayerArg}
    demote:defaultAccess(ULib.ACCESS_ADMIN)
    demote:help("Demote a player to the previous rank")
    
    function ulx.setrank(calling_ply, target_ply, rank)
        local success = ENHANCED_RANKS:SetPlayerRank(target_ply, rank, calling_ply, "ULX command")
        
        if success then
            ulx.fancyLogAdmin(calling_ply, "#A set #T's rank to #i", target_ply, rank)
        else
            ULib.tsayError(calling_ply, "Failed to set rank!")
        end
    end
    local setrank = ulx.command("Ranks", "ulx setrank", ulx.setrank)
    setrank:addParam{type=ULib.cmds.PlayerArg}
    setrank:addParam{type=ULib.cmds.NumArg, min=0, hint="rank"}
    setrank:defaultAccess(ULib.ACCESS_ADMIN)
    setrank:help("Set a player's rank")
    
    function ulx.resetrank(calling_ply, target_ply)
        local success = ENHANCED_RANKS:ResetPlayerRank(target_ply, calling_ply)
        
        if success then
            ulx.fancyLogAdmin(calling_ply, "#A reset #T's rank", target_ply)
        else
            ULib.tsayError(calling_ply, "Failed to reset rank!")
        end
    end
    local resetrank = ulx.command("Ranks", "ulx resetrank", ulx.resetrank)
    resetrank:addParam{type=ULib.cmds.PlayerArg}
    resetrank:defaultAccess(ULib.ACCESS_ADMIN)
    resetrank:help("Reset a player's rank to 0")
    
    function ulx.givexp(calling_ply, target_ply, amount)
        ENHANCED_RANKS:AddXP(target_ply, amount, "ULX command by " .. calling_ply:Nick())
        ulx.fancyLogAdmin(calling_ply, "#A gave #i XP to #T", amount, target_ply)
    end
    local givexp = ulx.command("Ranks", "ulx givexp", ulx.givexp)
    givexp:addParam{type=ULib.cmds.PlayerArg}
    givexp:addParam{type=ULib.cmds.NumArg, hint="amount"}
    givexp:defaultAccess(ULib.ACCESS_ADMIN)
    givexp:help("Give XP to a player")
    
end

print("[Enhanced Ranks] Commands loaded")