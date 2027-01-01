local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua"))()

local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local Lighting          = game:GetService("Lighting")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

_G.__DoorsESP_Gen = (_G.__DoorsESP_Gen or 0) + 1
local GEN = _G.__DoorsESP_Gen

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
for _, old in ipairs(PlayerGui:GetChildren()) do
    if old.Name == "DoorsESP_GUI" then old:Destroy() end
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name           = "DoorsESP_GUI"
screenGui.ResetOnSpawn   = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder   = 999
screenGui.Parent         = PlayerGui

for _, d in ipairs(Workspace:GetDescendants()) do
    if d:IsA("Highlight") and d.Name == "ESP_HL" then
        d:Destroy()
    end
end

local alertFrame = Instance.new("Frame")
alertFrame.Name                   = "MonsterAlert"
alertFrame.AnchorPoint            = Vector2.new(1, 0)
alertFrame.Position               = UDim2.new(1, -20, 0, 90)
alertFrame.Size                   = UDim2.new(0, 230, 0, 52)
alertFrame.BackgroundColor3       = Color3.fromRGB(25, 10, 10)
alertFrame.BackgroundTransparency = 0.15
alertFrame.BorderSizePixel        = 0
alertFrame.Visible                = false
alertFrame.ZIndex                 = 20
alertFrame.Parent                 = screenGui

local alertStroke = Instance.new("UIStroke")
alertStroke.Color           = Color3.fromRGB(255, 50, 50)
alertStroke.Thickness       = 2
alertStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
alertStroke.Parent          = alertFrame

local alertCorner = Instance.new("UICorner")
alertCorner.CornerRadius = UDim.new(0, 8)
alertCorner.Parent       = alertFrame

local alertTitle = Instance.new("TextLabel")
alertTitle.BackgroundTransparency = 1
alertTitle.Size                   = UDim2.new(1, 0, 0, 26)
alertTitle.Position               = UDim2.new(0, 0, 0, 4)
alertTitle.Font                   = Enum.Font.GothamBold
alertTitle.TextSize               = 15
alertTitle.TextColor3             = Color3.fromRGB(255, 80, 80)
alertTitle.Text                   = "怪物已生成"
alertTitle.ZIndex                 = 21
alertTitle.Parent                 = alertFrame

local alertDesc = Instance.new("TextLabel")
alertDesc.BackgroundTransparency = 1
alertDesc.Size                   = UDim2.new(1, 0, 0, 18)
alertDesc.Position               = UDim2.new(0, 0, 0, 28)
alertDesc.Font                   = Enum.Font.Gotham
alertDesc.TextSize               = 13
alertDesc.TextColor3             = Color3.fromRGB(255, 220, 220)
alertDesc.Text                   = "小心！3 秒后消失"
alertDesc.ZIndex                 = 21
alertDesc.Parent                 = alertFrame

local alertToken = 0
local function showMonsterAlert(monsterName)
    alertToken += 1
    local myToken = alertToken
    alertTitle.Text = "怪物已生成：" .. tostring(monsterName)
    alertFrame.Visible = true
    task.delay(3, function()
        if alertToken == myToken then
            alertFrame.Visible = false
        end
    end)
end

local COLOR_DOOR    = Color3.fromRGB(0, 220, 255)
local COLOR_MONSTER = Color3.fromRGB(255, 40, 40)
local COLOR_PLAYER  = Color3.fromRGB(0, 255, 255)
local COLOR_ITEM    = Color3.fromRGB(0, 255, 80)
local COLOR_COIN    = Color3.fromRGB(255, 215, 0)
local COLOR_CLOSET  = Color3.fromRGB(180, 0, 255)

local doorEnabled    = false
local monsterEnabled = false
local playerEnabled  = false
local itemEnabled    = false
local coinEnabled    = false
local closetEnabled  = false
local speedEnabled   = false
local targetSpeed    = 16
local instantEnabled = false

local doorTargets    = {}
local monsterTargets = {}
local playerTargets  = {}
local itemTargets    = {}
local coinTargets    = {}
local closetTargets  = {}
local alertedMonsters = {}
local originalHoldDurations = setmetatable({}, { __mode = "k" })

local esbGuard = false
local hookedHumanoids = setmetatable({}, { __mode = "k" })

local function getCurrentHumanoid()
    local char = LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function applyESBSpeed(hum, spd)
    if not hum or not hum.Parent or esbGuard then return end
    if hum.WalkSpeed ~= spd then
        esbGuard = true
        pcall(function() hum.WalkSpeed = spd end)
        esbGuard = false
    end
end

local function hookHumanoidSpeed(hum)
    if not hum or hookedHumanoids[hum] then return end
    hookedHumanoids[hum] = true
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if not speedEnabled or esbGuard then return end
        if hum.WalkSpeed ~= targetSpeed then applyESBSpeed(hum, targetSpeed) end
    end)
end

local function enforceESB()
    if not speedEnabled then return end
    local hum = getCurrentHumanoid()
    if hum then
        hookHumanoidSpeed(hum)
        applyESBSpeed(hum, targetSpeed)
    end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.2)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hookHumanoidSpeed(hum)
        if speedEnabled then applyESBSpeed(hum, targetSpeed) end
    end
end)

if LocalPlayer.Character then
    local hum = getCurrentHumanoid()
    if hum then hookHumanoidSpeed(hum) end
end

RunService.PreSimulation:Connect(enforceESB)
RunService.Heartbeat:Connect(enforceESB)

local function makeHighlight(adornee, color, fillTrans)
    local h = Instance.new("Highlight")
    h.Name                = "ESP_HL"
    h.FillColor           = color
    h.OutlineColor        = color
    h.FillTransparency    = fillTrans or 0.42
    h.OutlineTransparency = 0
    h.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
    h.Adornee             = adornee
    h.Parent              = adornee
    return h
end

local function removeHighlight(h)
    if h then pcall(function() h:Destroy() end) end
end

local function makeLabel(color)
    local lbl = Instance.new("TextLabel")
    lbl.Name                   = "ESP_Label"
    lbl.BackgroundTransparency = 1
    lbl.BorderSizePixel        = 0
    lbl.Font                   = Enum.Font.GothamBold
    lbl.TextSize               = 14
    lbl.TextColor3             = color
    lbl.TextStrokeTransparency = 0
    lbl.TextStrokeColor3       = Color3.fromRGB(0, 0, 0)
    lbl.Size                   = UDim2.new(0, 240, 0, 22)
    lbl.AnchorPoint            = Vector2.new(0.5, 1)
    lbl.Visible                = false
    lbl.ZIndex                 = 6
    lbl.Parent                 = screenGui
    return lbl
end

local function destroyLabel(lbl)
    if lbl then pcall(function() lbl:Destroy() end) end
end

local function isFourDigitPlate(text)
    if not text then return nil end
    local s = text:gsub("%s+", "")
    local d = s:match("^(%d%d%d%d)$")
    if not d then return nil end
    local n = tonumber(d)
    if not n or n <= 0 then return nil end
    return n
end

local function getLabelWorldPos(lbl)
    local cur = lbl
    while cur and cur ~= Workspace do
        if cur:IsA("SurfaceGui") or cur:IsA("BillboardGui") then
            if cur.Adornee and cur.Adornee:IsA("BasePart") then
                return cur.Adornee.Position
            end
            if cur.Parent and cur.Parent:IsA("BasePart") then
                return cur.Parent.Position
            end
        end
        if cur:IsA("BasePart") then return cur.Position end
        cur = cur.Parent
    end
    return nil
end

local function findNearestDoorPart(lbl, room)
    local pos = getLabelWorldPos(lbl)
    local candidates = {}
    local function collect(container)
        if not container then return end
        for _, d in ipairs(container:GetDescendants()) do
            if d:IsA("BasePart") and d.Name == "Door" and d.Size.Y >= 3 then
                table.insert(candidates, d)
            end
        end
    end

    local model = lbl:FindFirstAncestorOfClass("Model")
    collect(model)
    collect(room)

    if #candidates == 0 then return nil end

    if pos then
        local best, bestDist = nil, math.huge
        for _, part in ipairs(candidates) do
            local dist = (part.Position - pos).Magnitude
            if dist < bestDist then bestDist = dist; best = part end
        end
        if best and bestDist <= 16 then return best end
    end
    return nil
end

local function isDoorLocked(doorPart, room)
    local function checkObj(obj)
        if not obj then return false end
        for _, attr in ipairs({ "Locked", "IsLocked", "DoorLocked" }) do
            local ok, v = pcall(function() return obj:GetAttribute(attr) end)
            if ok and v == true then return true end
        end
        for _, name in ipairs({ "Locked", "IsLocked", "DoorLocked" }) do
            local ch = obj:FindFirstChild(name, true)
            if ch and ch:IsA("BoolValue") and ch.Value == true then return true end
        end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                local act = string.lower(d.ActionText or "")
                local objText = string.lower(d.ObjectText or "")
                if (act == "unlock" or act == "解锁" or act == "开锁"
                    or objText:find("locked") or objText:find("锁"))
                    and not act:find("unlocked") and not act:find("已解锁") and not act:find("已开锁") then
                    return true
                end
            end
        end
        return false
    end

    if checkObj(doorPart) then return true end
    local parent = doorPart.Parent
    if parent and parent ~= Workspace then
        local nm = string.lower(parent.Name)
        if nm:find("door") or nm:find("frame") then
            if checkObj(parent) then return true end
        end
    end
    if room and room ~= doorPart.Parent then
        local df = room:FindFirstChild("DoorFrame", true)
        if df and checkObj(df) then return true end
    end
    return false
end

local function scanDoors()
    if _G.__DoorsESP_Gen ~= GEN then return end
    local seen = {}
    local rooms = Workspace:FindFirstChild("CurrentRooms")
    if rooms then
        for _, room in ipairs(rooms:GetChildren()) do
            if room:IsA("Model") or room:IsA("Folder") then
                for _, d in ipairs(room:GetDescendants()) do
                    if d:IsA("TextLabel") then
                        local num = isFourDigitPlate(d.Text)
                        if num then
                            local doorPart = findNearestDoorPart(d, room)
                            if doorPart and doorPart.Parent then
                                seen[doorPart] = true
                                local locked = isDoorLocked(doorPart, room)
                                if not doorTargets[doorPart] then
                                    doorTargets[doorPart] = {
                                        obj    = doorPart,
                                        num    = num,
                                        locked = locked,
                                        hl     = makeHighlight(doorPart, COLOR_DOOR, 0.42),
                                        lbl    = makeLabel(COLOR_DOOR),
                                    }
                                else
                                    doorTargets[doorPart].num    = num
                                    doorTargets[doorPart].locked = locked
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    for obj, data in pairs(doorTargets) do
        if not seen[obj] or not obj.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            doorTargets[obj] = nil
        end
    end
end

local MONSTER_KEYWORDS = {
    "Rush", "Ambush", "Figure", "Seek", "Halt", "Jack", "Screech",
    "Hide", "Glitch", "Timothy", "Timmy", "Bobbie", "Dupe", "Eyes",
    "Snare", "Backdoor", "Blitz", "A-60", "A-120", "A-200",
    "Grumble", "Giggle", "Greed", "Goatman", "Ripper", "Depth",
    "ScreechRig", "HideRig", "EyesRig", "GlitchRig", "FigureRig", "SeekRig",
}

local EXCLUDE_EXACT = {
    ["Door"] = true, ["DoorFrame"] = true, ["Window"] = true, ["Wall"] = true,
    ["Floor"] = true, ["Ceiling"] = true, ["Light"] = true, ["Lamp"] = true,
    ["Closet"] = true, ["Wardrobe"] = true, ["Drawer"] = true, ["Key"] = true,
    ["Item"] = true, ["Button"] = true, ["Lever"] = true, ["Switch"] = true,
    ["Plant"] = true, ["Painting"] = true, ["Carpet"] = true, ["Table"] = true,
    ["Chair"] = true, ["Bed"] = true, ["Crate"] = true, ["Locker"] = true,
    ["Sign"] = true, ["Frame"] = true, ["Glass"] = true, ["Pillar"] = true,
    ["Stairs"] = true, ["Railing"] = true, ["Shelf"] = true, ["Clock"] = true,
    ["Vent"] = true, ["Pipe"] = true, ["Wire"] = true, ["Prop"] = true,
}

local function isMonsterName(name)
    if not name or EXCLUDE_EXACT[name] then return false end
    for _, kw in ipairs(MONSTER_KEYWORDS) do
        if name == kw or name:sub(1, #kw) == kw then return true end
    end
    return false
end

local function isMonsterObject(obj)
    if obj:IsA("Model") then
        if Players:GetPlayerFromCharacter(obj) then return false end
        return isMonsterName(obj.Name)
    elseif obj:IsA("BasePart") then
        return isMonsterName(obj.Name)
    end
    return false
end

local function cnMonsterName(name)
    local lower = string.lower(name or "")
    if lower:find("rush") then return "冲刺怪" end
    if lower:find("ambush") then return "伏击怪" end
    if lower:find("figure") then return "人影" end
    if lower:find("seek") then return "追寻者" end
    if lower:find("halt") then return "停止" end
    if lower:find("screech") then return "尖啸" end
    if lower:find("hide") then return "躲藏者" end
    if lower:find("glitch") then return "故障" end
    if lower:find("jack") then return "杰克" end
    if lower:find("dupe") then return "复制体" end
    if lower:find("eyes") then return "眼睛" end
    if lower:find("timothy") or lower:find("timmy") then return "蒂莫西" end
    if lower:find("snare") then return "陷阱" end
    if lower:find("blitz") then return "闪电" end
    if lower:find("a-60") or lower:find("a-120") or lower:find("a-200") then return "A系列实体" end
    return "怪物"
end

local function isItemInCharacter(obj)
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if char and obj:IsDescendantOf(char) then return true end
    end
    return false
end

local function isFurnitureAncestor(obj)
    local cur = obj
    while cur and cur ~= Workspace do
        local n = string.lower(cur.Name or "")
        if n:find("typewriter", 1, true)
            or n:find("keyboard", 1, true)
            or n:find("piano", 1, true)
            or n:find("computer", 1, true)
            or n:find("register", 1, true) then
            return true
        end
        cur = cur.Parent
    end
    return false
end

local function modelHasManyKeys(model)
    if not model then return false end
    local count = 0
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") and string.lower(d.Name or ""):find("key", 1, true) then
            count += 1
            if count > 3 then return true end
        end
    end
    return false
end

local function getItemKind(obj)
    if not obj or not obj.Parent then return nil end
    if isItemInCharacter(obj) or isFurnitureAncestor(obj) then return nil end

    local lower = string.lower(obj.Name or "")

    if lower:find("lever", 1, true) then
        return "拉杆"
    end

    if lower:find("key", 1, true) then
        if lower:find("holder", 1, true) or lower:find("hole", 1, true) then return nil end
        if lower:match("^key_?%d+$") then return nil end
        local model = obj:FindFirstAncestorOfClass("Model")
        if model and modelHasManyKeys(model) then return nil end
        return "钥匙"
    end

    return nil
end

local function isInsideDoorOrCloset(obj)
    local cur = obj
    while cur and cur ~= Workspace do
        local n = string.lower(cur.Name or "")
        if n == "door" or n == "doorframe"
            or n:find("door", 1, true)
            or n:find("closet", 1, true)
            or n:find("wardrobe", 1, true)
            or n:find("locker", 1, true)
            or n:find("cabinet", 1, true) then
            return true
        end
        cur = cur.Parent
    end
    return false
end

local function isCoinName(name)
    if not name then return false end
    local lower = string.lower(name)
    return lower:find("coin", 1, true) ~= nil
        or lower:find("gold", 1, true) ~= nil
        or lower:find("knob", 1, true) ~= nil
        or lower:find("money", 1, true) ~= nil
        or lower:find("cash", 1, true) ~= nil
end

local function isClosetName(name)
    if not name then return false end
    local lower = string.lower(name)
    if lower == "door" or lower == "doorframe" then return false end
    return lower:find("closet", 1, true) ~= nil
        or lower:find("wardrobe", 1, true) ~= nil
        or lower:find("locker", 1, true) ~= nil
        or lower:find("cabinet", 1, true) ~= nil
end

local function getModelCFSize(model)
    if not model or not model.Parent then return nil end
    local core = model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Head")
        or model.PrimaryPart
    if core and core:IsA("BasePart") then
        local s = core.Size
        if s.X <= 30 and s.Y <= 30 and s.Z <= 30 then return core.CFrame, s end
    end
    local ok, cf, size = pcall(function() return model:GetBoundingBox() end)
    if ok and cf and size and size.Magnitude > 0.1 then
        if size.X > 30 or size.Y > 30 or size.Z > 30 then return nil end
        return cf, size
    end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            local s = d.Size
            if s.X <= 30 and s.Y <= 30 and s.Z <= 30 then return d.CFrame, s end
        end
    end
    return nil
end

local function getTargetCFSize(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("Model") then
        return getModelCFSize(obj)
    elseif obj:IsA("BasePart") then
        local s = obj.Size
        if s.X > 30 or s.Y > 30 or s.Z > 30 then return nil end
        return obj.CFrame, s
    end
    return nil
end

local function getItemCFSize(obj)
    local cf, size = getTargetCFSize(obj)
    if not cf or not size then return nil end
    if size.X > 10 or size.Y > 10 or size.Z > 10 then return nil end
    return cf, size
end

local function collectAllObjects()
    local list = {}
    for _, d in ipairs(Workspace:GetDescendants()) do
        table.insert(list, d)
    end
    return list
end

local function scanMonsters(list)
    if _G.__DoorsESP_Gen ~= GEN then return end
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myPos  = myRoot and myRoot.Position or nil

    local seen = {}
    for _, obj in ipairs(list) do
        local matched = false
        if obj:IsA("Model") then
            if isMonsterObject(obj) then matched = true end
        elseif obj:IsA("BasePart") then
            local parentModel = obj:FindFirstAncestorOfClass("Model")
            if not (parentModel and isMonsterObject(parentModel)) and isMonsterObject(obj) then
                matched = true
            end
        end

        if matched then
            local cf, size = getTargetCFSize(obj)
            if cf and size then
                seen[obj] = true
                local cnName = cnMonsterName(obj.Name)

                if myPos then
                    local dist = (cf.Position - myPos).Magnitude
                    if dist <= 50 then
                        if not alertedMonsters[obj] then
                            alertedMonsters[obj] = true
                            showMonsterAlert(cnName)
                        end
                    elseif dist > 55 then
                        alertedMonsters[obj] = nil
                    end
                end

                if not monsterTargets[obj] then
                    monsterTargets[obj] = {
                        obj   = obj,
                        name  = cnName,
                        hl    = makeHighlight(obj, COLOR_MONSTER, 0.38),
                        lbl   = makeLabel(COLOR_MONSTER),
                    }
                else
                    monsterTargets[obj].name = cnName
                end
            end
        end
    end

    for obj, data in pairs(monsterTargets) do
        if not seen[obj] or not obj.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            monsterTargets[obj] = nil
            alertedMonsters[obj] = nil
        end
    end
end

local function scanItems(list)
    if _G.__DoorsESP_Gen ~= GEN then return end
    local seen = {}
    for _, obj in ipairs(list) do
        local kind = getItemKind(obj)
        if kind then
            if obj:IsA("Model") then
                local cf, size = getItemCFSize(obj)
                if cf and size then
                    seen[obj] = true
                    if not itemTargets[obj] then
                        itemTargets[obj] = {
                            obj  = obj,
                            name = kind,
                            hl   = makeHighlight(obj, COLOR_ITEM, 0.35),
                            lbl  = makeLabel(COLOR_ITEM),
                        }
                    else
                        itemTargets[obj].name = kind
                    end
                end
            elseif obj:IsA("BasePart") then
                local parentModel = obj:FindFirstAncestorOfClass("Model")
                if not (parentModel and getItemKind(parentModel)) then
                    local cf, size = getItemCFSize(obj)
                    if cf and size then
                        seen[obj] = true
                        if not itemTargets[obj] then
                            itemTargets[obj] = {
                                obj  = obj,
                                name = kind,
                                hl   = makeHighlight(obj, COLOR_ITEM, 0.35),
                                lbl  = makeLabel(COLOR_ITEM),
                            }
                        else
                            itemTargets[obj].name = kind
                        end
                    end
                end
            end
        end
    end

    for obj, data in pairs(itemTargets) do
        if not seen[obj] or not obj.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            itemTargets[obj] = nil
        end
    end
end

local function scanCoins(list)
    if _G.__DoorsESP_Gen ~= GEN then return end
    local seen = {}
    for _, obj in ipairs(list) do
        if obj:IsA("Model") and isCoinName(obj.Name) then
            if not isItemInCharacter(obj) and not isInsideDoorOrCloset(obj) then
                local cf, size = getTargetCFSize(obj)
                if cf and size then
                    seen[obj] = true
                    if not coinTargets[obj] then
                        coinTargets[obj] = {
                            obj  = obj,
                            name = "金币",
                            hl   = makeHighlight(obj, COLOR_COIN, 0.3),
                            lbl  = makeLabel(COLOR_COIN),
                        }
                    end
                end
            end
        elseif obj:IsA("BasePart") and isCoinName(obj.Name) then
            local parentModel = obj:FindFirstAncestorOfClass("Model")
            if not (parentModel and isCoinName(parentModel.Name))
                and not isItemInCharacter(obj)
                and not isInsideDoorOrCloset(obj) then
                local cf, size = getTargetCFSize(obj)
                if cf and size then
                    seen[obj] = true
                    if not coinTargets[obj] then
                        coinTargets[obj] = {
                            obj  = obj,
                            name = "金币",
                            hl   = makeHighlight(obj, COLOR_COIN, 0.3),
                            lbl  = makeLabel(COLOR_COIN),
                        }
                    end
                end
            end
        end
    end

    for obj, data in pairs(coinTargets) do
        if not seen[obj] or not obj.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            coinTargets[obj] = nil
        end
    end
end

local function scanClosets(list)
    if _G.__DoorsESP_Gen ~= GEN then return end
    local seen = {}
    for _, obj in ipairs(list) do
        if obj:IsA("Model") and isClosetName(obj.Name) then
            local cf, size = getTargetCFSize(obj)
            if cf and size then
                seen[obj] = true
                if not closetTargets[obj] then
                    closetTargets[obj] = {
                        obj  = obj,
                        name = "柜子",
                        hl   = makeHighlight(obj, COLOR_CLOSET, 0.35),
                        lbl  = makeLabel(COLOR_CLOSET),
                    }
                end
            end
        elseif obj:IsA("BasePart") and isClosetName(obj.Name) then
            local parentModel = obj:FindFirstAncestorOfClass("Model")
            if not (parentModel and isClosetName(parentModel.Name)) then
                local cf, size = getTargetCFSize(obj)
                if cf and size then
                    seen[obj] = true
                    if not closetTargets[obj] then
                        closetTargets[obj] = {
                            obj  = obj,
                            name = "柜子",
                            hl   = makeHighlight(obj, COLOR_CLOSET, 0.35),
                            lbl  = makeLabel(COLOR_CLOSET),
                        }
                    end
                end
            end
        end
    end

    for obj, data in pairs(closetTargets) do
        if not seen[obj] or not obj.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            closetTargets[obj] = nil
        end
    end
end

local function scanPlayers()
    if _G.__DoorsESP_Gen ~= GEN then return end
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            seen[plr] = true
            if not playerTargets[plr] then
                playerTargets[plr] = {
                    obj  = plr.Character,
                    name = plr.Name,
                    hl   = makeHighlight(plr.Character, COLOR_PLAYER, 0.55),
                    lbl  = makeLabel(COLOR_PLAYER),
                }
            elseif playerTargets[plr].obj ~= plr.Character then
                removeHighlight(playerTargets[plr].hl)
                playerTargets[plr].obj = plr.Character
                playerTargets[plr].hl  = makeHighlight(plr.Character, COLOR_PLAYER, 0.55)
            end
        end
    end
    for plr, data in pairs(playerTargets) do
        if not seen[plr] or not plr.Parent then
            removeHighlight(data.hl)
            destroyLabel(data.lbl)
            playerTargets[plr] = nil
        end
    end
end

local function updateLabel(lbl, cf, size, text, myPos)
    local topWorld = cf.Position + Vector3.new(0, size.Y / 2 + 0.5, 0)
    local sp, onScreen = Camera:WorldToViewportPoint(topWorld)
    if onScreen and sp.Z > 0 then
        local dist = 0
        if myPos then dist = math.floor((myPos - cf.Position).Magnitude) end
        lbl.Position = UDim2.new(0, sp.X, 0, sp.Y)
        lbl.Text     = text .. " [" .. dist .. "m]"
        lbl.Visible  = true
    else
        lbl.Visible = false
    end
end

local function applyInstantInteract()
    if not instantEnabled then return end
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("ProximityPrompt") then
            if originalHoldDurations[obj] == nil then
                originalHoldDurations[obj] = obj.HoldDuration
            end
            if obj.HoldDuration ~= 0 then
                obj.HoldDuration = 0
            end
            if obj.RequiresLineOfSight then
                obj.RequiresLineOfSight = false
            end
        end
    end
end

local function restoreInstantInteract()
    for prompt, orig in pairs(originalHoldDurations) do
        if prompt and prompt.Parent then
            pcall(function() prompt.HoldDuration = orig end)
        end
    end
    table.clear(originalHoldDurations)
end

local Window = Library:CreateWindow({
    Title = "Doors",
    Footer = "作者：无解",
    ToggleKeybind = Enum.KeyCode.RightControl,
    Center = true,
    AutoShow = true,
})

local Tabs = {
    Visual = Window:AddTab("视觉"),
    Main   = Window:AddTab("主要"),
}

local VisualGroup = Tabs.Visual:AddLeftGroupbox("透视")
local MainGroup   = Tabs.Main:AddLeftGroupbox("功能")

VisualGroup:AddToggle("DoorESP", {
    Text = "门透视",
    Default = false,
    Callback = function(state)
        doorEnabled = state
        if not state then
            for _, data in pairs(doorTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            doorTargets = {}
        end
    end
})

VisualGroup:AddToggle("ItemESP", {
    Text = "物品透视",
    Default = false,
    Callback = function(state)
        itemEnabled = state
        if not state then
            for _, data in pairs(itemTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            itemTargets = {}
        end
    end
})

VisualGroup:AddToggle("CoinESP", {
    Text = "金币透视",
    Default = false,
    Callback = function(state)
        coinEnabled = state
        if not state then
            for _, data in pairs(coinTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            coinTargets = {}
        end
    end
})

VisualGroup:AddToggle("ClosetESP", {
    Text = "柜子透视",
    Default = false,
    Callback = function(state)
        closetEnabled = state
        if not state then
            for _, data in pairs(closetTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            closetTargets = {}
        end
    end
})

VisualGroup:AddToggle("MonsterESP", {
    Text = "怪物透视",
    Default = false,
    Callback = function(state)
        monsterEnabled = state
        if not state then
            for _, data in pairs(monsterTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            monsterTargets = {}
            alertedMonsters = {}
        end
    end
})

VisualGroup:AddToggle("PlayerESP", {
    Text = "玩家透视",
    Default = false,
    Callback = function(state)
        playerEnabled = state
        if not state then
            for _, data in pairs(playerTargets) do
                removeHighlight(data.hl)
                destroyLabel(data.lbl)
            end
            playerTargets = {}
        end
    end
})

MainGroup:AddSlider("SpeedSlider", {
    Text = "速度调节",
    Default = 16,
    Min = 16,
    Max = 100,
    Rounding = 0,
    Callback = function(value)
        targetSpeed = value
        if speedEnabled then enforceESB() end
    end
})

MainGroup:AddToggle("SpeedToggle", {
    Text = "开启速度调节",
    Default = false,
    Callback = function(state)
        speedEnabled = state
        if state then
            enforceESB()
        else
            local hum = getCurrentHumanoid()
            if hum then
                esbGuard = true
                pcall(function() hum.WalkSpeed = 16 end)
                esbGuard = false
            end
        end
    end
})

MainGroup:AddToggle("InstantInteract", {
    Text = "秒互动",
    Default = false,
    Callback = function(state)
        instantEnabled = state
        if state then
            applyInstantInteract()
        else
            restoreInstantInteract()
        end
    end
})

task.spawn(function()
    while _G.__DoorsESP_Gen == GEN do
        task.wait(1)
        local needScan = doorEnabled or playerEnabled or coinEnabled or closetEnabled or monsterEnabled or itemEnabled
        if needScan then
            local list = collectAllObjects()
            if doorEnabled then scanDoors() end
            if playerEnabled then scanPlayers() end
            if coinEnabled then scanCoins(list) end
            if closetEnabled then scanClosets(list) end
            if monsterEnabled then scanMonsters(list) end
            if itemEnabled then scanItems(list) end
        end
        if instantEnabled then applyInstantInteract() end
    end
end)

RunService.RenderStepped:Connect(function()
    if _G.__DoorsESP_Gen ~= GEN then return end
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myPos  = myRoot and myRoot.Position or nil

    if doorEnabled then
        for _, data in pairs(doorTargets) do
            local part = data.obj
            if part and part.Parent then
                local prefix = "门" .. tostring(data.num)
                local text = data.locked and (prefix .. " [已锁定]") or prefix
                updateLabel(data.lbl, part.CFrame, part.Size, text, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end

    if itemEnabled then
        for _, data in pairs(itemTargets) do
            local cf, size = getItemCFSize(data.obj)
            if cf and size then
                updateLabel(data.lbl, cf, size, data.name, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end

    if coinEnabled then
        for _, data in pairs(coinTargets) do
            local cf, size = getTargetCFSize(data.obj)
            if cf and size then
                updateLabel(data.lbl, cf, size, data.name, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end

    if closetEnabled then
        for _, data in pairs(closetTargets) do
            local cf, size = getTargetCFSize(data.obj)
            if cf and size then
                updateLabel(data.lbl, cf, size, data.name, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end

    if monsterEnabled then
        for _, data in pairs(monsterTargets) do
            local cf, size = getTargetCFSize(data.obj)
            if cf and size then
                updateLabel(data.lbl, cf, size, data.name, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end

    if playerEnabled then
        for _, data in pairs(playerTargets) do
            local cf, size = getTargetCFSize(data.obj)
            if cf and size then
                updateLabel(data.lbl, cf, size, data.name, myPos)
            else
                data.lbl.Visible = false
            end
        end
    end
end)
