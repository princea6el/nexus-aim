-- NEXUS'aim v14 — magma UI, N logo, hide toggle, full build
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local Camera      = workspace.CurrentCamera
local UIS         = game:GetService("UserInputService")
local VIM         = game:GetService("VirtualInputManager")
local TweenService= game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local mouse       = LocalPlayer:GetMouse()

local CONFIG = {
    Enabled      = false,
    AutoLockOnAim= true,
    AimButton    = Enum.UserInputType.MouseButton2,
    FOV          = 130,
    LockFOV      = 110,
    Smoothness   = 0.25,
    TeamCheck    = true,
    DistanceM    = 250,
    TriggerDelay = 0.02,
    AutoEquip    = true,
    ESP          = true,
    ESPColor     = Color3.fromRGB(255, 40, 90),
    ESPFillAlpha = 0.12,
    FOVColor     = Color3.fromRGB(255, 40, 90),
    LockColor    = Color3.fromRGB(0, 255, 200),
    Vaporize      = true,
    VaporizeColor = Color3.fromRGB(255, 80, 180),
    VaporizeSize  = 2.5,
    VaporizeTime  = 0.35,
    Crosshair    = true,
    CrossColor   = Color3.fromRGB(0, 255, 200),
    CrossSize    = 12,
    ESPInterval  = 0.05,
    Triggerbot   = true,
}
local METER_TO_STUDS = 1
local MAX_STUDS = CONFIG.DistanceM * METER_TO_STUDS

-- ===== Drawing overlays =====
local espData    = {}
local fovCircle  = Drawing.new("Circle")
local lockBox    = Drawing.new("Square")
local lockCorner = { Drawing.new("Square"), Drawing.new("Square"), Drawing.new("Square"), Drawing.new("Square") }
local crossH     = Drawing.new("Line")
local crossV     = Drawing.new("Line")
local crossDot   = Drawing.new("Circle")
local lastShot, lastEquip, lastESP = 0, 0, 0
local locked, lockedPart = nil, nil

fovCircle.Thickness=1; fovCircle.Filled=false; fovCircle.Transparency=0.5
fovCircle.Color=CONFIG.FOVColor; fovCircle.Visible=false
lockBox.Thickness=2; lockBox.Filled=false; lockBox.Visible=false; lockBox.Color=CONFIG.LockColor
for _,c in ipairs(lockCorner) do c.Thickness=3; c.Filled=false; c.Visible=false; c.Color=CONFIG.LockColor end
crossH.Thickness=2; crossH.Color=CONFIG.CrossColor; crossH.Visible=false
crossV.Thickness=2; crossV.Color=CONFIG.CrossColor; crossV.Visible=false
crossDot.Thickness=1; crossDot.Filled=true; crossDot.Color=CONFIG.CrossColor; crossDot.Visible=false

-- ===== UI =====
local gui = Instance.new("ScreenGui")
gui.Name = "NEXUS_aim_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.Parent = (gethui and gethui()) or LocalPlayer:WaitForChild("PlayerGui")

local function new(class, props, parent)
    local o = Instance.new(class)
    for k,v in pairs(props or {}) do o[k]=v end
    o.Parent = parent
    return o
end

local root = new("Frame", {
    Size=UDim2.fromOffset(300,450), Position=UDim2.fromOffset(20,20),
    BackgroundColor3=Color3.fromRGB(8,8,12), BackgroundTransparency=0.08, BorderSizePixel=0,
    ClipsDescendants = true,
}, gui)
new("UICorner", {CornerRadius=UDim.new(0,10)}, root)
local rootStroke = new("UIStroke", {Color=Color3.fromRGB(255,120,0), Thickness=1.8, Transparency=0.05}, root)

-- ===== MAGMA BEHIND (animated) =====
local magmaLayer = new("Frame", {
    Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, BorderSizePixel=0,
    ZIndex = 1,
}, root)
-- several blobby circles moving around = lava look
local magmaBlobs = {}
local magmaColors = {
    Color3.fromRGB(255,90,0),
    Color3.fromRGB(255,40,0),
    Color3.fromRGB(255,160,0),
    Color3.fromRGB(200,20,0),
    Color3.fromRGB(255,200,40),
}
for i = 1, 5 do
    local blob = new("Frame", {
        Size=UDim2.fromOffset(180,180),
        Position=UDim2.fromOffset(math.random(0,200), math.random(0,300)),
        BackgroundColor3 = magmaColors[i],
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        ZIndex = 1,
    }, magmaLayer)
    new("UICorner", {CornerRadius=UDim.new(0.5,0)}, blob)
    magmaBlobs[#magmaBlobs+1] = blob

    task.spawn(function()
        while blob.Parent do
            local tw = TweenService:Create(blob, TweenInfo.new(math.random(2,4), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                Position = UDim2.fromOffset(math.random(-40,240), math.random(-40,360)),
                BackgroundColor3 = magmaColors[math.random(1,#magmaColors)],
                BackgroundTransparency = math.random(30,45)/100,
                Size = UDim2.fromOffset(math.random(140,240), math.random(140,240)),
            })
            tw:Play()
            tw.Completed:Wait()
        end
    end)
end

-- dark glass over magma so text is readable
local glass = new("Frame", {
    Size=UDim2.new(1,0,1,0), BackgroundColor3=Color3.fromRGB(8,8,12),
    BackgroundTransparency=0.55, BorderSizePixel=0, ZIndex=2,
}, root)

-- ===== Content layer =====
local content = new("Frame", {
    Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, ZIndex=3,
}, root)

-- big glowing N behind content
local nLabel = new("TextLabel", {
    Size=UDim2.fromOffset(200,200), Position=UDim2.fromOffset(50,120),
    BackgroundTransparency=1, Font=Enum.Font.GothamBlack, TextSize=180,
    TextColor3=Color3.fromRGB(255,120,0), Text="N", TextTransparency=0.55,
    ZIndex=2,
}, root)

-- accent bar
new("Frame", {Size=UDim2.new(1,0,0,3), BackgroundColor3=Color3.fromRGB(255,40,90), BorderSizePixel=0, ZIndex=4}, content)

new("TextLabel", {Size=UDim2.fromOffset(200,40), Position=UDim2.fromOffset(14,12),
    BackgroundTransparency=1, Font=Enum.Font.GothamBlack, TextSize=30,
    TextColor3=Color3.fromRGB(255,255,255), Text="NEXUS", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)
new("TextLabel", {Size=UDim2.fromOffset(120,28), Position=UDim2.fromOffset(150,20),
    BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=20,
    TextColor3=Color3.fromRGB(255,140,0), Text="'aim", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)
new("TextLabel", {Size=UDim2.fromOffset(270,16), Position=UDim2.fromOffset(16,50),
    BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=11,
    TextColor3=Color3.fromRGB(200,180,170), Text="v14 // magma", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)

local statusLabel = new("TextLabel", {Size=UDim2.fromOffset(270,18), Position=UDim2.fromOffset(16,70),
    BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=13,
    TextColor3=Color3.fromRGB(255,60,60), Text="● STATE  OFF", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)
local targetLabel = new("TextLabel", {Size=UDim2.fromOffset(270,18), Position=UDim2.fromOffset(16,88),
    BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=12,
    TextColor3=Color3.fromRGB(230,220,210), Text="◎ TARGET  none", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)
local gunLabel = new("TextLabel", {Size=UDim2.fromOffset(270,18), Position=UDim2.fromOffset(16,106),
    BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=12,
    TextColor3=Color3.fromRGB(200,180,170), Text="⌁ GUN  none", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)

local function makeToggle(label, y, default, onChange)
    local state = default
    local btn = new("TextButton", {
        Size=UDim2.fromOffset(120,28), Position=UDim2.fromOffset(16,y),
        BackgroundColor3=state and Color3.fromRGB(0,180,120) or Color3.fromRGB(30,25,25),
        BackgroundTransparency=0.15, BorderSizePixel=0,
        Font=Enum.Font.GothamBold, TextSize=12, TextColor3=Color3.fromRGB(255,255,255),
        Text=label..(state and "  ON" or "  OFF"), AutoButtonColor=false, ZIndex=5,
    }, content)
    new("UICorner", {CornerRadius=UDim.new(0,6)}, btn)
    local stroke = new("UIStroke", {Color=state and Color3.fromRGB(0,255,200) or Color3.fromRGB(120,70,50), Thickness=1, Transparency=0.2}, btn)
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(0,180,120) or Color3.fromRGB(30,25,25)
        stroke.Color = state and Color3.fromRGB(0,255,200) or Color3.fromRGB(120,70,50)
        btn.Text = label..(state and "  ON" or "  OFF")
        onChange(state)
    end)
    return btn
end

makeToggle("AIMBOT", 132, CONFIG.Enabled, function(s)
    CONFIG.Enabled = s
    statusLabel.Text = "● STATE  " .. (s and "ON" or "OFF")
    statusLabel.TextColor3 = s and Color3.fromRGB(0,255,120) or Color3.fromRGB(255,60,60)
end)
makeToggle("TRIGGERBOT", 166, CONFIG.Triggerbot, function(s) CONFIG.Triggerbot = s end)
makeToggle("ESP", 200, CONFIG.ESP, function(s) CONFIG.ESP = s end)

-- ===== SKIN =====
new("TextLabel", {Size=UDim2.fromOffset(270,16), Position=UDim2.fromOffset(16,244),
    BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=13,
    TextColor3=Color3.fromRGB(255,150,0), Text="SKIN  —  neon color", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)

local function makeRGB(label, x, default)
    new("TextLabel", {Size=UDim2.fromOffset(14,14), Position=UDim2.fromOffset(x,268),
        BackgroundTransparency=1, Font=Enum.Font.GothamBold, TextSize=12,
        TextColor3=Color3.fromRGB(230,220,210), Text=label, ZIndex=4}, content)
    local box = new("TextBox", {
        Size=UDim2.fromOffset(54,26), Position=UDim2.fromOffset(x+14,264),
        BackgroundColor3=Color3.fromRGB(25,18,18), BackgroundTransparency=0.15,
        BorderSizePixel=0, Font=Enum.Font.Code, TextSize=12,
        TextColor3=Color3.fromRGB(255,255,255), Text=tostring(default), ClearTextOnFocus=false, ZIndex=5,
    }, content)
    new("UICorner", {CornerRadius=UDim.new(0,5)}, box)
    new("UIStroke", {Color=Color3.fromRGB(255,150,0), Thickness=1, Transparency=0.4}, box)
    return box
end
local rBox = makeRGB("R", 16, 255)
local gBox = makeRGB("G", 106, 80)
local bBox = makeRGB("B", 196, 180)

local swatch = new("Frame", {
    Size=UDim2.fromOffset(268,20), Position=UDim2.fromOffset(16,298),
    BackgroundColor3=Color3.fromRGB(255,80,180), BorderSizePixel=0, ZIndex=4,
}, content)
new("UICorner", {CornerRadius=UDim.new(0,6)}, swatch)
new("UIStroke", {Color=Color3.fromRGB(255,150,0), Thickness=1, Transparency=0.3}, swatch)

local function readColor()
    local r = math.clamp(tonumber(rBox.Text) or 255, 0, 255)
    local g = math.clamp(tonumber(gBox.Text) or 80, 0, 255)
    local b = math.clamp(tonumber(bBox.Text) or 180, 0, 255)
    rBox.Text, gBox.Text, bBox.Text = tostring(r), tostring(g), tostring(b)
    return Color3.fromRGB(r,g,b)
end
for _,box in ipairs({rBox, gBox, bBox}) do
    box.FocusLost:Connect(function() swatch.BackgroundColor3 = readColor() end)
end

local skinOn = false
local savedParts = {}

local function stripCharacter(color)
    local char = LocalPlayer.Character; if not char then return 0 end
    savedParts = {}
    for _, obj in ipairs(char:GetChildren()) do
        if obj:IsA("Accessory") or obj:IsA("Hat") then obj:Destroy()
        elseif obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic") then obj:Destroy()
        elseif obj:IsA("CharacterMesh") then obj:Destroy()
        end
    end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function()
            local desc = hum:GetAppliedDescription()
            desc.HairAccessory=0; desc.HatAccessory=0; desc.FaceAccessory=0
            desc.NeckAccessory=0; desc.ShoulderAccessory=0; desc.FrontAccessory=0
            desc.BackAccessory=0; desc.WaistAccessory=0
            desc.Shirt=0; desc.Pants=0; desc.GraphicTShirt=0
            hum:ApplyDescription(desc)
        end)
    end
    local painted = 0
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            if not savedParts[part] then savedParts[part] = {Color=part.Color, Material=part.Material} end
            part.Material = Enum.Material.Neon
            part.Color = color
            painted = painted + 1
        end
    end
    return painted
end

local function restoreCharacter()
    for part, data in pairs(savedParts) do
        if part and part.Parent then
            pcall(function() part.Color=data.Color; part.Material=data.Material end)
        end
    end
    savedParts = {}
end

local skinBtn = new("TextButton", {
    Size=UDim2.fromOffset(268,32), Position=UDim2.fromOffset(16,328),
    BackgroundColor3=Color3.fromRGB(30,25,25), BorderSizePixel=0,
    Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Color3.fromRGB(255,255,255),
    Text="SKIN  OFF", AutoButtonColor=false, ZIndex=5,
}, content)
new("UICorner", {CornerRadius=UDim.new(0,6)}, skinBtn)
local skinStroke = new("UIStroke", {Color=Color3.fromRGB(120,70,50), Thickness=1, Transparency=0.2}, skinBtn)

skinBtn.MouseButton1Click:Connect(function()
    skinOn = not skinOn
    if skinOn then
        local n = stripCharacter(readColor())
        skinBtn.BackgroundColor3 = Color3.fromRGB(0,180,120)
        skinStroke.Color = Color3.fromRGB(0,255,200)
        skinBtn.Text = "SKIN  ON"
        statusLabel.Text = "● STATE  ON  /  skin " .. n .. " parts"
        statusLabel.TextColor3 = Color3.fromRGB(0,255,120)
    else
        restoreCharacter()
        skinBtn.BackgroundColor3 = Color3.fromRGB(30,25,25)
        skinStroke.Color = Color3.fromRGB(120,70,50)
        skinBtn.Text = "SKIN  OFF"
    end
end)

new("TextLabel", {Size=UDim2.fromOffset(270,14), Position=UDim2.fromOffset(16,368),
    BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=10,
    TextColor3=Color3.fromRGB(200,170,150), Text="skin on = strips hair/clothes/accessories → neon", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)

new("TextLabel", {Size=UDim2.fromOffset(270,14), Position=UDim2.fromOffset(16,396),
    BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=10,
    TextColor3=Color3.fromRGB(200,170,150), Text="[RMB] aim-lock   [F] fire", TextXAlignment=Enum.TextXAlignment.Left, ZIndex=4}, content)

-- ===== HIDE button =====
local hidden = false
local hideBtn = new("TextButton", {
    Size=UDim2.fromOffset(28,28), Position=UDim2.new(1,-38,0,10),
    BackgroundColor3=Color3.fromRGB(255,120,0), BorderSizePixel=0,
    Font=Enum.Font.GothamBlack, TextSize=16, TextColor3=Color3.fromRGB(20,10,5),
    Text="—", AutoButtonColor=false, ZIndex=10,
}, content)
new("UICorner", {CornerRadius=UDim.new(0,6)}, hideBtn)

-- small floating "N" to reopen when hidden
local openBtn = new("TextButton", {
    Size=UDim2.fromOffset(50,50), Position=UDim2.fromOffset(20,20),
    BackgroundColor3=Color3.fromRGB(20,10,8), BorderSizePixel=0,
    Font=Enum.Font.GothamBlack, TextSize=32, TextColor3=Color3.fromRGB(255,120,0),
    Text="N", AutoButtonColor=false, Visible=false, ZIndex=10,
}, gui)
new("UICorner", {CornerRadius=UDim.new(0.5,0)}, openBtn)
new("UIStroke", {Color=Color3.fromRGB(255,120,0), Thickness=2, Transparency=0.1}, openBtn)

hideBtn.MouseButton1Click:Connect(function()
    hidden = true
    root.Visible = false
    openBtn.Visible = true
end)
openBtn.MouseButton1Click:Connect(function()
    hidden = false
    root.Visible = true
    openBtn.Visible = false
end)

-- draggable
local dragStart, startPos
root.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart = input.Position; startPos = root.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragStart = nil end
        end)
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragStart and input.UserInputType == Enum.UserInputType.MouseMovement then
        local d = input.Position - dragStart
        root.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
    end
end)

-- ===== ESP setup =====
local function makeESP(plr)
    local b=Drawing.new("Square"); b.Visible=false; b.Thickness=1; b.Color=CONFIG.ESPColor; b.Filled=false
    local f=Drawing.new("Square"); f.Visible=false; f.Filled=true; f.Color=CONFIG.ESPColor; f.Transparency=CONFIG.ESPFillAlpha
    local n=Drawing.new("Text");   n.Visible=false; n.Size=13; n.Center=true; n.Outline=true; n.Color=Color3.fromRGB(255,255,255)
    espData[plr]={box=b, fill=f, name=n}
end
local function removeESP(plr)
    local d=espData[plr]; if not d then return end
    for _,v in pairs(d) do pcall(function() v:Remove() end) end
    espData[plr]=nil
end
for _,p in ipairs(Players:GetPlayers()) do if p~=LocalPlayer then makeESP(p) end end
Players.PlayerAdded:Connect(function(p) if p~=LocalPlayer then makeESP(p) end end)
Players.PlayerRemoving:Connect(removeESP)

-- ===== helpers =====
local function getHead(plr)
    local c = plr.Character; if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return c:FindFirstChild("Head")
end
local function bestHead(maxPx)
    local camPos = Camera.CFrame.Position
    local center = Camera.ViewportSize/2
    local best, bestPx = nil, maxPx
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr==LocalPlayer then continue end
        if CONFIG.TeamCheck and plr.Team and LocalPlayer.Team and plr.Team==LocalPlayer.Team then continue end
        local head = getHead(plr); if not head then continue end
        if (head.Position-camPos).Magnitude > MAX_STUDS then continue end
        local sp, on = Camera:WorldToViewportPoint(head.Position)
        if not on then continue end
        local px = (Vector2.new(sp.X,sp.Y)-center).Magnitude
        if px < bestPx then best, bestPx = {plr=plr, head=head}, px end
    end
    return best
end
local function glueToHead(head)
    local origin = Camera.CFrame.Position
    local look   = CFrame.new(origin, head.Position)
    Camera.CFrame = Camera.CFrame:Lerp(look, 1 - CONFIG.Smoothness)
end

-- ===== gun =====
local function getGun()
    local char = LocalPlayer.Character; if not char then return nil end
    for _,t in ipairs(char:GetChildren()) do if t:IsA("Tool") then return t end end
    return nil
end
local function equipGun()
    local char = LocalPlayer.Character; if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid"); if not hum then return nil end
    local gun = getGun(); if gun then return gun end
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    if bp then
        for _,t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then if pcall(function() hum:EquipTool(t) end) then return t end end
        end
    end
    return nil
end
local function fireGun()
    local gun = getGun()
    if gun then if pcall(function() gun:Activate() end) then return end end
    pcall(function()
        VIM:SendMouseButtonEvent(mouse.X, mouse.Y, 0, true,  game, 0)
        task.wait(0.01)
        VIM:SendMouseButtonEvent(mouse.X, mouse.Y, 0, false, game, 0)
    end)
end
local function vaporize(worldPos)
    if not CONFIG.Vaporize then return end
    local part=Instance.new("Part")
    part.Anchored=true; part.CanCollide=false
    part.Material=Enum.Material.Neon; part.Color=CONFIG.VaporizeColor
    part.Shape=Enum.PartType.Ball; part.Size=Vector3.new(0.5,0.5,0.5)
    part.Transparency=0.2; part.Position=worldPos; part.Parent=workspace
    local light=Instance.new("PointLight"); light.Color=CONFIG.VaporizeColor; light.Range=12; light.Brightness=4; light.Parent=part
    TweenService:Create(part, TweenInfo.new(CONFIG.VaporizeTime), {Size=Vector3.new(CONFIG.VaporizeSize,CONFIG.VaporizeSize,CONFIG.VaporizeSize), Transparency=1}):Play()
    TweenService:Create(light, TweenInfo.new(CONFIG.VaporizeTime), {Brightness=0}):Play()
    local emit=Instance.new("ParticleEmitter")
    emit.Texture="rbxasset://textures/particles/sparkles_main.dds"
    emit.Color=ColorSequence.new(CONFIG.VaporizeColor)
    emit.Lifetime=NumberRange.new(0.2,0.5); emit.Rate=0
    emit.Speed=NumberRange.new(8,16); emit.SpreadAngle=Vector2.new(180,180)
    emit.Size=NumberSequence.new(0.4,0); emit.Parent=part; emit:Emit(20)
    game:GetService("Debris"):AddItem(part, CONFIG.VaporizeTime+0.2)
end

-- ===== respawn =====
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.8)
    if skinOn then stripCharacter(readColor()) end
end)

-- ===== main loop =====
RunService.RenderStepped:Connect(function(dt)
    local center = Camera.ViewportSize/2
    fovCircle.Position = center
    fovCircle.Radius   = CONFIG.FOV
    fovCircle.Visible  = CONFIG.Enabled or CONFIG.ESP

    if CONFIG.Crosshair then
        local show = CONFIG.Enabled
        crossH.Visible, crossV.Visible, crossDot.Visible = show, show, show
        local s, gap = CONFIG.CrossSize, 3
        crossH.From = Vector2.new(center.X - s, center.Y)
        crossH.To   = Vector2.new(center.X - gap, center.Y)
        crossV.From = Vector2.new(center.X, center.Y - s)
        crossV.To   = Vector2.new(center.X, center.Y - gap)
        crossDot.Position = center; crossDot.Radius = 1.2
    else
        crossH.Visible=false; crossV.Visible=false; crossDot.Visible=false
    end

    local now = tick()
    if now - lastESP >= CONFIG.ESPInterval then
        lastESP = now
        for plr, d in pairs(espData) do
            local head = CONFIG.ESP and getHead(plr)
            if not head then
                d.box.Visible=false; d.fill.Visible=false; d.name.Visible=false
            else
                local char = head.Parent
                local rootp = char:FindFirstChild("HumanoidRootPart") or head
                local top, topOn = Camera:WorldToViewportPoint(head.Position + Vector3.new(0,0.6,0))
                local bot, botOn = Camera:WorldToViewportPoint(rootp.Position - Vector3.new(0,2.5,0))
                if topOn and botOn then
                    local h = bot.Y - top.Y; local w = h*0.55
                    local x, y = top.X - w/2, top.Y
                    local dist = (rootp.Position - Camera.CFrame.Position).Magnitude
                    d.box.Visible=true;  d.box.Position=Vector2.new(x,y); d.box.Size=Vector2.new(w,h); d.box.Color=CONFIG.ESPColor
                    d.fill.Visible=true; d.fill.Position=Vector2.new(x,y); d.fill.Size=Vector2.new(w,h); d.fill.Color=CONFIG.ESPColor
                    d.name.Visible=true; d.name.Position=Vector2.new(x+w/2,y-16)
                    d.name.Text = string.format("%s [%dm]", plr.Name, math.floor(dist/METER_TO_STUDS))
                    d.name.Color = CONFIG.ESPColor
                else
                    d.box.Visible=false; d.fill.Visible=false; d.name.Visible=false
                end
            end
        end
    end

    if not CONFIG.Enabled then
        locked, lockedPart = nil, nil
        lockBox.Visible = false
        for _,c in ipairs(lockCorner) do c.Visible=false end
        targetLabel.Text = "◎ TARGET  none"
        gunLabel.Text = "⌁ GUN  " .. (getGun() and getGun().Name or "none")
        return
    end

    if CONFIG.AutoEquip then
        local g = getGun()
        if not g and now - lastEquip > 0.5 then g = equipGun(); lastEquip = now end
        gunLabel.Text = "⌁ GUN  " .. (g and g.Name or "none")
        gunLabel.TextColor3 = g and Color3.fromRGB(150,255,150) or Color3.fromRGB(255,120,120)
    end

    local aiming = CONFIG.AutoLockOnAim and UIS:IsMouseButtonPressed(CONFIG.AimButton)
    if aiming then
        local target = bestHead(CONFIG.LockFOV)
        locked, lockedPart = target and target.plr or nil, target and target.head or nil
    else
        locked, lockedPart = nil, nil
    end

    if lockedPart then
        glueToHead(lockedPart)
        local sp, on = Camera:WorldToViewportPoint(lockedPart.Position)
        if on then
            local s = 60
            lockBox.Visible = true
            lockBox.Position = Vector2.new(sp.X-s/2, sp.Y-s/2)
            lockBox.Size = Vector2.new(s,s)
            local corners = {
                {sp.X-s/2, sp.Y-s/2, 1,1},{sp.X+s/2, sp.Y-s/2,-1,1},
                {sp.X-s/2, sp.Y+s/2, 1,-1},{sp.X+s/2, sp.Y+s/2,-1,-1},
            }
            for i,c in ipairs(lockCorner) do
                local d = corners[i]
                c.Visible = true
                c.Size = Vector2.new(12, 2)
                c.Position = Vector2.new(d[1] + (d[3]>0 and 0 or -12), d[2] - (d[4]>0 and 0 or 2))
            end
        else
            lockBox.Visible = false
            for _,c in ipairs(lockCorner) do c.Visible=false end
        end
        targetLabel.Text  = "◎ TARGET  " .. locked.Name
        targetLabel.TextColor3 = CONFIG.LockColor
    else
        lockBox.Visible = false
        for _,c in ipairs(lockCorner) do c.Visible=false end
        targetLabel.Text = "◎ TARGET  none"
        targetLabel.TextColor3 = Color3.fromRGB(230,220,210)
    end

    if CONFIG.Triggerbot and lockedPart and UIS:IsKeyDown(Enum.KeyCode.F) then
        if tick() - lastShot >= CONFIG.TriggerDelay then
            glueToHead(lockedPart)
            fireGun()
            vaporize(lockedPart.Position)
            lastShot = tick()
        end
    end
end)
