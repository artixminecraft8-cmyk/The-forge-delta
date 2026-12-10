-- ARTIX HUB | THE FORGE | Delta-compatible Luau
-- v0.4 | ARTIX HUB stability repair: rock model scanning + continuous smooth movement
-- NOTE: generic tool:Activate() is not a confirmed game mining interaction.

if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("ArtixHub")
if old then old:Destroy() end
local State = {AutoMine=false, FlyStrafe=false, AutoCombat=false, AutoDodge=false,
    Speed=28, Radius=12, Height=10, Selected="Nearest", Smoothness=5, MaxRange=350}
local running = true
local targetList, selectedIndex = {}, 1
local function char() return player.Character end
local function root() local c=char(); return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c=char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function pickaxeTool()
    local c=char()
    if c then
        for _,v in ipairs(c:GetChildren()) do
            if v:IsA("Tool") and v.Name:lower():find("pick") then return v end
        end
    end
    local bp=player:FindFirstChildOfClass("Backpack")
    if bp then
        for _,v in ipairs(bp:GetChildren()) do
            if v:IsA("Tool") and v.Name:lower():find("pick") then
                local h=hum(); if h then pcall(function() h:EquipTool(v) end) end
                return v
            end
        end
    end
    return nil
end
local function equippedTool()
    local c=char()
    if c then for _,v in ipairs(c:GetChildren()) do if v:IsA("Tool") then return v end end end
    return nil
end
local function isRockName(name)
    name=(name or ""):lower()
    return name:find("ore",1,true) or name:find("rock",1,true) or name:find("node",1,true)
        or name:find("crystal",1,true) or name:find("stone",1,true) or name:find("boulder",1,true)
        or name:find("pebble",1,true) or name:find("vein",1,true)
end
local function getRockPart(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart",true)
    end
    return nil
end
local function scanRocks()
    local found, seen = {}, {}
    local character=char()
    for _,obj in ipairs(Workspace:GetDescendants()) do
        if (obj:IsA("Model") or obj:IsA("BasePart")) and isRockName(obj.Name)
            and not (character and obj:IsDescendantOf(character)) then
            local part=getRockPart(obj)
            if part then
                local key=obj:IsA("Model") and obj or part
                if not seen[key] then seen[key]=true; table.insert(found,{Object=key,Part=part,Name=key.Name}) end
            end
        end
    end
    table.sort(found,function(a,b) return a.Name:lower()<b.Name:lower() end)
    targetList=found
    return found
end
local function chooseTarget()
    local r=root(); if not r then return nil end
    local best,dist=nil,State.MaxRange
    for _,entry in ipairs(targetList) do
        local part=entry.Part
        if part and part.Parent and (State.Selected=="Nearest" or State.Selected=="All rocks" or entry.Name==State.Selected) then
            local d=(part.Position-r.Position).Magnitude
            if d<dist then best,dist=entry,d end
        end
    end
    return best,dist
end

-- ARTIX HUB interface root + local key gate
local gui=Instance.new("ScreenGui"); gui.Name="ArtixHub"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=playerGui
local function corner(obj, radius)
    local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,radius or 10); c.Parent=obj; return c
end
local function gradient(obj, c1, c2, rotation)
    local g=Instance.new("UIGradient"); g.Color=ColorSequence.new(c1,c2); g.Rotation=rotation or 0; g.Parent=obj; return g
end
local keyFrame=Instance.new("Frame",gui); keyFrame.Name="KeyGate"; keyFrame.AnchorPoint=Vector2.new(.5,.5); keyFrame.Position=UDim2.fromScale(.5,.5); keyFrame.Size=UDim2.fromOffset(310,220); keyFrame.BackgroundColor3=Color3.fromRGB(12,16,25); keyFrame.BorderSizePixel=0; corner(keyFrame,16); Instance.new("UIStroke",keyFrame).Color=Color3.fromRGB(0,220,190); gradient(keyFrame,Color3.fromRGB(20,30,43),Color3.fromRGB(10,13,21),45)
local keyTitle=Instance.new("TextLabel",keyFrame); keyTitle.BackgroundTransparency=1; keyTitle.Position=UDim2.fromOffset(18,15); keyTitle.Size=UDim2.new(1,-36,0,30); keyTitle.Font=Enum.Font.GothamBlack; keyTitle.Text="ARTIX HUB"; keyTitle.TextSize=22; keyTitle.TextXAlignment=Enum.TextXAlignment.Left; keyTitle.TextColor3=Color3.fromRGB(240,250,255)
local keySub=Instance.new("TextLabel",keyFrame); keySub.BackgroundTransparency=1; keySub.Position=UDim2.fromOffset(19,47); keySub.Size=UDim2.new(1,-38,0,22); keySub.Font=Enum.Font.Gotham; keySub.Text="ACCESS VERIFICATION  /  THE FORGE"; keySub.TextSize=9; keySub.TextXAlignment=Enum.TextXAlignment.Left; keySub.TextColor3=Color3.fromRGB(0,220,190)
local keyBox=Instance.new("TextBox",keyFrame); keyBox.Position=UDim2.fromOffset(18,85); keyBox.Size=UDim2.new(1,-36,0,42); keyBox.BackgroundColor3=Color3.fromRGB(25,34,47); keyBox.TextColor3=Color3.fromRGB(240,248,255); keyBox.PlaceholderColor3=Color3.fromRGB(130,150,165); keyBox.PlaceholderText="Enter access key"; keyBox.Text=""; keyBox.ClearTextOnFocus=false; keyBox.Font=Enum.Font.Gotham; keyBox.TextSize=14; keyBox.TextXAlignment=Enum.TextXAlignment.Left; corner(keyBox,9); local keyPad=Instance.new("UIPadding",keyBox); keyPad.PaddingLeft=UDim.new(0,12); Instance.new("UIStroke",keyBox).Color=Color3.fromRGB(48,70,82)
local keyButton=Instance.new("TextButton",keyFrame); keyButton.Position=UDim2.fromOffset(18,140); keyButton.Size=UDim2.new(1,-36,0,38); keyButton.BackgroundColor3=Color3.fromRGB(0,145,130); keyButton.Text="UNLOCK ARTIX HUB"; keyButton.TextColor3=Color3.new(1,1,1); keyButton.Font=Enum.Font.GothamBold; keyButton.TextSize=12; corner(keyButton,9); gradient(keyButton,Color3.fromRGB(0,190,165),Color3.fromRGB(0,105,115),0)
local keyStatus=Instance.new("TextLabel",keyFrame); keyStatus.BackgroundTransparency=1; keyStatus.Position=UDim2.fromOffset(18,184); keyStatus.Size=UDim2.new(1,-36,0,20); keyStatus.Font=Enum.Font.Gotham; keyStatus.Text="A valid key is required to continue."; keyStatus.TextSize=10; keyStatus.TextColor3=Color3.fromRGB(145,165,180)
local unlocked=false
local function verifyKey()
    if string.lower((keyBox.Text or ""):gsub("%s+", ""))=="iseeyou" then
        unlocked=true; keyStatus.Text="ACCESS GRANTED"; keyStatus.TextColor3=Color3.fromRGB(80,240,190)
        TweenService:Create(keyFrame,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Size=UDim2.fromOffset(280,190),BackgroundTransparency=1}):Play(); task.wait(.23); keyFrame:Destroy()
    else
        keyStatus.Text="INVALID KEY  —  TRY AGAIN"; keyStatus.TextColor3=Color3.fromRGB(255,105,115); keyBox.Text=""
    end
end
keyButton.MouseButton1Click:Connect(verifyKey); keyBox.FocusLost:Connect(function(enter) if enter then verifyKey() end end)
repeat task.wait(.1) until unlocked or not gui.Parent
if not unlocked then return end

-- Loading overlay
local load=Instance.new("Frame",gui); load.Size=UDim2.fromOffset(260,105); load.Position=UDim2.new(.5,-130,.5,-52)
load.BackgroundColor3=Color3.fromRGB(15,18,27); load.BorderSizePixel=0; Instance.new("UICorner",load).CornerRadius=UDim.new(0,12)
local ls=Instance.new("UIStroke",load); ls.Color=Color3.fromRGB(0,210,190); ls.Thickness=1.5
local lt=Instance.new("TextLabel",load); lt.BackgroundTransparency=1; lt.Position=UDim2.fromOffset(14,10); lt.Size=UDim2.new(1,-28,0,28)
lt.Font=Enum.Font.GothamBold; lt.TextSize=18; lt.Text="ARTIX HUB"; lt.TextColor3=Color3.fromRGB(235,245,255)
local sub=Instance.new("TextLabel",load); sub.BackgroundTransparency=1; sub.Position=UDim2.fromOffset(14,40); sub.Size=UDim2.new(1,-28,0,18)
sub.Font=Enum.Font.Gotham; sub.TextSize=11; sub.Text="Initializing modules..."; sub.TextColor3=Color3.fromRGB(150,170,185)
local track=Instance.new("Frame",load); track.Position=UDim2.fromOffset(14,72); track.Size=UDim2.new(1,-28,0,7); track.BackgroundColor3=Color3.fromRGB(38,45,58); track.BorderSizePixel=0; Instance.new("UICorner",track).CornerRadius=UDim.new(1,0)
local bar=Instance.new("Frame",track); bar.Size=UDim2.new(0,0,1,0); bar.BackgroundColor3=Color3.fromRGB(0,220,190); bar.BorderSizePixel=0; Instance.new("UICorner",bar).CornerRadius=UDim.new(1,0)
TweenService:Create(bar,TweenInfo.new(1.15,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=UDim2.new(1,0,1,0)}):Play()
task.wait(1.2); load:Destroy()

-- Speed-X-inspired dark compact layout; original Artix Hub styling.
local main=Instance.new("Frame",gui); main.Name="Main"; main.Size=UDim2.fromOffset(300,390); main.Position=UDim2.new(0,18,.28,0)
main.BackgroundColor3=Color3.fromRGB(12,16,25); main.BorderSizePixel=0; corner(main,15); gradient(main,Color3.fromRGB(22,31,45),Color3.fromRGB(10,13,21),90)
local outline=Instance.new("UIStroke",main); outline.Color=Color3.fromRGB(0,205,185); outline.Thickness=1.5; outline.Transparency=.12
local top=Instance.new("Frame",main); top.Size=UDim2.new(1,0,0,43); top.BackgroundColor3=Color3.fromRGB(22,29,40); top.BorderSizePixel=0; corner(top,15); gradient(top,Color3.fromRGB(0,105,105),Color3.fromRGB(24,34,49),0)
local title=Instance.new("TextLabel",top); title.BackgroundTransparency=1; title.Position=UDim2.fromOffset(13,0); title.Size=UDim2.new(1,-90,1,0); title.Font=Enum.Font.GothamBold; title.TextSize=15; title.TextXAlignment=Enum.TextXAlignment.Left; title.Text="ARTIX HUB"; title.TextColor3=Color3.fromRGB(245,253,255)
local close=Instance.new("TextButton",top); close.Size=UDim2.fromOffset(30,28); close.Position=UDim2.new(1,-37,0,7); close.Text="—"; close.Font=Enum.Font.GothamBold; close.TextSize=18; close.TextColor3=Color3.new(1,1,1); close.BackgroundColor3=Color3.fromRGB(42,55,68); Instance.new("UICorner",close).CornerRadius=UDim.new(0,7)
local body=Instance.new("ScrollingFrame",main); body.Position=UDim2.fromOffset(12,56); body.Size=UDim2.new(1,-24,1,-68); body.BackgroundTransparency=1; body.BorderSizePixel=0; body.ScrollBarThickness=3; body.ScrollBarImageColor3=Color3.fromRGB(0,205,185); body.CanvasSize=UDim2.new(0,0,0,0)
local list=Instance.new("UIListLayout",body); list.Padding=UDim.new(0,7); list.SortOrder=Enum.SortOrder.LayoutOrder
list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() body.CanvasSize=UDim2.new(0,0,0,list.AbsoluteContentSize.Y+8) end)
local function button(text)
    local b=Instance.new("TextButton"); b.Size=UDim2.new(1,-2,0,34); b.BackgroundColor3=Color3.fromRGB(25,35,49); b.TextColor3=Color3.fromRGB(232,245,248); b.Font=Enum.Font.GothamSemibold; b.TextSize=12; b.Text=text; b.AutoButtonColor=true; b.Parent=body; corner(b,9); local stroke=Instance.new("UIStroke",b); stroke.Color=Color3.fromRGB(48,76,88); stroke.Transparency=.65; return b
end
local function toggle(label,key)
    local b=button(""); local function paint() b.Text=label..(State[key] and "     ON" or "     OFF"); b.BackgroundColor3=State[key] and Color3.fromRGB(0,105,94) or Color3.fromRGB(25,35,49) end
    b.MouseButton1Click:Connect(function() State[key]=not State[key]; paint() end); paint()
end
local status=Instance.new("TextLabel",body); status.Size=UDim2.new(1,-2,0,35); status.BackgroundTransparency=1; status.TextWrapped=true; status.Font=Enum.Font.Gotham; status.TextSize=10; status.TextColor3=Color3.fromRGB(145,170,182); status.Text="Ready | scanning local workspace parts"; status.LayoutOrder=20
local selector=button("ROCK: Nearest  ▾"); selector.LayoutOrder=1
selector.MouseButton1Click:Connect(function()
    local names={"Nearest","All rocks"}; local seen={}
    for _,entry in ipairs(scanRocks()) do if not seen[entry.Name] then seen[entry.Name]=true; table.insert(names,entry.Name) end end
    local idx=1; for i,n in ipairs(names) do if n==State.Selected then idx=i end end
    idx=idx%#names+1; State.Selected=names[idx]; selector.Text="ROCK: "..State.Selected.."  ▾"
end)
toggle("AUTO MINE", "AutoMine"); toggle("FLY + SMOOTH STRAFE", "FlyStrafe"); toggle("AUTO COMBAT (generic)","AutoCombat"); toggle("AUTO DODGE", "AutoDodge")
local speedLabel=Instance.new("TextLabel",body); speedLabel.Size=UDim2.new(1,0,0,20); speedLabel.BackgroundTransparency=1; speedLabel.TextColor3=Color3.fromRGB(0,220,190); speedLabel.Font=Enum.Font.GothamSemibold; speedLabel.TextSize=11; speedLabel.Text="FLIGHT SPEED: 28"; speedLabel.LayoutOrder=10
local slider=Instance.new("TextButton",body); slider.Size=UDim2.new(1,-2,0,25); slider.BackgroundColor3=Color3.fromRGB(34,43,56); slider.Text="Drag to adjust speed (8–70)"; slider.TextColor3=Color3.fromRGB(205,220,225); slider.Font=Enum.Font.Gotham; slider.TextSize=10; slider.LayoutOrder=11; Instance.new("UICorner",slider).CornerRadius=UDim.new(0,7)
local sliding=false
local function setSpeed(x) local a=math.clamp((x-slider.AbsolutePosition.X)/math.max(1,slider.AbsoluteSize.X),0,1); State.Speed=math.floor(8+a*62); speedLabel.Text="FLIGHT SPEED: "..State.Speed end
slider.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then sliding=true; setSpeed(i.Position.X) end end)
UIS.InputChanged:Connect(function(i) if sliding and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then setSpeed(i.Position.X) end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then sliding=false end end)
local mini=Instance.new("TextButton",gui); mini.Size=UDim2.fromOffset(48,48); mini.Position=UDim2.new(0,16,.55,0); mini.Text="A"; mini.Font=Enum.Font.GothamBlack; mini.TextSize=20; mini.TextColor3=Color3.fromRGB(240,255,255); mini.BackgroundColor3=Color3.fromRGB(12,80,78); mini.Visible=false; Instance.new("UICorner",mini).CornerRadius=UDim.new(1,0); local ms=Instance.new("UIStroke",mini); ms.Color=Color3.fromRGB(0,220,190); ms.Thickness=2
close.MouseButton1Click:Connect(function() main.Visible=false; mini.Visible=true end)
mini.MouseButton1Click:Connect(function() mini.Visible=false; main.Visible=true end)
-- Drag window by header, touch or mouse.
local drag,dragStart,startPos
 top.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=true; dragStart=i.Position; startPos=main.Position end end)
UIS.InputChanged:Connect(function(i) if drag and (i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseMovement) then local d=i.Position-dragStart; main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y) end end)
UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then drag=false end end)

local mineClock,combatClock,dodgeClock,scanClock=0,0,0,0
local orbitAngle=0
local smoothVelocity=Vector3.zero
local conn
conn=RunService.Heartbeat:Connect(function(dt)
    if not gui.Parent or not running then if conn then conn:Disconnect() end; return end
    mineClock+=dt; combatClock+=dt; dodgeClock+=dt; scanClock+=dt
    if scanClock>=1.25 then scanClock=0; scanRocks() end
    local r=root()
    local target,distance=chooseTarget()

    -- Movement runs every frame, not only on the mining timer.
    if State.FlyStrafe and State.AutoMine and target and r then
        orbitAngle=(orbitAngle+dt*math.clamp(State.Speed/22,0.25,3.2))%(math.pi*2)
        local offset=Vector3.new(math.cos(orbitAngle)*State.Radius,State.Height,math.sin(orbitAngle)*State.Radius)
        local goal=target.Part.Position+offset
        local delta=goal-r.Position
        local desired=Vector3.zero
        if delta.Magnitude>0.05 then
            desired=delta.Unit*math.min(State.Speed,delta.Magnitude*2)
        end
        local alpha=1-math.exp(-math.clamp(State.Smoothness,1,12)*dt)
        smoothVelocity=smoothVelocity:Lerp(desired,alpha)
        r.AssemblyLinearVelocity=smoothVelocity
    else
        smoothVelocity=Vector3.zero
    end

    if State.AutoMine and mineClock>=0.18 then
        mineClock=0
        if target and r then
            local pick=pickaxeTool()
            if pick and distance and distance<=18 then
                pcall(function() pick:Activate() end)
                status.Text="Mining attempt: "..target.Name
            elseif not pick then
                status.Text="No pickaxe equipped. Equip a pickaxe first."
            else
                status.Text="Moving to "..target.Name.." | "..math.floor(distance).." studs"
            end
        else
            status.Text="No rock found within "..State.MaxRange.." studs. Refresh rock list or change selection."
        end
    elseif not State.AutoMine and State.FlyStrafe then
        status.Text="Strafe ready. Enable Auto Mine to approach the selected rock."
    end

    if State.AutoCombat and combatClock>=0.45 then
        combatClock=0
        local weapon=equippedTool()
        if weapon and not weapon.Name:lower():find("pick") then pcall(function() weapon:Activate() end) end
    end
    if State.AutoDodge and dodgeClock>=1.2 and r then
        dodgeClock=0
        local side=math.random(0,1)==0 and -1 or 1
        r.AssemblyLinearVelocity+=r.CFrame.RightVector*side*18
    end
end)

print("[ARTIX HUB] v0.4 loaded. Rock scanning and movement loop repaired; game mining response remains unverified.")
