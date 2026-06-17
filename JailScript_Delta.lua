-- ================================================
-- JAIL + FREEZE SCRIPT
-- Delta Executor Version (Inject via Delta console)
-- ================================================

local Players = game:GetService("Players")

-- ========================
-- CONFIGURATION
-- ========================
local JAIL_CONFIG = {
	Position = Vector3.new(0, 5, 0),
	Size = Vector3.new(12, 10, 12),
	WallThickness = 1,
	FloorColor = BrickColor.new("Medium stone grey"),
	WallColor = BrickColor.new("Dark grey"),
	BarColor = BrickColor.new("Black"),
	JailOnJoin = true,
}

local RELEASE_POSITION = Vector3.new(0, 5, 30)
local jailedPlayers = {}

-- ========================
-- BUILD JAIL CELL
-- ========================
local function buildJail()
	-- Remove old jail if exists
	if workspace:FindFirstChild("JailCell") then
		workspace.JailCell:Destroy()
	end

	local jailFolder = Instance.new("Folder")
	jailFolder.Name = "JailCell"
	jailFolder.Parent = workspace

	local function makePart(name, size, position, color, transparency)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Anchored = true
		part.BrickColor = color
		part.Transparency = transparency or 0
		part.Material = Enum.Material.SmoothPlastic
		part.CanCollide = true
		part.Parent = jailFolder
		return part
	end

	local cx = JAIL_CONFIG.Position.X
	local cy = JAIL_CONFIG.Position.Y
	local cz = JAIL_CONFIG.Position.Z
	local sw = JAIL_CONFIG.Size.X
	local sh = JAIL_CONFIG.Size.Y
	local sd = JAIL_CONFIG.Size.Z
	local t  = JAIL_CONFIG.WallThickness

	makePart("Floor",     Vector3.new(sw, t, sd),  Vector3.new(cx, cy - sh/2, cz), JAIL_CONFIG.FloorColor)
	makePart("Ceiling",   Vector3.new(sw, t, sd),  Vector3.new(cx, cy + sh/2, cz), JAIL_CONFIG.WallColor)
	makePart("WallBack",  Vector3.new(sw, sh, t),  Vector3.new(cx, cy, cz - sd/2), JAIL_CONFIG.WallColor)
	makePart("WallLeft",  Vector3.new(t, sh, sd),  Vector3.new(cx - sw/2, cy, cz), JAIL_CONFIG.WallColor)
	makePart("WallRight", Vector3.new(t, sh, sd),  Vector3.new(cx + sw/2, cy, cz), JAIL_CONFIG.WallColor)

	local barCount = 5
	local spacing  = sw / (barCount + 1)
	for i = 1, barCount do
		makePart("Bar_" .. i, Vector3.new(0.3, sh, 0.3),
			Vector3.new(cx - sw/2 + spacing * i, cy, cz + sd/2),
			JAIL_CONFIG.BarColor)
	end

	-- Invisible front wall blocker
	makePart("FrontBlock", Vector3.new(sw, sh, t),
		Vector3.new(cx, cy, cz + sd/2), JAIL_CONFIG.WallColor, 1)

	print("[Jail] Cell built successfully.")
end

-- ========================
-- FREEZE (affects all screens)
-- ========================
local function freezeCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp      = character:FindFirstChild("HumanoidRootPart")

	if humanoid then
		humanoid.WalkSpeed  = 0
		humanoid.JumpPower  = 0
		humanoid.JumpHeight = 0
		humanoid.AutoRotate = false
	end

	if hrp then
		hrp.Anchored = true
	end

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
end

local function unfreezeCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp      = character:FindFirstChild("HumanoidRootPart")

	if humanoid then
		humanoid.WalkSpeed  = 16
		humanoid.JumpPower  = 50
		humanoid.JumpHeight = 7.2
		humanoid.AutoRotate = true
	end

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
end

-- ========================
-- JAIL PLAYER
-- ========================
local function jailPlayer(player)
	local character = player.Character
	if not character then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	-- Teleport inside jail
	hrp.CFrame = CFrame.new(
		JAIL_CONFIG.Position.X,
		JAIL_CONFIG.Position.Y - JAIL_CONFIG.Size.Y / 2 + 5,
		JAIL_CONFIG.Position.Z
	)

	task.wait(0.15)

	-- Freeze on server (visible to everyone)
	freezeCharacter(character)
	jailedPlayers[player.UserId] = true

	-- Billboard tag
	local head = character:FindFirstChild("Head")
	if head then
		local old = head:FindFirstChild("JailTag")
		if old then old:Destroy() end

		local bb = Instance.new("BillboardGui")
		bb.Name        = "JailTag"
		bb.Size        = UDim2.new(0, 130, 0, 35)
		bb.StudsOffset = Vector3.new(0, 3.5, 0)
		bb.Parent      = head

		local lbl = Instance.new("TextLabel")
		lbl.Size                 = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundColor3     = Color3.fromRGB(20, 20, 20)
		lbl.BackgroundTransparency = 0.2
		lbl.TextColor3           = Color3.fromRGB(255, 70, 70)
		lbl.Text                 = "🔒 JAILED"
		lbl.Font                 = Enum.Font.GothamBold
		lbl.TextScaled           = true
		lbl.Parent               = lbl.Parent or bb
		lbl.Parent               = bb
	end

	-- Persistent freeze enforcement loop
	task.spawn(function()
		while jailedPlayers[player.UserId] do
			task.wait(0.5)
			if player.Character ~= character then break end
			local h = character:FindFirstChildOfClass("Humanoid")
			if h then
				if h.WalkSpeed ~= 0  then h.WalkSpeed  = 0 end
				if h.JumpPower ~= 0  then h.JumpPower  = 0 end
				if h.JumpHeight ~= 0 then h.JumpHeight = 0 end
			end
			local r = character:FindFirstChild("HumanoidRootPart")
			if r and not r.Anchored then r.Anchored = true end
		end
	end)

	print("[Jail] " .. player.Name .. " has been jailed and frozen.")
end

-- ========================
-- UNJAIL PLAYER
-- ========================
local function unjailPlayer(player)
	jailedPlayers[player.UserId] = nil

	local character = player.Character
	if not character then return end

	unfreezeCharacter(character)

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = CFrame.new(RELEASE_POSITION)
	end

	local head = character:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("JailTag")
		if tag then tag:Destroy() end
	end

	print("[Jail] " .. player.Name .. " has been released.")
end

-- ========================
-- SETUP PLAYER HOOKS
-- ========================
local function setupPlayer(player)
	if JAIL_CONFIG.JailOnJoin then
		player.CharacterAdded:Connect(function()
			task.wait(1.5)
			if JAIL_CONFIG.JailOnJoin then
				jailPlayer(player)
			end
		end)
	end

	player.Chatted:Connect(function(msg)
		local lower = msg:lower()
		local parts = lower:split(" ")
		local cmd   = parts[1]

		if cmd == "!jailme" then
			jailPlayer(player)

		elseif cmd == "!unjailme" then
			unjailPlayer(player)

		elseif cmd == "!jail" and parts[2] then
			local target = Players:FindFirstChild(parts[2])
			if target then jailPlayer(target) end

		elseif cmd == "!unjail" and parts[2] then
			local target = Players:FindFirstChild(parts[2])
			if target then unjailPlayer(target) end
		end
	end)
end

-- ========================
-- INIT
-- ========================
buildJail()

for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		setupPlayer(p)
		if JAIL_CONFIG.JailOnJoin and p.Character then
			task.wait(0.5)
			jailPlayer(p)
		end
	end)
end

Players.PlayerAdded:Connect(setupPlayer)

print("[Jail] Delta-compatible jail script loaded!")
print("[Jail] Commands: !jailme | !unjailme | !jail Name | !unjail Name")
