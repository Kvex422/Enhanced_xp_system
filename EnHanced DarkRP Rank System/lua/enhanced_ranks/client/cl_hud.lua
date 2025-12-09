-- Enhanced DarkRP Rank System - HUD
-- lua/enhanced_ranks/client/cl_hud.lua

ENHANCED_RANKS.HUD = ENHANCED_RANKS.HUD or {}
ENHANCED_RANKS.HUD.Enabled = true
ENHANCED_RANKS.HUD.CurrentRank = 0
ENHANCED_RANKS.HUD.CurrentXP = 0
ENHANCED_RANKS.HUD.NeededXP = 100
ENHANCED_RANKS.HUD.AnimatedXP = 0

-- ════════════════════════════════════════════
-- HUD CONFIGURATION
-- ════════════════════════════════════════════

local HUD_CONFIG = {
    -- Position
    PosX = 20,
    PosY = ScrH() - 140,
    
    -- Size
    Width = 300,
    Height = 100,
    
    -- Colors
    BGColor = Color(25, 25, 35, 230),
    AccentColor = Color(100, 150, 255),
    XPBarBG = Color(40, 40, 50, 200),
    XPBarFill = Color(100, 200, 255, 255),
    TextColor = Color(255, 255, 255, 255),
    
    -- Animation
    AnimSpeed = 3,
    FadeSpeed = 2,
    
    -- Features
    ShowXPBar = true,
    ShowRankIcon = true,
    ShowPercentage = true,
    RoundedCorners = 8,
}

-- ════════════════════════════════════════════
-- DRAWING FUNCTIONS
-- ════════════════════════════════════════════

local function DrawRoundedBox(x, y, w, h, color, radius)
    draw.RoundedBox(radius or 4, x, y, w, h, color)
end

local function DrawBlurredBox(x, y, w, h, amount)
    local blur = Material("pp/blurscreen")
    
    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(blur)
    
    for i = 1, (amount or 3) do
        blur:SetFloat("$blur", (i / 3) * 4)
        blur:Recompute()
        render.UpdateScreenEffectTexture()
        surface.DrawTexturedRect(x, y, w, h)
    end
end

local function DrawProgressBar(x, y, w, h, progress, bgColor, fillColor)
    -- Background
    DrawRoundedBox(x, y, w, h, bgColor, 4)
    
    -- Fill
    if progress > 0 then
        local fillW = math.Clamp(w * progress, 0, w)
        DrawRoundedBox(x, y, fillW, h, fillColor, 4)
    end
    
    -- Shine effect
    if progress > 0 and progress < 1 then
        local shineX = x + (w * progress) - 20
        local shine = Color(255, 255, 255, 50)
        draw.NoTexture()
        surface.SetDrawColor(shine)
        surface.DrawPoly({
            {x = shineX, y = y},
            {x = shineX + 20, y = y},
            {x = shineX + 10, y = y + h},
            {x = shineX - 10, y = y + h},
        })
    end
end

local function DrawRankIcon(x, y, size, rank, color)
    -- Draw rank badge/icon
    draw.NoTexture()
    surface.SetDrawColor(color or HUD_CONFIG.AccentColor)
    
    -- Star shape for ranks
    local points = {}
    local innerRadius = size * 0.4
    local outerRadius = size * 0.9
    local numPoints = 5
    
    for i = 0, numPoints * 2 do
        local angle = math.rad((i * 360) / (numPoints * 2) - 90)
        local radius = (i % 2 == 0) and outerRadius or innerRadius
        table.insert(points, {
            x = x + math.cos(angle) * radius,
            y = y + math.sin(angle) * radius
        })
    end
    
    surface.DrawPoly(points)
end

-- ════════════════════════════════════════════
-- MAIN HUD DRAW
-- ════════════════════════════════════════════

local function DrawRankHUD()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if not ENHANCED_RANKS.HUD.Enabled then return end
    
    -- Get rank info
    local team = ply:Team()
    local rankInfo = ENHANCED_RANKS:GetRankInfo(team, ENHANCED_RANKS.HUD.CurrentRank)
    if not rankInfo then return end
    
    -- Animate XP bar
    local targetXP = ENHANCED_RANKS.HUD.CurrentXP / ENHANCED_RANKS.HUD.NeededXP
    ENHANCED_RANKS.HUD.AnimatedXP = Lerp(FrameTime() * HUD_CONFIG.AnimSpeed, ENHANCED_RANKS.HUD.AnimatedXP, targetXP)
    
    local x = HUD_CONFIG.PosX
    local y = HUD_CONFIG.PosY
    local w = HUD_CONFIG.Width
    local h = HUD_CONFIG.Height
    
    -- Background with blur
    DrawBlurredBox(x, y, w, h, 2)
    DrawRoundedBox(x, y, w, h, HUD_CONFIG.BGColor, HUD_CONFIG.RoundedCorners)
    
    -- Accent line
    DrawRoundedBox(x, y, w, 3, rankInfo.color or HUD_CONFIG.AccentColor, 0)
    
    local padding = 15
    local contentX = x + padding
    local contentY = y + padding
    
    -- Rank icon
    if HUD_CONFIG.ShowRankIcon then
        DrawRankIcon(contentX + 20, contentY + 15, 15, ENHANCED_RANKS.HUD.CurrentRank, rankInfo.color)
    end
    
    -- Rank name
    draw.SimpleText(
        rankInfo.name or "Unknown",
        "DermaLarge",
        contentX + 50,
        contentY,
        rankInfo.color or HUD_CONFIG.TextColor,
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_TOP
    )
    
    -- Rank number
    draw.SimpleText(
        "Rank " .. (ENHANCED_RANKS.HUD.CurrentRank + 1),
        "DermaDefault",
        contentX + 50,
        contentY + 25,
        Color(200, 200, 200, 200),
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_TOP
    )
    
    -- XP Bar
    if HUD_CONFIG.ShowXPBar then
        local barY = contentY + 50
        local barW = w - (padding * 2)
        local barH = 20
        
        DrawProgressBar(
            contentX,
            barY,
            barW,
            barH,
            ENHANCED_RANKS.HUD.AnimatedXP,
            HUD_CONFIG.XPBarBG,
            rankInfo.color or HUD_CONFIG.XPBarFill
        )
        
        -- XP Text
        local xpText = string.format("%d / %d XP", ENHANCED_RANKS.HUD.CurrentXP, ENHANCED_RANKS.HUD.NeededXP)
        draw.SimpleText(
            xpText,
            "DermaDefault",
            contentX + (barW / 2),
            barY + (barH / 2),
            HUD_CONFIG.TextColor,
            TEXT_ALIGN_CENTER,
            TEXT_ALIGN_CENTER
        )
        
        -- Percentage
        if HUD_CONFIG.ShowPercentage then
            local percent = math.floor(ENHANCED_RANKS.HUD.AnimatedXP * 100)
            draw.SimpleText(
                percent .. "%",
                "DermaDefaultBold",
                contentX + barW + 5,
                barY + (barH / 2),
                rankInfo.color or HUD_CONFIG.AccentColor,
                TEXT_ALIGN_LEFT,
                TEXT_ALIGN_CENTER
            )
        end
    end
end

hook.Add("HUDPaint", "EnhancedRanks_DrawHUD", DrawRankHUD)

-- ════════════════════════════════════════════
-- NOTIFICATION SYSTEM
-- ════════════════════════════════════════════

local notificationY = ScrH() * 0.2
local notificationAlpha = 0
local notificationTime = 0
local currentNotification = nil

local function DrawNotifications()
    -- Process queue
    if not currentNotification and #ENHANCED_RANKS.NotificationQueue > 0 then
        currentNotification = table.remove(ENHANCED_RANKS.NotificationQueue, 1)
        notificationTime = CurTime()
        notificationAlpha = 0
    end
    
    if not currentNotification then return end
    
    local elapsed = CurTime() - notificationTime
    
    -- Fade in
    if elapsed < 0.5 then
        notificationAlpha = Lerp(elapsed * 2, 0, 255)
    -- Hold
    elseif elapsed < currentNotification.duration - 0.5 then
        notificationAlpha = 255
    -- Fade out
    else
        notificationAlpha = Lerp((elapsed - (currentNotification.duration - 0.5)) * 2, 255, 0)
        if notificationAlpha <= 0 then
            currentNotification = nil
            return
        end
    end
    
    -- Draw notification
    local w = 400
    local h = 80
    local x = (ScrW() - w) / 2
    local y = notificationY
    
    -- Background
    local bgColor = Color(
        currentNotification.color.r,
        currentNotification.color.g,
        currentNotification.color.b,
        notificationAlpha * 0.9
    )
    DrawBlurredBox(x, y, w, h, 1)
    DrawRoundedBox(x, y, w, h, Color(25, 25, 35, notificationAlpha * 0.9), 8)
    DrawRoundedBox(x, y, w, 4, bgColor, 0)
    
    -- Icon based on type
    local icon = "!"
    if currentNotification.type == 1 then icon = "↑" -- Promotion
    elseif currentNotification.type == 2 then icon = "↓" -- Demotion
    elseif currentNotification.type == 3 then icon = "+" -- XP
    end
    
    -- Draw icon
    draw.SimpleText(
        icon,
        "DermaLarge",
        x + 25,
        y + h/2,
        Color(currentNotification.color.r, currentNotification.color.g, currentNotification.color.b, notificationAlpha),
        TEXT_ALIGN_CENTER,
        TEXT_ALIGN_CENTER
    )
    
    -- Draw message
    draw.SimpleText(
        currentNotification.message,
        "DermaLarge",
        x + 60,
        y + h/2,
        Color(255, 255, 255, notificationAlpha),
        TEXT_ALIGN_LEFT,
        TEXT_ALIGN_CENTER
    )
end

hook.Add("HUDPaint", "EnhancedRanks_DrawNotifications", DrawNotifications)

-- ════════════════════════════════════════════
-- 3D RANK DISPLAY (Above Player)
-- ════════════════════════════════════════════

local function Draw3DRankDisplay()
    if not ENHANCED_RANKS.Config.Show3DRanks then return end
    
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    
    for _, target in ipairs(player.GetAll()) do
        if target == ply then continue end
        if not target:Alive() then continue end
        if target:GetPos():Distance(ply:GetPos()) > 500 then continue end
        
        local rank = ENHANCED_RANKS:GetCachedRank(target)
        local rankInfo = ENHANCED_RANKS:GetRankInfo(target:Team(), rank)
        if not rankInfo then continue end
        
        local pos = target:GetPos() + Vector(0, 0, 85)
        local ang = (ply:GetPos() - pos):Angle()
        ang:RotateAroundAxis(ang:Up(), -90)
        ang:RotateAroundAxis(ang:Forward(), 90)
        
        cam.Start3D2D(pos, ang, 0.1)
            -- Background
            draw.RoundedBox(4, -60, -15, 120, 30, Color(25, 25, 35, 200))
            draw.RoundedBox(4, -60, -15, 120, 3, rankInfo.color or Color(100, 150, 255))
            
            -- Rank text
            draw.SimpleText(
                rankInfo.name,
                "DermaLarge",
                0, 0,
                Color(255, 255, 255),
                TEXT_ALIGN_CENTER,
                TEXT_ALIGN_CENTER
            )
        cam.End3D2D()
    end
end

hook.Add("PostDrawTranslucentRenderables", "EnhancedRanks_Draw3D", Draw3DRankDisplay)

-- ════════════════════════════════════════════
-- HUD TOGGLE COMMAND
-- ════════════════════════════════════════════

concommand.Add("erank_toggle_hud", function()
    ENHANCED_RANKS.HUD.Enabled = not ENHANCED_RANKS.HUD.Enabled
    chat.AddText(
        Color(100, 200, 255),
        "[Enhanced Ranks] ",
        Color(255, 255, 255),
        "HUD " .. (ENHANCED_RANKS.HUD.Enabled and "enabled" or "disabled")
    )
end)

concommand.Add("erank_hud_pos", function(ply, cmd, args)
    if #args < 2 then
        print("Usage: erank_hud_pos <x> <y>")
        return
    end
    
    HUD_CONFIG.PosX = tonumber(args[1]) or HUD_CONFIG.PosX
    HUD_CONFIG.PosY = tonumber(args[2]) or HUD_CONFIG.PosY
    
    chat.AddText(
        Color(100, 200, 255),
        "[Enhanced Ranks] ",
        Color(255, 255, 255),
        "HUD position updated"
    )
end)

print("[Enhanced Ranks] HUD system initialized")