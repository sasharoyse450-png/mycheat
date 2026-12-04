-- language: Lua, executor: Xeno (UNC), target: universal
-- v37.0.1: optional feature/action keybinds, shared input; existing logic retained.

warn("[SMITH] v37.0.1 starting")

-- Cursor binding is handled by the shared interface key listener.
-- Re-execution first removes the previous handler.
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local mouseEnv = (type(getgenv) == "function" and getgenv()) or _G
local mouseBindName = "SMITH_MouseLock_Last"

-- Shared farm cancellation token. Re-running the script invalidates any
-- previous version that uses this token; rejoin once to clear older v36.9 loops.
local farmControl = mouseEnv.__SMITH_AUTOFARM_CONTROL
if type(farmControl) ~= "table" then
    farmControl = {generation = 0, running = false}
    mouseEnv.__SMITH_AUTOFARM_CONTROL = farmControl
end
farmControl.generation = (tonumber(farmControl.generation) or 0) + 1
farmControl.running = false

pcall(function()
    if mouseEnv.__SMITH_MOUSE_TOGGLE_CONN then
        mouseEnv.__SMITH_MOUSE_TOGGLE_CONN:Disconnect()
    end
end)
pcall(function() RunService:UnbindFromRenderStep(mouseBindName) end)

local mouseLocked = false
local mouseToggleConnection

-- Only override Roblox mouse input while the manual lock is active.
-- On release, stop writing MouseBehavior so the default camera can use RMB.
local function setMouseLocked(locked)
    mouseLocked = locked
    RunService:UnbindFromRenderStep(mouseBindName)
    if locked then
        RunService:BindToRenderStep(mouseBindName, Enum.RenderPriority.Last.Value, function()
            if not mouseLocked then return end
            if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            end
            if UserInputService.MouseIconEnabled then
                UserInputService.MouseIconEnabled = false
            end
        end)
        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
        UserInputService.MouseIconEnabled = false
    else
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
    end
end

-- The unified interface listener is installed after the GUI is constructed.

local function cleanupMouseToggle()
    local oldConnection = mouseToggleConnection
    if oldConnection then
        oldConnection:Disconnect()
        mouseToggleConnection = nil
    end
    if mouseEnv.__SMITH_MOUSE_TOGGLE_CONN == oldConnection then
        mouseEnv.__SMITH_MOUSE_TOGGLE_CONN = nil
    end
    if mouseLocked then
        setMouseLocked(false)
    else
        pcall(function() RunService:UnbindFromRenderStep(mouseBindName) end)
    end
end

local function boot()
    local __SMITH = {}
    local __SMITH__aim_farm_camera,
        __SMITH__clear_monster_esp,
        __SMITH__clear_ore_highlights,
        __SMITH__count_inventory_ore_tools,
        __SMITH__get_resource_type,
        __SMITH__is_ignored_ore,
        __SMITH__is_ore_inventory_tool,
        __SMITH__is_player_or_equipped_item,
        __SMITH__restore_farm_camera,
        __SMITH__sell_nine_ores,
        __SMITH__update_monster_esp,
        __SMITH__update_ore_highlights,
        __SMITH_add_section,
        __SMITH_build_row,
        __SMITH_build_slider,
        __SMITH_corner,
        __SMITH_esp_clear,
        __SMITH_esp_refresh,
        __SMITH_fx_glow_start,
        __SMITH_fx_glow_stop,
        __SMITH_get_my_cart,
        __SMITH_hitbox_on,
        __SMITH_hrp,
        __SMITH_hum,
        __SMITH_make_fx_part,
        __SMITH_mk,
        __SMITH_set_tab,
        __SMITH_start_fx_loop,
        __SMITH_toast,
        __SMITH_tracer_clear,
        __SMITH_tween,
        __SMITH_xray_clear,
        __SMITH_xray_refresh
    local Players           = game:GetService("Players")
    local RunService        = game:GetService("RunService")
    local UserInputService  = game:GetService("UserInputService")
    local Workspace         = game:GetService("Workspace")
    local Lighting          = game:GetService("Lighting")
    local TweenService      = game:GetService("TweenService")
    local VirtualUser       = game:GetService("VirtualUser")
    local Stats             = game:GetService("Stats")
    local LocalPlayer       = Players.LocalPlayer
    local Camera            = Workspace.CurrentCamera
    local Mouse = nil; pcall(function() Mouse = LocalPlayer:GetMouse() end)

    local ACCENT     = Color3.fromRGB(179, 128, 255)
    local BG         = Color3.fromRGB(14, 12, 20)
    local BG_HEADER  = Color3.fromRGB(20, 17, 30)
    local BG_ROW     = Color3.fromRGB(28, 24, 42)
    local BG_ELEM    = Color3.fromRGB(38, 32, 56)
    local TRACK_OFF  = Color3.fromRGB(58, 50, 84)
    local TXT        = Color3.fromRGB(240, 238, 248)
    local TXT_DIM    = Color3.fromRGB(187, 179, 209)
    local TXT_SECT   = Color3.fromRGB(206, 196, 235)
    local RED        = Color3.fromRGB(230, 80, 90)

    local THEMES = {
        {name="olive",  c=Color3.fromRGB(166,185,139)},
        {name="cyan",   c=Color3.fromRGB(60,200,220)},
        {name="red",    c=Color3.fromRGB(220,60,80)},
        {name="blue",   c=Color3.fromRGB(60,120,220)},
        {name="purple", c=Color3.fromRGB(170,80,220)},
        {name="pink",   c=Color3.fromRGB(220,60,160)},
    }

    local RESOURCE_COLORS = {
        gold     = Color3.fromRGB(255, 215, 0),
        copper   = Color3.fromRGB(220, 130, 60),
        iron     = Color3.fromRGB(185, 185, 195),
        diamond  = Color3.fromRGB(110, 220, 255),
        emerald  = Color3.fromRGB(70, 255, 120),
        ruby     = Color3.fromRGB(255, 60, 80),
        crystal  = Color3.fromRGB(200, 150, 255),
        amethyst = Color3.fromRGB(180, 100, 220),
        meat     = Color3.fromRGB(220, 80, 100),
        redgold  = Color3.fromRGB(255, 50, 50),
        irons    = Color3.fromRGB(200, 200, 210),
        slime    = Color3.fromRGB(50, 150, 255),
    }
    local ORE_COLOR_PRESETS = {
        {c=Color3.fromRGB(255,200,50)}, {c=Color3.fromRGB(100,200,255)},
        {c=Color3.fromRGB(255,80,80)},  {c=Color3.fromRGB(80,255,120)},
        {c=Color3.fromRGB(200,100,255)},{c=Color3.fromRGB(255,255,255)},
    }

    local CFG = {
        fly_speed=55, fly_accel=12, hover_stiff=0.85,
        speed_value=32, sprint_mul=1.8, jump_power=100,
        xray_color=Color3.fromRGB(255,60,60), xray_fill=Color3.fromRGB(255,60,60),
        xray_transp=0.65, xray_max_dist=1000,
        fb_amb=Color3.fromRGB(180,180,180), fb_bri=3,
        hitbox_size=6, click_rate=12, fov=70,
        cart_stab_force=2500, cart_fly_speed=120, cframe_speed_val=5,
        wire_transp=0.85,
        tp_key=Enum.KeyCode.T, noclip_key=Enum.KeyCode.N,
        fly_key=Enum.KeyCode.F, xray_key=Enum.KeyCode.X,
    }

    local S = {}
    local paints = {}
    local set_feature
    
    __SMITH.__SMITH_hrp = function() local c=LocalPlayer.Character; return c and c:FindFirstChild("HumanoidRootPart") end
    __SMITH.__SMITH_hum = function() local c=LocalPlayer.Character; return c and c:FindFirstChildOfClass("Humanoid") end

    local ui_parent = LocalPlayer:WaitForChild("PlayerGui", 10)
    if not ui_parent then error("PlayerGui missing") end
    pcall(function()
        for _, o in ipairs(ui_parent:GetChildren()) do
            if tostring(o.Name):sub(1,8) == "__smith_" then o:Destroy() end
        end
    end)

    __SMITH.__SMITH_mk = function(class, props)
        local o = Instance.new(class)
        for k, v in pairs(props or {}) do
            if k ~= "Parent" then pcall(function() o[k]=v end) end
        end
        if props and props.Parent then
            if not pcall(function() o.Parent = props.Parent end) then o:Destroy(); return nil end
        end
        return o
    end
    __SMITH.__SMITH_corner = function(p, r)
        if not p then return end
        pcall(function() local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 6); c.Parent = p end)
    end
    __SMITH.__SMITH_tween = function(inst, props, dur)
        if not inst then return end
        pcall(function()
            TweenService:Create(inst, TweenInfo.new(dur or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
        end)
    end

    local waypoints = {}
    __SMITH.__SMITH_save_wp = function(idx) local h = __SMITH_hrp(); if not h then return false end; waypoints[idx] = h.CFrame; return true end
    __SMITH.__SMITH_tp_wp = function(idx) local h = __SMITH_hrp(); if not h or not waypoints[idx] then return false end; h.CFrame = waypoints[idx]; return true end

    RunService.Heartbeat:Connect(function()
        if S.sprint and not S.fly and not S.cartfly then
            local hm = __SMITH_hum()
            if hm then
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
                    hm.WalkSpeed = (S.speed and CFG.speed_value or 16) * CFG.sprint_mul
                else hm.WalkSpeed = S.speed and CFG.speed_value or 16 end
            end
        end
    end)

    local fly_conn, noclip_conn, antifall_conn, ij_conn, cframespeed_conn
    local target_pos, smooth_vel = nil, Vector3.zero
    local fly_snapshot = nil
    local noclip_saved = {}

    __SMITH.__SMITH_fly_start = function()
        local h, hm = __SMITH_hrp(), __SMITH_hum()
        if not h or not hm then return end

        fly_snapshot = {
            humanoid = hm,
            platform_stand = hm.PlatformStand,
            auto_rotate = hm.AutoRotate,
        }

        hm.PlatformStand = true
        hm.AutoRotate = false
        target_pos = h.Position
        smooth_vel = Vector3.zero

        if fly_conn then fly_conn:Disconnect(); fly_conn = nil end
        fly_conn = RunService.Stepped:Connect(function(_, dt)
            if not S.fly then return end
            local h2 = __SMITH_hrp()
            if not h2 or dt <= 0 then return end

            local currentCamera = Workspace.CurrentCamera or Camera
            local cam = currentCamera.CFrame
            local mv = Vector3.zero

            if UserInputService:IsKeyDown(Enum.KeyCode.W) then mv += cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then mv -= cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then mv -= cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then mv += cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then mv -= Vector3.yAxis end

            local input = Vector3.zero
            if mv.Magnitude > 0 then
                input = mv.Unit * CFG.fly_speed
                target_pos = target_pos + input * dt
            else
                target_pos = h2.Position
            end

            local want = input + (target_pos - h2.Position) * CFG.hover_stiff * 30
            if want.Magnitude > CFG.fly_speed * 2 then
                want = want.Unit * CFG.fly_speed * 2
            end

            smooth_vel = smooth_vel:Lerp(want, math.clamp(CFG.fly_accel * dt, 0, 1))
            h2.AssemblyLinearVelocity = smooth_vel
            -- Не меняем CFrame персонажа каждый кадр: это вызывало рывки и вращение.
        end)
    end

    __SMITH.__SMITH_fly_stop = function()
        if fly_conn then
            fly_conn:Disconnect()
            fly_conn = nil
        end

        local hm, h = __SMITH_hum(), __SMITH_hrp()
        if h then
            h.AssemblyLinearVelocity = Vector3.zero
            h.AssemblyAngularVelocity = Vector3.zero
        end

        if hm then
            local snap = fly_snapshot
            if snap and snap.humanoid == hm then
                hm.PlatformStand = snap.platform_stand
                hm.AutoRotate = snap.auto_rotate
            else
                hm.PlatformStand = false
                hm.AutoRotate = true
            end

            if not hm.PlatformStand and hm.Health > 0 then
                pcall(function()
                    hm:ChangeState(Enum.HumanoidStateType.GettingUp)
                end)
                task.defer(function()
                    if hm.Parent and hm.Health > 0 and not hm.PlatformStand then
                        pcall(function()
                            hm:ChangeState(Enum.HumanoidStateType.Running)
                        end)
                    end
                end)
            end
        end

        fly_snapshot = nil
        target_pos = nil
        smooth_vel = Vector3.zero
    end

    __SMITH.__SMITH_speed_on = function() local hm=__SMITH_hum(); if hm then hm.WalkSpeed=CFG.speed_value end end
    __SMITH.__SMITH_speed_off = function() local hm=__SMITH_hum(); if hm then hm.WalkSpeed=16 end end
    __SMITH.__SMITH_jump_on = function() local hm=__SMITH_hum(); if hm then hm.UseJumpPower=true; hm.JumpPower=CFG.jump_power end end
    __SMITH.__SMITH_jump_off = function() local hm=__SMITH_hum(); if hm then hm.UseJumpPower=false; hm.JumpHeight=7.2 end end
    __SMITH.__SMITH_ij_on = function()
        if ij_conn then ij_conn:Disconnect() end
        ij_conn = UserInputService.JumpRequest:Connect(function()
            if S.infjump then local hm=__SMITH_hum(); if hm then hm:ChangeState(Enum.HumanoidStateType.Jumping) end end
        end)
    end
    __SMITH.__SMITH_ij_off = function() if ij_conn then ij_conn:Disconnect(); ij_conn=nil end end

    __SMITH.__SMITH_noclip_on = function()
        if noclip_conn then noclip_conn:Disconnect(); noclip_conn = nil end
        table.clear(noclip_saved)

        noclip_conn = RunService.Stepped:Connect(function()
            if not S.noclip then return end
            local c = LocalPlayer.Character
            if not c then return end

            for _, part in ipairs(c:GetDescendants()) do
                if part:IsA("BasePart") then
                    if noclip_saved[part] == nil then
                        noclip_saved[part] = part.CanCollide
                    end
                    part.CanCollide = false
                end
            end
        end)
    end

    __SMITH.__SMITH_noclip_off = function()
        if noclip_conn then
            noclip_conn:Disconnect()
            noclip_conn = nil
        end

        for part, originalValue in pairs(noclip_saved) do
            if part and part.Parent then
                pcall(function()
                    part.CanCollide = originalValue
                end)
            end
        end
        table.clear(noclip_saved)
    end

    __SMITH.__SMITH_cframespeed_on = function()
        if cframespeed_conn then cframespeed_conn:Disconnect() end
        cframespeed_conn = RunService.Stepped:Connect(function()
            local h, hm = __SMITH_hrp(), __SMITH_hum()
            if S.cframespeed and h and hm and hm.MoveDirection.Magnitude > 0 then h.CFrame = h.CFrame + hm.MoveDirection * CFG.cframe_speed_val * 0.1 end
        end)
    end
    __SMITH.__SMITH_cframespeed_off = function() if cframespeed_conn then cframespeed_conn:Disconnect(); cframespeed_conn=nil end end

    RunService.Stepped:Connect(function()
        if S.walkwater then
            local h = __SMITH_hrp()
            if h and h.Position.Y < 1.5 then
                h.AssemblyLinearVelocity = Vector3.new(h.AssemblyLinearVelocity.X, 0, h.AssemblyLinearVelocity.Z)
                h.CFrame = CFrame.new(h.Position.X, 1.5, h.Position.Z)
            end
        end
    end)
    __SMITH.__SMITH_water_on = function() end
    __SMITH.__SMITH_water_off = function() end

    local freecam_conn, freecam_cf = nil, nil
    __SMITH.__SMITH_freecam_on = function()
        freecam_cf = Camera.CFrame; Camera.CameraType = Enum.CameraType.Scriptable
        if freecam_conn then freecam_conn:Disconnect() end
        freecam_conn = RunService.RenderStepped:Connect(function(dt)
            if not S.freecam then return end
            local cam = freecam_cf; local mv = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then mv += cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then mv -= cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then mv -= cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then mv += cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then mv -= Vector3.yAxis end
            if mv.Magnitude > 0 then freecam_cf = freecam_cf + mv.Unit * 60 * dt end
            Camera.CFrame = freecam_cf
        end)
    end
    __SMITH.__SMITH_freecam_off = function() if freecam_conn then freecam_conn:Disconnect(); freecam_conn=nil end; Camera.CameraType = Enum.CameraType.Custom end

    __SMITH.__SMITH_xray_clear = function() for _, o in ipairs(Workspace:GetDescendants()) do if o.Name=="__smith_xray" then o:Destroy() end end end
    __SMITH.__SMITH_xray_refresh = function()
        if not S.xray then __SMITH_xray_clear(); return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p~=LocalPlayer and p.Character then
                local h = p.Character:FindFirstChild("HumanoidRootPart")
                local hrp2 = __SMITH_hrp()
                if h and hrp2 and (h.Position - hrp2.Position).Magnitude < CFG.xray_max_dist then
                    for _, ch in ipairs(p.Character:GetChildren()) do if ch.Name=="__smith_xray" then return end end
                    local hl = Instance.new("Highlight"); hl.Name="__smith_xray"; hl.Adornee=p.Character
                    hl.FillColor=CFG.xray_fill; hl.OutlineColor=CFG.xray_color; hl.FillTransparency=0.65; hl.Parent=p.Character
                end
            end
        end
    end
    task.spawn(function() while task.wait(2) do if S.xray then __SMITH_xray_refresh() end end end)

    __SMITH.__SMITH_esp_clear = function() for _, m in ipairs(Workspace:GetDescendants()) do if m.Name=="__smith_esp" then m:Destroy() end end end
    __SMITH.__SMITH_esp_refresh = function()
        if not S.esp then __SMITH_esp_clear(); return end
        for _, p in ipairs(Players:GetPlayers()) do
            if p~=LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                local head = p.Character.Head
                local exists = false
                for _, c in ipairs(head:GetChildren()) do if c.Name=="__smith_esp" then exists=true break end end
                if not exists then
                    local bb = Instance.new("BillboardGui"); bb.Name="__smith_esp"; bb.Adornee=head; bb.Size=UDim2.new(0,180,0,28); bb.StudsOffset=Vector3.new(0,2.2,0); bb.AlwaysOnTop=true; bb.Parent=head
                    local l = Instance.new("TextLabel"); l.Size=UDim2.new(1,0,1,0); l.BackgroundTransparency=1; l.Font=Enum.Font.GothamBold; l.TextSize=13; l.TextColor3=Color3.fromRGB(255,220,90); l.Text=p.Name; l.Parent=bb
                end
            end
        end
    end

    local tracer_frames, tracer_gui, tracer_conn = {}, nil, nil
    __SMITH.__SMITH_tracer_clear = function()
        if tracer_conn then tracer_conn:Disconnect() end
        for _, f in pairs(tracer_frames) do f:Destroy() end
        tracer_frames = {}; if tracer_gui then tracer_gui:Destroy() end
    end
    __SMITH.__SMITH_tracer_start = function()
        __SMITH_tracer_clear()
        tracer_gui = __SMITH_mk("ScreenGui", {Name="__smith_tracers", ResetOnSpawn=false, IgnoreGuiInset=true, Parent=ui_parent})
        tracer_conn = RunService.RenderStepped:Connect(function()
            if not S.tracers or not tracer_gui then return end
            local origin = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
            for _, p in ipairs(Players:GetPlayers()) do
                if p~=LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local sp, on = Camera:WorldToViewportPoint(p.Character.HumanoidRootPart.Position)
                    if on then
                        local f = tracer_frames[p]
                        if not f then f = Instance.new("Frame"); f.BackgroundColor3=ACCENT; f.BorderSizePixel=0; f.AnchorPoint=Vector2.new(0.5,0.5); f.Parent=tracer_gui; tracer_frames[p]=f end
                        local d = Vector2.new(sp.X, sp.Y) - origin
                        f.Position = UDim2.new(0, origin.X + d.X/2, 0, origin.Y + d.Y/2); f.Size = UDim2.new(0, d.Magnitude, 0, 1.5); f.Rotation = math.deg(math.atan2(d.Y, d.X)); f.Visible = true
                    end
                end
            end
        end)
    end

    -- ============================================================
    -- SMART HIGHLIGHT & MONSTER ESP
    -- ============================================================
    local ore_state = {
        ores = false, ingots = false,
        fill_transparency = 0.55,
        color_ores = Color3.fromRGB(255,200,50),
        color_ingots = Color3.fromRGB(100,200,255),
        max_dist = 1000,
        through_walls = true,
        max_highlights = 50,
    }
    local ore_highlights = {}

    __SMITH.__SMITH__get_resource_type = function(part)
        if not part then return nil, nil end
        if __SMITH.__SMITH__is_ignored_ore
            and __SMITH.__SMITH__is_ignored_ore(part) then
            return nil, nil
        end

        local name = part.Name:lower()
        local parent = part.Parent
        local parent_name = parent and parent.Name:lower() or ""
        local grandparent_name = parent and parent.Parent and parent.Parent.Name:lower() or ""

        for key, color in pairs(RESOURCE_COLORS) do
            if name:find(key, 1, true) then
                local typ = (name:find("ingot") or name:find("bar") or name:find("brick")) and "ingot" or "ore"
                return typ, color
            end
        end
        if name:find("slime", 1, true) then return "ore", RESOURCE_COLORS.slime end

        if parent_name:find("ingot") or parent_name:find("bar") then
            for key, color in pairs(RESOURCE_COLORS) do
                if name:find(key, 1, true) or parent_name:find(key, 1, true) then return "ingot", color end
            end
            return "ingot", ore_state.color_ingots
        end
        if parent_name:find("gold") or parent_name:find("ore") or parent_name:find("resource") or parent_name:find("valuable") or parent_name:find("item") then
            for key, color in pairs(RESOURCE_COLORS) do
                if name:find(key, 1, true) or parent_name:find(key, 1, true) then return "ore", color end
            end
            return "ore", ore_state.color_ores
        end
        if grandparent_name:find("gold") or grandparent_name:find("ore") or grandparent_name:find("resource") then
            for key, color in pairs(RESOURCE_COLORS) do
                if name:find(key, 1, true) or grandparent_name:find(key, 1, true) then return "ore", color end
            end
            return "ore", ore_state.color_ores
        end
        return nil, nil
    end

    __SMITH.__SMITH__clear_ore_highlights = function()
        for _, hl in pairs(ore_highlights) do
            if hl and hl.Parent then hl:Destroy() end
        end
        ore_highlights = {}
    end

    __SMITH.__SMITH__update_ore_highlights = function()
        if not ore_state.ores and not ore_state.ingots then __SMITH__clear_ore_highlights(); return end
        local hrp2 = __SMITH_hrp()
        if not hrp2 then return end
        local candidates = {}
        local depth = ore_state.through_walls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded

        local function process_obj(obj)
            if obj:IsA("BasePart") then
                if obj.Transparency >= 0.95 or not obj:IsDescendantOf(Workspace) then return end
                local typ, color = __SMITH__get_resource_type(obj)
                if typ then
                    local want = (typ == "ore" and ore_state.ores) or (typ == "ingot" and ore_state.ingots)
                    if want then
                        local dist = (obj.Position - hrp2.Position).Magnitude
                        if dist <= ore_state.max_dist then
                            table.insert(candidates, {obj = obj, color = color, dist = dist})
                        end
                    end
                end
            elseif obj:IsA("Model") and obj.PrimaryPart then
                if obj.PrimaryPart.Transparency >= 0.95 or not obj:IsDescendantOf(Workspace) then return end
                local typ, color = __SMITH__get_resource_type(obj)
                if not typ then typ, color = __SMITH__get_resource_type(obj.PrimaryPart) end
                if typ then
                    local want = (typ == "ore" and ore_state.ores) or (typ == "ingot" and ore_state.ingots)
                    if want then
                        local dist = (obj:GetPivot().Position - hrp2.Position).Magnitude
                        if dist <= ore_state.max_dist then
                            table.insert(candidates, {obj = obj, color = color, dist = dist})
                        end
                    end
                end
            end
        end

        for _, child in ipairs(Workspace:GetDescendants()) do
            process_obj(child)
        end

        table.sort(candidates, function(a, b) return a.dist < b.dist end)
        local seen = {}
        local count = 0
        for _, cand in ipairs(candidates) do
            if count >= ore_state.max_highlights then break end
            local obj = cand.obj
            seen[obj] = true
            count = count + 1
            local hl = ore_highlights[obj]
            if not hl or not hl.Parent then
                hl = Instance.new("Highlight")
                hl.Name = "__smith_ore_hl"
                hl.Adornee = obj
                hl.Parent = obj
                ore_highlights[obj] = hl
            end
            hl.FillColor = cand.color
            hl.OutlineColor = cand.color
            hl.FillTransparency = ore_state.fill_transparency
            hl.OutlineTransparency = 0
            hl.DepthMode = depth
        end

        local stale = {}
        for part, hl in pairs(ore_highlights) do
            if not seen[part] or not part.Parent then stale[part] = hl end
        end
        for part, hl in pairs(stale) do
            if hl and hl.Parent then hl:Destroy() end
            ore_highlights[part] = nil
        end
    end

    task.spawn(function() while task.wait(0.5) do pcall(__SMITH__update_ore_highlights) end end)

    __SMITH.__SMITH__ore_on = function()    ore_state.ores = true;    __SMITH__update_ore_highlights() end
    __SMITH.__SMITH__ore_off = function()   ore_state.ores = false;   if not ore_state.ingots then __SMITH__clear_ore_highlights() else __SMITH__update_ore_highlights() end end
    __SMITH.__SMITH__ingot_on = function()  ore_state.ingots = true;  __SMITH__update_ore_highlights() end
    __SMITH.__SMITH__ingot_off = function() ore_state.ingots = false; if not ore_state.ores then __SMITH__clear_ore_highlights() else __SMITH__update_ore_highlights() end end
    __SMITH.__SMITH__walls_on = function()  ore_state.through_walls = true;  __SMITH__update_ore_highlights() end
    __SMITH.__SMITH__walls_off = function() ore_state.through_walls = false; __SMITH__update_ore_highlights() end

    -- Monster ESP
    local monster_highlights = {}
    __SMITH.__SMITH__clear_monster_esp = function()
        for _, hl in pairs(monster_highlights) do if hl and hl.Parent then hl:Destroy() end end
        monster_highlights = {}
    end

    __SMITH.__SMITH__update_monster_esp = function()
        if not S.monster_esp then __SMITH__clear_monster_esp(); return end
        local hrp2 = __SMITH_hrp()
        if not hrp2 then return end

        local active_monsters = {}
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
                if not Players:GetPlayerFromCharacter(obj) then
                    local m_hum = obj:FindFirstChildOfClass("Humanoid")
                    if m_hum and m_hum.Health > 0 then
                        local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso") or obj:FindFirstChild("UpperTorso") or obj.PrimaryPart
                        if root and root:IsDescendantOf(Workspace) then
                            local dist = (root.Position - hrp2.Position).Magnitude
                            if dist <= 1000 then
                                active_monsters[obj] = true
                            end
                        end
                    end
                end
            end
        end

        for m, hl in pairs(monster_highlights) do
            if not active_monsters[m] then
                if hl and hl.Parent then hl:Destroy() end
                monster_highlights[m] = nil
            end
        end

        for m, _ in pairs(active_monsters) do
            local hl = monster_highlights[m]
            if not hl or not hl.Parent then
                hl = Instance.new("Highlight")
                hl.Name = "__smith_monster_hl"
                hl.Adornee = m
                hl.FillColor = Color3.fromRGB(255, 0, 0)
                hl.OutlineColor = Color3.fromRGB(255, 50, 50)
                hl.FillTransparency = 0.5
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Parent = m
                monster_highlights[m] = hl
            end
        end
    end

    task.spawn(function() while task.wait(0.5) do pcall(__SMITH__update_monster_esp) end end)
    __SMITH.__SMITH__monster_esp_on = function() S.monster_esp = true; __SMITH__update_monster_esp() end
    __SMITH.__SMITH__monster_esp_off = function() S.monster_esp = false; __SMITH__clear_monster_esp() end

    -- ============================================================
    -- SMART AUTO FARM (ORE ONLY / NO SELLER TELEPORT)
    -- ============================================================
    local is_farming = false
    local farm_generation = 0
    local ignored_ores = {}
    local farm_collected = 0
    local farm_selling = false
    local ORE_BATCH_SIZE = 9
    local ORE_RETRY_COOLDOWN = 1.8
    local MONSTER_SAFE_RADIUS = 30

    __SMITH.__SMITH__get_ore_key = function(part)
        if not part then return nil end

        local node = part
        local ancestor = part.Parent

        -- Group the mesh/parts belonging to one ore into a single target.
        -- Prefer the nearest model with a mining detector or an ore-like name.
        while ancestor and ancestor ~= Workspace do
            if ancestor:IsA("Model") then
                local name = ancestor.Name:lower()
                local looksLikeOre =
                    name:find("ore", 1, true)
                    or name:find("ingot", 1, true)
                    or name:find("bar", 1, true)
                    or name:find("resource", 1, true)
                    or name:find("valuable", 1, true)
                    or name:find("gold", 1, true)
                    or name:find("copper", 1, true)
                    or name:find("iron", 1, true)
                    or name:find("diamond", 1, true)
                    or name:find("emerald", 1, true)
                    or name:find("ruby", 1, true)
                    or name:find("crystal", 1, true)
                    or name:find("amethyst", 1, true)
                    or name:find("slime", 1, true)

                local hasClick = ancestor:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
                local hasPrompt = ancestor:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil

                if looksLikeOre or hasClick or hasPrompt then
                    node = ancestor
                    break
                end
            end

            ancestor = ancestor.Parent
        end

        return node
    end

    __SMITH.__SMITH__get_ore_position = function(ore_key, fallback_part)
        if ore_key and ore_key:IsA("Model") then
            -- Prefer the actual detector host part; a model pivot may be offset.
            local click = ore_key:FindFirstChildWhichIsA("ClickDetector", true)
            if click and click.Parent and click.Parent:IsA("BasePart") then
                return click.Parent.Position
            end

            local prompt = ore_key:FindFirstChildWhichIsA("ProximityPrompt", true)
            if prompt and prompt.Parent and prompt.Parent:IsA("BasePart") then
                return prompt.Parent.Position
            end

            local primary = ore_key.PrimaryPart
            if primary and primary:IsA("BasePart") then
                return primary.Position
            end
        end

        if fallback_part and fallback_part:IsA("BasePart") then
            return fallback_part.Position
        end

        return nil
    end

    __SMITH.__SMITH__get_monster_positions = function()
        local positions = {}

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
                if not Players:GetPlayerFromCharacter(obj) then
                    local monsterHumanoid = obj:FindFirstChildOfClass("Humanoid")
                    local root = obj:FindFirstChild("HumanoidRootPart")
                        or obj:FindFirstChild("Torso")
                        or obj:FindFirstChild("UpperTorso")
                        or obj.PrimaryPart

                    if monsterHumanoid and monsterHumanoid.Health > 0
                        and root and root:IsA("BasePart") then
                        table.insert(positions, root.Position)
                    end
                end
            end
        end

        return positions
    end

    -- Never treat a player's character, equipped Tool, or anything held by a
    -- character as a world ore target.
    __SMITH.__SMITH__is_player_or_equipped_item = function(obj)
        if not obj then return true end

        local node = obj
        while node and node ~= Workspace do
            if node:IsA("Tool") then
                return true
            end

            if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then
                return true
            end

            node = node.Parent
        end

        -- Explicitly check every current character, including our own.
        for _, player in ipairs(Players:GetPlayers()) do
            local character = player.Character
            if character and (obj == character or obj:IsDescendantOf(character)) then
                return true
            end
        end

        return false
    end

    -- Exclude Crystallised/Crystallized Slime by actual item/model labels.
    -- The game may put the visible label in ToolTip, an attribute, a child,
    -- or an ancestor whose depth is greater than six.
    __SMITH.__SMITH__is_crystallized_slime_name = function(value)
        if value == nil then return false end
        local normalized = tostring(value):lower():gsub("[^%a]", "")
        return normalized:find("crystal", 1, true) ~= nil
            and normalized:find("slime", 1, true) ~= nil
    end

    __SMITH.__SMITH__is_ignored_ore = function(obj)
        if not obj then return false end

        local function matches_instance(instance)
            if not instance then return false end

            if __SMITH.__SMITH__is_crystallized_slime_name(instance.Name) then
                return true
            end

            if instance:IsA("Tool") then
                local ok, tip = pcall(function() return instance.ToolTip end)
                if ok and __SMITH.__SMITH__is_crystallized_slime_name(tip) then
                    return true
                end
            end

            for _, attributeName in ipairs({"DisplayName", "ItemName", "ResourceName", "ToolTip", "Tooltip"}) do
                local ok, attributeValue = pcall(function()
                    return instance:GetAttribute(attributeName)
                end)
                if ok and __SMITH.__SMITH__is_crystallized_slime_name(attributeValue) then
                    return true
                end
            end

            return false
        end

        -- Walk the complete ancestor chain rather than stopping at six levels.
        local node = obj
        local depth = 0
        while node and node ~= Workspace and depth < 64 do
            if matches_instance(node) then
                return true
            end
            node = node.Parent
            depth = depth + 1
        end

        -- Tool/model labels can be stored on nested child objects.
        if obj:IsA("Tool") or obj:IsA("Model") then
            for _, descendant in ipairs(obj:GetDescendants()) do
                if matches_instance(descendant) then
                    return true
                end
            end
        end

        return false
    end

    __SMITH.__SMITH__get_best_ore = function(player_pos, monster_positions)
        local best_target = nil
        local min_dist = math.huge
        local seen_ores = {}

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("BasePart")
                and obj.Transparency < 0.95
                and obj:IsDescendantOf(Workspace)
                and not __SMITH__is_player_or_equipped_item(obj)
                and not __SMITH__is_ignored_ore(obj) then

                local resource_type = __SMITH__get_resource_type(obj)
                if not resource_type then
                    local ancestor = obj.Parent
                    while ancestor and ancestor ~= Workspace and not resource_type do
                        resource_type = __SMITH__get_resource_type(ancestor)
                        ancestor = ancestor.Parent
                    end
                end

                if resource_type == "ore" or resource_type == "ingot" then
                    local ore_key = __SMITH.__SMITH__get_ore_key(obj)

                    if ore_key
                        and not __SMITH.__SMITH__is_ignored_ore(ore_key)
                        and not seen_ores[ore_key] then
                        seen_ores[ore_key] = true

                        local lastAttempt = ignored_ores[ore_key]
                        local coolingDown = lastAttempt
                            and (tick() - lastAttempt < ORE_RETRY_COOLDOWN)

                        if not coolingDown then
                            local ore_pos = __SMITH.__SMITH__get_ore_position(ore_key, obj)
                            if ore_pos then
                                local is_safe = true

                                for _, monster_pos in ipairs(monster_positions) do
                                    if (ore_pos - monster_pos).Magnitude < MONSTER_SAFE_RADIUS then
                                        is_safe = false
                                        break
                                    end
                                end

                                if is_safe then
                                    local dist = (ore_pos - player_pos).Magnitude
                                    if dist < min_dist then
                                        min_dist = dist
                                        best_target = {
                                            key = ore_key,
                                            part = obj,
                                            position = ore_pos,
                                            resource_type = resource_type,
                                        }
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        return best_target
    end

    -- ClickDetector-first ore interaction.
    -- The supplied v34 source mined through fireclickdetector; preserve that path.
    local FARM_AFTER_CLICK_DELAY = 0.10
    local FARM_FAILED_CLICK_RETRY = 0.4

    __SMITH.__SMITH__find_ore_interaction = function(target)
        if not target then return nil, nil end

        local containers = {}
        local seen = {}

        local function add_container(node)
            if node and node ~= Workspace and not seen[node]
                and (node:IsA("Model") or node:IsA("BasePart")) then
                seen[node] = true
                table.insert(containers, node)
            end
        end

        add_container(target.part)
        add_container(target.key)

        local node = target.part and target.part.Parent or (target.key and target.key.Parent)
        for _ = 1, 8 do
            if not node or node == Workspace then break end
            add_container(node)
            node = node.Parent
        end

        -- ClickDetector is the primary mining mechanism in the original script.
        for _, container in ipairs(containers) do
            if container.Parent then
                local click = container:FindFirstChildWhichIsA("ClickDetector", true)
                if click and click.Parent then
                    return nil, click
                end
            end
        end

        -- Prompt is only a fallback when no ClickDetector exists.
        for _, container in ipairs(containers) do
            if container.Parent then
                local prompt = container:FindFirstChildWhichIsA("ProximityPrompt", true)
                if prompt and prompt.Parent then
                    return prompt, nil
                end
            end
        end

        return nil, nil
    end

    __SMITH.__SMITH__activate_ore = function(target)
        local prompt, click = __SMITH.__SMITH__find_ore_interaction(target)

        if click then
            if typeof(fireclickdetector) == "function" then
                local ok, err = pcall(function()
                    fireclickdetector(click)
                end)
                if ok then return true end
                warn("[SMITH] fireclickdetector failed: " .. tostring(err))
            else
                warn("[SMITH] fireclickdetector is unavailable in this executor")
            end
        end

        if prompt and prompt.Enabled then
            if typeof(fireproximityprompt) == "function" then
                local ok = pcall(function()
                    fireproximityprompt(prompt)
                end)
                if ok then return true end
            end

            local ok = pcall(function()
                prompt:InputHoldBegin()
                task.wait(math.max(prompt.HoldDuration, 0))
                prompt:InputHoldEnd()
            end)
            return ok
        end

        return false
    end

    __SMITH.__SMITH__teleport_to_ore = function(target)
        local root = __SMITH_hrp()
        if not root or not target or not target.position then return false end

        -- Direct teleport to the detector host part. No lerp, tween, or flight.
        local destination = target.position + Vector3.new(0, 3, 0)

        target_pos = destination
        smooth_vel = Vector3.zero

        -- Preserve the character's current rotation; camera aiming is handled separately.
        root.CFrame = CFrame.new(destination) * (root.CFrame - root.Position)

        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero

        return true
    end

    __SMITH.__SMITH__aim_farm_camera = function(target_position)
        Camera = Workspace.CurrentCamera or Camera
        local root = __SMITH_hrp()
        if not Camera or not root or not target_position then return end

        Camera.CameraType = Enum.CameraType.Scriptable

        -- Keep the camera behind the character and look directly at the ore.
        local camera_position = root.Position - root.CFrame.LookVector * 8 + Vector3.new(0, 3.5, 0)
        Camera.CFrame = CFrame.lookAt(camera_position, target_position)
        Camera.Focus = CFrame.new(target_position)
    end

    __SMITH.__SMITH__restore_farm_camera = function()
        Camera = Workspace.CurrentCamera or Camera
        local currentHumanoid = __SMITH_hum()

        if Camera and Camera.CameraType == Enum.CameraType.Scriptable then
            Camera.CameraType = Enum.CameraType.Custom
        end
        if Camera and currentHumanoid then
            Camera.CameraSubject = currentHumanoid
        end
    end

    -- Count ore Tools currently held in Backpack or equipped on the character.
    -- This confirms collection more reliably than counting a successful click call.
    __SMITH.__SMITH__is_ore_inventory_tool = function(tool)
        if not tool or not tool:IsA("Tool") then return false end

        local name = tool.Name:lower()
        for _, blocked in ipairs({"pickaxe", "axe", "sword", "weapon", "shovel", "drill", "hammer"}) do
            if name:find(blocked, 1, true) then
                return false
            end
        end

        if __SMITH__is_ignored_ore(tool) then return false end

        local resourceType = __SMITH__get_resource_type(tool)
        return resourceType == "ore" or resourceType == "ingot"
    end

    -- Return exact ore Tool instances, Backpack first and equipped Tools second.
    -- Selling uses these references instead of assuming hotbar slots remain stable.
    __SMITH.__SMITH__get_inventory_ore_tools = function()
        local tools = {}
        local seen = {}

        local function scan(container)
            if not container then return end
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and not seen[item] and __SMITH__is_ore_inventory_tool(item) then
                    seen[item] = true
                    table.insert(tools, item)
                end
            end
        end

        scan(LocalPlayer:FindFirstChildOfClass("Backpack"))
        scan(LocalPlayer.Character)

        return tools
    end

    __SMITH.__SMITH__count_inventory_ore_tools = function()
        return #__SMITH.__SMITH__get_inventory_ore_tools()
    end

    __SMITH.__SMITH__find_scrap_seller = function()
        local root = __SMITH_hrp()
        local bestPrompt, bestPart = nil, nil
        local bestDistance = math.huge

        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("ProximityPrompt") and obj.Enabled then
                local actionText = tostring(obj.ActionText or ""):lower()
                local objectText = tostring(obj.ObjectText or ""):lower()

                local ancestorNames = ""
                local node = obj.Parent
                for _ = 1, 7 do
                    if not node or node == Workspace then break end
                    ancestorNames = ancestorNames .. " " .. node.Name:lower()
                    node = node.Parent
                end

                local isSellPrompt = actionText:find("sell", 1, true) ~= nil
                local isScrapPrompt =
                    actionText:find("scrap", 1, true) ~= nil
                    or objectText:find("scrap", 1, true) ~= nil
                    or ancestorNames:find("scrap", 1, true) ~= nil
                    or ancestorNames:find("recycler", 1, true) ~= nil

                if isSellPrompt and isScrapPrompt then
                    local parent = obj.Parent
                    local part = nil

                    if parent and parent:IsA("BasePart") then
                        part = parent
                    elseif parent then
                        part = parent:FindFirstAncestorWhichIsA("BasePart")
                    end

                    if part then
                        local distance = root and (part.Position - root.Position).Magnitude or 0
                        if distance < bestDistance then
                            bestDistance = distance
                            bestPrompt = obj
                            bestPart = part
                        end
                    end
                end
            end
        end

        return bestPrompt, bestPart
    end

    local HOTBAR_VIRTUAL_KEYS = {
        [1] = 0x31, [2] = 0x32, [3] = 0x33,
        [4] = 0x34, [5] = 0x35, [6] = 0x36,
        [7] = 0x37, [8] = 0x38, [9] = 0x39,
    }

    local HOTBAR_KEY_CODES = {
        [1] = Enum.KeyCode.One, [2] = Enum.KeyCode.Two, [3] = Enum.KeyCode.Three,
        [4] = Enum.KeyCode.Four, [5] = Enum.KeyCode.Five, [6] = Enum.KeyCode.Six,
        [7] = Enum.KeyCode.Seven, [8] = Enum.KeyCode.Eight, [9] = Enum.KeyCode.Nine,
    }

    __SMITH.__SMITH__press_hotbar_slot = function(slot)
        local virtualKey = HOTBAR_VIRTUAL_KEYS[slot]
        local keyCode = HOTBAR_KEY_CODES[slot]
        if not virtualKey or not keyCode then return false end

        if type(keypress) == "function" and type(keyrelease) == "function" then
            local ok = pcall(function()
                keypress(virtualKey)
                task.wait(0.08)
                keyrelease(virtualKey)
            end)
            if ok then return true end
        end

        local ok = pcall(function()
            local vim = game:GetService("VirtualInputManager")
            vim:SendKeyEvent(true, keyCode, false, game)
            task.wait(0.08)
            vim:SendKeyEvent(false, keyCode, false, game)
        end)

        return ok
    end

    __SMITH.__SMITH__activate_scrap_prompt = function(prompt)
        if not prompt or not prompt.Parent or not prompt.Enabled then
            return false
        end

        -- Prefer the executor's ProximityPrompt activation. This avoids
        -- reporting a successful E keypress when the game never received it.
        if type(fireproximityprompt) == "function" then
            local ok = pcall(function()
                fireproximityprompt(prompt)
            end)
            if ok then return true end
        end

        local holdTime = math.clamp(prompt.HoldDuration or 0, 0, 2) + 0.08

        local inputOk = pcall(function()
            prompt:InputHoldBegin()
            task.wait(holdTime)
            prompt:InputHoldEnd()
        end)
        if inputOk then return true end

        if type(keypress) == "function" and type(keyrelease) == "function" then
            local keyOk = pcall(function()
                keypress(0x45)
                task.wait(holdTime)
                keyrelease(0x45)
            end)
            if keyOk then return true end
        end

        return false
    end

    __SMITH.__SMITH__get_held_tool = function()
        local character = LocalPlayer.Character
        if not character then return nil end
        return character:FindFirstChildOfClass("Tool")
    end

    __SMITH.__SMITH__sell_nine_ores = function(generation, controlGeneration)
        if farm_selling then return false, 0 end

        local queue = __SMITH.__SMITH__farm_sale_queue
        if not queue or #queue == 0 then
            local availableTools = __SMITH.__SMITH__get_inventory_ore_tools()
            if #availableTools < ORE_BATCH_SIZE then
                warn("[SMITH] Sell waiting: inventory has fewer than 9 ore Tools.")
                return false, 0
            end

            queue = {}
            for i = 1, ORE_BATCH_SIZE do
                queue[i] = availableTools[i]
            end
            __SMITH.__SMITH__farm_sale_queue = queue
        end

        local sellerPrompt, sellerPart = __SMITH.__SMITH__find_scrap_seller()
        if not sellerPrompt or not sellerPart then
            warn("[SMITH] Scrap Recycler prompt 'Sell scrap metal' was not found.")
            return false, 0
        end

        farm_selling = true

        local function stillRunning()
            return farmControl.running
                and farmControl.generation == controlGeneration
                and S.autofarm
                and is_farming
                and generation == farm_generation
        end

        if not stillRunning() then
            farm_selling = false
            return false, 0
        end

        local function isInPlayerInventory(tool)
            if not tool then return false end
            local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
            local character = LocalPlayer.Character
            return (backpack and tool.Parent == backpack)
                or (character and tool.Parent == character)
        end

        local root = __SMITH_hrp()
        if not root then
            farm_selling = false
            return false, 0
        end

        if not stillRunning() then
            farm_selling = false
            return false, 0
        end

        -- Skip the trip if already standing beside the recycler.
        if (root.Position - sellerPart.Position).Magnitude > 7 then
            if not stillRunning() then
                farm_selling = false
                return false, 0
            end
            local destination = sellerPart.Position + Vector3.new(0, 2.5, 0)
            root.CFrame = CFrame.new(destination) * (root.CFrame - root.Position)
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end

        if not stillRunning() then
            farm_selling = false
            return false, 0
        end
        __SMITH__aim_farm_camera(sellerPart.Position)
        task.wait(0.12)
        if not stillRunning() then
            farm_selling = false
            return false, 0
        end

        local soldCount = 0
        local slotNumber = 0

        while #queue > 0 do
            if not stillRunning() then
                farm_selling = false
                return false, soldCount
            end

            if not sellerPrompt.Parent or not sellerPrompt.Enabled or not sellerPart.Parent then
                warn("[SMITH] Scrap Recycler prompt became unavailable.")
                break
            end

            local tool = queue[1]

            -- A queued item that has already left Backpack/Character was sold
            -- or removed by the game; drop it from the pending queue.
            if not isInPlayerInventory(tool) then
                table.remove(queue, 1)
                soldCount = soldCount + 1
                continue
            end

            slotNumber = slotNumber + 1
            local character = LocalPlayer.Character
            local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
            local humanoid = __SMITH_hum()

            if not character or not humanoid or not backpack then
                warn("[SMITH] Character/Backpack unavailable while selling.")
                break
            end

            -- Try the corresponding hotbar key, but never trust a successful
            -- keypress call alone. Verify the exact Tool is equipped.
            if slotNumber <= 9 then
                __SMITH.__SMITH__press_hotbar_slot(slotNumber)
                task.wait(0.04)
            end

            if tool.Parent == backpack then
                pcall(function()
                    humanoid:EquipTool(tool)
                end)
            end

            local equipDeadline = tick() + 0.75
            while tick() < equipDeadline and stillRunning() do
                if tool.Parent == character then break end
                task.wait(0.04)
            end

            if not stillRunning() then
                farm_selling = false
                return false, soldCount
            end

            if tool.Parent ~= character then
                -- One final direct equip attempt, then stop rather than
                -- clicking the recycler with the wrong item in hand.
                pcall(function()
                    humanoid:EquipTool(tool)
                end)
                task.wait(0.12)
            end

            if tool.Parent ~= character then
                warn("[SMITH] Could not equip exact ore Tool for sale: " .. tostring(tool.Name))
                break
            end

            local beforeCount = __SMITH__count_inventory_ore_tools()
            local activated = __SMITH.__SMITH__activate_scrap_prompt(sellerPrompt)

            if not activated then
                warn("[SMITH] Could not activate Scrap Recycler prompt.")
                break
            end

            -- Confirm the exact held Tool leaves the inventory. Do not advance
            -- to the next item merely because a keypress function returned.
            local sold = false
            local saleDeadline = tick() + 1.15

            while tick() < saleDeadline and stillRunning() do
                task.wait(0.05)
                local afterCount = __SMITH__count_inventory_ore_tools()

                if not isInPlayerInventory(tool) or afterCount < beforeCount then
                    sold = true
                    break
                end
            end

            if not sold and stillRunning() and sellerPrompt.Parent and sellerPrompt.Enabled then
                -- Retry once through ProximityPrompt API while the same Tool
                -- is still equipped. Do not send another hotbar key.
                if type(fireproximityprompt) == "function" then
                    pcall(function()
                        fireproximityprompt(sellerPrompt)
                    end)

                    local retryDeadline = tick() + 0.75
                    while tick() < retryDeadline and stillRunning() do
                        task.wait(0.05)
                        local afterCount = __SMITH__count_inventory_ore_tools()
                        if not isInPlayerInventory(tool) or afterCount < beforeCount then
                            sold = true
                            break
                        end
                    end
                end
            end

            if sold then
                table.remove(queue, 1)
                soldCount = soldCount + 1
                warn(string.format("[SMITH] Sold ore %d/%d.", soldCount, ORE_BATCH_SIZE))
                task.wait(0.06)
            else
                warn("[SMITH] Sale not confirmed for " .. tostring(tool.Name)
                    .. "; keeping it queued and stopping the batch.")
                break
            end
        end

        local completed = #queue == 0
        if completed then
            __SMITH.__SMITH__farm_sale_queue = nil
        else
            __SMITH.__SMITH__farm_sale_queue = queue
        end

        farm_selling = false

        if completed then
            warn("[SMITH] Nine-item Scrap Recycler batch completed.")
            return true, soldCount
        end

        warn(string.format("[SMITH] Sale paused after %d confirmed item(s); remaining items queued.", soldCount))
        return false, soldCount
    end

    __SMITH.__SMITH__autofarm_start = function()
        if is_farming then return end

        -- Farm uses controlled movement; disable conflicting movement modes.
        for _, featureId in ipairs({"fly", "noclip", "freecam"}) do
            if S[featureId] then
                set_feature(featureId, false)
                if paints[featureId] then paints[featureId](false) end
            end
        end

        __SMITH__restore_farm_camera()

        is_farming = true
        farm_generation = farm_generation + 1
        farmControl.generation = farmControl.generation + 1
        farmControl.running = true
        local this_generation = farm_generation
        local this_control_generation = farmControl.generation
        ignored_ores = {}
        farm_collected = 0
        farm_selling = false
        __SMITH.__SMITH__farm_sale_queue = nil

        task.spawn(function()
            while farmControl.running
                and farmControl.generation == this_control_generation
                and S.autofarm
                and is_farming
                and this_generation == farm_generation do
                local cycleOk, cycleError = pcall(function()
                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    local root = __SMITH_hrp()
                    local currentHumanoid = __SMITH_hum()

                    if not root or not currentHumanoid or currentHumanoid.Health <= 0 then
                        task.wait(0.75)
                        return
                    end

                    for oreKey, lastAttempt in pairs(ignored_ores) do
                        if not oreKey or not oreKey.Parent
                            or (tick() - lastAttempt) >= ORE_RETRY_COOLDOWN then
                            ignored_ores[oreKey] = nil
                        end
                    end

                    local pendingSale = __SMITH.__SMITH__farm_sale_queue
                    local actualOreCount = __SMITH__count_inventory_ore_tools()
                    farm_collected = actualOreCount

                    if (pendingSale and #pendingSale > 0) or actualOreCount >= ORE_BATCH_SIZE then
                        local sold = __SMITH__sell_nine_ores(this_generation, this_control_generation)
                        farm_collected = __SMITH__count_inventory_ore_tools()
                        if not sold then
                            task.wait(0.65)
                        end
                        return
                    end

                    local monsters = __SMITH.__SMITH__get_monster_positions()
                    local target = __SMITH.__SMITH__get_best_ore(root.Position, monsters)

                    if not target then
                        task.wait(0.55)
                        return
                    end

                    if not target.key or not target.key.Parent
                        or not target.part or not target.part.Parent
                        or __SMITH__is_player_or_equipped_item(target.part)
                        or __SMITH__is_player_or_equipped_item(target.key)
                        or __SMITH__is_ignored_ore(target.part)
                        or __SMITH__is_ignored_ore(target.key) then
                        task.wait(0.15)
                        return
                    end

                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    if not __SMITH.__SMITH__teleport_to_ore(target) then
                        task.wait(0.25)
                        return
                    end

                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    __SMITH__aim_farm_camera(target.position)
                    task.wait(0.08)

                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    if not target.key.Parent or not target.part.Parent then
                        ignored_ores[target.key] = nil
                        task.wait(0.1)
                        return
                    end

                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    local inventoryBefore = __SMITH__count_inventory_ore_tools()
                    local activated = __SMITH.__SMITH__activate_ore(target)

                    if activated then
                        local inventoryAfter = inventoryBefore
                        local waitUntil = tick() + 0.95

                        -- Poll quickly; stop as soon as the server adds the ore Tool.
                        while tick() < waitUntil and farmControl.running
                            and farmControl.generation == this_control_generation
                            and S.autofarm and is_farming
                            and this_generation == farm_generation do
                            task.wait(0.05)
                            inventoryAfter = __SMITH__count_inventory_ore_tools()
                            if inventoryAfter > inventoryBefore then
                                break
                            end
                        end

                        local gained = math.max(0, inventoryAfter - inventoryBefore)
                        farm_collected = inventoryAfter

                        if gained > 0 then
                            -- Keep a mined object out of the target list briefly if
                            -- the server leaves its visual model in Workspace.
                            ignored_ores[target.key] = tick() + 4
                            warn(string.format("[SMITH] Inventory: %d/%d ore Tools.",
                                farm_collected, ORE_BATCH_SIZE))
                        else
                            ignored_ores[target.key] = tick() - ORE_RETRY_COOLDOWN + FARM_FAILED_CLICK_RETRY
                            warn("[SMITH] Click fired but inventory did not gain an ore Tool: "
                                .. tostring(target.key.Name))
                        end
                    else
                        ignored_ores[target.key] = tick() - ORE_RETRY_COOLDOWN + FARM_FAILED_CLICK_RETRY
                        warn("[SMITH] Ore interaction did not fire: " .. tostring(target.key.Name))
                    end

                    task.wait(FARM_AFTER_CLICK_DELAY)

                    if not (farmControl.running
                        and farmControl.generation == this_control_generation
                        and S.autofarm and is_farming
                        and this_generation == farm_generation) then
                        return
                    end

                    -- Use the real inventory count, not a click-derived counter.
                    -- Once nine are present, stop mining and sell exactly those nine.
                    farm_collected = __SMITH__count_inventory_ore_tools()
                    if farm_collected >= ORE_BATCH_SIZE then
                        local sold = __SMITH__sell_nine_ores(this_generation, this_control_generation)
                        farm_collected = __SMITH__count_inventory_ore_tools()
                        if not sold then
                            task.wait(0.5)
                        end
                        return
                    end

                    if not target.key.Parent then
                        ignored_ores[target.key] = nil
                    end
                end)

                if not cycleOk then
                    warn("[SMITH] AutoFarm cycle error: " .. tostring(cycleError))
                    task.wait(0.5)
                end
            end

            if this_generation == farm_generation
                and farmControl.generation == this_control_generation then
                is_farming = false
                farmControl.running = false
            end
        end)
    end

    __SMITH.__SMITH__autofarm_stop = function()
        S.autofarm = false
        is_farming = false
        farmControl.running = false
        farmControl.generation = farmControl.generation + 1
        farm_generation = farm_generation + 1
        ignored_ores = {}
        farm_collected = 0
        farm_selling = false
        __SMITH.__SMITH__farm_sale_queue = nil

        __SMITH__restore_farm_camera()

        local root = __SMITH_hrp()
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end

    -- ============================================================

    local wire_saved = {}
    __SMITH.__SMITH_wire_on = function()
        for _, o in ipairs(Workspace:GetDescendants()) do
            if o:IsA("BasePart") and not o:IsDescendantOf(LocalPlayer.Character) then wire_saved[o] = o.Transparency; o.Transparency = 0.85 end
        end
    end
    __SMITH.__SMITH_wire_off = function()
        for o, t in pairs(wire_saved) do if o and o.Parent then o.Transparency = t end end; wire_saved = {}
    end

    local fb_snap, fog_snap, nv_cc = nil, nil, nil
    __SMITH.__SMITH_fb_on = function() fb_snap = {Ambient=Lighting.Ambient, Brightness=Lighting.Brightness, ClockTime=Lighting.ClockTime, FogEnd=Lighting.FogEnd}; Lighting.Ambient=CFG.fb_amb; Lighting.Brightness=CFG.fb_bri; Lighting.ClockTime=14; Lighting.FogEnd=1e6 end
    __SMITH.__SMITH_fb_off = function() if fb_snap then for k,v in pairs(fb_snap) do Lighting[k]=v end end end
    __SMITH.__SMITH_fog_on = function() fog_snap = {FogEnd=Lighting.FogEnd}; Lighting.FogEnd=1e6 end
    __SMITH.__SMITH_fog_off = function() if fog_snap then Lighting.FogEnd = fog_snap.FogEnd end end
    __SMITH.__SMITH_nv_on = function() nv_cc = Instance.new("ColorCorrectionEffect", Lighting); nv_cc.Brightness=0.15; nv_cc.Contrast=0.3; nv_cc.Saturation=-0.4; nv_cc.TintColor=Color3.fromRGB(150,200,150) end
    __SMITH.__SMITH_nv_off = function() if nv_cc then nv_cc:Destroy() end end
    __SMITH.__SMITH_af_on = function() antifall_conn = RunService.Heartbeat:Connect(function() local h=__SMITH_hrp(); if S.antifall and h and h.Position.Y < -50 then h.CFrame=CFrame.new(h.Position.X, 50, h.Position.Z); h.AssemblyLinearVelocity=Vector3.zero end end) end
    __SMITH.__SMITH_af_off = function() if antifall_conn then antifall_conn:Disconnect() end end

    __SMITH.__SMITH_fov_apply = function(v) Camera.FieldOfView = v end

    local hitbox_originals = {}
    __SMITH.__SMITH_hitbox_on = function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p~=LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                local h = p.Character.HumanoidRootPart; if not hitbox_originals[p] then hitbox_originals[p]=h.Size end
                h.Size=Vector3.new(6,6,6); h.Transparency=0.5; h.CanCollide=false
            end
        end
    end
    __SMITH.__SMITH_hitbox_off = function() for p,sz in pairs(hitbox_originals) do if p.Character then p.Character.HumanoidRootPart.Size=sz end end; hitbox_originals={} end

    local ac_running = false
    __SMITH.__SMITH_ac_start = function()
        if ac_running then return end; ac_running = true
        task.spawn(function()
            while S.autoclick and ac_running do
                pcall(function() if VirtualUser then VirtualUser:CaptureController(); VirtualUser:ClickButton1(Vector2.new(Mouse.X, Mouse.Y)) end end)
                task.wait(1 / CFG.click_rate)
            end
            ac_running = false
        end)
    end
    __SMITH.__SMITH_ac_stop = function() ac_running = false end
    __SMITH.__SMITH_afk_start = function() task.spawn(function() while S.antiafk do task.wait(60); pcall(function() if VirtualUser then VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end end) end end) end
    __SMITH.__SMITH_afk_stop = function() end

    __SMITH.__SMITH_tp_cursor = function() local h=__SMITH_hrp(); if h and Mouse then local hit = Mouse.Hit; if hit then h.CFrame = CFrame.new(hit.Position + Vector3.new(0,3,0)) end end end
    __SMITH.__SMITH_anchor_on = function() local h=__SMITH_hrp(); if h then h.Anchored=true end end
    __SMITH.__SMITH_anchor_off = function() local h=__SMITH_hrp(); if h then h.Anchored=false end end
    __SMITH.__SMITH_autorespawn_on = function() task.spawn(function() while S.autorespawn do task.wait(1); local hm=__SMITH_hum(); if hm and hm.Health<=0 then LocalPlayer:LoadCharacter() end end end) end
    __SMITH.__SMITH_autorespawn_off = function() end
    local spectate_target = nil
    __SMITH.__SMITH_spectate_on = function() if spectate_target and spectate_target.Character then Camera.CameraSubject = spectate_target.Character:FindFirstChildOfClass("Humanoid") end end
    __SMITH.__SMITH_spectate_off = function() local hm=__SMITH_hum(); if hm then Camera.CameraSubject=hm end end
    __SMITH.__SMITH_respawn_self = function() LocalPlayer:LoadCharacter() end
    __SMITH.__SMITH_ragdoll_on = function() local hm=__SMITH_hum(); if hm then hm:ChangeState(Enum.HumanoidStateType.Physics) end end
    __SMITH.__SMITH_ragdoll_off = function() local hm=__SMITH_hum(); if hm then hm:ChangeState(Enum.HumanoidStateType.GettingUp) end end

    local cartfly_conn, cartfly_model, cartfly_gyro, cartfly_vel, cartfly_weld
    __SMITH.__SMITH_get_my_cart = function() local c=LocalPlayer.Character; if c then local hm=c:FindFirstChildOfClass("Humanoid"); if hm and hm.SeatPart then return hm.SeatPart:FindFirstAncestorOfClass("Model") end end end
    __SMITH.__SMITH_cart_noclip_start = function() task.spawn(function() while S.cartnoclip do task.wait(0.1); local m=__SMITH_get_my_cart(); if m then for _,p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide=false end end end end end) end
    __SMITH.__SMITH_cart_noclip_stop = function() end
    __SMITH.__SMITH_cart_stab_start = function() task.spawn(function() while S.cartstab do task.wait(0.1); local m=__SMITH_get_my_cart(); if m then for _,p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Velocity = p.Velocity - Vector3.new(0, CFG.cart_stab_force*0.01, 0) end end end end end) end
    __SMITH.__SMITH_cart_stab_stop = function() end

    __SMITH.__SMITH_toggle_cart_fly = function()
        if S.cartfly then
            S.cartfly = false
            if cartfly_conn then cartfly_conn:Disconnect(); cartfly_conn = nil end
            if cartfly_gyro then cartfly_gyro:Destroy(); cartfly_gyro = nil end
            if cartfly_vel then cartfly_vel:Destroy(); cartfly_vel = nil end
            if cartfly_weld then cartfly_weld:Destroy(); cartfly_weld = nil end
            if cartfly_model then
                for _, p in ipairs(cartfly_model:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end
                cartfly_model = nil
            end
            local hm = __SMITH_hum()
            if hm then hm.PlatformStand = false; Camera.CameraSubject = hm; Camera.CameraType = Enum.CameraType.Custom end
        else
            local char = LocalPlayer.Character
            local hm = char and char:FindFirstChildOfClass("Humanoid")
            local seat = hm and hm.SeatPart
            local model = seat and seat:FindFirstAncestorOfClass("Model")
            if not model then return end
            local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
            if not root then return end
            S.cartfly = true; cartfly_model = model
            hm.Sit = false; hm.Jump = true; task.wait(0.1)
            local h = __SMITH_hrp()
            if h and hm then
                hm.PlatformStand = true
                h.CFrame = root.CFrame * CFrame.new(0, 2, 0)
                cartfly_weld = Instance.new("Weld")
                cartfly_weld.Part0 = root; cartfly_weld.Part1 = h
                cartfly_weld.C0 = root.CFrame:ToObjectSpace(h.CFrame)
                cartfly_weld.Parent = root
            end
            for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
            pcall(function() root:SetNetworkOwner(LocalPlayer) end)
            cartfly_gyro = Instance.new("BodyGyro"); cartfly_gyro.P = 9e4; cartfly_gyro.MaxTorque = Vector3.new(9e9,9e9,9e9); cartfly_gyro.CFrame = root.CFrame; cartfly_gyro.Parent = root
            cartfly_vel = Instance.new("BodyVelocity"); cartfly_vel.MaxForce = Vector3.new(9e9,9e9,9e9); cartfly_vel.Velocity = Vector3.zero; cartfly_vel.Parent = root
            Camera.CameraSubject = root; Camera.CameraType = Enum.CameraType.Custom
            cartfly_conn = RunService.RenderStepped:Connect(function()
                if not S.cartfly or not root.Parent then return end
                pcall(function() root:SetNetworkOwner(LocalPlayer) end)
                cartfly_gyro.CFrame = Camera.CFrame
                local mv = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then mv += Camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then mv -= Camera.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then mv -= Camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then mv += Camera.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then mv -= Vector3.yAxis end
                cartfly_vel.Velocity = mv.Magnitude > 0 and mv.Unit * CFG.cart_fly_speed or Vector3.zero
            end)
        end
    end

    local fx_folder = Instance.new("Folder", Workspace)
    fx_folder.Name = "__smith_fx"
    local fx_trail_p1, fx_trail_p2, fx_halo_part, fx_loop_conn

    __SMITH.__SMITH_start_fx_loop = function()
        if fx_loop_conn then return end
        fx_loop_conn = RunService.RenderStepped:Connect(function()
            local h = __SMITH_hrp(); if not h then return end
            local t = tick()
            if fx_trail_p1 and fx_trail_p1.Parent and fx_trail_p2 and fx_trail_p2.Parent then
                fx_trail_p1.CFrame = h.CFrame * CFrame.new(0, 1.5, 0)
                fx_trail_p2.CFrame = h.CFrame * CFrame.new(0, -1.5, 0)
            end
            if fx_halo_part and fx_halo_part.Parent and LocalPlayer.Character then
                local head = LocalPlayer.Character:FindFirstChild("Head")
                if head then fx_halo_part.CFrame = head.CFrame * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, t*2, 0) end
            end
        end)
    end
    __SMITH.__SMITH_make_fx_part = function(name)
        local p = Instance.new("Part"); p.Name="__fx_"..name; p.Size=Vector3.new(1,1,1); p.Transparency=1; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false; p.Anchored=true; p.Parent=fx_folder; return p
    end
    __SMITH.__SMITH_fx_trail_start = function()
        if not fx_trail_p1 or not fx_trail_p1.Parent then fx_trail_p1 = __SMITH_make_fx_part("trail1") end
        if not fx_trail_p2 or not fx_trail_p2.Parent then fx_trail_p2 = __SMITH_make_fx_part("trail2") end
        for _, c in ipairs(fx_trail_p1:GetChildren()) do c:Destroy() end
        for _, c in ipairs(fx_trail_p2:GetChildren()) do c:Destroy() end
        local a0 = Instance.new("Attachment", fx_trail_p1); local a1 = Instance.new("Attachment", fx_trail_p2)
        local tr = Instance.new("Trail", fx_trail_p1); tr.Attachment0=a0; tr.Attachment1=a1; tr.Lifetime=0.7; tr.Color=ColorSequence.new(ACCENT); tr.LightEmission=1
        __SMITH_start_fx_loop()
    end
    __SMITH.__SMITH_fx_trail_stop = function() if fx_trail_p1 then fx_trail_p1:Destroy(); fx_trail_p1=nil end; if fx_trail_p2 then fx_trail_p2:Destroy(); fx_trail_p2=nil end end
    __SMITH.__SMITH_fx_halo_start = function()
        if not fx_halo_part or not fx_halo_part.Parent then
            fx_halo_part = __SMITH_make_fx_part("halo"); fx_halo_part.Shape = Enum.PartType.Cylinder; fx_halo_part.Size = Vector3.new(0.2, 2.4, 2.4); fx_halo_part.Material = Enum.Material.Neon; fx_halo_part.Color = ACCENT; fx_halo_part.Transparency = 0
        end
        __SMITH_start_fx_loop()
    end
    __SMITH.__SMITH_fx_halo_stop = function() if fx_halo_part then fx_halo_part:Destroy(); fx_halo_part=nil end end
    __SMITH.__SMITH_fx_aura_start = function() local h=__SMITH_hrp(); if h then local em=Instance.new("ParticleEmitter", h); em.Name="__smith_aura"; em.Texture="rbxasset://textures/particles/sparkles_main.dds"; em.Color=ColorSequence.new(ACCENT); em.Rate=50 end end
    __SMITH.__SMITH_fx_aura_stop = function() local h=__SMITH_hrp(); if h then local a=h:FindFirstChild("__smith_aura"); if a then a:Destroy() end end end
    __SMITH.__SMITH_fx_glow_start = function() local h=__SMITH_hrp(); if h then local l=Instance.new("PointLight", h); l.Name="__smith_glow"; l.Color=ACCENT; l.Range=20; l.Brightness=3 end end
    __SMITH.__SMITH_fx_glow_stop = function() local h=__SMITH_hrp(); if h then local l=h:FindFirstChild("__smith_glow"); if l then l:Destroy() end end end
    __SMITH.__SMITH_fx_rainbow_start = function() __SMITH_fx_glow_start() end
    __SMITH.__SMITH_fx_rainbow_stop = function() __SMITH_fx_glow_stop() end
    __SMITH.__SMITH_char_neon_on = function() local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Material=Enum.Material.Neon end end end end
    __SMITH.__SMITH_char_neon_off = function() local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Material=Enum.Material.Plastic end end end end
    __SMITH.__SMITH_char_ff_on = function() local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Material=Enum.Material.ForceField; p.Transparency=0.5 end end end end
    __SMITH.__SMITH_char_ff_off = function() local c=LocalPlayer.Character; if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Material=Enum.Material.Plastic; p.Transparency=0 end end end end

    -- PERFORMANCE: reversible client-side rendering optimizations.
    -- No server/gameplay state is modified. Original local properties are saved
    -- once and restored when the corresponding option is disabled.
    __SMITH.__SMITH_perf_state = {
        flags = {low=false, shadows=false, particles=false, textures=false},
        saved = setmetatable({}, {__mode="k"}),
        workspaceConnection = nil,
        lightingConnection = nil,
        originalGlobalShadows = nil,
        originalTerrain = nil,
        originalQuality = nil,
    }

    __SMITH.__SMITH_perf_apply_instance = function(instance)
        local state = __SMITH.__SMITH_perf_state
        if not instance or not instance.Parent then return end

        -- Skip instances that have no graphics property managed by this module.
        if not (instance:IsA("BasePart") or instance:IsA("ParticleEmitter")
            or instance:IsA("Trail") or instance:IsA("Beam") or instance:IsA("Smoke")
            or instance:IsA("Fire") or instance:IsA("Sparkles") or instance:IsA("PostEffect")
            or instance:IsA("Decal") or instance:IsA("Texture") or instance:IsA("SurfaceAppearance")
            or instance:IsA("Atmosphere")) then return end

        -- Keep avatars and equipped items visually untouched.
        if __SMITH.__SMITH__is_player_or_equipped_item
            and __SMITH.__SMITH__is_player_or_equipped_item(instance) then
            return
        end

        local saved = state.saved[instance]
        if not saved then
            saved = {}
            state.saved[instance] = saved
        end

        local function set_saved(property, forced_value)
            if saved[property] == nil then
                local ok, original = pcall(function()
                    return instance[property]
                end)
                if ok then saved[property] = original end
            end

            if saved[property] ~= nil then
                local desired = forced_value
                if desired == "__SMITH_RESTORE__" then
                    desired = saved[property]
                end
                pcall(function()
                    if instance[property] ~= desired then instance[property] = desired end
                end)
            end
        end

        local low = state.flags.low
        local shadows = state.flags.shadows
        local particles = state.flags.particles
        local textures = state.flags.textures

        if instance:IsA("BasePart") then
            if low or shadows then
                set_saved("CastShadow", false)
            else
                set_saved("CastShadow", "__SMITH_RESTORE__")
            end
            if low then
                set_saved("Material", Enum.Material.Plastic)
                set_saved("Reflectance", 0)
            else
                set_saved("Material", "__SMITH_RESTORE__")
                set_saved("Reflectance", "__SMITH_RESTORE__")
            end
        end

        if instance:IsA("MeshPart") then
            if low then
                set_saved("RenderFidelity", Enum.RenderFidelity.Performance)
            else
                set_saved("RenderFidelity", "__SMITH_RESTORE__")
            end
            if textures then
                set_saved("TextureID", "")
            else
                set_saved("TextureID", "__SMITH_RESTORE__")
            end
        end

        if instance:IsA("ParticleEmitter")
            or instance:IsA("Trail")
            or instance:IsA("Beam")
            or instance:IsA("Smoke")
            or instance:IsA("Fire")
            or instance:IsA("Sparkles") then
            if low or particles then
                set_saved("Enabled", false)
            else
                set_saved("Enabled", "__SMITH_RESTORE__")
            end
        end

        if instance:IsA("PostEffect") then
            if low then
                set_saved("Enabled", false)
            else
                set_saved("Enabled", "__SMITH_RESTORE__")
            end
        end

        if instance:IsA("Decal") or instance:IsA("Texture") then
            if textures then
                set_saved("Transparency", 1)
            else
                set_saved("Transparency", "__SMITH_RESTORE__")
            end
        end

        if instance:IsA("SurfaceAppearance") then
            for _, property in ipairs({"ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap"}) do
                if textures then
                    set_saved(property, "")
                else
                    set_saved(property, "__SMITH_RESTORE__")
                end
            end
        end

        if instance:IsA("Atmosphere") and low then
            set_saved("Density", 0)
            set_saved("Haze", 0)
            set_saved("Glare", 0)
        elseif instance:IsA("Atmosphere") then
            set_saved("Density", "__SMITH_RESTORE__")
            set_saved("Haze", "__SMITH_RESTORE__")
            set_saved("Glare", "__SMITH_RESTORE__")
        end
    end

    __SMITH.__SMITH_perf_refresh = function()
        local state = __SMITH.__SMITH_perf_state
        local active = state.flags.low or state.flags.shadows
            or state.flags.particles or state.flags.textures

        if active then
            for _, instance in ipairs(Workspace:GetDescendants()) do
                __SMITH.__SMITH_perf_apply_instance(instance)
            end
            for _, instance in ipairs(Lighting:GetDescendants()) do
                __SMITH.__SMITH_perf_apply_instance(instance)
            end

            if state.originalGlobalShadows == nil then
                pcall(function()
                    state.originalGlobalShadows = Lighting.GlobalShadows
                end)
            end
            pcall(function()
                if state.flags.low or state.flags.shadows then
                    Lighting.GlobalShadows = false
                else
                    Lighting.GlobalShadows = state.originalGlobalShadows
                end
            end)

            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then
                if not state.originalTerrain then
                    state.originalTerrain = {}
                    for _, property in ipairs({"Decoration", "WaterWaveSize", "WaterWaveSpeed", "WaterReflectance"}) do
                        pcall(function()
                            state.originalTerrain[property] = terrain[property]
                        end)
                    end
                end
                pcall(function()
                    terrain.Decoration = not state.flags.low and (state.originalTerrain.Decoration ~= false)
                end)
                for _, property in ipairs({"WaterWaveSize", "WaterWaveSpeed", "WaterReflectance"}) do
                    if state.flags.low then
                        pcall(function() terrain[property] = 0 end)
                    elseif state.originalTerrain[property] ~= nil then
                        pcall(function() terrain[property] = state.originalTerrain[property] end)
                    end
                end
            end

            if state.flags.low then
                pcall(function()
                    local rendering = settings().Rendering
                    if state.originalQuality == nil then
                        state.originalQuality = rendering.QualityLevel
                    end
                    rendering.QualityLevel = Enum.QualityLevel.Level01
                end)
            elseif state.originalQuality ~= nil then
                pcall(function() settings().Rendering.QualityLevel = state.originalQuality end)
            end

            if not state.workspaceConnection then
                state.workspaceConnection = Workspace.DescendantAdded:Connect(function(instance)
                    if state.flags.low or state.flags.shadows or state.flags.particles or state.flags.textures then
                        __SMITH.__SMITH_perf_apply_instance(instance)
                    end
                end)
            end
            if not state.lightingConnection then
                state.lightingConnection = Lighting.DescendantAdded:Connect(function(instance)
                    if state.flags.low then
                        __SMITH.__SMITH_perf_apply_instance(instance)
                    end
                end)
            end
        else
            if state.workspaceConnection then
                state.workspaceConnection:Disconnect()
                state.workspaceConnection = nil
            end
            if state.lightingConnection then
                state.lightingConnection:Disconnect()
                state.lightingConnection = nil
            end

            for instance, properties in pairs(state.saved) do
                if instance and instance.Parent then
                    for property, original in pairs(properties) do
                        pcall(function() instance[property] = original end)
                    end
                end
                state.saved[instance] = nil
            end

            if state.originalGlobalShadows ~= nil then
                pcall(function() Lighting.GlobalShadows = state.originalGlobalShadows end)
                state.originalGlobalShadows = nil
            end

            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain and state.originalTerrain then
                for property, original in pairs(state.originalTerrain) do
                    pcall(function() terrain[property] = original end)
                end
                state.originalTerrain = nil
            end

            if state.originalQuality ~= nil then
                pcall(function() settings().Rendering.QualityLevel = state.originalQuality end)
                state.originalQuality = nil
            end
        end
    end

    __SMITH.__SMITH_perf_set_flag = function(flag, enabled)
        local state = __SMITH.__SMITH_perf_state
        if state.flags[flag] == nil then return false end
        state.flags[flag] = enabled == true
        __SMITH.__SMITH_perf_refresh()
        return true
    end

    __SMITH.__SMITH_perf_set_fps_cap = function(value)
        local cap = math.clamp(math.floor(tonumber(value) or 120), 30, 240)
        if type(setfpscap) ~= "function" then
            if __SMITH.__SMITH_toast then
                __SMITH.__SMITH_toast("FPS cap control is not available in this executor", RED)
            else
                warn("[SMITH] setfpscap is unavailable in this executor")
            end
            return false
        end

        local ok, err = pcall(function()
            setfpscap(cap)
        end)
        if not ok then
            warn("[SMITH] FPS cap error: " .. tostring(err))
            return false
        end
        if __SMITH.__SMITH_toast then
            __SMITH.__SMITH_toast("FPS cap set to " .. tostring(cap), ACCENT)
        end
        return true
    end

    -- PRISON LIFE: client-side adversarial modules for testing the owner's
    -- published experience. These are local client manipulations; server-side
    -- validation must still decide whether movement/combat actions are valid.
    local prisonAimConfig = {
        fov = 150,
        smooth = 0.22,
        teamCheck = false,
        requireVisible = true,
    }
    local prisonAimConnection = nil
    local prisonAimCircle = nil
    local prisonEsp = {
        enabled = false,
        entries = {},
        connections = {},
        updateConnection = nil,
    }
    local prisonNoclip = {
        connection = nil,
        saved = setmetatable({}, {__mode="k"}),
    }
    local prisonBlinkDistance = 18
    local prisonSafeCFrame = nil

    local function prison_flat_look()
        local camera = Workspace.CurrentCamera
        local look = camera and camera.CFrame.LookVector or Vector3.new(0, 0, -1)
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.001 then
            local root = __SMITH_hrp()
            flat = root and Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
        end
        return flat.Unit
    end

    local function prison_is_teammate(player)
        if not prisonAimConfig.teamCheck then return false end
        if not LocalPlayer.Team or not player.Team then return false end
        return player.Team == LocalPlayer.Team
    end

    local function prison_target_visible(character, targetPosition)
        if not prisonAimConfig.requireVisible then return true end
        local camera = Workspace.CurrentCamera
        if not camera then return false end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = {LocalPlayer.Character}
        local direction = targetPosition - camera.CFrame.Position
        local result = Workspace:Raycast(camera.CFrame.Position, direction, params)
        return result == nil or result.Instance:IsDescendantOf(character)
    end

    local function prison_get_aim_target()
        local camera = Workspace.CurrentCamera
        if not camera then return nil end
        local viewport = camera.ViewportSize
        local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
        local bestDistance = prisonAimConfig.fov
        local bestPart = nil

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and not prison_is_teammate(player) then
                local character = player.Character
                local humanoid = character and character:FindFirstChildOfClass("Humanoid")
                local part = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
                if humanoid and humanoid.Health > 0 and part then
                    local screen, onScreen = camera:WorldToViewportPoint(part.Position)
                    if onScreen and screen.Z > 0 then
                        local distance = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                        if distance < bestDistance and prison_target_visible(character, part.Position) then
                            bestDistance = distance
                            bestPart = part
                        end
                    end
                end
            end
        end

        return bestPart
    end

    __SMITH.__SMITH_prison_aim_on = function()
        if prisonAimConnection then prisonAimConnection:Disconnect(); prisonAimConnection = nil end
        if prisonAimCircle then
            prisonAimCircle.Visible = true
            prisonAimCircle.Size = UDim2.fromOffset(prisonAimConfig.fov * 2, prisonAimConfig.fov * 2)
        end

        prisonAimConnection = RunService.RenderStepped:Connect(function()
            if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return end
            local camera = Workspace.CurrentCamera
            local target = prison_get_aim_target()
            if not camera or not target then return end

            local origin = camera.CFrame.Position
            local desired = (target.Position - origin)
            if desired.Magnitude < 0.001 then return end
            local direction = camera.CFrame.LookVector:Lerp(desired.Unit, math.clamp(prisonAimConfig.smooth, 0.01, 1))
            if direction.Magnitude > 0.001 then
                camera.CFrame = CFrame.lookAt(origin, origin + direction.Unit)
            end
        end)
    end

    __SMITH.__SMITH_prison_aim_off = function()
        if prisonAimConnection then
            prisonAimConnection:Disconnect()
            prisonAimConnection = nil
        end
        if prisonAimCircle then prisonAimCircle.Visible = false end
    end

    __SMITH.__SMITH_prison_esp_clear_player = function(player)
        local entry = prisonEsp.entries[player]
        if not entry then return end
        if entry.highlight then pcall(function() entry.highlight:Destroy() end) end
        if entry.billboard then pcall(function() entry.billboard:Destroy() end) end
        prisonEsp.entries[player] = nil
    end

    local function prison_esp_attach(player)
        if not prisonEsp.enabled or player == LocalPlayer then return end
        __SMITH.__SMITH_prison_esp_clear_player(player)

        local character = player.Character
        if not character then return end
        local head = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
        if not head then return end

        local teamColor = ACCENT
        pcall(function() teamColor = player.TeamColor.Color end)

        local highlight = Instance.new("Highlight")
        highlight.Name = "SMITH_Prison_ESP"
        highlight.Adornee = character
        highlight.FillColor = teamColor
        highlight.OutlineColor = teamColor
        highlight.FillTransparency = 0.78
        highlight.OutlineTransparency = 0.05
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = character

        local billboard = Instance.new("BillboardGui")
        billboard.Name = "SMITH_Prison_PlayerInfo"
        billboard.Adornee = head
        billboard.Size = UDim2.fromOffset(190, 34)
        billboard.StudsOffset = Vector3.new(0, 2.8, 0)
        billboard.AlwaysOnTop = true
        billboard.Parent = ui_parent

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Font = Enum.Font.GothamBold
        label.TextSize = 11
        label.TextStrokeTransparency = 0.25
        label.TextColor3 = teamColor
        label.Text = player.DisplayName
        label.Parent = billboard

        prisonEsp.entries[player] = {
            character = character,
            highlight = highlight,
            billboard = billboard,
            label = label,
        }
    end

    __SMITH.__SMITH_prison_esp_on = function()
        if prisonEsp.enabled then return end
        prisonEsp.enabled = true

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                prison_esp_attach(player)
                table.insert(prisonEsp.connections, player.CharacterAdded:Connect(function()
                    task.wait(0.35)
                    if prisonEsp.enabled then prison_esp_attach(player) end
                end))
            end
        end

        table.insert(prisonEsp.connections, Players.PlayerAdded:Connect(function(player)
            table.insert(prisonEsp.connections, player.CharacterAdded:Connect(function()
                task.wait(0.35)
                if prisonEsp.enabled then prison_esp_attach(player) end
            end))
            task.defer(function()
                if prisonEsp.enabled then prison_esp_attach(player) end
            end)
        end))

        table.insert(prisonEsp.connections, Players.PlayerRemoving:Connect(function(player)
            __SMITH.__SMITH_prison_esp_clear_player(player)
        end))

        prisonEsp.updateConnection = RunService.Heartbeat:Connect(function()
            for player, entry in pairs(prisonEsp.entries) do
                if player.Parent ~= Players or player.Character ~= entry.character then
                    prison_esp_attach(player)
                else
                    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                    local myRoot = __SMITH_hrp()
                    if root and humanoid and myRoot and entry.label then
                        local distance = math.floor((root.Position - myRoot.Position).Magnitude + 0.5)
                        entry.label.Text = string.format("%s  |  %dst  |  %d HP",
                            player.DisplayName, distance, math.max(0, math.floor(humanoid.Health + 0.5)))
                    end
                end
            end
        end)
    end

    __SMITH.__SMITH_prison_esp_off = function()
        prisonEsp.enabled = false
        if prisonEsp.updateConnection then
            prisonEsp.updateConnection:Disconnect()
            prisonEsp.updateConnection = nil
        end
        for _, connection in ipairs(prisonEsp.connections) do
            pcall(function() connection:Disconnect() end)
        end
        table.clear(prisonEsp.connections)
        for player in pairs(prisonEsp.entries) do
            __SMITH.__SMITH_prison_esp_clear_player(player)
        end
    end

    __SMITH.__SMITH_prison_aim_team_on = function()
        prisonAimConfig.teamCheck = true
    end
    __SMITH.__SMITH_prison_aim_team_off = function()
        prisonAimConfig.teamCheck = false
    end
    __SMITH.__SMITH_prison_aim_walls_on = function()
        prisonAimConfig.requireVisible = false
    end
    __SMITH.__SMITH_prison_aim_walls_off = function()
        prisonAimConfig.requireVisible = true
    end

    __SMITH.__SMITH_prison_noclip_on = function()
        if prisonNoclip.connection then prisonNoclip.connection:Disconnect(); prisonNoclip.connection = nil end
        prisonNoclip.connection = RunService.Stepped:Connect(function()
            local character = LocalPlayer.Character
            if not character then return end
            for _, instance in ipairs(character:GetDescendants()) do
                if instance:IsA("BasePart") then
                    if prisonNoclip.saved[instance] == nil then
                        prisonNoclip.saved[instance] = instance.CanCollide
                    end
                    instance.CanCollide = false
                end
            end
        end)
    end

    __SMITH.__SMITH_prison_noclip_off = function()
        if prisonNoclip.connection then
            prisonNoclip.connection:Disconnect()
            prisonNoclip.connection = nil
        end
        for instance, original in pairs(prisonNoclip.saved) do
            if instance and instance.Parent then
                pcall(function() instance.CanCollide = original end)
            end
        end
        prisonNoclip.saved = setmetatable({}, {__mode="k"})
    end

    __SMITH.__SMITH_prison_blink = function()
        local root = __SMITH_hrp()
        if not root then return false end
        local direction = prison_flat_look()
        local destination = root.Position + direction * math.clamp(prisonBlinkDistance, 10, 30)
        root.CFrame = CFrame.lookAt(destination, destination + direction)
        root.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    __SMITH.__SMITH_prison_wall_escape = function()
        local root = __SMITH_hrp()
        if not root then return false end

        local direction = prison_flat_look()
        local origin = root.Position + Vector3.new(0, 1.5, 0)
        local remaining = 30
        local filter = {LocalPlayer.Character}
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = filter
        local foundWall = false

        for _ = 1, 20 do
            if remaining <= 0 then break end
            local result = Workspace:Raycast(origin, direction * remaining, params)
            if not result then
                origin = origin + direction * remaining
                remaining = 0
                break
            end

            if result.Instance and result.Instance.CanCollide then
                foundWall = true
            end

            table.insert(filter, result.Instance)
            params.FilterDescendantsInstances = filter

            local travelled = (result.Position - origin).Magnitude
            local advance = travelled + 0.2
            remaining = remaining - advance
            origin = result.Position + direction * 0.2
        end

        if not foundWall then
            __SMITH_toast("No collidable wall detected ahead", TXT_DIM)
            return false
        end

        local destination = origin + direction * 1.5
        local floorResult = Workspace:Raycast(
            destination + Vector3.new(0, 18, 0),
            Vector3.new(0, -70, 0),
            params
        )
        if floorResult then
            destination = Vector3.new(destination.X, floorResult.Position.Y + 3, destination.Z)
        else
            destination = Vector3.new(destination.X, root.Position.Y, destination.Z)
        end

        root.CFrame = CFrame.lookAt(destination, destination + direction)
        root.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    __SMITH.__SMITH_prison_save_safe = function()
        local root = __SMITH_hrp()
        if not root then return false end
        prisonSafeCFrame = root.CFrame
        return true
    end

    __SMITH.__SMITH_prison_return_safe = function()
        local root = __SMITH_hrp()
        if not root or not prisonSafeCFrame then return false end
        root.CFrame = prisonSafeCFrame
        root.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    local FEATURES = {
        { id="fly",        label="Fly",             tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_fly_start, off=__SMITH.__SMITH_fly_stop, persist=true },
        { id="speed",      label="Speed",           tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_speed_on, off=__SMITH.__SMITH_speed_off, persist=true },
        { id="jump",       label="Jump Power",      tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_jump_on, off=__SMITH.__SMITH_jump_off, persist=true },
        { id="infjump",    label="Infinite Jump",   tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_ij_on, off=__SMITH.__SMITH_ij_off, persist=true },
        { id="noclip",     label="Noclip",          tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_noclip_on, off=__SMITH.__SMITH_noclip_off, persist=true },
        { id="cframespeed",label="CFrame Speed",    tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_cframespeed_on, off=__SMITH.__SMITH_cframespeed_off, persist=true },
        { id="walkwater",  label="Walk on Water",   tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_water_on, off=__SMITH.__SMITH_water_off, persist=true },
        { id="freecam",    label="Freecam",         tab="Movement", section="MOVEMENT", on=__SMITH.__SMITH_freecam_on, off=__SMITH.__SMITH_freecam_off, persist=true },
        { id="sprint",     label="Sprint (Hold Shift)", tab="Movement", section="MOVEMENT", on=function() end, off=function() end },

        { id="xray",       label="XRay",            tab="Vision", section="ESP", on=__SMITH_xray_refresh, off=__SMITH_xray_clear, persist=true },
        { id="esp",        label="ESP Names",       tab="Vision", section="ESP", on=__SMITH_esp_refresh, off=__SMITH_esp_clear, persist=true },
        { id="tracers",    label="Tracers",         tab="Vision", section="ESP", on=__SMITH.__SMITH_tracer_start, off=__SMITH_tracer_clear, persist=true },
        { id="wireframe",  label="Wireframe",       tab="Vision", section="WORLD", on=__SMITH.__SMITH_wire_on, off=__SMITH.__SMITH_wire_off },
        { id="fullbright", label="Fullbright",      tab="Vision", section="WORLD", on=__SMITH.__SMITH_fb_on, off=__SMITH.__SMITH_fb_off },
        { id="nofog",      label="Remove Fog",      tab="Vision", section="WORLD", on=__SMITH.__SMITH_fog_on, off=__SMITH.__SMITH_fog_off },
        { id="nightvis",   label="Night Vision",    tab="Vision", section="WORLD", on=__SMITH.__SMITH_nv_on, off=__SMITH.__SMITH_nv_off },
        { id="antifall",   label="Anti-Fall",       tab="Vision", section="WORLD", on=__SMITH.__SMITH_af_on, off=__SMITH.__SMITH_af_off, persist=true },

        { id="cartnoclip", label="Cart Noclip",     tab="Cart", section="CART", on=__SMITH.__SMITH_cart_noclip_start, off=__SMITH.__SMITH_cart_noclip_stop, persist=true },
        { id="cartstab",   label="Stabilizer",      tab="Cart", section="CART", on=__SMITH.__SMITH_cart_stab_start, off=__SMITH.__SMITH_cart_stab_stop, persist=true },
        { id="cartfly",    label="Cart Fly",        tab="Cart", section="CART", on=function() end, off=function() end },

        { id="fatal_ores",   label="Highlight Ores",   tab="Apes", section="FATAL APES", on=__SMITH.__SMITH__ore_on,    off=__SMITH.__SMITH__ore_off,    persist=true },
        { id="fatal_ingots", label="Highlight Ingots", tab="Apes", section="FATAL APES", on=__SMITH.__SMITH__ingot_on,  off=__SMITH.__SMITH__ingot_off,  persist=true },
        { id="fatal_walls",  label="Through Walls",    tab="Apes", section="FATAL APES", on=__SMITH.__SMITH__walls_on,  off=__SMITH.__SMITH__walls_off,  persist=true },
        { id="autofarm",     label="Auto Farm Ores",   tab="Apes", section="FATAL APES", on=__SMITH.__SMITH__autofarm_start, off=__SMITH.__SMITH__autofarm_stop, persist=true },
        { id="monster_esp",  label="Monster ESP",      tab="Apes", section="MONSTERS",   on=__SMITH.__SMITH__monster_esp_on, off=__SMITH.__SMITH__monster_esp_off, persist=true },

        { id="prison_aim",       label="Aim Assist (hold RMB)", tab="PrisonLife", section="COMBAT", on=__SMITH.__SMITH_prison_aim_on, off=__SMITH.__SMITH_prison_aim_off },
        { id="prison_aim_team",  label="Aim Team Check",         tab="PrisonLife", section="COMBAT", on=__SMITH.__SMITH_prison_aim_team_on, off=__SMITH.__SMITH_prison_aim_team_off },
        { id="prison_aim_walls", label="Aim Through Walls",      tab="PrisonLife", section="COMBAT", on=__SMITH.__SMITH_prison_aim_walls_on, off=__SMITH.__SMITH_prison_aim_walls_off },
        { id="prison_esp",       label="Player ESP (through walls)", tab="PrisonLife", section="VISUALS", on=__SMITH.__SMITH_prison_esp_on, off=__SMITH.__SMITH_prison_esp_off },
        { id="prison_noclip",    label="Noclip",                  tab="PrisonLife", section="MOVEMENT", on=__SMITH.__SMITH_prison_noclip_on, off=__SMITH.__SMITH_prison_noclip_off, persist=true },

        { id="fx_aura",    label="Aura Particles",  tab="FX", section="PARTICLES", on=__SMITH.__SMITH_fx_aura_start, off=__SMITH.__SMITH_fx_aura_stop },
        { id="fx_trail",   label="Character Trail", tab="FX", section="TRAIL", on=__SMITH.__SMITH_fx_trail_start, off=__SMITH.__SMITH_fx_trail_stop },
        { id="fx_halo",    label="Halo",            tab="FX", section="TRAIL", on=__SMITH.__SMITH_fx_halo_start, off=__SMITH.__SMITH_fx_halo_stop },
        { id="fx_glow",    label="Glow Light",      tab="FX", section="LIGHT", on=__SMITH_fx_glow_start, off=__SMITH_fx_glow_stop },
        { id="fx_rainbow", label="Rainbow Aura",    tab="FX", section="LIGHT", on=__SMITH.__SMITH_fx_rainbow_start, off=__SMITH.__SMITH_fx_rainbow_stop },
        { id="char_neon",  label="Neon Body",       tab="FX", section="BODY", on=__SMITH.__SMITH_char_neon_on, off=__SMITH.__SMITH_char_neon_off, persist=true },
        { id="char_ff",    label="ForceField Body", tab="FX", section="BODY", on=__SMITH.__SMITH_char_ff_on, off=__SMITH.__SMITH_char_ff_off, persist=true },

        { id="hitbox",     label="Hitbox Expander", tab="Misc", section="COMBAT", on=__SMITH_hitbox_on, off=__SMITH.__SMITH_hitbox_off, persist=true },
        { id="autoclick",  label="Auto Clicker",    tab="Misc", section="COMBAT", on=__SMITH.__SMITH_ac_start, off=__SMITH.__SMITH_ac_stop, persist=true },
        { id="antiafk",    label="Anti-AFK",        tab="Misc", section="COMBAT", on=__SMITH.__SMITH_afk_start, off=__SMITH.__SMITH_afk_stop, persist=true },
        { id="anchor",     label="Anchor Self",     tab="Misc", section="WORLD", on=__SMITH.__SMITH_anchor_on, off=__SMITH.__SMITH_anchor_off, persist=true },
        { id="spectate",   label="Spectate Target", tab="Misc", section="WORLD", on=__SMITH.__SMITH_spectate_on, off=__SMITH.__SMITH_spectate_off, persist=true },
        { id="autorespawn",label="Auto Respawn",    tab="Misc", section="WORLD", on=__SMITH.__SMITH_autorespawn_on, off=__SMITH.__SMITH_autorespawn_off, persist=true },
        { id="ragdoll",    label="Ragdoll",         tab="Misc", section="WORLD", on=__SMITH.__SMITH_ragdoll_on, off=__SMITH.__SMITH_ragdoll_off, persist=true },

        { id="perf_low",       label="Low Graphics Mode", tab="Performance", section="OPTIMIZATION", on=function() __SMITH.__SMITH_perf_set_flag("low", true) end, off=function() __SMITH.__SMITH_perf_set_flag("low", false) end },
        { id="perf_shadows",   label="Disable Shadows",   tab="Performance", section="OPTIMIZATION", on=function() __SMITH.__SMITH_perf_set_flag("shadows", true) end, off=function() __SMITH.__SMITH_perf_set_flag("shadows", false) end },
        { id="perf_particles", label="Disable Particles", tab="Performance", section="OPTIMIZATION", on=function() __SMITH.__SMITH_perf_set_flag("particles", true) end, off=function() __SMITH.__SMITH_perf_set_flag("particles", false) end },
        { id="perf_textures",  label="Remove Textures",   tab="Performance", section="OPTIMIZATION", on=function() __SMITH.__SMITH_perf_set_flag("textures", true) end, off=function() __SMITH.__SMITH_perf_set_flag("textures", false) end },
    }
    local feat_by_id = {}
    for _, f in ipairs(FEATURES) do feat_by_id[f.id] = f; S[f.id] = false end
    S.fatal_walls = true

    set_feature = function(id, state)
        local f = feat_by_id[id]; if not f then return end
        S[id] = state
        local ok, err = pcall(state and f.on or f.off)
        if not ok then warn("[SMITH] "..id..": "..tostring(err)) end
    end


    -- Restore local aliases to the helper functions stored in __SMITH.
    __SMITH__aim_farm_camera = __SMITH.__SMITH__aim_farm_camera
    __SMITH__clear_monster_esp = __SMITH.__SMITH__clear_monster_esp
    __SMITH__clear_ore_highlights = __SMITH.__SMITH__clear_ore_highlights
    __SMITH__count_inventory_ore_tools = __SMITH.__SMITH__count_inventory_ore_tools
    __SMITH__get_resource_type = __SMITH.__SMITH__get_resource_type
    __SMITH__is_ignored_ore = __SMITH.__SMITH__is_ignored_ore
    __SMITH__is_ore_inventory_tool = __SMITH.__SMITH__is_ore_inventory_tool
    __SMITH__is_player_or_equipped_item = __SMITH.__SMITH__is_player_or_equipped_item
    __SMITH__restore_farm_camera = __SMITH.__SMITH__restore_farm_camera
    __SMITH__sell_nine_ores = __SMITH.__SMITH__sell_nine_ores
    __SMITH__update_monster_esp = __SMITH.__SMITH__update_monster_esp
    __SMITH__update_ore_highlights = __SMITH.__SMITH__update_ore_highlights
    __SMITH_corner = __SMITH.__SMITH_corner
    __SMITH_esp_clear = __SMITH.__SMITH_esp_clear
    __SMITH_esp_refresh = __SMITH.__SMITH_esp_refresh
    __SMITH_fx_glow_start = __SMITH.__SMITH_fx_glow_start
    __SMITH_fx_glow_stop = __SMITH.__SMITH_fx_glow_stop
    __SMITH_get_my_cart = __SMITH.__SMITH_get_my_cart
    __SMITH_hitbox_on = __SMITH.__SMITH_hitbox_on
    __SMITH_hrp = __SMITH.__SMITH_hrp
    __SMITH_hum = __SMITH.__SMITH_hum
    __SMITH_make_fx_part = __SMITH.__SMITH_make_fx_part
    __SMITH_mk = __SMITH.__SMITH_mk
    __SMITH_start_fx_loop = __SMITH.__SMITH_start_fx_loop
    __SMITH_tracer_clear = __SMITH.__SMITH_tracer_clear
    __SMITH_tween = __SMITH.__SMITH_tween
    __SMITH_xray_clear = __SMITH.__SMITH_xray_clear
    __SMITH_xray_refresh = __SMITH.__SMITH_xray_refresh

    local gui = __SMITH_mk("ScreenGui", {Name="__smith_client", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=999999, Parent=ui_parent})
    prisonAimCircle = __SMITH_mk("Frame", {
        Name="PrisonAimFOV",
        AnchorPoint=Vector2.new(0.5, 0.5),
        Position=UDim2.fromScale(0.5, 0.5),
        Size=UDim2.fromOffset(prisonAimConfig.fov * 2, prisonAimConfig.fov * 2),
        BackgroundTransparency=1,
        BorderSizePixel=0,
        Visible=false,
        ZIndex=20,
        Parent=gui
    })
    __SMITH_corner(prisonAimCircle, 999)
    local prisonAimStroke = __SMITH_mk("UIStroke", {
        Color=ACCENT,
        Thickness=1,
        Transparency=0.25,
        Parent=prisonAimCircle
    })
    local TABS = {"Main", "Combat", "Games", "Other"}
    local active_tab = "Main"
    local tab_buttons, tab_scrolls = {}, {} 

    local active_toasts, MAX_TOASTS = {}, 5

    __SMITH.__SMITH_toast = function(msg, color)
        local lbl = __SMITH_mk("TextLabel", {Size=UDim2.new(0, 260, 0, 30), Position=UDim2.new(1, 300, 1, -20), BackgroundColor3=BG_HEADER, TextColor3=color or TXT, Text=msg, Font=Enum.Font.GothamMedium, TextSize=12, TextTransparency=1, BackgroundTransparency=1, Parent=gui})
        __SMITH_corner(lbl, 2)
        table.insert(active_toasts, 1, {lbl=lbl})
        if #active_toasts > MAX_TOASTS then local old = table.remove(active_toasts); if old.lbl then old.lbl:Destroy() end end
        for i, t in ipairs(active_toasts) do __SMITH_tween(t.lbl, {Position=UDim2.new(1, -280, 1, -20 - (i-1)*36), TextTransparency=0, BackgroundTransparency=0.1}, 0.15) end
        task.delay(2, function()
            if lbl and lbl.Parent then __SMITH_tween(lbl, {TextTransparency=1, BackgroundTransparency=1}, 0.2); task.wait(0.25); lbl:Destroy() end
            for i, e in ipairs(active_toasts) do if e.lbl == lbl then table.remove(active_toasts, i); break end end
            for i, t in ipairs(active_toasts) do __SMITH_tween(t.lbl, {Position=UDim2.new(1, -280, 1, -20 - (i-1)*36)}, 0.15) end
        end)
    end
    __SMITH_toast = __SMITH.__SMITH_toast

    local main = __SMITH_mk("Frame", {Size=UDim2.new(0, 780, 0, 560), Position=UDim2.new(0, 50, 0, 50), BackgroundColor3=BG, BorderSizePixel=0, Parent=gui})
    local mainScale = __SMITH_mk("UIScale", {Scale=1, Parent=main})
    __SMITH_corner(main, 6)
    __SMITH_mk("UIStroke", {Color=Color3.fromRGB(82,70,118), Thickness=1, Transparency=0, Parent=main})

    local header = __SMITH_mk("Frame", {Size=UDim2.new(1, 0, 0, 42), BackgroundColor3=BG_HEADER, BorderSizePixel=0, Active=true, Parent=main})
    __SMITH_corner(header, 6)
    __SMITH_mk("TextLabel", {Size=UDim2.new(1, -110, 1, 0), Position=UDim2.new(0, 16, 0, 0), BackgroundTransparency=1, Font=Enum.Font.GothamMedium, TextSize=15, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left, Text="S M I T H     /     37.0     •     DRAG TO MOVE", Parent=header})

    local min_btn = __SMITH_mk("TextButton", {Size=UDim2.new(0, 28, 0, 26), Position=UDim2.new(1, -36, 0, 8), BackgroundColor3=BG_ELEM, Text="−", Font=Enum.Font.GothamMedium, TextColor3=TXT, AutoButtonColor=false, Parent=header})
    __SMITH_corner(min_btn, 4)
    local close_btn = __SMITH_mk("TextButton", {Size=UDim2.new(0, 28, 0, 26), Position=UDim2.new(1, -70, 0, 8), BackgroundColor3=BG_ELEM, Text="×", Font=Enum.Font.GothamMedium, TextColor3=TXT, AutoButtonColor=false, Parent=header})
    __SMITH_corner(close_btn, 4)

    local sidebar = __SMITH_mk("Frame", {Size=UDim2.new(0, 154, 1, -54), Position=UDim2.new(0, 8, 0, 46), BackgroundColor3=BG_HEADER, BorderSizePixel=0, Parent=main})
    __SMITH_corner(sidebar, 6)
    __SMITH_mk("UIStroke", {Color=Color3.fromRGB(76,65,109), Thickness=1, Transparency=0.2, Parent=sidebar})
    __SMITH_mk("TextLabel", {Size=UDim2.new(1,-16,0,20), Position=UDim2.fromOffset(8,8), BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=11, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Text="NAVIGATION", Parent=sidebar})
    local tab_bar = __SMITH_mk("Frame", {Size=UDim2.new(1, -16, 0, 168), Position=UDim2.new(0, 8, 0, 32), BackgroundTransparency=1, Parent=sidebar})
    __SMITH_mk("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, Padding=UDim.new(0, 6), Parent=tab_bar})
    for i, name in ipairs(TABS) do
        local btn = __SMITH_mk("TextButton", {Size=UDim2.new(1, 0, 0, 34), BackgroundColor3=BG_ELEM, Text=name, Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=TXT_DIM, AutoButtonColor=false, LayoutOrder=i, Parent=tab_bar})
        __SMITH_corner(btn, 4); tab_buttons[name] = btn
    end
    local favOnlyBtn = __SMITH_mk("TextButton", {Size=UDim2.new(1,-16,0,30), Position=UDim2.new(0,8,0,212), BackgroundColor3=BG_ELEM, Text="Favorites only  [OFF]", Font=Enum.Font.Gotham, TextSize=12, TextColor3=TXT_DIM, AutoButtonColor=false, Parent=sidebar})
    __SMITH_corner(favOnlyBtn,4)
    local searchBox = __SMITH_mk("TextBox", {Size=UDim2.new(1,-16,0,30), Position=UDim2.new(0,8,0,248), BackgroundColor3=BG_ELEM, BorderSizePixel=0, ClearTextOnFocus=false, Text="", PlaceholderText="Search features...", Font=Enum.Font.Gotham, TextSize=12, TextColor3=TXT, PlaceholderColor3=TXT_DIM, Parent=sidebar})
    __SMITH_corner(searchBox,4)
    local sideHint = __SMITH_mk("TextLabel", {Size=UDim2.new(1,-16,0,60), Position=UDim2.new(0,8,1,-86), BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=10, TextWrapped=true, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top, Text="Search filters visible controls. Star a row to add it to Favorites.", Parent=sidebar})

    __SMITH.__SMITH_footer = __SMITH_mk("TextLabel", {Size=UDim2.new(1,-16,0,20), Position=UDim2.new(0,8,1,-24), BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=10, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Text="INSERT / Menu", Parent=sidebar})
    local contentShell = __SMITH_mk("Frame", {Size=UDim2.new(1, -178, 1, -54), Position=UDim2.new(0, 170, 0, 46), BackgroundColor3=BG_HEADER, BorderSizePixel=0, Parent=main})
    __SMITH_corner(contentShell, 6)
    __SMITH_mk("UIStroke", {Color=Color3.fromRGB(76,65,109), Thickness=1, Transparency=0.2, Parent=contentShell})
    local content = __SMITH_mk("Frame", {Size=UDim2.new(1, -16, 1, -16), Position=UDim2.new(0, 8, 0, 8), BackgroundTransparency=1, Parent=contentShell})
    for _, name in ipairs(TABS) do
        local sc = __SMITH_mk("ScrollingFrame", {Size=UDim2.new(1, 0, 1, 0), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=4, ScrollBarImageColor3=ACCENT, CanvasSize=UDim2.new(0, 0, 0, 0), Visible=(name==active_tab), Parent=content})
        pcall(function() sc.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
        __SMITH_mk("UIListLayout", {Padding=UDim.new(0, 8), SortOrder=Enum.SortOrder.LayoutOrder, Parent=sc})
        __SMITH_mk("UIPadding", {PaddingTop=UDim.new(0, 8), PaddingBottom=UDim.new(0, 20), PaddingLeft=UDim.new(0, 2), PaddingRight=UDim.new(0, 2), Parent=sc})
        tab_scrolls[name] = sc
    end

    __SMITH.uiMeta = __SMITH.uiMeta or {}
    __SMITH.uiMeta.searchTargets = __SMITH.uiMeta.searchTargets or {}
    __SMITH.uiMeta.favorites = __SMITH.uiMeta.favorites or mouseEnv.__SMITH_UI_FAVORITES or {}
    __SMITH.uiMeta.favoriteButtons = __SMITH.uiMeta.favoriteButtons or {}
    local function saveUiFavorites()
        mouseEnv.__SMITH_UI_FAVORITES = __SMITH.uiMeta.favorites
    end
    local function isFavorite(id)
        return __SMITH.uiMeta.favorites[id] == true
    end
    local function toggleFavorite(id)
        __SMITH.uiMeta.favorites[id] = not __SMITH.uiMeta.favorites[id] or nil
        saveUiFavorites()
        if __SMITH.refreshFavoriteList then __SMITH.refreshFavoriteList() end
        if __SMITH.applySearchFilter then __SMITH.applySearchFilter() end
    end
    local function registerSearchTarget(frame, text, meta)
        table.insert(__SMITH.uiMeta.searchTargets, {frame=frame, text=(text or ""):lower(), meta=meta or {}})
    end

    __SMITH.uiMeta.searchText = ""
    __SMITH.uiMeta.favoritesOnly = false
    local function refreshFavOnlyButton()
        favOnlyBtn.Text = "Favorites only  [" .. (__SMITH.uiMeta.favoritesOnly and "ON" or "OFF") .. "]"
        favOnlyBtn.TextColor3 = __SMITH.uiMeta.favoritesOnly and ACCENT or TXT_DIM
    end
    __SMITH.applySearchFilter = function()
        local query = (__SMITH.uiMeta.searchText or ""):lower()
        for _, item in ipairs(__SMITH.uiMeta.searchTargets) do
            if item.frame and item.frame.Parent then
                local matched = (query == "" or item.text:find(query, 1, true) ~= nil)
                if __SMITH.uiMeta.favoritesOnly and item.meta and item.meta.id then
                    matched = matched and isFavorite(item.meta.id)
                end
                item.frame.Visible = matched
            end
        end
    end
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        __SMITH.uiMeta.searchText = searchBox.Text or ""
        __SMITH.applySearchFilter()
    end)
    favOnlyBtn.MouseButton1Click:Connect(function()
        __SMITH.uiMeta.favoritesOnly = not __SMITH.uiMeta.favoritesOnly
        refreshFavOnlyButton()
        __SMITH.applySearchFilter()
    end)
    refreshFavOnlyButton()

    __SMITH.__SMITH_games_ui = {
        current = "Home",
        pages = {}
    }

    for _, pageName in ipairs({"Fatal Apes", "Prison Life"}) do
        __SMITH.__SMITH_games_ui.pages[pageName] = __SMITH_mk("ScrollingFrame", {
            Size=UDim2.new(1, 0, 1, 0),
            BackgroundTransparency=1,
            BorderSizePixel=0,
            ScrollBarThickness=4,
            ScrollBarImageColor3=ACCENT,
            CanvasSize=UDim2.new(0, 0, 0, 0),
            Visible=false,
            Parent=content
        })
        pcall(function()
            __SMITH.__SMITH_games_ui.pages[pageName].AutomaticCanvasSize = Enum.AutomaticSize.Y
        end)
        __SMITH_mk("UIListLayout", {
            Padding=UDim.new(0, 6),
            SortOrder=Enum.SortOrder.LayoutOrder,
            Parent=__SMITH.__SMITH_games_ui.pages[pageName]
        })
        __SMITH_mk("UIPadding", {
            PaddingTop=UDim.new(0, 8),
            PaddingBottom=UDim.new(0, 20),
            PaddingLeft=UDim.new(0, 2),
            PaddingRight=UDim.new(0, 2),
            Parent=__SMITH.__SMITH_games_ui.pages[pageName]
        })
    end

    __SMITH.__SMITH_set_tab = function(name)
        active_tab = name
        local gamesHomeVisible = name == "Games" and __SMITH.__SMITH_games_ui.current == "Home"

        for n, sc in pairs(tab_scrolls) do
            if n == "Games" then
                sc.Visible = gamesHomeVisible
            else
                sc.Visible = (n == name)
            end
        end

        for pageName, page in pairs(__SMITH.__SMITH_games_ui.pages) do
            page.Visible = name == "Games" and __SMITH.__SMITH_games_ui.current == pageName
        end

        for n, btn in pairs(tab_buttons) do
            if n == name then btn.BackgroundColor3 = BG_ROW; btn.TextColor3 = ACCENT
            else btn.BackgroundColor3 = BG_ELEM; btn.TextColor3 = TXT_DIM end
        end
    end
    __SMITH_set_tab = __SMITH.__SMITH_set_tab
    for name, btn in pairs(tab_buttons) do
        btn.MouseButton1Click:Connect(function()
            if name == "Games" then
                __SMITH.__SMITH_games_ui.current = "Home"
            end
            __SMITH_set_tab(name)
        end)
    end

    __SMITH.__SMITH_add_section = function(scroll, name, order)
        local card = __SMITH_mk("Frame", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1, LayoutOrder=order, Parent=scroll})
        __SMITH_mk("TextLabel", {Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Font=Enum.Font.GothamMedium, TextSize=10, TextColor3=TXT_SECT, TextXAlignment=Enum.TextXAlignment.Left, Text="  "..name, Parent=card})
        return order + 1
    end
    __SMITH_add_section = __SMITH.__SMITH_add_section

    __SMITH.keyUI = {buttons={}, actions={}, actionOrder={}, labels={}}
    __SMITH.keyUI.register = function(id, label, callback)
        local K = __SMITH.keyUI
        if not K.actions[id] then table.insert(K.actionOrder,id) end
        K.actions[id]=callback; K.labels[id]=label
        return callback
    end
    __SMITH.__SMITH_build_row = function(scroll, feature, order)
        local row = __SMITH_mk("Frame", {Name=feature.id, Size=UDim2.new(1, 0, 0, 40), BackgroundColor3=BG_ROW, BorderSizePixel=0, LayoutOrder=order, Parent=scroll})
        __SMITH_corner(row, 4)
        __SMITH_mk("UIStroke", {Color=Color3.fromRGB(74, 63, 108), Thickness=1, Transparency=0.25, Parent=row})
        local dot = __SMITH_mk("Frame", {Size=UDim2.new(0, 8, 0, 8), Position=UDim2.new(0, 14, 0.5, -4), BackgroundColor3=Color3.fromRGB(92,84,118), Parent=row})
        __SMITH_corner(dot, 4)
        local textLabel = __SMITH_mk("TextLabel", {Size=UDim2.new(1, -220, 1, 0), Position=UDim2.new(0, 30, 0, 0), BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=13, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, Text=feature.label, Parent=row})
        local favBtn = __SMITH_mk("TextButton", {Size=UDim2.fromOffset(22, 22), Position=UDim2.new(1,-162,.5,-11), BackgroundColor3=BG_ELEM, BorderSizePixel=0, Text="☆", Font=Enum.Font.GothamMedium, TextSize=14, TextColor3=TXT_DIM, AutoButtonColor=false, ZIndex=3, Parent=row})
        __SMITH_corner(favBtn, 4)
        local bindId="feature:"..feature.id
        local bindBtn=__SMITH_mk("TextButton", {Size=UDim2.fromOffset(76,22), Position=UDim2.new(1,-134,.5,-11), BackgroundColor3=BG_ELEM, BorderSizePixel=0, Text="NONE", TextColor3=TXT_DIM, Font=Enum.Font.Code, TextSize=10, TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=3, Parent=row})
        __SMITH_corner(bindBtn,4)
        local tog = __SMITH_mk("Frame", {Size=UDim2.new(0, 34, 0, 18), Position=UDim2.new(1, -46, 0.5, -9), BackgroundColor3=TRACK_OFF, Parent=row})
        __SMITH_corner(tog, 9)
        local knob = __SMITH_mk("Frame", {Size=UDim2.new(0, 12, 0, 12), Position=UDim2.new(0, 3, 0, 3), BackgroundColor3=Color3.new(1,1,1), Parent=tog})
        __SMITH_corner(knob, 8)
        local click = __SMITH_mk("TextButton", {Size=UDim2.new(1, 0, 1, 0), BackgroundTransparency=1, Text="", Parent=row})
        local K=__SMITH.keyUI
        K.buttons[bindId]=K.buttons[bindId] or {}
        table.insert(K.buttons[bindId],bindBtn)
        K.labels[bindId]=feature.label
        bindBtn.MouseButton1Click:Connect(function()
            if K.capture then K.capture(bindId,scroll) end
        end)
        local function paintFav()
            local active=isFavorite(feature.id)
            favBtn.Text = active and "★" or "☆"
            favBtn.TextColor3 = active and ACCENT or TXT_DIM
        end
        favBtn.MouseButton1Click:Connect(function()
            toggleFavorite(feature.id)
            paintFav()
        end)
        local function paint(state)
            if state then __SMITH_tween(tog, {BackgroundColor3=ACCENT}, 0.1); __SMITH_tween(knob, {Position=UDim2.new(1,-15,0,3)}, 0.1); __SMITH_tween(dot, {BackgroundColor3=ACCENT}, 0.1)
            else __SMITH_tween(tog, {BackgroundColor3=TRACK_OFF}, 0.1); __SMITH_tween(knob, {Position=UDim2.new(0,3,0,3)}, 0.1); __SMITH_tween(dot, {BackgroundColor3=Color3.fromRGB(92,84,118)}, 0.1) end
        end
        paints[feature.id] = paint
        click.MouseButton1Click:Connect(function()
            local n = not S[feature.id]
            set_feature(feature.id, n)
            paint(n)
            if __SMITH.refreshFavoriteList then __SMITH.refreshFavoriteList() end
        end)
        paintFav()
        registerSearchTarget(row, feature.label .. " " .. feature.id .. " " .. tostring(feature.section or ""), {id=feature.id, type="feature"})
    end
    __SMITH_build_row = __SMITH.__SMITH_build_row

    do
        local moveConnection = UserInputService.InputChanged:Connect(function(input)
            local drag = __SMITH.uiSliderDrag
            if drag and input.UserInputType == Enum.UserInputType.MouseMovement then
                if main.Visible and drag.track.Parent then
                    drag.update(input.Position.X)
                else
                    __SMITH.uiSliderDrag = nil
                end
            end
        end)
        local endConnection = UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            local drag = __SMITH.uiSliderDrag
            __SMITH.uiSliderDrag = nil
            if drag and main.Visible and drag.track.Parent and drag.finish then drag.finish() end
        end)
        gui.Destroying:Connect(function()
            __SMITH.uiSliderDrag = nil
            moveConnection:Disconnect()
            endConnection:Disconnect()
        end)
    end
    __SMITH.__SMITH_build_slider = function(scroll, opts, order)
        local row = __SMITH_mk("Frame", {Size=UDim2.new(1, 0, 0, 52), BackgroundColor3=BG_ROW, BorderSizePixel=0, LayoutOrder=order, Parent=scroll})
        __SMITH_corner(row, 4)
        __SMITH_mk("UIStroke", {Color=Color3.fromRGB(74, 63, 108), Thickness=1, Transparency=0.25, Parent=row})
        __SMITH_mk("TextLabel", {Size=UDim2.new(1, -60, 0, 18), Position=UDim2.new(0, 12, 0, 7), BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left, Text=opts.label, Parent=row})
        local val_lbl = __SMITH_mk("TextLabel", {Size=UDim2.new(0, 50, 0, 18), Position=UDim2.new(1, -62, 0, 7), BackgroundTransparency=1, Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=ACCENT, TextXAlignment=Enum.TextXAlignment.Right, Text=tostring(opts.default), Parent=row})
        local track = __SMITH_mk("TextButton", {Size=UDim2.new(1, -24, 0, 6), Position=UDim2.new(0, 12, 0, 33), BackgroundColor3=TRACK_OFF, BorderSizePixel=0, Text="", AutoButtonColor=false, Parent=row})
        __SMITH_corner(track, 3)
        local init = (opts.default - opts.min) / (opts.max - opts.min)
        local fill = __SMITH_mk("Frame", {Size=UDim2.new(init, 0, 1, 0), BackgroundColor3=ACCENT, BorderSizePixel=0, Parent=track})
        __SMITH_corner(fill, 3)
        local knob = __SMITH_mk("Frame", {Size=UDim2.new(0, 10, 0, 14), Position=UDim2.new(init, -5, 0.5, -7), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, Parent=track})
        __SMITH_corner(knob, 6)
        local value = opts.default
        local function update(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            local raw = opts.min + (opts.max - opts.min) * rel
            local nextValue = math.clamp(math.floor(raw / opts.step + 0.5) * opts.step, opts.min, opts.max)
            if nextValue == value then return end
            value = nextValue
            local frac = (value - opts.min) / (opts.max - opts.min)
            fill.Size = UDim2.new(frac, 0, 1, 0)
            knob.Position = UDim2.new(frac, -5, 0.5, -7)
            val_lbl.Text = tostring(value)
            if opts.on_change then pcall(opts.on_change, value) end
        end
        track.MouseButton1Down:Connect(function()
            __SMITH.uiSliderDrag = {track=track, update=update, finish=function()
                if opts.on_release then pcall(opts.on_release, value) end
            end}
            update(UserInputService:GetMouseLocation().X)
        end)
        registerSearchTarget(row, opts.label, {type="slider"})
    end
    __SMITH_build_slider = __SMITH.__SMITH_build_slider

    -- Movement
    do
        local sc = tab_scrolls["Main"]; local o = 1
        o = __SMITH_add_section(sc, "TUNING", o)
        __SMITH_build_slider(sc, {label="Fly Speed", min=10, max=300, step=5, default=CFG.fly_speed, on_change=function(v) CFG.fly_speed=v end}, o); o=o+1
        __SMITH_build_slider(sc, {label="Walk Speed", min=16, max=200, step=2, default=CFG.speed_value, on_change=function(v) CFG.speed_value=v; if S.speed then local hm=__SMITH_hum(); if hm then hm.WalkSpeed=v end end end}, o); o=o+1
        __SMITH_build_slider(sc, {label="Jump Power", min=50, max=500, step=10, default=CFG.jump_power, on_change=function(v) CFG.jump_power=v; if S.jump then local hm=__SMITH_hum(); if hm then hm.JumpPower=v end end end}, o); o=o+1
        o = __SMITH_add_section(sc, "MOVEMENT", o)
        for _, f in ipairs(FEATURES) do if f.tab == "Movement" then __SMITH_build_row(sc, f, o); o=o+1 end end
    end

    -- Combat: existing visual and combat controls.
    do
        local sc = tab_scrolls["Combat"]; local o = 1
        o = __SMITH_add_section(sc, "VISION / ESP", o)
        for _, f in ipairs(FEATURES) do if f.tab == "Vision" and f.section == "ESP" then __SMITH_build_row(sc, f, o); o=o+1 end end
        o = __SMITH_add_section(sc, "COMBAT", o)
        for _, f in ipairs(FEATURES) do if f.tab == "Misc" and f.section == "COMBAT" and f.id ~= "antiafk" then __SMITH_build_row(sc, f, o); o=o+1 end end
    end

    -- Main: world and camera settings.
    do
        local sc = tab_scrolls["Main"]; local o = 100
        o = __SMITH_add_section(sc, "WORLD", o)
        for _, f in ipairs(FEATURES) do if f.tab == "Vision" and f.section == "WORLD" then __SMITH_build_row(sc, f, o); o=o+1 end end
        o = __SMITH_add_section(sc, "CAMERA", o)
        __SMITH_build_slider(sc, {label="FOV", min=40, max=120, step=1, default=CFG.fov, on_change=function(v) __SMITH.__SMITH_fov_apply(v) end}, o)
    end

    -- Cart
    do
        local sc = tab_scrolls["Main"]; local o = 200
        o = __SMITH_add_section(sc, "CART", o)
        local fly_btn = __SMITH_mk("TextButton", {Size=UDim2.new(1,0,0,42), BackgroundColor3=ACCENT, Text="FLY CART (EJECT)", Font=Enum.Font.GothamMedium, TextSize=13, TextColor3=Color3.new(0,0,0), AutoButtonColor=false, LayoutOrder=o, Parent=sc})
        __SMITH_corner(fly_btn, 2); o = o + 1
        fly_btn.MouseButton1Click:Connect(__SMITH.keyUI.register("action:cart","Cart Fly",function()
            __SMITH.__SMITH_toggle_cart_fly()
            if S.cartfly then fly_btn.Text = "STOP FLYING CART"; fly_btn.BackgroundColor3 = RED; fly_btn.TextColor3 = TXT
            else fly_btn.Text = "FLY CART (EJECT)"; fly_btn.BackgroundColor3 = ACCENT; fly_btn.TextColor3 = Color3.new(0,0,0) end
        end))
        for _, f in ipairs(FEATURES) do
            if f.tab == "Cart" and f.id ~= "cartfly" then __SMITH_build_row(sc, f, o); o=o+1 end
        end
        __SMITH_build_slider(sc, {label="Cart Speed", min=50, max=500, step=10, default=CFG.cart_fly_speed, on_change=function(v) CFG.cart_fly_speed=v end}, o); o=o+1
        __SMITH_build_slider(sc, {label="Stab Force", min=500, max=10000, step=100, default=CFG.cart_stab_force, on_change=function(v) CFG.cart_stab_force=v end}, o)
    end

    -- Games hub: select a game to open its isolated submenu.
    do
        local sc = tab_scrolls["Games"]
        local o = 1

        o = __SMITH_add_section(sc, "SELECT GAME", o)

        local fatalCard = __SMITH_mk("TextButton", {
            Name="Game_FatalApes",
            Size=UDim2.new(1, 0, 0, 66),
            BackgroundColor3=BG_ROW,
            Text="FATAL APES\nAutoFarm  •  Ore ESP  •  Monsters",
            Font=Enum.Font.GothamMedium,
            TextSize=13,
            TextColor3=TXT,
            TextWrapped=true,
            AutoButtonColor=false,
            LayoutOrder=o,
            Parent=sc
        })
        __SMITH_corner(fatalCard, 2)
        fatalCard.MouseButton1Click:Connect(function()
            __SMITH.__SMITH_games_ui.current = "Fatal Apes"
            __SMITH_set_tab("Games")
        end)
        o = o + 1

        local forestCard = __SMITH_mk("TextButton", {
            Name="Game_PrisonLife",
            Size=UDim2.new(1, 0, 0, 66),
            BackgroundColor3=BG_ROW,
            Text="PRISON LIFE\nSeparate game menu  •  Modules can be added here",
            Font=Enum.Font.GothamMedium,
            TextSize=12,
            TextColor3=TXT,
            TextWrapped=true,
            AutoButtonColor=false,
            LayoutOrder=o,
            Parent=sc
        })
        __SMITH_corner(forestCard, 2)
        forestCard.MouseButton1Click:Connect(function()
            __SMITH.__SMITH_games_ui.current = "Prison Life"
            __SMITH_set_tab("Games")
        end)
        o = o + 1

        local homeNote = __SMITH_mk("TextLabel", {
            Size=UDim2.new(1, 0, 0, 38),
            BackgroundTransparency=1,
            Font=Enum.Font.Gotham,
            TextSize=10,
            TextColor3=TXT_DIM,
            TextWrapped=true,
            TextXAlignment=Enum.TextXAlignment.Left,
            Text="Choose a game to open its own submenu. Game-specific options stay separate.",
            LayoutOrder=o,
            Parent=sc
        })

        -- Fatal Apes submenu: existing game-specific controls are moved here,
        -- rather than duplicated or removed.
        do
            local gameScroll = __SMITH.__SMITH_games_ui.pages["Fatal Apes"]
            local order = 1

            local back = __SMITH_mk("TextButton", {
                Size=UDim2.new(1, 0, 0, 34),
                BackgroundColor3=BG_ELEM,
                Text="←  BACK TO GAMES",
                Font=Enum.Font.GothamMedium,
                TextSize=11,
                TextColor3=TXT,
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(back, 2)
            back.MouseButton1Click:Connect(function()
                __SMITH.__SMITH_games_ui.current = "Home"
                __SMITH_set_tab("Games")
            end)
            order = order + 1

            order = __SMITH_add_section(gameScroll, "FATAL APES", order)
            for _, f in ipairs(FEATURES) do
                if f.tab == "Apes" and f.section == "FATAL APES" then
                    __SMITH_build_row(gameScroll, f, order)
                    order = order + 1
                end
            end

            order = __SMITH_add_section(gameScroll, "MONSTERS", order)
            for _, f in ipairs(FEATURES) do
                if f.tab == "Apes" and f.section == "MONSTERS" then
                    __SMITH_build_row(gameScroll, f, order)
                    order = order + 1
                end
            end

            order = __SMITH_add_section(gameScroll, "TUNING", order)
            __SMITH_build_slider(gameScroll, {
                label="Fill Transparency", min=0, max=1, step=0.05,
                default=ore_state.fill_transparency,
                on_change=function(v)
                    ore_state.fill_transparency=v
                    __SMITH__update_ore_highlights()
                end
            }, order)
            order = order + 1

            __SMITH_build_slider(gameScroll, {
                label="Max Distance", min=50, max=2000, step=50,
                default=ore_state.max_dist,
                on_change=function(v)
                    ore_state.max_dist=v
                    __SMITH__update_ore_highlights()
                end
            }, order)
            order = order + 1

            __SMITH_build_slider(gameScroll, {
                label="Highlight Limit", min=10, max=80, step=5,
                default=ore_state.max_highlights,
                on_change=function(v)
                    ore_state.max_highlights=v
                    __SMITH__update_ore_highlights()
                end
            }, order)
            order = order + 1

            order = __SMITH_add_section(gameScroll, "DEFAULT ORE COLOR", order)
            local oreColorRow = __SMITH_mk("Frame", {
                Size=UDim2.new(1, 0, 0, 38),
                BackgroundColor3=BG_ROW,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(oreColorRow, 2)
            __SMITH_mk("UIListLayout", {
                FillDirection=Enum.FillDirection.Horizontal,
                Padding=UDim.new(0, 5),
                HorizontalAlignment=Enum.HorizontalAlignment.Center,
                VerticalAlignment=Enum.VerticalAlignment.Center,
                Parent=oreColorRow
            })
            for _, preset in ipairs(ORE_COLOR_PRESETS) do
                local swatch = __SMITH_mk("TextButton", {
                    Size=UDim2.new(0, 32, 0, 24),
                    BackgroundColor3=preset.c,
                    Text="",
                    AutoButtonColor=false,
                    Parent=oreColorRow
                })
                __SMITH_corner(swatch, 2)
                swatch.MouseButton1Click:Connect(function()
                    ore_state.color_ores = preset.c
                    __SMITH__update_ore_highlights()
                end)
            end
            order = order + 1

            order = __SMITH_add_section(gameScroll, "DEFAULT INGOT COLOR", order)
            local ingotColorRow = __SMITH_mk("Frame", {
                Size=UDim2.new(1, 0, 0, 38),
                BackgroundColor3=BG_ROW,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(ingotColorRow, 2)
            __SMITH_mk("UIListLayout", {
                FillDirection=Enum.FillDirection.Horizontal,
                Padding=UDim.new(0, 5),
                HorizontalAlignment=Enum.HorizontalAlignment.Center,
                VerticalAlignment=Enum.VerticalAlignment.Center,
                Parent=ingotColorRow
            })
            for _, preset in ipairs(ORE_COLOR_PRESETS) do
                local swatch = __SMITH_mk("TextButton", {
                    Size=UDim2.new(0, 32, 0, 24),
                    BackgroundColor3=preset.c,
                    Text="",
                    AutoButtonColor=false,
                    Parent=ingotColorRow
                })
                __SMITH_corner(swatch, 2)
                swatch.MouseButton1Click:Connect(function()
                    ore_state.color_ingots = preset.c
                    __SMITH__update_ore_highlights()
                end)
            end
        end

        -- Prison Life submenu: a separate page ready for game-specific modules.
        do
            local gameScroll = __SMITH.__SMITH_games_ui.pages["Prison Life"]
            local order = 1

            local back = __SMITH_mk("TextButton", {
                Size=UDim2.new(1, 0, 0, 34),
                BackgroundColor3=BG_ELEM,
                Text="←  BACK TO GAMES",
                Font=Enum.Font.GothamMedium,
                TextSize=11,
                TextColor3=TXT,
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(back, 2)
            back.MouseButton1Click:Connect(function()
                __SMITH.__SMITH_games_ui.current = "Home"
                __SMITH_set_tab("Games")
            end)
            order = order + 1

            order = __SMITH_add_section(gameScroll, "COMBAT", order)
            for _, f in ipairs(FEATURES) do
                if f.tab == "PrisonLife" and f.section == "COMBAT" then
                    __SMITH_build_row(gameScroll, f, order)
                    order = order + 1
                end
            end

            order = __SMITH_add_section(gameScroll, "AIM SETTINGS", order)
            __SMITH_build_slider(gameScroll, {
                label="Aim FOV (pixels)",
                min=40, max=300, step=10, default=prisonAimConfig.fov,
                on_change=function(v)
                    prisonAimConfig.fov = v
                    if prisonAimCircle then prisonAimCircle.Size = UDim2.fromOffset(v * 2, v * 2) end
                end
            }, order)
            order = order + 1
            __SMITH_build_slider(gameScroll, {
                label="Aim Smoothness",
                min=0.05, max=0.8, step=0.05, default=prisonAimConfig.smooth,
                on_change=function(v) prisonAimConfig.smooth = v end
            }, order)
            order = order + 1

            order = __SMITH_add_section(gameScroll, "VISUALS", order)
            for _, f in ipairs(FEATURES) do
                if f.tab == "PrisonLife" and f.section == "VISUALS" then
                    __SMITH_build_row(gameScroll, f, order)
                    order = order + 1
                end
            end

            order = __SMITH_add_section(gameScroll, "MOVEMENT", order)
            for _, f in ipairs(FEATURES) do
                if f.tab == "PrisonLife" and f.section == "MOVEMENT" then
                    __SMITH_build_row(gameScroll, f, order)
                    order = order + 1
                end
            end
            __SMITH_build_slider(gameScroll, {
                label="Blink Distance (studs)",
                min=10, max=30, step=1, default=prisonBlinkDistance,
                on_change=function(v) prisonBlinkDistance = v end
            }, order)
            order = order + 1

            local blinkButton = __SMITH_mk("TextButton", {
                Name="PrisonBlinkForward",
                Size=UDim2.new(1, 0, 0, 38),
                BackgroundColor3=ACCENT,
                Text="BLINK FORWARD",
                Font=Enum.Font.GothamMedium,
                TextSize=11,
                TextColor3=Color3.new(0, 0, 0),
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(blinkButton, 2)
            blinkButton.MouseButton1Click:Connect(__SMITH.keyUI.register("action:blink","Prison Life / Blink Forward",function()
                if __SMITH.__SMITH_prison_blink() then
                    __SMITH_toast("Blink executed: " .. tostring(prisonBlinkDistance) .. " studs", ACCENT)
                else
                    __SMITH_toast("Character root not found", RED)
                end
            end))
            order = order + 1

            local wallButton = __SMITH_mk("TextButton", {
                Name="PrisonWallEscape",
                Size=UDim2.new(1, 0, 0, 38),
                BackgroundColor3=BG_ELEM,
                Text="WALL ESCAPE",
                Font=Enum.Font.GothamMedium,
                TextSize=11,
                TextColor3=TXT,
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(wallButton, 2)
            wallButton.MouseButton1Click:Connect(__SMITH.keyUI.register("action:wall","Prison Life / Wall Escape",function()
                if __SMITH.__SMITH_prison_wall_escape() then
                    __SMITH_toast("Wall escape executed", ACCENT)
                end
            end))
            order = order + 1

            order = __SMITH_add_section(gameScroll, "SAFE POSITION", order)
            local saveButton = __SMITH_mk("TextButton", {
                Size=UDim2.new(1, 0, 0, 34),
                BackgroundColor3=BG_ELEM,
                Text="SAVE SAFE POSITION",
                Font=Enum.Font.GothamMedium,
                TextSize=10,
                TextColor3=TXT,
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(saveButton, 2)
            saveButton.MouseButton1Click:Connect(__SMITH.keyUI.register("action:safe_save","Prison Life / Save Safe Position",function()
                if __SMITH.__SMITH_prison_save_safe() then
                    __SMITH_toast("Safe position saved", ACCENT)
                end
            end))
            order = order + 1

            local returnButton = __SMITH_mk("TextButton", {
                Size=UDim2.new(1, 0, 0, 34),
                BackgroundColor3=BG_ELEM,
                Text="RETURN TO SAFE POSITION",
                Font=Enum.Font.GothamMedium,
                TextSize=10,
                TextColor3=TXT,
                AutoButtonColor=false,
                LayoutOrder=order,
                Parent=gameScroll
            })
            __SMITH_corner(returnButton, 2)
            returnButton.MouseButton1Click:Connect(__SMITH.keyUI.register("action:safe_return","Prison Life / Return Safe Position",function()
                if __SMITH.__SMITH_prison_return_safe() then
                    __SMITH_toast("Returned to safe position", ACCENT)
                else
                    __SMITH_toast("Save a safe position first", RED)
                end
            end))
            order = order + 1

            local info = __SMITH_mk("TextLabel", {
                Size=UDim2.new(1, 0, 0, 42),
                BackgroundTransparency=1,
                Font=Enum.Font.Gotham,
                TextSize=10,
                TextColor3=TXT_DIM,
                TextWrapped=true,
                TextXAlignment=Enum.TextXAlignment.Left,
                Text="Client-side test modules. Use in your own private test server; the server must validate movement and combat independently.",
                LayoutOrder=order,
                Parent=gameScroll
            })
        end
    end

    -- Performance
    do
        local sc = tab_scrolls["Other"]; local o = 1
        o = __SMITH_add_section(sc, "OPTIMIZATION", o)
        for _, f in ipairs(FEATURES) do
            if f.tab == "Performance" then
                __SMITH_build_row(sc, f, o)
                o = o + 1
            end
        end

        o = __SMITH_add_section(sc, "FPS LIMIT", o)
        __SMITH_build_slider(sc, {
            label="FPS Cap (executor support required)",
            min=30, max=240, step=15, default=120,
            on_release=function(v) __SMITH.__SMITH_perf_set_fps_cap(v) end
        }, o)
        o = o + 1

        local note = __SMITH_mk("TextLabel", {
            Size=UDim2.new(1, 0, 0, 42),
            BackgroundTransparency=1,
            Font=Enum.Font.Gotham,
            TextSize=10,
            TextColor3=TXT_DIM,
            TextWrapped=true,
            TextXAlignment=Enum.TextXAlignment.Left,
            Text="Low Graphics reduces local visual effects. Raising the FPS cap does not create extra performance if the device is already GPU/CPU limited.",
            LayoutOrder=o,
            Parent=sc
        })
        o = o + 1

        local restore_btn = __SMITH_mk("TextButton", {
            Size=UDim2.new(1, 0, 0, 38),
            BackgroundColor3=BG_ELEM,
            Text="RESTORE ORIGINAL GRAPHICS",
            Font=Enum.Font.GothamMedium,
            TextSize=11,
            TextColor3=TXT,
            AutoButtonColor=false,
            LayoutOrder=o,
            Parent=sc
        })
        __SMITH_corner(restore_btn, 2)
        restore_btn.MouseButton1Click:Connect(__SMITH.keyUI.register("action:restore","Restore Graphics",function()
            for i,id in ipairs({"perf_low", "perf_shadows", "perf_particles", "perf_textures"}) do
                local wasOn=S[id]; S[id]=false
                __SMITH.__SMITH_perf_state.flags[({"low","shadows","particles","textures"})[i]]=false
                if wasOn and paints[id] then paints[id](false) end
            end
            __SMITH.__SMITH_perf_refresh()
            __SMITH_toast("Original graphics restored", ACCENT)
        end))
    end

    -- FX
    do
        local sc = tab_scrolls["Other"]; local o = 100
        o = __SMITH_add_section(sc, "FX", o)
        for _, f in ipairs(FEATURES) do if f.tab == "FX" then __SMITH_build_row(sc, f, o); o=o+1 end end
        o = __SMITH_add_section(sc, "THEME", o)
        local theme_row = __SMITH_mk("Frame", {Size=UDim2.new(1, 0, 0, 38), BackgroundColor3=BG_ROW, LayoutOrder=o, Parent=sc})
        __SMITH_corner(theme_row, 2)
        __SMITH_mk("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0, 5), HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center, Parent=theme_row})
        for _, t in ipairs(THEMES) do
            local sw = __SMITH_mk("TextButton", {Size=UDim2.new(0, 44, 0, 24), BackgroundColor3=t.c, Text=t.name, Font=Enum.Font.GothamMedium, TextSize=10, TextColor3=Color3.new(0,0,0), AutoButtonColor=false, Parent=theme_row})
            __SMITH_corner(sw, 2)
            sw.MouseButton1Click:Connect(function()
                local previousAccent = ACCENT
                ACCENT = t.c
                for _, sg in ipairs(ui_parent:GetChildren()) do
                    if sg.Name:sub(1,8) == "__smith_" then
                        for _, d in ipairs(sg:GetDescendants()) do pcall(function() if d.BackgroundColor3 == previousAccent then d.BackgroundColor3 = t.c end; if d.TextColor3 == previousAccent then d.TextColor3 = t.c end end) end
                    end
                end
            end)
        end
    end

    -- Misc
    do
        local sc = tab_scrolls["Other"]; local o = 200
        o = __SMITH_add_section(sc, "UTILITIES", o)
        for _, f in ipairs(FEATURES) do if f.id == "antiafk" then __SMITH_build_row(sc, f, o); o=o+1 end end
        o = __SMITH_add_section(sc, "WORLD", o)
        for _, f in ipairs(FEATURES) do if f.tab == "Misc" and f.section == "WORLD" then __SMITH_build_row(sc, f, o); o=o+1 end end
        o = __SMITH_add_section(sc, "WAYPOINTS", o)
        for i=1, 5 do
            local wrow = __SMITH_mk("Frame", {Size=UDim2.new(1,0,0,32), BackgroundTransparency=1, LayoutOrder=o, Parent=sc}); o=o+1
            local save = __SMITH_mk("TextButton", {Size=UDim2.new(0.48,0,1,0), BackgroundColor3=BG_ELEM, Text="Save WP "..i, Font=Enum.Font.GothamMedium, TextSize=10, TextColor3=TXT, AutoButtonColor=false, Parent=wrow})
            __SMITH_corner(save, 2)
            local tp = __SMITH_mk("TextButton", {Size=UDim2.new(0.48,0,1,0), Position=UDim2.new(0.52,0,0,0), BackgroundColor3=ACCENT, Text="TP WP "..i, Font=Enum.Font.GothamMedium, TextSize=10, TextColor3=Color3.new(0,0,0), AutoButtonColor=false, Parent=wrow})
            __SMITH_corner(tp, 2)
            save.MouseButton1Click:Connect(__SMITH.keyUI.register("action:wp_save_"..i,"Save WP "..i,function() if __SMITH.__SMITH_save_wp(i) then __SMITH_toast("WP "..i.." saved", ACCENT) end end))
            tp.MouseButton1Click:Connect(__SMITH.keyUI.register("action:wp_tp_"..i,"TP WP "..i,function() if __SMITH.__SMITH_tp_wp(i) then __SMITH_toast("TP to WP "..i, ACCENT) else __SMITH_toast("WP "..i.." empty", RED) end end))
        end
        o = __SMITH_add_section(sc, "TARGET", o)
        local plist = __SMITH_mk("ScrollingFrame", {Size=UDim2.new(1, 0, 0, 100), BackgroundColor3=BG_ROW, ScrollBarThickness=3, ScrollBarImageColor3=ACCENT, CanvasSize=UDim2.new(0,0,0,500), LayoutOrder=o, Parent=sc})
        __SMITH_corner(plist, 2)
        __SMITH_mk("UIListLayout", {Padding=UDim.new(0, 3), Parent=plist})
        o = o + 1
        task.spawn(function()
            while task.wait(3) do
                if tab_scrolls["Other"].Visible and plist.Parent then
                    for _, c in ipairs(plist:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer then
                            local b = __SMITH_mk("TextButton", {Size=UDim2.new(1,0,0,26), BackgroundColor3=BG_ELEM, Text=" "..p.Name, Font=Enum.Font.Gotham, TextSize=12, TextColor3=TXT, TextXAlignment=Enum.TextXAlignment.Left, AutoButtonColor=false, Parent=plist})
                            __SMITH_corner(b, 2)
                            b.MouseButton1Click:Connect(function() spectate_target = p; __SMITH_toast("target: "..p.Name, ACCENT) end)
                        end
                    end
                end
            end
        end)
    end

    -- v37.0.1: amethyst UI refresh with search, UI scale, keybind list, and favorites.
    do
        local V = {cross=false, hud=true, size=13, gap=20, thickness=1, dot=true,
            outline=false, color=Color3.fromRGB(101,239,145), opacity=100,
            hudAlpha=90, hudScale=100, hudPosition=1,
            keys={},
            capture=nil, bindButtons={}, connections={}, fps=0, avg=0, baseline=nil, samples={}, start=os.clock()}
        __SMITH.ui36 = V
        local defaultKeys={Menu=Enum.KeyCode.Insert,MenuAlt=Enum.KeyCode.RightControl,Cursor=Enum.KeyCode.L,
            HUD=Enum.KeyCode.F6,Crosshair=Enum.KeyCode.F7,Boost=Enum.KeyCode.F8}
        local keyOrder={"Menu","MenuAlt","Cursor","HUD","Crosshair","Boost"}
        local K=__SMITH.keyUI
        local keyLabels={Menu="Menu",MenuAlt="Menu (alternate)",Cursor="Cursor lock / unlock",HUD="HUD",Crosshair="Crosshair",Boost="FPS Boost"}
        local reserved={W=true,A=true,S=true,D=true,Space=true,LeftShift=true,RightShift=true,
            One=true,Two=true,Three=true,Four=true,Five=true,Six=true,Seven=true,Eight=true,Nine=true,Zero=true,
            Escape=true,Unknown=true,Return=true,Tab=true}
        local function resetKeys()
            V.keys=table.clone(defaultKeys)
        end
        local function isExtra(name)
            if type(name)~="string" then return false end
            if K.actions[name] then return true end
            local id=name:match("^feature:(.+)$")
            return id~=nil and K.buttons[name]~=nil and feat_by_id[id]~=nil
        end
        local function saveKeys()
            local names={}
            for name,key in pairs(V.keys) do names[name]=key.Name end
            mouseEnv.__SMITH_INTERFACE_KEYS=names
        end
        resetKeys()
        if type(mouseEnv.__SMITH_INTERFACE_KEYS)=="table" then
            local loaded,used={},{}
            local valid=true
            for _,name in ipairs(keyOrder) do
                local saved=mouseEnv.__SMITH_INTERFACE_KEYS[name]
                local ok,key=pcall(function() return Enum.KeyCode[saved or defaultKeys[name].Name] end)
                if not ok or not key or reserved[key.Name] or used[key] then valid=false; break end
                loaded[name]=key; used[key]=true
            end
            if valid then V.keys=loaded end
            local usedKeys={}
            for _,key in pairs(V.keys) do usedKeys[key]=true end
            for name,saved in pairs(mouseEnv.__SMITH_INTERFACE_KEYS) do
                if isExtra(name) and type(saved)=="string" then
                    local ok,key=pcall(function() return Enum.KeyCode[saved] end)
                    if ok and key and not reserved[key.Name] and key~=Enum.KeyCode.Backspace and not usedKeys[key] then
                        V.keys[name]=key; usedKeys[key]=true
                    end
                end
            end
        end
        local function connect(signal, callback)
            local c=signal:Connect(callback); table.insert(V.connections,c); return c
        end
        local function button(sc, label, order, cb)
            local b=__SMITH_mk("TextButton", {Size=UDim2.new(1,0,0,30), BackgroundColor3=BG_ELEM, BorderSizePixel=0,
                Text=label, Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=TXT, AutoButtonColor=false, LayoutOrder=order, Parent=sc})
            __SMITH_corner(b,2); b.MouseButton1Click:Connect(cb); return b
        end
        local function toggle(sc,label,key,order,refresh)
            local b
            local function paint() b.Text=label.."    ["..(V[key] and "ON" or "OFF").."]"; b.TextColor3=V[key] and ACCENT or TXT_DIM end
            b=button(sc,label,order,function() V[key]=not V[key]; refresh(); paint() end)
            paint(); return paint
        end
        local overlay=__SMITH_mk("Frame", {Name="StaticCrosshair", Size=UDim2.fromOffset(1,1), AnchorPoint=Vector2.new(.5,.5),
            Position=UDim2.fromScale(.5,.5), BackgroundTransparency=1, ZIndex=15, Visible=false, Parent=gui})
        local function crossParts(parent)
            local a={}
            for i=1,5 do
                local f=__SMITH_mk("Frame", {BorderSizePixel=0, BackgroundColor3=V.color, ZIndex=15, Parent=parent})
                local stroke=__SMITH_mk("UIStroke", {Color=Color3.new(0,0,0), Thickness=1, Enabled=false, Parent=f})
                a[i]={frame=f,stroke=stroke}
            end
            return a
        end
        local actual=crossParts(overlay)
        local sc=tab_scrolls.Combat
        local o=__SMITH_add_section(sc,"CROSSHAIR",-100)
        local preview=__SMITH_mk("Frame", {Size=UDim2.new(1,0,0,132), BackgroundColor3=BG_HEADER, BorderSizePixel=0, LayoutOrder=o, Parent=sc}); o=o+1
        __SMITH_mk("UIStroke", {Color=TRACK_OFF, Thickness=1, Parent=preview})
        __SMITH_mk("TextLabel", {Size=UDim2.new(1,-16,0,18), Position=UDim2.fromOffset(8,3), BackgroundTransparency=1,
            Text="PREVIEW", Font=Enum.Font.Code, TextSize=10, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Parent=preview})
        local center=__SMITH_mk("Frame", {Size=UDim2.fromOffset(1,1), AnchorPoint=Vector2.new(.5,.5), Position=UDim2.fromScale(.5,.52), BackgroundTransparency=1, Parent=preview})
        local sample=crossParts(center)
        local function draw(parts)
            local l,g,t=V.size,V.gap,V.thickness
            local positions={{-g-l,-t/2,l,t},{g,-t/2,l,t},{-t/2,-g-l,t,l},{-t/2,g,t,l},{-t/2,-t/2,t,t}}
            for i,item in ipairs(parts) do
                local p=positions[i]; local f=item.frame
                f.Position=UDim2.fromOffset(p[1],p[2]); f.Size=UDim2.fromOffset(p[3],p[4]); f.BackgroundColor3=V.color
                f.BackgroundTransparency=1-V.opacity/100; f.Visible=i~=5 or V.dot; item.stroke.Enabled=V.outline
                item.stroke.Transparency=1-V.opacity/100
            end
        end
        function V.refreshCross() overlay.Visible=V.cross; draw(actual); draw(sample) end
        V.paintCross=toggle(sc,"Static crosshair","cross",o,V.refreshCross); o=o+1
        toggle(sc,"Center dot","dot",o,V.refreshCross); o=o+1
        toggle(sc,"Outline","outline",o,V.refreshCross); o=o+1
        for _,spec in ipairs({{"Length","size",3,35},{"Gap","gap",0,24},{"Thickness","thickness",1,6},{"Opacity %","opacity",10,100}}) do
            local key=spec[2]
            __SMITH_build_slider(sc,{label=spec[1],min=spec[3],max=spec[4],step=1,default=V[key],on_change=function(v) V[key]=v; V.refreshCross() end},o); o=o+1
        end
        local colors=__SMITH_mk("Frame", {Size=UDim2.new(1,0,0,32), BackgroundColor3=BG_ROW, BorderSizePixel=0, LayoutOrder=o, Parent=sc})
        __SMITH_mk("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, HorizontalAlignment=Enum.HorizontalAlignment.Center, VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,8), Parent=colors})
        for _,c in ipairs({Color3.fromRGB(101,239,145),Color3.new(1,1,1),Color3.fromRGB(255,85,85),Color3.fromRGB(85,186,255),Color3.fromRGB(229,213,91),Color3.fromRGB(192,132,252)}) do
            local b=__SMITH_mk("TextButton", {Size=UDim2.fromOffset(28,18), BackgroundColor3=c, BorderSizePixel=0, Text="", Parent=colors})
            b.MouseButton1Click:Connect(function() V.color=c; V.refreshCross() end)
        end
        V.refreshCross()

        -- HUD uses measured frame count / elapsed time, not assumed one-second intervals.
        local hud=__SMITH_mk("Frame", {Name="HUD", Size=UDim2.fromOffset(232,76), AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-12,0,12),
            BackgroundColor3=BG_HEADER, BorderSizePixel=0, Parent=gui})
        __SMITH_mk("UIStroke", {Color=TRACK_OFF, Thickness=1, Parent=hud})
        local scale=__SMITH_mk("UIScale", {Scale=1,Parent=hud})
        local function hudLine(y,txt,col)
            return __SMITH_mk("TextLabel", {Size=UDim2.new(1,-16,0,20), Position=UDim2.fromOffset(8,y), BackgroundTransparency=1, Font=Enum.Font.Code,
                TextSize=12, TextColor3=col, TextXAlignment=Enum.TextXAlignment.Left, Text=txt, Parent=hud})
        end
        hudLine(5,"SMITH / SESSION",ACCENT)
        local line1=hudLine(26,"FPS --  |  Ping --",TXT)
        local line2=hudLine(47,"00:00:00  |  Speed --",TXT_DIM)
        function V.refreshHUD()
            hud.Visible=V.hud; hud.BackgroundTransparency=1-V.hudAlpha/100; scale.Scale=V.hudScale/100
            if V.hudPosition==1 then hud.AnchorPoint=Vector2.new(1,0); hud.Position=UDim2.new(1,-12,0,12)
            elseif V.hudPosition==2 then hud.AnchorPoint=Vector2.new(0,0); hud.Position=UDim2.fromOffset(12,12)
            else hud.AnchorPoint=Vector2.new(1,1); hud.Position=UDim2.new(1,-12,1,-12) end
            if V.refreshSampling then V.refreshSampling() end
        end
        sc=tab_scrolls.Other; o=__SMITH_add_section(sc,"HUD",-100)
        V.paintHUD=toggle(sc,"Show HUD","hud",o,V.refreshHUD); o=o+1
        __SMITH_build_slider(sc,{label="HUD scale %",min=70,max=140,step=5,default=100,on_change=function(v) V.hudScale=v; V.refreshHUD() end},o); o=o+1
        __SMITH_build_slider(sc,{label="HUD background %",min=0,max=100,step=5,default=90,on_change=function(v) V.hudAlpha=v; V.refreshHUD() end},o); o=o+1
        local posButton
        posButton=button(sc,"Position: Top right",o,function()
            V.hudPosition=V.hudPosition%3+1; posButton.Text="Position: "..({"Top right","Top left","Bottom right"})[V.hudPosition]; V.refreshHUD()
        end)
        V.refreshHUD()
        local elapsed,frames=0,0
        local function updateSample(dt)
            if not gui.Parent then return end
            elapsed=elapsed+dt; frames=frames+1
            if elapsed<1 then return end
            V.fps=math.floor(frames/math.max(elapsed,.001)+.5); elapsed=0; frames=0
            table.insert(V.samples,V.fps); if #V.samples>5 then table.remove(V.samples,1) end
            local sum=0; for _,f in ipairs(V.samples) do sum=sum+f end; V.avg=math.floor(sum/#V.samples+.5)
            if V.hud then
                local ping="--"; pcall(function() ping=tostring(math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()+.5)) end)
                local seconds=math.floor(os.clock()-V.start); local root=__SMITH_hrp(); local speed=root and root.AssemblyLinearVelocity.Magnitude or 0
                local text1=string.format("FPS %d  |  Ping %s ms",V.fps,ping)
                local text2=string.format("%02d:%02d:%02d  |  %.1f st/s",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60,speed)
                if line1.Text~=text1 then line1.Text=text1 end
                if line2.Text~=text2 then line2.Text=text2 end
            end
            if V.perfLabel and main.Visible and tab_scrolls.Other.Visible then
                local info=string.format("FPS %d   AVG %d   BASE %s   DELTA %s",V.fps,V.avg,V.baseline and tostring(V.baseline) or "--",V.baseline and string.format("%+d",V.avg-V.baseline) or "--")
                if V.perfLabel.Text~=info then V.perfLabel.Text=info end
            end
        end
        function V.refreshSampling()
            local needed=V.hud or (main.Visible and tab_scrolls.Other.Visible)
            if needed and not V.sampleConnection then
                elapsed=0; frames=0; table.clear(V.samples)
                V.sampleConnection=RunService.RenderStepped:Connect(updateSample)
            elseif not needed and V.sampleConnection then
                V.sampleConnection:Disconnect(); V.sampleConnection=nil
            end
        end
        connect(main:GetPropertyChangedSignal("Visible"),V.refreshSampling)
        connect(tab_scrolls.Other:GetPropertyChangedSignal("Visible"),V.refreshSampling)
        V.refreshSampling()
        -- Presets operate only on existing graphics settings; do one refresh per preset.
        local presetFlags={Balanced={false,true,false,false},Boost={true,true,true,false},Ultra={true,true,true,true},Original={false,false,false,false}}
        local ids={"perf_low","perf_shadows","perf_particles","perf_textures"}; local flags={"low","shadows","particles","textures"}
        function V.preset(name)
            local values=presetFlags[name]; if not values then return end
            local changed=false
            for i,id in ipairs(ids) do
                if S[id]~=values[i] or __SMITH.__SMITH_perf_state.flags[flags[i]]~=values[i] then
                    changed=true; S[id]=values[i]; __SMITH.__SMITH_perf_state.flags[flags[i]]=values[i]
                    if paints[id] then paints[id](values[i]) end
                end
            end
            if changed then __SMITH.__SMITH_perf_refresh() end
            __SMITH_toast("Graphics: "..name,ACCENT)
        end
        o=__SMITH_add_section(sc,"GRAPHICS PRESETS",-40)
        for _,name in ipairs({"Balanced","Boost","Ultra","Original"}) do
            local preset=name; button(sc,preset,o,function() V.preset(preset) end); o=o+1
        end
        V.perfLabel=__SMITH_mk("TextLabel",{Size=UDim2.new(1,0,0,24),BackgroundTransparency=1,Font=Enum.Font.Code,TextSize=11,TextColor3=TXT_DIM,Text="FPS --   AVG --   BASE --   DELTA --",LayoutOrder=o,Parent=sc}); o=o+1
        button(sc,"Record baseline FPS",o,function() if V.avg>0 then V.baseline=V.avg; __SMITH_toast("Baseline: "..V.avg.." FPS",ACCENT) end end)
        o=o+1

        o=__SMITH_add_section(sc,"UI SCALE",o)
        V.uiScale=100
        __SMITH_build_slider(sc,{label="UI scale %",min=80,max=135,step=5,default=100,on_change=function(v) V.uiScale=v; mainScale.Scale=v/100 end},o); o=o+1

        o=__SMITH_add_section(sc,"FAVORITES",o)
        local favoriteList = __SMITH_mk("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=o, Parent=sc})
        local favoriteLayout = __SMITH_mk("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder, Parent=favoriteList})
        o=o+1
        function __SMITH.refreshFavoriteList()
            for _,child in ipairs(favoriteList:GetChildren()) do if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end end
            local any=false
            for id,_ in pairs(__SMITH.uiMeta.favorites) do
                local feature=feat_by_id[id]
                if feature then
                    any=true
                    local btn=__SMITH_mk("TextButton", {Size=UDim2.new(1,0,0,30), BackgroundColor3=BG_ELEM, BorderSizePixel=0, Text=(S[id] and "[ON]  " or "[OFF]  ")..feature.label, Font=Enum.Font.Gotham, TextSize=12, TextColor3=S[id] and ACCENT or TXT, TextXAlignment=Enum.TextXAlignment.Left, AutoButtonColor=false, Parent=favoriteList})
                    __SMITH_corner(btn,4)
                    btn.MouseButton1Click:Connect(function()
                        set_feature(id, not S[id])
                        if paints[id] then paints[id](S[id]) end
                        __SMITH.refreshFavoriteList()
                    end)
                end
            end
            if not any then
                __SMITH_mk("TextLabel", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1, Text="No favorites yet. Use the star on a row.", Font=Enum.Font.Gotham, TextSize=12, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Parent=favoriteList})
            end
        end
        __SMITH.refreshFavoriteList()

        o=__SMITH_add_section(sc,"INTERFACE KEYBINDS",o)
        local rebuildKeyList
        local function refreshKeys()
            for name,b in pairs(V.bindButtons) do
                local key=V.keys[name]
                b.Text=(keyLabels[name] or K.labels[name]).."    ["..(V.capture==name and "PRESS KEY / ESC" or (key and key.Name or "NONE")).."]"
            end
            for name,buttons in pairs(K.buttons) do
                local key=V.keys[name]
                for _,b in ipairs(buttons) do
                    b.Text=V.capture==name and "PRESS KEY" or (key and key.Name or "NONE")
                    b.TextColor3=(V.capture==name or key) and ACCENT or TXT_DIM
                end
            end
            __SMITH.__SMITH_footer.Text=V.keys.Menu.Name.." / Menu    "..V.keys.Cursor.Name.." / Cursor    "..V.keys.HUD.Name.." / HUD"
            if rebuildKeyList then rebuildKeyList() end
        end
        local keyListFrame = __SMITH_mk("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, LayoutOrder=o, Parent=sc})
        __SMITH_mk("UIListLayout", {Padding=UDim.new(0,4), SortOrder=Enum.SortOrder.LayoutOrder, Parent=keyListFrame})
        rebuildKeyList = function()
            for _,child in ipairs(keyListFrame:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end
            for _,name in ipairs(keyOrder) do
                local key=V.keys[name]
                __SMITH_mk("TextLabel", {Size=UDim2.new(1,0,0,18), BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=11, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Text=(keyLabels[name] or name).."  —  "..(key and key.Name or "NONE"), Parent=keyListFrame})
            end
            for _,name in ipairs(K.actionOrder) do
                local key=V.keys[name]
                if key then
                    __SMITH_mk("TextLabel", {Size=UDim2.new(1,0,0,18), BackgroundTransparency=1, Font=Enum.Font.Code, TextSize=11, TextColor3=TXT_DIM, TextXAlignment=Enum.TextXAlignment.Left, Text=(K.labels[name] or name).."  —  "..key.Name, Parent=keyListFrame})
                end
            end
        end
        local function cancelCapture()
            V.capture=nil; V.capturePage=nil; refreshKeys(); rebuildKeyList(); if __SMITH.applySearchFilter then __SMITH.applySearchFilter() end
        end
        K.capture=function(name,page)
            V.capture=name; V.capturePage=page; refreshKeys()
            __SMITH_toast(isExtra(name) and "Press key / Backspace clears / Esc cancels" or "Press key / Esc cancels",ACCENT)
        end
        for _,name in ipairs(keyOrder) do
            local action=name; V.bindButtons[action]=button(sc,keyLabels[action],o,function() K.capture(action,sc) end); o=o+1
        end
        button(sc,"Reset interface keys",o,function()
            for name,key in pairs(defaultKeys) do
                for other,existing in pairs(V.keys) do if isExtra(other) and existing==key then V.keys[other]=nil end end
                V.keys[name]=key
            end
            saveKeys(); cancelCapture()
        end); o=o+1
        o=__SMITH_add_section(sc,"ACTION KEYBINDS",o)
        for _,name in ipairs(K.actionOrder) do
            local action=name; V.bindButtons[action]=button(sc,K.labels[action],o,function() K.capture(action,sc) end); o=o+1
        end
        button(sc,"Clear all feature / action keys",o,function()
            for name in pairs(V.keys) do if isExtra(name) then V.keys[name]=nil end end
            saveKeys(); cancelCapture()
        end)
        o=o+1
        o=__SMITH_add_section(sc,"KEYBIND LIST",o)
        keyListFrame.LayoutOrder = o
        o=o+1
        refreshKeys(); rebuildKeyList(); if __SMITH.applySearchFilter then __SMITH.applySearchFilter() end
        local function cancelHiddenCapture()
            if V.capture and (not main.Visible or not V.capturePage or not V.capturePage.Visible) then cancelCapture() end
        end
        connect(main:GetPropertyChangedSignal("Visible"),cancelHiddenCapture)
        for _,page in pairs(tab_scrolls) do connect(page:GetPropertyChangedSignal("Visible"),cancelHiddenCapture) end
        for _,page in pairs(__SMITH.__SMITH_games_ui.pages) do connect(page:GetPropertyChangedSignal("Visible"),cancelHiddenCapture) end
        mouseToggleConnection=connect(UserInputService.InputBegan,function(input,processed)
            if not gui.Parent or input.UserInputType~=Enum.UserInputType.Keyboard or UserInputService:GetFocusedTextBox() then return end
            local k=input.KeyCode
            if V.capture then
                if k==Enum.KeyCode.Escape then cancelCapture(); return end
                if k==Enum.KeyCode.Backspace and isExtra(V.capture) then V.keys[V.capture]=nil; saveKeys(); cancelCapture(); return end
                if processed then return end
                if reserved[k.Name] or k==Enum.KeyCode.Backspace then __SMITH_toast("Reserved game key",RED); return end
                for name,other in pairs(V.keys) do if name~=V.capture and k==other then __SMITH_toast("Key already assigned",RED); return end end
                V.keys[V.capture]=k; saveKeys(); cancelCapture(); return
            end
            if processed then return end
            if k==V.keys.Menu or k==V.keys.MenuAlt then main.Visible=not main.Visible
            elseif k==V.keys.Cursor then setMouseLocked(not mouseLocked)
            elseif k==V.keys.HUD then V.hud=not V.hud; V.refreshHUD(); V.paintHUD()
            elseif k==V.keys.Crosshair then V.cross=not V.cross; V.refreshCross(); V.paintCross()
            elseif k==V.keys.Boost then if S.perf_low then V.preset("Original") else V.preset("Boost") end
            else
                for name,key in pairs(V.keys) do
                    if k==key and isExtra(name) then
                        local action=K.actions[name]
                        if action then
                            local ok,err=pcall(action)
                            if not ok then warn("[SMITH] Keybind "..name..": "..tostring(err)) end
                        else
                            local id=name:match("^feature:(.+)$")
                            if id and feat_by_id[id] then
                                set_feature(id,not S[id])
                                if paints[id] then paints[id](S[id]) end
                                if __SMITH.refreshFavoriteList then __SMITH.refreshFavoriteList() end
                            end
                        end
                        break
                    end
                end
            end
        end)
        mouseEnv.__SMITH_MOUSE_TOGGLE_CONN=mouseToggleConnection
        function V.cleanup()
            if V.sampleConnection then V.sampleConnection:Disconnect(); V.sampleConnection=nil end
            for _,c in ipairs(V.connections) do c:Disconnect() end
            table.clear(V.connections)
        end
        gui.Destroying:Connect(V.cleanup)
    end

    for id, p in pairs(paints) do pcall(p, S[id]) end

    __SMITH_set_tab(active_tab)

    -- Drag the window from any free part of the title bar; ignore the two buttons.
    local dragging = false
    local dragStartMouse, dragStartAbs
    local function pointInside(guiObject, point)
        if not guiObject or not guiObject.Visible then return false end
        local p, z = guiObject.AbsolutePosition, guiObject.AbsoluteSize
        return point.X >= p.X and point.X <= p.X + z.X
            and point.Y >= p.Y and point.Y <= p.Y + z.Y
    end
    local dragBeginConnection = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not main.Visible then return end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        if not pointInside(header, point) then return end
        if pointInside(min_btn, point) or pointInside(close_btn, point) then return end
        dragging = true
        dragStartMouse = point
        dragStartAbs = main.AbsolutePosition
    end)
    local dragMoveConnection = UserInputService.InputChanged:Connect(function(input)
        if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local point = Vector2.new(input.Position.X, input.Position.Y)
        local delta = point - dragStartMouse
        local camera = Workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
        local absSize = main.AbsoluteSize
        local x = math.clamp(dragStartAbs.X + delta.X, 0, math.max(0, viewport.X - math.min(absSize.X, 120)))
        local y = math.clamp(dragStartAbs.Y + delta.Y, 0, math.max(0, viewport.Y - math.min(absSize.Y, 50)))
        local scale = math.max(mainScale.Scale, 0.01)
        main.Position = UDim2.fromOffset(x / scale, y / scale)
    end)
    local dragEndConnection = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
            dragStartMouse, dragStartAbs = nil, nil
        end
    end)
    gui.Destroying:Connect(function()
        dragging = false
        dragBeginConnection:Disconnect()
        dragMoveConnection:Disconnect()
        dragEndConnection:Disconnect()
    end)

    min_btn.MouseButton1Click:Connect(function() main.Visible=false end)
    close_btn.MouseButton1Click:Connect(function()
        if S.autofarm then set_feature("autofarm", false) end
        if S.fly then set_feature("fly", false) end
        if S.noclip then set_feature("noclip", false) end
        if S.freecam then set_feature("freecam", false) end
        for _, id in ipairs({"prison_aim", "prison_aim_team", "prison_aim_walls", "prison_esp", "prison_noclip"}) do
            if S[id] then set_feature(id, false) end
        end
        for _, id in ipairs({"perf_low", "perf_shadows", "perf_particles", "perf_textures"}) do
            if S[id] then set_feature(id, false) end
        end
        cleanupMouseToggle()
        gui:Destroy()
    end)

    LocalPlayer.CharacterAdded:Connect(function(char)
        task.wait(0.8)
        if not char:FindFirstChild("HumanoidRootPart") then return end
        for _, f in ipairs(FEATURES) do if S[f.id] and f.persist then pcall(f.on) end end
        if S.xray then __SMITH_xray_refresh() end
        if S.esp then __SMITH_esp_refresh() end
        if S.hitbox then __SMITH_hitbox_on() end
        if S.monster_esp then __SMITH__update_monster_esp() end
    end)

    __SMITH_toast("SMITH 37.0.1 / "..__SMITH.ui36.keys.Menu.Name.." = Menu / "..__SMITH.ui36.keys.Cursor.Name.." = Cursor", ACCENT)
end

local ok, err = pcall(boot)
if not ok then warn("[SMITH] ERROR: "..tostring(err)) end