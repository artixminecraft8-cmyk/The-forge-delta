-- THE FORGE | DELTA MOBILE BASE
-- Version: 0.1
-- Verified against the supplied gameplay guide for visible UI/progression only.
-- Game-specific mining, combat, shop and raid remotes are not assumed.

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local State = {
    AutoMine = false,
    AutoCombat = false,
    AutoDodge = false,
    FlyStrafe = false,
    MineRadius = 55,
    FlySpeed = 34,
    StrafeRadius = 13,
    StrafeHeight = 17,
}

local connections = {}
local function disconnect(name)
    if connections[name] then connections[name]:Disconnect(); connections[name] = nil end
end

local function character()
    return player.Character
end
local function rootPart()
    local c = character()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function humanoid()
    local c = character()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function equippedTool()
    local c = character()
    if not c then return nil end
    for _, item in ipairs(c:GetChildren()) do
        if item:IsA("Tool") then return item end
    end
    return nil
end

local function equipPickaxe()
    local c, h = character(), humanoid()
    if not c or not h then return nil end
    local tool = equippedTool()
    if tool then return tool end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return nil end
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and string.find(string.lower(item.Name), "pick") then
            h:EquipTool(item)
            return item
        end
    end
    -- Fallback: equip the first tool if its name does not contain "pick".
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") then h:EquipTool(item); return item end
    end
    return nil
end

local function findNearestOre()
    local root = rootPart()
    if not root then return nil end
    local best, bestDistance = nil, State.MineRadius
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj:IsDescendantOf(Workspace) then
            local n = string.lower(obj.Name)
            local looksLikeOre = string.find(n, "ore") or string.find(n, "rock") or string.find(n, "node") or string.find(n, "crystal")
            if looksLikeOre and not obj:IsDescendantOf(character()) then
                local d = (obj.Position - root.Position).Magnitude
                if d < bestDistance then best, bestDistance = obj, d end
            end
        end
    end
    return best
end

local function findNearestEnemy()
    local root = rootPart()
    if not root then return nil end
    local best, bestDistance = nil, 32
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= character() then
            local h = obj:FindFirstChildOfClass("Humanoid")
            local r = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
            if h and r and h.Health > 0 then
                local d = (r.Position - root.Position).Magnitude
                if d < bestDistance then best, bestDistance = obj, d end
            end
        end
    end
    return best
end

-- UI
local old = player:WaitForChild("PlayerGui"):FindFirstChild("ForgeDeltaUI")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "ForgeDeltaUI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(285, 365)
main.Position = UDim2.new(0, 22, 0.32, 0)
main.BackgroundColor3 = Color3.fromRGB(23, 24, 30)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(180, 137, 72)
stroke.Thickness = 1.4

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -44, 0, 38)
header.Position = UDim2.fromOffset(12, 0)
header.BackgroundTransparency = 1
header.Text = "THE FORGE  |  DELTA"
header.TextColor3 = Color3.fromRGB(245, 218, 164)
header.Font = Enum.Font.GothamBold
header.TextSize = 15
header.TextXAlignment = Enum.TextXAlignment.Left
header.Parent = main

local close = Instance.new("TextButton")
close.Size = UDim2.fromOffset(30, 28)
close.Position = UDim2.new(1, -36, 0, 5)
close.Text = "×"
close.TextSize = 22
close.Font = Enum.Font.GothamBold
close.TextColor3 = Color3.new(1,1,1)
close.BackgroundColor3 = Color3.fromRGB(90, 42, 42)
close.Parent = main
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

local body = Instance.new("Frame")
body.Position = UDim2.fromOffset(10, 44)
body.Size = UDim2.new(1, -20, 1, -54)
body.BackgroundTransparency = 1
body.Parent = main
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = body

local function makeButton(label, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = Color3.fromRGB(43, 45, 54)
    b.TextColor3 = Color3.fromRGB(238, 238, 242)
    b.Font = Enum.Font.GothamSemibold
    b.TextSize = 13
    b.Text = label
    b.AutoButtonColor = true
    b.Parent = body
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local function makeToggle(label, key)
    local b = makeButton("", nil)
    local function refresh()
        b.Text = label .. (State[key] and "   [ ON ]" or "   [ OFF ]")
        b.BackgroundColor3 = State[key] and Color3.fromRGB(65, 91, 66) or Color3.fromRGB(43, 45, 54)
    end
    b.MouseButton1Click:Connect(function() State[key] = not State[key]; refresh() end)
    refresh()
end

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, 0, 0, 22)
speedLabel.BackgroundTransparency = 1
speedLabel.TextColor3 = Color3.fromRGB(235, 215, 177)
speedLabel.Font = Enum.Font.GothamSemibold
speedLabel.TextSize = 12
speedLabel.Text = "FLIGHT / STRAFE SPEED: " .. State.FlySpeed
speedLabel.Parent = body

local slider = Instance.new("Frame")
slider.Size = UDim2.new(1, 0, 0, 24)
slider.BackgroundColor3 = Color3.fromRGB(49, 50, 59)
slider.Parent = body
Instance.new("UICorner", slider).CornerRadius = UDim.new(1, 0)
local fill = Instance.new("Frame")
fill.Size = UDim2.new((State.FlySpeed - 8) / 72, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(194, 148, 75)
fill.Parent = slider
Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
local dragging = false
local function setSpeed(x)
    local width = math.max(1, slider.AbsoluteSize.X)
    local alpha = math.clamp((x - slider.AbsolutePosition.X) / width, 0, 1)
    State.FlySpeed = math.floor(8 + alpha * 72)
    fill.Size = UDim2.new(alpha, 0, 1, 0)
    speedLabel.Text = "FLIGHT / STRAFE SPEED: " .. State.FlySpeed
end
slider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true; setSpeed(input.Position.X)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setSpeed(input.Position.X) end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

makeToggle("AUTO MINE (nearest named ore/node)", "AutoMine")
makeToggle("AUTO COMBAT (nearest humanoid target)", "AutoCombat")
makeToggle("AUTO DODGE (short lateral bursts)", "AutoDodge")
makeToggle("FLY STRAFE WHILE MINING", "FlyStrafe")

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 36)
status.BackgroundTransparency = 1
status.TextWrapped = true
status.TextColor3 = Color3.fromRGB(175, 177, 187)
status.Font = Enum.Font.Gotham
status.TextSize = 10
status.Text = "Waiting. Game-specific raid/shop interactions are not mapped yet."
status.Parent = body

-- Drag window by its title area (touch and mouse).
local draggingWindow, dragStart, startPos
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingWindow = true; dragStart = input.Position; startPos = main.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if draggingWindow and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then draggingWindow = false end
end)

-- Generic local tool activation. The server may require a game-specific interaction.
local mineClock, combatClock, dodgeClock = 0, 0, 0
connections.loop = RunService.Heartbeat:Connect(function(dt)
    if not gui.Parent then disconnect("loop"); return end
    mineClock += dt; combatClock += dt; dodgeClock += dt

    if State.AutoMine and mineClock >= 0.35 then
        mineClock = 0
        local ore = findNearestOre()
        local root = rootPart()
        if ore and root then
            local tool = equipPickaxe()
            if tool then pcall(function() tool:Activate() end) end
            status.Text = "Ore candidate: " .. ore.Name .. " | distance " .. math.floor((ore.Position-root.Position).Magnitude)
            if State.FlyStrafe then
                local angle = os.clock() * (State.FlySpeed / 18)
                local offset = Vector3.new(math.cos(angle)*State.StrafeRadius, State.StrafeHeight, math.sin(angle)*State.StrafeRadius)
                local target = ore.Position + offset
                root.AssemblyLinearVelocity = (target - root.Position) * math.clamp(State.FlySpeed / 10, 1, 5)
            end
        else
            status.Text = "No nearby part named ore, rock, node or crystal."
        end
    end

    if State.AutoCombat and combatClock >= 0.4 then
        combatClock = 0
        local enemy = findNearestEnemy()
        local tool = equippedTool()
        if enemy and tool then
            pcall(function() tool:Activate() end)
            status.Text = "Combat target: " .. enemy.Name .. " (generic tool activation)"
        end
    end

    if State.AutoDodge and dodgeClock >= 1.1 then
        dodgeClock = 0
        local root = rootPart()
        if root then
            local side = (math.random(0,1) == 0) and -1 or 1
            local right = root.CFrame.RightVector * side
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + right * 24
        end
    end
end)

player.CharacterAdded:Connect(function()
    task.wait(1)
    -- Heartbeat loop uses fresh character references after respawn.
end)

print("[The Forge Delta Base] Loaded. Generic tool activation only; game-specific remotes remain unmapped.")
