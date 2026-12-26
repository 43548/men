-- Doors 透视脚本
-- 作者：无解

-- 基础服务定义
local Players           = game:GetService("Players")
local Workspace         = game:GetService("Workspace")
local Lighting          = game:GetService("Lighting")
local RunService        = game:GetService("RunService")
local TeleportService   = game:GetService("TeleportService")
local HttpService       = game:GetService("HttpService")
local UserInputService  = game:GetService("UserInputService")
local StarterGui        = game:GetService("StarterGui")
local SoundService      = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Window

-- ===== WindUI 加载 =====
local UI_Library_URL = "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
local Library
do
    local ok, src = pcall(function() return game:HttpGet(UI_Library_URL) end)
    if not ok or type(src) ~= "string" or src == "" then
        warn("[Doors] WindUI 下载失败")
        return
    end
    local ok2, res = pcall(function() return loadstring(src)() end)
    if not ok2 or not res then
        warn("[Doors] WindUI 加载失败: " .. tostring(res))
        return
    end
    Library = res
end

-- ===== 创建窗口 =====
Window = Library:CreateWindow({
    ["Folder"] = "Doors",
    ["Title"] = "Doors",
    ["Author"] = "作者：无解",
    ["Icon"] = "rbxassetid://7734068321",
    HideSearchBar = false,
    User = {
        Enabled = true,
        Anonymous = false,
        Callback = function()
            local player = game.Players.LocalPlayer
            print("用户名: " .. player.Name)
            print("显示名: " .. player.DisplayName)
            print("用户ID: " .. player.UserId)
        end
    }
})

-- ===== 唯一页签 =====
local Tab = Window:Tab({ ["Locked"] = false, ["Title"] = " 功能" })

-- ===== ScreenGui 容器 =====
local oldGui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("DoorsESP_GUI")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name           = "DoorsESP_GUI"
screenGui.ResetOnSpawn   = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder   = 999
screenGui.Parent         = LocalPlayer:WaitForChild("PlayerGui")

-- ===== 颜色 =====
local COLOR_DOOR    = Color3.fromRGB(0, 170, 255)
local COLOR_MONSTER = Color3.fromRGB(255, 50, 50)
local COLOR_PLAYER  = Color3.fromRGB(0, 255, 255)

-- ===== 状态 =====
local doorEnabled    = false
local monsterEnabled = false
local playerEnabled  = false

local doorTargets    = {}
local monsterTargets = {}
local playerTargets  = {}

-- ===== UI 创建/销毁 =====
local function createUI(color)
    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel        = 0
    box.Visible                = false
    box.ZIndex                 = 5
    box.Parent                 = screenGui

    local stroke = Instance.new("UIStroke")
    stroke.Color            = color
    stroke.Thickness        = 1.5
    stroke.ApplyStrokeMode  = Enum.ApplyStrokeMode.Border
    stroke.Parent           = box

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font                   = Enum.Font.GothamBold
    nameLbl.TextSize               = 14
    nameLbl.TextColor3             = color
    nameLbl.TextStrokeTransparency = 0
    nameLbl.TextStrokeColor3       = Color3.fromRGB(0, 0, 0)
    nameLbl.Size                   = UDim2.new(0, 160, 0, 18)
    nameLbl.AnchorPoint            = Vector2.new(0.5, 1)
    nameLbl.Text                   = ""
    nameLbl.Visible                = false
    nameLbl.ZIndex                 = 6
    nameLbl.Parent                 = screenGui

    local distLbl = Instance.new("TextLabel")
    distLbl.BackgroundTransparency = 1
    distLbl.Font                   = Enum.Font.GothamBold
    distLbl.TextSize               = 13
    distLbl.TextColor3             = color
    distLbl.TextStrokeTransparency = 0
    distLbl.TextStrokeColor3       = Color3.fromRGB(0, 0, 0)
    distLbl.Size                   = UDim2.new(0, 100, 0, 16)
    distLbl.AnchorPoint            = Vector2.new(0.5, 0)
    distLbl.Text                   = ""
    distLbl.Visible                = false
    distLbl.ZIndex                 = 6
    distLbl.Parent                 = screenGui

    local tracer = Instance.new("Frame")
    tracer.BackgroundColor3 = color
    tracer.BorderSizePixel  = 0
    tracer.AnchorPoint      = Vector2.new(0, 0.5)
    tracer.Size             = UDim2.new(0, 0, 0, 1.5)
    tracer.Visible          = false
    tracer.ZIndex           = 4
    tracer.Parent           = screenGui

    return { box = box, stroke = stroke, nameLbl = nameLbl, distLbl = distLbl, tracer = tracer }
end

local function destroyUI(ui)
    if not ui then return end
    pcall(function() ui.box:Destroy() end)
    pcall(function() ui.nameLbl:Destroy() end)
    pcall(function() ui.distLbl:Destroy() end)
    pcall(function() ui.tracer:Destroy() end)
end

local function hideUI(ui)
    ui.box.Visible     = false
    ui.nameLbl.Visible = false
    ui.distLbl.Visible = false
    ui.tracer.Visible  = false
end

-- ===== 几何工具 =====
local function getBoxCFrameSize(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("Model") then
        local ok, cf, size = pcall(function() return obj:GetBoundingBox() end)
        if ok and cf and size then return cf, size end
        return nil
    elseif obj:IsA("BasePart") then
        return obj.CFrame, obj.Size
    end
    return nil
end

local function projectCF(cf, size)
    local corners = {
        cf * Vector3.new(-size.X/2, -size.Y/2, -size.Z/2),
        cf * Vector3.new( size.X/2, -size.Y/2, -size.Z/2),
        cf * Vector3.new(-size.X/2,  size.Y/2, -size.Z/2),
        cf * Vector3.new( size.X/2,  size.Y/2, -size.Z/2),
        cf * Vector3.new(-size.X/2, -size.Y/2,  size.Z/2),
        cf * Vector3.new( size.X/2, -size.Y/2,  size.Z/2),
        cf * Vector3.new(-size.X/2,  size.Y/2,  size.Z/2),
        cf * Vector3.new( size.X/2,  size.Y/2,  size.Z/2),
    }
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    for _, c in ipairs(corners) do
        local sp = Camera:WorldToViewportPoint(c)
        if sp.Z <= 0 then return nil end
        if sp.X < minX then minX = sp.X end
        if sp.Y < minY then minY = sp.Y end
        if sp.X > maxX then maxX = sp.X end
        if sp.Y > maxY then maxY = sp.Y end
    end
    return minX, minY, maxX, maxY
end

-- ===== 房间号提取 =====
local function getRoomNumber(room, door)
    for _, attr in ipairs({ "RoomNumber", "Room", "Number", "Id", "DoorNumber", "Index" }) do
        local ok, val = pcall(function() return room:GetAttribute(attr) end)
        if ok and type(val) == "number" then
            return math.floor(val)
        end
    end
    for _, d in ipairs(room:GetDescendants()) do
        if d:IsA("ValueBase") then
            local lower = d.Name:lower()
            if lower:find("number") or lower:find("room") or lower:find("door") or lower:find("id") then
                local v = d.Value
                if type(v) == "number" then return math.floor(v) end
                if type(v) == "string" and tonumber(v) then return math.floor(tonumber(v)) end
            end
        end
    end
    local n = tonumber(string.match(room.Name, "(%d+)"))
    if n then return n end
    if door then
        local dn = tonumber(string.match(door.Name, "(%d+)"))
        if dn then return dn end
    end
    return nil
end

-- ===== 找门对象 =====
local function findDoorObject(room)
    local doorFrameModel, doorFramePart, doorModel, doorPart
    for _, d in ipairs(room:GetDescendants()) do
        if d:IsA("Model") then
            if d.Name == "DoorFrame" and not doorFrameModel then doorFrameModel = d end
            if d.Name == "Door" and not doorModel then doorModel = d end
        elseif d:IsA("BasePart") then
            if d.Name == "DoorFrame" and not doorFramePart then doorFramePart = d end
            if d.Name == "Door" and not doorPart then doorPart = d end
        end
    end
    return doorFrameModel or doorFramePart or doorModel or doorPart
end

-- ===== 扫描门 =====
local function scanDoors()
    local seen = {}
    local rooms = Workspace:FindFirstChild("CurrentRooms")
    if rooms then
        for _, room in ipairs(rooms:GetChildren()) do
            if room:IsA("Model") or room:IsA("Folder") then
                local doorObj = findDoorObject(room)
                if doorObj and doorObj:IsDescendantOf(Workspace) then
                    seen[doorObj] = true
                    local num = getRoomNumber(room, doorObj)
                    if not doorTargets[doorObj] then
                        doorTargets[doorObj] = {
                            obj = doorObj,
                            num = num,
                            ui  = createUI(COLOR_DOOR)
                        }
                    else
                        doorTargets[doorObj].num = num
                    end
                end
            end
        end
    end

    for obj, data in pairs(doorTargets) do
        if not seen[obj] or not obj.Parent then
            destroyUI(data.ui)
            doorTargets[obj] = nil
        end
    end
end

-- ===== 扫描怪物 =====
local MONSTER_NAMES = {
    "Rush", "Ambush", "Figure", "Seek", "Halt", "Jack",
    "Screech", "Hide", "Glitch", "Timmy", "Bobbie", "Dupe",
    "Eyes", "Window", "Snare", "Backdoor"
}

local function isMonsterName(name)
    for _, n in ipairs(MONSTER_NAMES) do
        if name == n then return true end
    end
    return false
end

local function scanMonsters()
    local seen = {}
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Model") and isMonsterName(obj.Name) then
            local cf, size = getBoxCFrameSize(obj)
            if cf and size and size.Magnitude > 0 then
                seen[obj] = true
                if not monsterTargets[obj] then
                    monsterTargets[obj] = {
                        obj  = obj,
                        name = obj.Name,
                        ui   = createUI(COLOR_MONSTER)
                    }
                end
            end
        end
    end
    for obj, data in pairs(monsterTargets) do
        if not seen[obj] or not obj.Parent then
            destroyUI(data.ui)
            monsterTargets[obj] = nil
        end
    end
end

-- ===== 扫描玩家 =====
local function scanPlayers()
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            seen[plr] = true
            if not playerTargets[plr] then
                playerTargets[plr] = {
                    obj  = plr.Character,
                    name = plr.Name,
                    ui   = createUI(COLOR_PLAYER)
                }
            else
                playerTargets[plr].obj = plr.Character
                playerTargets[plr].name = plr.Name
            end
        end
    end
    for plr, data in pairs(playerTargets) do
        if not seen[plr] or not plr.Parent then
            destroyUI(data.ui)
            playerTargets[plr] = nil
        end
    end
end

-- ===== 渲染单个目标 =====
local function updateTargetUI(ui, obj, label, myPos)
    local cf, size = getBoxCFrameSize(obj)
    if not cf or not size then hideUI(ui); return end

    local minX, minY, maxX, maxY = projectCF(cf, size)
    if not minX then hideUI(ui); return end

    local vp = Camera.ViewportSize
    if maxX < 0 or minX > vp.X or maxY < 0 or minY > vp.Y then hideUI(ui); return end

    local w, h = maxX - minX, maxY - minY
    if w < 2 or h < 2 then hideUI(ui); return end

    ui.box.Position = UDim2.new(0, minX, 0, minY)
    ui.box.Size     = UDim2.new(0, w, 0, h)
    ui.box.Visible  = true

    local centerX = minX + w / 2

    ui.nameLbl.Position = UDim2.new(0, centerX, 0, minY - 2)
    ui.nameLbl.Text     = label
    ui.nameLbl.Visible  = true

    local dist = 0
    if myPos then
        dist = math.floor((myPos - cf.Position).Magnitude)
    end
    ui.distLbl.Position = UDim2.new(0, centerX, 0, maxY + 2)
    ui.distLbl.Text     = "[" .. dist .. "]"
    ui.distLbl.Visible  = true

    -- 天线：屏幕底部中心 -> 目标框中心
    local origin = Vector2.new(vp.X / 2, vp.Y)
    local target = Vector2.new(centerX, minY + h / 2)
    local dx = target.X - origin.X
    local dy = target.Y - origin.Y
    local len = math.sqrt(dx * dx + dy * dy)
    local ang = math.deg(math.atan2(dy, dx))
    ui.tracer.Position = UDim2.new(0, origin.X, 0, origin.Y)
    ui.tracer.Size     = UDim2.new(0, len, 0, 1.5)
    ui.tracer.Rotation = ang
    ui.tracer.Visible  = true
end

-- ===== 三个开关 =====
Tab:Toggle({
    Title = "门透视",
    Value = false,
    Callback = function(state)
        doorEnabled = state
        if not state then
            for _, data in pairs(doorTargets) do destroyUI(data.ui) end
            doorTargets = {}
        end
    end
})

Tab:Toggle({
    Title = "怪物透视",
    Value = false,
    Callback = function(state)
        monsterEnabled = state
        if not state then
            for _, data in pairs(monsterTargets) do destroyUI(data.ui) end
            monsterTargets = {}
        end
    end
})

Tab:Toggle({
    Title = "玩家透视",
    Value = false,
    Callback = function(state)
        playerEnabled = state
        if not state then
            for _, data in pairs(playerTargets) do destroyUI(data.ui) end
            playerTargets = {}
        end
    end
})

-- ===== 扫描循环 =====
task.spawn(function()
    while true do
        task.wait(0.3)
        if doorEnabled then scanDoors() end
        if monsterEnabled then scanMonsters() end
        if playerEnabled then scanPlayers() end
    end
end)

-- ===== 渲染循环 =====
RunService.RenderStepped:Connect(function()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myPos = myRoot and myRoot.Position or nil

    if doorEnabled then
        for _, data in pairs(doorTargets) do
            local label = data.num and ("门 " .. data.num) or "门"
            updateTargetUI(data.ui, data.obj, label, myPos)
        end
    end

    if monsterEnabled then
        for _, data in pairs(monsterTargets) do
            updateTargetUI(data.ui, data.obj, data.name, myPos)
        end
    end

    if playerEnabled then
        for _, data in pairs(playerTargets) do
            updateTargetUI(data.ui, data.obj, data.name, myPos)
        end
    end
end)
