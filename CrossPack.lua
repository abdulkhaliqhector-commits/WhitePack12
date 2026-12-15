--[[
    Cross Texture Pack (no IDs needed)
    Puts the cross tile on every wall/floor of the map.
    Needs: getcustomasset, writefile, isfile  (Delta has these)
]]

------------------------------------------------------------------------
-- SETTINGS
------------------------------------------------------------------------
local IMAGE_URL     = "https://raw.githubusercontent.com/abdulkhaliqhector-commits/WhitePack12/main/cross_tile.png"
local TILE_SIZE     = 8      -- studs per cross (bigger number = bigger crosses)
local WHITE_MAP     = false  -- true = make map light grey (off: keeps map colours)
local MIN_PART_SIZE = 4      -- ignore tiny parts (guns, props, etc.)

------------------------------------------------------------------------
-- On-screen status box
------------------------------------------------------------------------
local Players = game:GetService("Players")
local lines, label = {}, nil
pcall(function()
    local sg = Instance.new("ScreenGui")
    sg.Name = "CrossPackLog"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 999999
    local ok = pcall(function() sg.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
    if not ok then sg.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
    label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.5, 0, 0.35, 0)
    label.Position = UDim2.new(0.25, 0, 0.05, 0)
    label.BackgroundColor3 = Color3.new(0, 0, 0)
    label.BackgroundTransparency = 0.25
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Top
    label.Font = Enum.Font.Code
    label.Parent = sg
    task.delay(20, function() sg:Destroy() end)
end)
local function log(msg)
    print("[CrossPack] " .. msg)
    table.insert(lines, msg)
    while #lines > 8 do table.remove(lines, 1) end
    if label then label.Text = table.concat(lines, "\n") end
end

log("starting...")

------------------------------------------------------------------------
-- Load the image
------------------------------------------------------------------------
local getasset = getcustomasset or getsynasset
if not (getasset and writefile and isfile) then
    log("ERROR: executor missing getcustomasset / writefile")
    return
end

local okDl, data = pcall(function() return game:HttpGet(IMAGE_URL) end)
if not okDl or not data or #data < 1000 or data:find("404: Not Found") then
    log("ERROR: couldn't download cross_tile.png")
    log("check it's uploaded to the WhitePack12 repo")
    return
end
writefile("cross_tile.png", data)
local okAsset, ASSET = pcall(getasset, "cross_tile.png")
if not okAsset or not ASSET then
    log("ERROR getcustomasset: " .. tostring(ASSET))
    return
end
log("image loaded OK")

------------------------------------------------------------------------
-- Apply to map parts
------------------------------------------------------------------------
local FACES = {
    Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Front,
    Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right,
}
local done = setmetatable({}, { __mode = "k" })
local count = 0

local function isCharacterPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    while model do
        if model:FindFirstChildOfClass("Humanoid") then return true end
        model = model:FindFirstAncestorOfClass("Model")
    end
    return false
end

local function skin(part)
    if done[part] then return end
    if not part:IsA("BasePart") or part:IsA("Terrain") then return end
    if not part.Anchored or part.Transparency > 0.8 then return end
    local s = part.Size
    if math.max(s.X, s.Y, s.Z) < MIN_PART_SIZE then return end
    if part:FindFirstAncestorOfClass("Tool") or isCharacterPart(part) then return end
    done[part] = true

    -- hide the old textures on this part
    for _, c in ipairs(part:GetChildren()) do
        if (c:IsA("Texture") or c:IsA("Decal")) and c.Name ~= "CrossPack" then
            c.Transparency = 1
        end
    end
    if WHITE_MAP then
        pcall(function() part.MaterialVariant = "" end)
        pcall(function() part.Material = Enum.Material.SmoothPlastic end)
        pcall(function() part.Color = Color3.fromRGB(225, 226, 230) end)
    end

    for _, face in ipairs(FACES) do
        local t = Instance.new("Texture")
        t.Name = "CrossPack"
        t.Texture = ASSET
        t.Face = face
        t.StudsPerTileU = TILE_SIZE
        t.StudsPerTileV = TILE_SIZE
        t.Parent = part
    end
    count += 1
end

for _, obj in ipairs(workspace:GetDescendants()) do
    pcall(skin, obj)
end
log("skinned " .. count .. " map parts")

-- new maps / rounds
workspace.DescendantAdded:Connect(function(obj)
    if obj:IsA("BasePart") then
        task.delay(0.5, function() pcall(skin, obj) end)
    end
end)

task.delay(8, function() log("after 8s: " .. count .. " parts skinned") end)
if count == 0 then log("0 parts - run this inside a match") end
