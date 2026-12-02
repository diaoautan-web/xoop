-- XOOP | Speed Bypass Run + No Brainrot + Anti Speed Bypass + Anti Ragdoll

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.05)
	LocalPlayer = Players.LocalPlayer
end

local function resolveUiParent()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
	if pg then return pg end
	return CoreGui
end

local UiParent = resolveUiParent()

pcall(function()
	for _, c in ipairs({ UiParent, LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
		if c then
			local old = c:FindFirstChild("XoopGui")
			if old then old:Destroy() end
		end
	end
end)

local NORMAL_SPEED = 16
local BYPASS_RUN_SPEED = 42

local State = {
	GuiOpen = true,
	SpeedBypassRun = false,
	NoBrainrot = false,
	AntiSpeedBypass = false,
	AntiRagdoll = false,
	LastCheckedSpeed = NORMAL_SPEED,
	HiddenBrainrots = setmetatable({}, { __mode = "k" }),
	Status = "XOOP READY",
}

local statusLblRef = nil
local refreshFns = {}

local function setStatus(txt)
	State.Status = txt
	if statusLblRef and statusLblRef.Parent then
		statusLblRef.Text = txt
	end
end

local function refreshAll()
	for _, fn in ipairs(refreshFns) do
		pcall(fn)
	end
end

local function getChar() return LocalPlayer.Character end
local function getHum()
	local c = getChar()
	return c and c:FindFirstChildOfClass("Humanoid") or nil
end
local function getRoot()
	local c = getChar()
	return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChildWhichIsA("BasePart")) or nil
end

--// SPEED BYPASS RUN & ANTI SPEED BYPASS
local function stepSpeedSystem(dt)
	local hum = getHum()
	local root = getRoot()
	if not hum or not root then return end

	if State.SpeedBypassRun then
		pcall(function()
			hum.WalkSpeed = BYPASS_RUN_SPEED
			local moveDir = hum.MoveDirection
			if moveDir.Magnitude > 0.05 then
				local flatDir = Vector3.new(moveDir.X, 0, moveDir.Z).Unit
				local targetVel = flatDir * BYPASS_RUN_SPEED
				local curVel = root.AssemblyLinearVelocity
				local alpha = math.clamp((dt or 0.03) * 14, 0, 1)
				local blended = Vector3.new(curVel.X, 0, curVel.Z):Lerp(targetVel, alpha)
				root.AssemblyLinearVelocity = Vector3.new(blended.X, curVel.Y, blended.Z)
			end
		end)
		State.LastCheckedSpeed = BYPASS_RUN_SPEED
		return
	end

	if State.AntiSpeedBypass then
		pcall(function()
			-- Reset unauthorized WalkSpeed boosts or speed-bypass velocity surges
			if hum.WalkSpeed > NORMAL_SPEED + 1 or hum.WalkSpeed < NORMAL_SPEED - 1 then
				hum.WalkSpeed = NORMAL_SPEED
			end
			local horizSpeed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if horizSpeed > (NORMAL_SPEED + 10) then
				local dir = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Unit
				local capped = dir * NORMAL_SPEED
				root.AssemblyLinearVelocity = Vector3.new(capped.X, root.AssemblyLinearVelocity.Y, capped.Z)
			end
		end)
		State.LastCheckedSpeed = NORMAL_SPEED
	else
		pcall(function()
			if hum.WalkSpeed == BYPASS_RUN_SPEED then
				hum.WalkSpeed = NORMAL_SPEED
			end
		end)
	end
end

--// NO BRAINROT
local function isBrainrotObject(obj)
	if not obj then return false end
	local low = obj.Name:lower()
	if low:find("brainrot", 1, true) then
		return true
	end
	if obj:IsA("ProximityPrompt") then
		local pLow = tostring(obj.ObjectText or ""):lower() .. " " .. tostring(obj.ActionText or ""):lower() .. " " .. tostring(obj.Parent and obj.Parent.Name or ""):lower()
		if pLow:find("brainrot", 1, true) then
			return true
		end
	end
	return false
end

local function applyNoBrainrot(enabled)
	local char = getChar()
	for _, desc in ipairs(Workspace:GetDescendants()) do
		if not char or not desc:IsDescendantOf(char) then
			if isBrainrotObject(desc) then
				if enabled then
					if not State.HiddenBrainrots[desc] then
						if desc:IsA("BasePart") then
							State.HiddenBrainrots[desc] = {
								kind = "Part",
								transparency = desc.Transparency,
								canCollide = desc.CanCollide,
							}
							pcall(function()
								desc.Transparency = 1
								desc.CanCollide = false
							end)
						elseif desc:IsA("ProximityPrompt") then
							State.HiddenBrainrots[desc] = {
								kind = "Prompt",
								enabled = desc.Enabled,
							}
							pcall(function() desc.Enabled = false end)
						elseif desc:IsA("Model") then
							local savedParts = {}
							for _, part in ipairs(desc:GetDescendants()) do
								if part:IsA("BasePart") then
									savedParts[part] = { part.Transparency, part.CanCollide }
									pcall(function()
										part.Transparency = 1
										part.CanCollide = false
									end)
								end
							end
							State.HiddenBrainrots[desc] = {
								kind = "Model",
								parts = savedParts,
							}
						end
					end
				else
					local info = State.HiddenBrainrots[desc]
					if info then
						if info.kind == "Part" and desc:IsA("BasePart") then
							pcall(function()
								desc.Transparency = info.transparency
								desc.CanCollide = info.canCollide
							end)
						elseif info.kind == "Prompt" and desc:IsA("ProximityPrompt") then
							pcall(function() desc.Enabled = info.enabled end)
						elseif info.kind == "Model" and desc:IsA("Model") and info.parts then
							for part, vals in pairs(info.parts) do
								if part and part.Parent then
									pcall(function()
										part.Transparency = vals[1]
										part.CanCollide = vals[2]
									end)
								end
							end
						end
						State.HiddenBrainrots[desc] = nil
					end
				end
			end
		end
	end
end

Workspace.DescendantAdded:Connect(function(desc)
	if not State.NoBrainrot then return end
	local char = getChar()
	if char and desc:IsDescendantOf(char) then return end
	if isBrainrotObject(desc) then
		if desc:IsA("BasePart") then
			pcall(function()
				desc.Transparency = 1
				desc.CanCollide = false
			end)
		elseif desc:IsA("ProximityPrompt") then
			pcall(function() desc.Enabled = false end)
		end
	end
end)

--// ANTI RAGDOLL
local function stepAntiRagdoll()
	if not State.AntiRagdoll then return end
	local char = getChar()
	local hum = getHum()
	local root = getRoot()
	if not char or not hum or not root then return end

	pcall(function()
		if hum.PlatformStand then hum.PlatformStand = false end
		if hum.Sit then hum.Sit = false end
		local st = hum:GetState()
		if st == Enum.HumanoidStateType.Ragdoll
			or st == Enum.HumanoidStateType.FallingDown
			or st == Enum.HumanoidStateType.Physics
		then
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BallSocketConstraint") or d:IsA("HingeConstraint") then
				d.Enabled = false
			elseif d:IsA("Motor6D") and not d.Active then
				d.Active = true
			end
		end
		if root.AssemblyAngularVelocity.Magnitude > 14 then
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
end

--// XOOP GUI
local BgColor = Color3.fromRGB(14, 17, 24)
local PanelColor = Color3.fromRGB(24, 29, 40)
local AccentColor = Color3.fromRGB(95, 210, 255)
local ActiveColor = Color3.fromRGB(60, 210, 130)
local CloseColor = Color3.fromRGB(215, 60, 80)

local function styleBox(frame, radius, strokeCol)
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, radius or 7)
	local st = Instance.new("UIStroke", frame)
	st.Thickness = 1.2
	st.Color = strokeCol or AccentColor
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	return st
end

local function makeDraggable(handle, target)
	local activeInp, p0, t0 = nil, nil, nil
	handle.InputBegan:Connect(function(inp)
		if not activeInp and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseButton1) then
			activeInp = inp
			p0 = inp.Position
			t0 = target.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(inp)
		if activeInp and inp == activeInp and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseMovement) then
			local delta = inp.Position - p0
			target.Position = UDim2.new(t0.X.Scale, t0.X.Offset + delta.X, t0.Y.Scale, t0.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if activeInp and inp == activeInp then activeInp = nil end
	end)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "XoopGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = UiParent

local ReopenBtn = Instance.new("TextButton", ScreenGui)
ReopenBtn.Size = UDim2.new(0, 84, 0, 24)
ReopenBtn.Position = UDim2.new(0, 12, 0.5, -12)
ReopenBtn.BackgroundColor3 = PanelColor
ReopenBtn.TextColor3 = AccentColor
ReopenBtn.Font = Enum.Font.GothamBlack
ReopenBtn.TextSize = 9
ReopenBtn.Text = "xoop"
ReopenBtn.Visible = not State.GuiOpen
ReopenBtn.ZIndex = 16
styleBox(ReopenBtn, 6, AccentColor)
makeDraggable(ReopenBtn, ReopenBtn)

local Main = Instance.new("Frame", ScreenGui)
Main.Size = UDim2.new(0, 198, 0, 178)
Main.Position = UDim2.new(0, 12, 0.5, -89)
Main.BackgroundColor3 = BgColor
Main.Active = true
Main.Visible = State.GuiOpen
Main.ZIndex = 12
styleBox(Main, 9, AccentColor)

local Header = Instance.new("Frame", Main)
Header.Size = UDim2.new(1, -8, 0, 22)
Header.Position = UDim2.new(0, 4, 0, 4)
Header.BackgroundColor3 = PanelColor
Header.BorderSizePixel = 0
Header.ZIndex = 13
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 6)
makeDraggable(Header, Main)

local TitleLbl = Instance.new("TextLabel", Header)
TitleLbl.Size = UDim2.new(1, -26, 1, 0)
TitleLbl.Position = UDim2.new(0, 8, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Font = Enum.Font.GothamBlack
TitleLbl.TextSize = 9
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.TextColor3 = AccentColor
TitleLbl.Text = "xoop"
TitleLbl.ZIndex = 14

local MinBtn = Instance.new("TextButton", Header)
MinBtn.Size = UDim2.new(0, 16, 0, 16)
MinBtn.Position = UDim2.new(1, -20, 0.5, -8)
MinBtn.BackgroundColor3 = CloseColor
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBlack
MinBtn.TextSize = 8
MinBtn.Text = "-"
MinBtn.ZIndex = 14
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 4)

local function setGuiVisible(open)
	State.GuiOpen = open
	Main.Visible = open
	ReopenBtn.Visible = not open
end
MinBtn.MouseButton1Click:Connect(function() setGuiVisible(false) end)
ReopenBtn.MouseButton1Click:Connect(function() setGuiVisible(true) end)

local ListHolder = Instance.new("Frame", Main)
ListHolder.Size = UDim2.new(1, -8, 1, -54)
ListHolder.Position = UDim2.new(0, 4, 0, 30)
ListHolder.BackgroundTransparency = 1
ListHolder.ZIndex = 13

local listLayout = Instance.new("UIListLayout", ListHolder)
listLayout.Padding = UDim.new(0, 4)

local function addXoopToggle(label, getFn, setFn)
	local btn = Instance.new("TextButton", ListHolder)
	btn.Size = UDim2.new(1, 0, 0, 27)
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 8
	btn.ZIndex = 14
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	local st = Instance.new("UIStroke", btn)
	st.Thickness = 1

	table.insert(refreshFns, function()
		local on = getFn()
		btn.BackgroundColor3 = on and PanelColor or BgColor
		btn.TextColor3 = on and ActiveColor or Color3.fromRGB(175, 190, 210)
		st.Color = on and ActiveColor or Color3.fromRGB(48, 60, 80)
		btn.Text = string.format("%s: %s", label, on and "ON" or "OFF")
	end)

	btn.MouseButton1Click:Connect(function()
		local nextVal = not getFn()
		setFn(nextVal)
		setStatus(label:upper() .. (nextVal and " ON" or " OFF"))
		refreshAll()
	end)
end

addXoopToggle("Speed Bypass Run", function() return State.SpeedBypassRun end, function(v)
	State.SpeedBypassRun = v
	if v then State.AntiSpeedBypass = false end
end)

addXoopToggle("No Brainrot", function() return State.NoBrainrot end, function(v)
	State.NoBrainrot = v
	applyNoBrainrot(v)
end)

addXoopToggle("Anti Speed Bypass", function() return State.AntiSpeedBypass end, function(v)
	State.AntiSpeedBypass = v
	if v then State.SpeedBypassRun = false end
end)

addXoopToggle("Anti Ragdoll", function() return State.AntiRagdoll end, function(v)
	State.AntiRagdoll = v
end)

local StatusBar = Instance.new("TextLabel", Main)
StatusBar.Size = UDim2.new(1, -8, 0, 18)
StatusBar.Position = UDim2.new(0, 4, 1, -22)
StatusBar.BackgroundColor3 = PanelColor
StatusBar.TextColor3 = AccentColor
StatusBar.Font = Enum.Font.GothamBlack
StatusBar.TextSize = 8
StatusBar.Text = State.Status
StatusBar.ZIndex = 14
Instance.new("UICorner", StatusBar).CornerRadius = UDim.new(0, 5)
statusLblRef = StatusBar

refreshAll()

local lastNoBrainrotSweep = 0
RunService.Heartbeat:Connect(function(dt)
	stepSpeedSystem(dt)
	stepAntiRagdoll()

	if State.NoBrainrot and (os.clock() - lastNoBrainrotSweep) >= 2.0 then
		lastNoBrainrotSweep = os.clock()
		applyNoBrainrot(true)
	end
end)
