-- Enhanced DarkRP Rank System - XP System
-- lua/enhanced_ranks/server/sv_xp.lua

-- ════════════════════════════════════════════
-- XP MANAGEMENT
-- ════════════════════════════════════════════

function ENHANCED_RANKS:AddXP(ply, amount, reason)
    if not self.Config.EnableXP then return end
    if not self:ValidatePlayer(ply) then return end
    if not amount or amount == 0 then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    local oldXP = data.xp
    data.xp = math.max(0, data.xp + amount)
    
    -- Sync to client
    self:SyncPlayerXP(ply, amount)
    
    -- Check for auto-promotion
    if self.Config.EnableAutoPromotion and self.Config.AutoPromoteByXP then
        self:CheckAutoPromotion(ply)
    end
    
    -- Call hook
    hook.Run("EnhancedRanks_XPGained", ply, amount, reason)
    
    self:Log(ply:Nick(), "gained", amount, "XP:", reason or "")
    
    -- Save data
    self:SavePlayerData(ply)
end

function ENHANCED_RANKS:SetXP(ply, amount)
    if not self.Config.EnableXP then return end
    if not self:ValidatePlayer(ply) then return end
    if not self:ValidateXP(amount) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    data.xp = amount
    
    -- Sync to client
    self:SyncPlayerXP(ply, 0)
    
    self:Log(ply:Nick(), "XP set to", amount)
    
    -- Save data
    self:SavePlayerData(ply)
end

function ENHANCED_RANKS:GetPlayerXP(ply)
    if not self:ValidatePlayer(ply) then return 0 end
    
    local data = self:GetPlayerData(ply)
    return data and data.xp or 0
end

-- ════════════════════════════════════════════
-- AUTO-PROMOTION
-- ════════════════════════════════════════════

function ENHANCED_RANKS:CheckAutoPromotion(ply)
    if not self.Config.EnableAutoPromotion then return end
    if not self:ValidatePlayer(ply) then return end
    
    local data = self:GetPlayerData(ply)
    if not data then return end
    
    local team = ply:Team()
    local currentRank = data.rank
    local maxRank = self:GetMaxRank(team)
    
    -- Already at max rank
    if currentRank >= maxRank then return end
    
    -- Check if player has enough XP for next rank
    while self:CanRankUp(team, data.rank, data.xp) do
        local nextRank = data.rank + 1
        
        -- Promote
        self:SetPlayerRank(ply, nextRank, nil, "Auto-promotion (XP threshold)")
        
        -- Notify
        local rankInfo = self:GetRankInfo(team, nextRank)
        if rankInfo then
            self:NotifyPlayer(ply, "Auto-promoted to " .. rankInfo.name .. "!", 1, rankInfo.color)
        end
        
        -- Call hook
        hook.Run("EnhancedRanks_AutoPromoted", ply, nextRank)
        
        -- Update data reference
        data = self:GetPlayerData(ply)
        
        -- Safety check
        if data.rank >= maxRank then break end
    end
end

-- ════════════════════════════════════════════
-- XP HOOKS
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config.EnableXP then
    
    -- XP on kill
    hook.Add("PlayerDeath", "EnhancedRanks_XPOnKill", function(victim, inflictor, attacker)
        if not IsValid(attacker) or not attacker:IsPlayer() then return end
        if attacker == victim then return end -- No XP for suicide
        
        -- Attacker gains XP
        if ENHANCED_RANKS.Config.XPOnKill > 0 then
            ENHANCED_RANKS:AddXP(attacker, ENHANCED_RANKS.Config.XPOnKill, "Kill")
        end
        
        -- Victim loses XP
        if ENHANCED_RANKS.Config.XPOnDeath < 0 then
            ENHANCED_RANKS:AddXP(victim, ENHANCED_RANKS.Config.XPOnDeath, "Death")
        end
    end)
    
    -- XP on arrest (DarkRP)
    if DarkRP then
        hook.Add("playerArrested", "EnhancedRanks_XPOnArrest", function(criminal, time, cop)
            if not IsValid(cop) or not cop:IsPlayer() then return end
            
            if ENHANCED_RANKS.Config.XPPerArrest > 0 then
                ENHANCED_RANKS:AddXP(cop, ENHANCED_RANKS.Config.XPPerArrest, "Arrest")
            end
        end)
        
        -- XP for being wanted (criminal bonus)
        hook.Add("playerWanted", "EnhancedRanks_XPOnWanted", function(criminal, issuer, reason)
            if not IsValid(criminal) or not criminal:IsPlayer() then return end
            
            if ENHANCED_RANKS.Config.XPPerWanted > 0 then
                ENHANCED_RANKS:AddXP(criminal, ENHANCED_RANKS.Config.XPPerWanted, "Wanted")
            end
        end)
    end
    
    -- Passive XP gain
    timer.Create("EnhancedRanks_PassiveXP", 60, 0, function()
        if ENHANCED_RANKS.Config.XPPerMinute <= 0 then return end
        
        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) and ply:Alive() then
                ENHANCED_RANKS:AddXP(ply, ENHANCED_RANKS.Config.XPPerMinute, "Passive")
            end
        end
    end)
    
end

-- ════════════════════════════════════════════
-- XP ADMIN COMMANDS
-- ════════════════════════════════════════════

concommand.Add("erank_addxp", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 2 then
        print("Usage: erank_addxp <player> <amount>")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local amount = tonumber(args[2])
    if not amount then
        print("Invalid amount!")
        return
    end
    
    ENHANCED_RANKS:AddXP(target, amount, "Admin command")
    print("Added " .. amount .. " XP to " .. target:Nick())
end)

concommand.Add("erank_setxp", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 2 then
        print("Usage: erank_setxp <player> <amount>")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local amount = tonumber(args[2])
    if not amount then
        print("Invalid amount!")
        return
    end
    
    ENHANCED_RANKS:SetXP(target, amount)
    print("Set " .. target:Nick() .. " XP to " .. amount)
end)

concommand.Add("erank_getxp", function(ply, cmd, args)
    if IsValid(ply) and not ply:IsAdmin() then return end
    
    if #args < 1 then
        print("Usage: erank_getxp <player>")
        return
    end
    
    local target = ENHANCED_RANKS:FindPlayer(args[1])
    if not IsValid(target) then
        print("Player not found!")
        return
    end
    
    local xp = ENHANCED_RANKS:GetPlayerXP(target)
    local data = ENHANCED_RANKS:GetPlayerData(target)
    local rank = data and data.rank or 0
    local nextXP = ENHANCED_RANKS:GetNextRankXP(target:Team(), rank)
    
    print(target:Nick() .. " - Rank: " .. rank .. ", XP: " .. xp .. "/" .. (nextXP or "MAX"))
end)

-- ════════════════════════════════════════════
-- PLAYTIME-BASED AUTO-PROMOTION
-- ════════════════════════════════════════════

if ENHANCED_RANKS.Config.EnableAutoPromotion and ENHANCED_RANKS.Config.AutoPromoteByTime then
    
    timer.Create("EnhancedRanks_PlaytimeCheck", 300, 0, function() -- Check every 5 minutes
        for _, ply in ipairs(player.GetAll()) do
            if not IsValid(ply) then continue end
            
            local data = ENHANCED_RANKS:GetPlayerData(ply)
            if not data then continue end
            
            -- Update playtime
            data.playtime = (data.playtime or 0) + 300
            
            -- Check for promotion
            local team = ply:Team()
            local currentRank = data.rank
            local maxRank = ENHANCED_RANKS:GetMaxRank(team)
            
            if currentRank < maxRank then
                local timeNeeded = ENHANCED_RANKS.Config.TimePerRank * (currentRank + 1)
                
                if data.playtime >= timeNeeded then
                    ENHANCED_RANKS:SetPlayerRank(ply, currentRank + 1, nil, "Auto-promotion (Playtime)")
                    
                    local rankInfo = ENHANCED_RANKS:GetRankInfo(team, currentRank + 1)
                    if rankInfo then
                        ENHANCED_RANKS:NotifyPlayer(ply, "Auto-promoted to " .. rankInfo.name .. "!", 1, rankInfo.color)
                    end
                end
            end
        end
    end)
    
end

-- ════════════════════════════════════════════
-- XP MULTIPLIER SYSTEM (Optional)
-- ════════════════════════════════════════════

ENHANCED_RANKS.XPMultipliers = ENHANCED_RANKS.XPMultipliers or {}

function ENHANCED_RANKS:SetXPMultiplier(ply, multiplier, duration)
    if not self:ValidatePlayer(ply) then return end
    
    local sid64 = ply:SteamID64()
    self.XPMultipliers[sid64] = {
        multiplier = multiplier,
        expires = CurTime() + (duration or 3600)
    }
    
    self:NotifyPlayer(ply, "XP multiplier: x" .. multiplier .. " for " .. duration .. " seconds", 3, Color(255, 200, 100))
end

function ENHANCED_RANKS:GetXPMultiplier(ply)
    if not self:ValidatePlayer(ply) then return 1.0 end
    
    local sid64 = ply:SteamID64()
    local mult = self.XPMultipliers[sid64]
    
    if mult and mult.expires > CurTime() then
        return mult.multiplier
    end
    
    return 1.0
end

-- Modify AddXP to use multiplier
local oldAddXP = ENHANCED_RANKS.AddXP
function ENHANCED_RANKS:AddXP(ply, amount, reason)
    if not self.Config.EnableXP then return end
    
    local multiplier = self:GetXPMultiplier(ply)
    local finalAmount = math.floor(amount * multiplier)
    
    return oldAddXP(self, ply, finalAmount, reason)
end

print("[Enhanced Ranks] XP system loaded")