print("guns.lol/peawelond")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait(0.1)
    LocalPlayer = Players.LocalPlayer
end

local UserInputService    = game:GetService("UserInputService")
local ContextActionService= game:GetService("ContextActionService")
local HttpService         = game:GetService("HttpService")
local InsertService       = game:GetService("InsertService")
local CoreGui             = game:GetService("CoreGui")
local GuiService          = game:GetService("GuiService")
local TweenService        = game:GetService("TweenService")
local RunService          = game:GetService("RunService")
local Lighting            = game:GetService("Lighting")
local MarketplaceService  = game:GetService("MarketplaceService")
local ContentProvider     = game:GetService("ContentProvider")
local VirtualUser         = game:GetService("VirtualUser")
local StatsService        = game:GetService("Stats")
local TextService        = game:GetService("TextService")

local GuiParent = CoreGui
pcall(function()
    if typeof(gethui) == "function" then
        local h = gethui()
        if h then GuiParent = h end
    end
end)
if not GuiParent then
    GuiParent = LocalPlayer:WaitForChild("PlayerGui", 15)
end

local ENV = (type(getgenv) == "function" and getgenv()) or _G
if typeof(rawget(ENV, "SafeAvatarChangerCleanup")) == "function" then
    pcall(ENV.SafeAvatarChangerCleanup)
end

local oldGui = GuiParent:FindFirstChild("SafeAvatarChanger")
if oldGui then
    pcall(function() oldGui:Destroy() end)
end

local FOLDER_NAME  = "SafeAvatarChanger"
local CONFIG_FILE  = FOLDER_NAME .. "/Config.json"
local COPIED_FILE  = FOLDER_NAME .. "/Copied.json"
local FAVS_FILE    = FOLDER_NAME .. "/Favourites.json"
local SESSION_FILE = FOLDER_NAME .. "/Session.json"

local function CanUseFiles()
    return typeof(isfile) == "function"
        and typeof(readfile) == "function"
        and typeof(writefile) == "function"
end

if CanUseFiles() and typeof(isfolder) == "function" and typeof(makefolder) == "function" then
    pcall(function()
        if not isfolder(FOLDER_NAME) then
            makefolder(FOLDER_NAME)
        end
        if not isfolder(FOLDER_NAME .. "/Characters") then
            makefolder(FOLDER_NAME .. "/Characters")
        end
    end)
end

local function JSONEncodeSafe(tbl)
    local ok, res = pcall(function() return HttpService:JSONEncode(tbl) end)
    if ok then return res end
    if type(tbl) ~= "table" then return tostring(tbl) end
    local parts = {}
    for k, v in pairs(tbl) do
        local vStr
        if type(v) == "string" then
            vStr = '"' .. v:gsub('\\','\\\\'):gsub('"','\\"') .. '"'
        else
            vStr = tostring(v)
        end
        table.insert(parts, '"' .. tostring(k) .. '":' .. vStr)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function JSONDecodeSafe(str)
    local ok, res = pcall(function() return HttpService:JSONDecode(str) end)
    if ok then return res end
    return nil
end

local SECRET_KEY       = "PEAWELOND"
local OWNER_KEY        = "krakow"
local SESSION_DURATION = 6 * 3600
local GET_KEY_URL      = "https://link-hub.net/11404109/yiBs771U04Qw"

local KeySession = {
    Valid     = false,
    ExpiresAt = 0,
    Lifetime  = false,
}

local function LoadKeySession()
    if not CanUseFiles() then return end
    pcall(function()
        if isfile(SESSION_FILE) then
            local data = JSONDecodeSafe(readfile(SESSION_FILE))
            if type(data) == "table" then
                KeySession.Valid     = data.Valid == true
                KeySession.ExpiresAt = tonumber(data.ExpiresAt) or 0
                KeySession.Lifetime  = data.Lifetime == true
            end
        end
    end)
end

local function SaveKeySession()
    if not CanUseFiles() then return end
    pcall(function()
        writefile(SESSION_FILE, JSONEncodeSafe(KeySession))
    end)
end

local function IsKeySessionValid()
    if not KeySession.Valid then return false end
    if KeySession.Lifetime then return true end
    if os.time() >= KeySession.ExpiresAt then
        KeySession.Valid = false
        SaveKeySession()
        return false
    end
    return true
end

local function StartKeySession(lifetime)
    KeySession.Valid     = true
    KeySession.Lifetime  = lifetime == true
    KeySession.ExpiresAt = lifetime and 4102444800 or (os.time() + SESSION_DURATION)
    SaveKeySession()
end

local function ResetKeyTime()
    if not CanUseFiles() then return end
    pcall(function()
        writefile(SESSION_FILE, JSONEncodeSafe({ Valid = false, ExpiresAt = 0, Lifetime = false }))
    end)
end

local function TimeRemainingString()
    if KeySession.Lifetime then return "Lifetime" end
    local rem = math.max(0, KeySession.ExpiresAt - os.time())
    local h = math.floor(rem / 3600)
    local m = math.floor((rem % 3600) / 60)
    return string.format("%dh %02dm", h, m)
end

local function KeyFraction()
    if KeySession.Lifetime then return 1 end
    return math.clamp((KeySession.ExpiresAt - os.time()) / SESSION_DURATION, 0, 1)
end

LoadKeySession()

local DEFAULT_CONFIG = {
    ReapplyEnabled      = true,
    AutoLoadEnabled     = false,
    AutoLoadQuery       = "",
    AutoLoadFavouriteUID = "",
    FakeHeadless        = false,
    FakeKorblox         = false,
    AutoHideUI          = false,
    ToggleKey           = "RightShift",
    Theme               = "Glass",
    WindowParticles     = true,
    WorldWeather        = false,
    WeatherKind         = "Snow",
    BackgroundBlur      = true,
    BackgroundImage     = "",
    AnimationPack       = "",
    SideImage           = "",
    CharacterImages     = {},
    Watermark           = true,
    WatermarkScale      = 100,
    HideOwnName         = false,
    AntiAfk             = true,
    OptimizationEnabled = false,
    FpsLimit            = 120,
    SpoofEnabled        = false,
    SpoofMenuEnabled    = false,
    SpoofName           = "",
}

local function DeepCopy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = DeepCopy(child) end
    return copy
end

local Config = DeepCopy(DEFAULT_CONFIG)

local Favourites = {}

local function LoadData()
    if not CanUseFiles() then return end
    pcall(function()
        if isfile(CONFIG_FILE) then
            local data = JSONDecodeSafe(readfile(CONFIG_FILE))
            if type(data) == "table" then
                for k, v in pairs(Config) do
                    if type(data[k]) == type(v) then
                        Config[k] = data[k]
                    end
                end
            end
        end
    end)
    pcall(function()
        if isfile(FAVS_FILE) then
            local list = JSONDecodeSafe(readfile(FAVS_FILE))
            if type(list) == "table" then
                Favourites = list
            end
        end
    end)
end

local function SaveConfig()
    if not CanUseFiles() then return end
    pcall(function()
        writefile(CONFIG_FILE, JSONEncodeSafe(Config))
    end)
end

local function SaveFavourites()
    if not CanUseFiles() then return end
    pcall(function()
        writefile(FAVS_FILE, JSONEncodeSafe(Favourites))
    end)
end

LoadData()

local closed           = false
local isWorking        = false
local SavedUserId      = nil
local SavedUserName    = nil
local SavedDescription = nil
local SkinEquipped     = false
local SavedCopy        = nil
local AutoSkinHeadless = false
local AutoSkinKorblox  = false
local waitingForBind   = false
local connections      = {}
local ApplyPerformanceMode, ApplyFPSLimit
local Spoof            = { Originals = {}, ImageOriginals = {}, Hooked = {}, ImageHooked = {}, Connections = {} }

local function Track(conn)
    table.insert(connections, conn)
    return conn
end

local function SafeDestroy(obj)
    if obj then pcall(function() obj:Destroy() end) end
end

local function Trim(str)
    return (tostring(str or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

local function IsJoint(obj)
    return obj:IsA("AccessoryWeld") or obj:IsA("Weld")
        or obj:IsA("WeldConstraint") or obj:IsA("Motor6D")
end

local FAKE_KORBLOX_MESH_ID     = "101851696"
local FAKE_KORBLOX_TEXTURE_ID  = "101851254"
local KORBLOX_RIGHT_LEG_ID     = 139607718
local HEADLESS_HEAD_ID         = 134082579
local HEADLESS_MESH_ID         = "134079402"
local KORBLOX_PREFIX           = "R6AvatarChangerKorbloxR15_"

local function CreateHumanoidModelFromDescriptionCompat(description, rigType)
    local attempts = {
        function() return Players:CreateHumanoidModelFromDescriptionAsync(description, rigType, Enum.AssetTypeVerification.Default) end,
        function() return Players:CreateHumanoidModelFromDescription(description, rigType, Enum.AssetTypeVerification.Default) end,
        function() return Players:CreateHumanoidModelFromDescription(description, rigType) end,
    }
    for _, attempt in ipairs(attempts) do
        local ok, model = pcall(attempt)
        if ok and model then return model end
    end
    return nil
end

local function RemoveFakeKorbloxR6(char)
    local leg = char and char:FindFirstChild("Right Leg")
    if not leg then return end
    for _, child in ipairs(leg:GetChildren()) do
        if child.Name == "FakeKorbloxMesh" then SafeDestroy(child) end
    end
    pcall(function() leg.Transparency = 0 end)
end

local function RemoveFakeKorbloxR15(char)
    if not char then return end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("BasePart") and child.Name:sub(1, #KORBLOX_PREFIX) == KORBLOX_PREFIX then
            SafeDestroy(child)
        end
    end
    for _, name in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
        local part = char:FindFirstChild(name)
        if part and part:IsA("BasePart") then
            pcall(function() part.Transparency = 0 end)
        end
    end
end

local function RemoveFakeKorblox(char, humanoid)
    if not char then return end
    humanoid = humanoid or char:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15 then
        RemoveFakeKorbloxR15(char)
    else
        RemoveFakeKorbloxR6(char)
    end
end

local function CreateFakeKorbloxR6(char)
    local leg = char:FindFirstChild("Right Leg")
    if not leg then return false, "R6 Right Leg not found." end
    RemoveFakeKorbloxR6(char)

    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType  = Enum.MeshType.FileMesh
    mesh.MeshId    = "rbxassetid://" .. FAKE_KORBLOX_MESH_ID
    mesh.TextureId = "rbxassetid://" .. FAKE_KORBLOX_TEXTURE_ID
    mesh.Name      = "FakeKorbloxMesh"
    mesh.Parent    = leg
    leg.Transparency = 0.1
    leg.BrickColor   = BrickColor.new("Really black")
    leg.Material     = Enum.Material.Plastic
    return true, "Fake Korblox applied to R6."
end

local function CreateFakeKorbloxR15(char)
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        return false, "R15 Humanoid not found."
    end

    local sourceDescription
    if SavedDescription then
        pcall(function() sourceDescription = SavedDescription:Clone() end)
    end
    if not sourceDescription then
        pcall(function() sourceDescription = humanoid:GetAppliedDescription() end)
    end
    if not sourceDescription then
        local ok, desc = pcall(function()
            return Players:GetHumanoidDescriptionFromUserIdAsync(SavedUserId or LocalPlayer.UserId)
        end)
        if ok then sourceDescription = desc end
    end
    if not sourceDescription then
        return false, "Could not read the current avatar description."
    end

    local description = sourceDescription:Clone()
    pcall(function() description.RightLeg = KORBLOX_RIGHT_LEG_ID end)
    local sourceModel = CreateHumanoidModelFromDescriptionCompat(description, Enum.HumanoidRigType.R15)
    SafeDestroy(description)
    SafeDestroy(sourceDescription)
    if not sourceModel then return false, "Could not build the R15 Korblox model." end

    RemoveFakeKorbloxR15(char)
    pcall(function() sourceModel:PivotTo(CFrame.new(0, -9999, 0)) end)
    sourceModel.Parent = workspace

    local copied = 0
    for _, name in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot"}) do
        local target = char:FindFirstChild(name)
        local source = sourceModel:FindFirstChild(name)
        if target and source and target:IsA("BasePart") and source:IsA("BasePart") then
            local overlay = source:Clone()
            overlay.Name       = KORBLOX_PREFIX .. name
            overlay.Anchored   = false
            overlay.CanCollide = false
            overlay.CanTouch   = false
            overlay.CanQuery   = false
            overlay.Massless   = true
            overlay.CFrame     = target.CFrame
            for _, descendant in ipairs(overlay:GetDescendants()) do
                if descendant:IsA("Attachment") or IsJoint(descendant) then
                    SafeDestroy(descendant)
                end
            end
            overlay.Parent = char
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = target
            weld.Part1 = overlay
            weld.Parent = overlay
            target.Transparency = 1
            copied = copied + 1
        end
    end

    SafeDestroy(sourceModel)
    if copied == 0 then
        RemoveFakeKorbloxR15(char)
        return false, "R15 Korblox body parts were not created."
    end
    return true, "Fake Korblox applied to R15."
end

local function CreateFakeKorblox(char, humanoid)
    if not char then return false, "Character not ready." end
    humanoid = humanoid or char:FindFirstChildOfClass("Humanoid")
    if not humanoid then return false, "Humanoid not ready." end
    if humanoid.RigType == Enum.HumanoidRigType.R15 then
        return CreateFakeKorbloxR15(char)
    elseif humanoid.RigType == Enum.HumanoidRigType.R6 then
        return CreateFakeKorbloxR6(char)
    end
    return false, "Unsupported rig."
end

local function SetHeadTransparency(char, value)
    local head = char and char:FindFirstChild("Head")
    if not head then return false end
    pcall(function() head.Transparency = value end)
    for _, child in ipairs(head:GetDescendants()) do
        if child:IsA("Decal") or child:IsA("Texture") or child:IsA("BasePart") then
            pcall(function() child.Transparency = value end)
        end
    end
    return true
end

local function ApplyAllExtras(character)
    character = character or LocalPlayer.Character
    if not character then return end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if Config.FakeHeadless or AutoSkinHeadless then
        SetHeadTransparency(character, 1)
    else
        SetHeadTransparency(character, 0)
    end
    if Config.FakeKorblox or AutoSkinKorblox then
        CreateFakeKorblox(character, humanoid)
    else
        RemoveFakeKorblox(character, humanoid)
    end
end

local function ResolveUserId(input)
    local cleaned = Trim(input)
    if cleaned == "" then return nil, "Empty field" end

    local numericId = tonumber(cleaned)
    if numericId and numericId >= 1 then
        return math.floor(numericId), nil
    end

    local urlId = cleaned:match("users/(%d+)")
    if urlId then
        return tonumber(urlId), nil
    end

    local ok, userId = pcall(function()
        return Players:GetUserIdFromNameAsync(cleaned)
    end)
    if ok and userId then
        return userId, nil
    end

    return nil, "Player not found"
end

local function GetUserName(userId)
    local ok, name = pcall(function()
        return Players:GetNameFromUserIdAsync(userId)
    end)
    return (ok and name) or ("ID: " .. tostring(userId))
end

local function ClearAppearance(character)
    for _, obj in ipairs(character:GetChildren()) do
        if obj:IsA("Accessory")
            or obj:IsA("Shirt")
            or obj:IsA("Pants")
            or obj:IsA("ShirtGraphic")
            or obj:IsA("BodyColors")
            or obj:IsA("CharacterMesh") then
            SafeDestroy(obj)
        end
    end
    RemoveFakeKorbloxR15(character)
    RemoveFakeKorbloxR6(character)
end

local function AttachAccessory(character, accessory)
    local handle = accessory:FindFirstChild("Handle")
    if not handle then
        SafeDestroy(accessory)
        return
    end

    for _, child in ipairs(handle:GetChildren()) do
        if IsJoint(child) then
            SafeDestroy(child)
        end
    end

    handle.CanCollide = false
    handle.Massless   = true
    handle.Anchored   = false

    local accAttachment = handle:FindFirstChildOfClass("Attachment")
    if accAttachment then
        for _, part in ipairs(character:GetChildren()) do
            if part:IsA("BasePart") then
                local targetAttachment = part:FindFirstChild(accAttachment.Name)
                if targetAttachment and targetAttachment:IsA("Attachment") then
                    accessory.Parent = character
                    handle.CFrame = targetAttachment.WorldCFrame * accAttachment.CFrame:Inverse()
                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = part
                    weld.Part1 = handle
                    weld.Parent = handle
                    return
                end
            end
        end
    end

    local head = character:FindFirstChild("Head")
    if head then
        accessory.Parent = character
        handle.CFrame = head.CFrame * CFrame.new(0, 0.5, 0)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = head
        weld.Part1 = handle
        weld.Parent = handle
    end
end

local function ApplyAvatarByUserId(userId, givenDesc)
    local character = LocalPlayer.Character
    if not character then return false, "Character not found" end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not hrp then return false, "No Humanoid/RootPart" end

    local okDesc, desc = pcall(function()
        if givenDesc then return givenDesc end
        return Players:GetHumanoidDescriptionFromUserIdAsync(userId)
    end)
    if not okDesc or not desc then
        okDesc, desc = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(userId)
        end)
    end
    if not okDesc or not desc then
        return false, "Failed to load profile"
    end

    local authorHasKorblox = false
    pcall(function()
        authorHasKorblox = (tonumber(desc.RightLeg) == KORBLOX_RIGHT_LEG_ID)
    end)

    local authorHasHeadless = false
    pcall(function()
        authorHasHeadless = (tonumber(desc.Head) == HEADLESS_HEAD_ID)
    end)

    local dummy = CreateHumanoidModelFromDescriptionCompat(desc, humanoid.RigType)
    if not dummy then
        SafeDestroy(desc)
        return false, "Failed to generate model"
    end

    local savedCFrame  = hrp.CFrame
    local oldHipHeight = humanoid.HipHeight
    hrp.Anchored = true
    hrp.AssemblyLinearVelocity  = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero

    local success, err = pcall(function()
        ClearAppearance(character)

        local dummyColors = dummy:FindFirstChildOfClass("BodyColors")
        if dummyColors then
            dummyColors:Clone().Parent = character
        end

        local bodyPartNames = {
            "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
            "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand",
            "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg",
            "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"
        }
        for _, partName in ipairs(bodyPartNames) do
            local myPart    = character:FindFirstChild(partName)
            local dummyPart = dummy:FindFirstChild(partName)
            if myPart and dummyPart and myPart:IsA("BasePart") and dummyPart:IsA("BasePart") then
                myPart.Color        = dummyPart.Color
                myPart.Transparency = dummyPart.Transparency
                if myPart.Material == Enum.Material.Neon then
                    myPart.Material = Enum.Material.Plastic
                end
            end
        end

        for _, item in ipairs(dummy:GetChildren()) do
            if item:IsA("Shirt") or item:IsA("Pants") or item:IsA("ShirtGraphic") or item:IsA("CharacterMesh") then
                item:Clone().Parent = character
            end
        end

        local myHead    = character:FindFirstChild("Head")
        local dummyHead = dummy:FindFirstChild("Head")
        if myHead and dummyHead then
            local dummyMesh = dummyHead:FindFirstChildOfClass("SpecialMesh")
            local myMesh    = myHead:FindFirstChildOfClass("SpecialMesh")
            if dummyMesh then
                if myMesh then SafeDestroy(myMesh) end
                dummyMesh:Clone().Parent = myHead
            end

            if (dummyHead.Transparency >= 0.9)
                or (dummyMesh and tostring(dummyMesh.MeshId):find(HEADLESS_MESH_ID, 1, true) ~= nil) then
                authorHasHeadless = true
            end

            for _, child in ipairs(myHead:GetChildren()) do
                if child:IsA("Decal") then SafeDestroy(child) end
            end

            if authorHasHeadless or Config.FakeHeadless then
                SetHeadTransparency(character, 1)
            else
                myHead.Transparency = dummyHead.Transparency
                local dummyFace = dummyHead:FindFirstChildOfClass("Decal")
                if dummyFace then dummyFace:Clone().Parent = myHead end
            end
        end

        for _, item in ipairs(dummy:GetChildren()) do
            if item:IsA("Accessory") then
                AttachAccessory(character, item:Clone())
            end
        end

        AutoSkinHeadless = authorHasHeadless
        AutoSkinKorblox  = authorHasKorblox

        SafeDestroy(SavedDescription)
        SavedDescription = desc:Clone()
    end)

    SafeDestroy(desc)
    SafeDestroy(dummy)

    task.wait(0.05)
    humanoid.HipHeight = (humanoid.RigType == Enum.HumanoidRigType.R6) and 0 or oldHipHeight
    hrp.CFrame = savedCFrame + Vector3.new(0, 0.2, 0)
    hrp.Anchored = false
    humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)

    if success then
        task.defer(function()
            if not closed and character.Parent then
                if Config.FakeHeadless or AutoSkinHeadless then
                    SetHeadTransparency(character, 1)
                end
                if Config.FakeKorblox or AutoSkinKorblox then
                    CreateFakeKorblox(character, humanoid)
                end
            end
        end)
    else
        warn("[AvatarChanger Error]:", err)
        return false, "Failed to apply"
    end

    local tags = {}
    if AutoSkinHeadless then table.insert(tags, "Headless") end
    if AutoSkinKorblox  then table.insert(tags, "Korblox")  end
    if #tags > 0 then
        return true, "Skin applied (auto: " .. table.concat(tags, " + ") .. ")!"
    end
    return true, "Skin applied!"
end

local Wardrobe = { Items = {}, RemovedBySkin = {}, OnChanged = nil }

local CLOTHING = { Shirt = true, Pants = true, ShirtGraphic = true }

local function CurrentSkinKey()
    if not SkinEquipped then return "original" end
    return SavedCopy and ("copy:" .. SavedCopy.uid) or tostring(SavedUserId or "original")
end

local function SafeClone(obj)
    local copy
    pcall(function()
        obj.Archivable = true
        copy = obj:Clone()
    end)
    return copy
end

function Wardrobe.Changed()
    if Wardrobe.OnChanged then Wardrobe.OnChanged() end
end

local NameCache = {}
local CLOTHING_FIELD = { Shirt = "Shirt", Pants = "Pants", ShirtGraphic = "GraphicTShirt" }

local function CurrentDescription()
    if SavedDescription then return SavedDescription end
    local desc
    pcall(function()
        desc = LocalPlayer.Character:FindFirstChildOfClass("Humanoid"):GetAppliedDescription()
    end)
    return desc
end

local function LookupName(entry)
    local id = entry.assetId
    if not id then return end
    if NameCache[id] then
        entry.name = NameCache[id]
        return
    end
    task.spawn(function()
        local ok, info = pcall(function() return MarketplaceService:GetProductInfo(id) end)
        if ok and type(info) == "table" and info.Name then
            NameCache[id] = info.Name
            entry.name = info.Name
            if not closed then Wardrobe.Changed() end
        end
    end)
end

function Wardrobe.SetRemoved(entry, removed)
    entry.equipped = not removed
    if entry.source == "skin" then
        local skin = CurrentSkinKey()
        Wardrobe.RemovedBySkin[skin] = Wardrobe.RemovedBySkin[skin] or {}
        Wardrobe.RemovedBySkin[skin][entry.key] = removed or nil
    end
end

function Wardrobe.Remove(entry)
    SafeDestroy(entry.live)
    entry.live = nil
    Wardrobe.SetRemoved(entry, true)
end

function Wardrobe.Equip(entry)
    local character = LocalPlayer.Character
    if not character then return false, "Character not found" end
    local copy = entry.template and SafeClone(entry.template)
    if not copy then return false, "This item can not be restored" end

    if CLOTHING[entry.kind] then

        for _, other in ipairs(Wardrobe.Items) do
            if other ~= entry and other.kind == entry.kind and other.equipped then
                Wardrobe.Remove(other)
            end
        end
        local old = character:FindFirstChildOfClass(entry.kind)
        if old then SafeDestroy(old) end
        copy:SetAttribute("SACKey", entry.key)
        copy.Parent = character
    else
        SafeDestroy(entry.live)
        copy:SetAttribute("SACKey", entry.key)
        AttachAccessory(character, copy)
        if copy.Parent ~= character then return false, "This item has no handle" end
    end
    entry.live = copy
    Wardrobe.SetRemoved(entry, false)
    return true, entry.name .. " equipped"
end

function Wardrobe.Scan(fresh)
    local character = LocalPlayer.Character
    if not character then return end

    local byKey, items = {}, {}
    for _, entry in ipairs(Wardrobe.Items) do
        if entry.source == "catalog" or not fresh then
            byKey[entry.key] = entry
            table.insert(items, entry)
        end
    end
    Wardrobe.Items = items

    local removed = Wardrobe.RemovedBySkin[CurrentSkinKey()] or {}
    local desc = CurrentDescription()
    for _, obj in ipairs(character:GetChildren()) do
        local isAccessory = obj:IsA("Accoutrement")
        if isAccessory or CLOTHING[obj.ClassName] then
            local tagged = obj:GetAttribute("SACKey")
            if not (tagged and byKey[tagged]) then
                local base, n = obj.ClassName .. ":" .. obj.Name, 1
                while byKey[base .. "#" .. n] do n = n + 1 end
                local key = base .. "#" .. n
                pcall(function() obj:SetAttribute("SACKey", key) end)
                local entry = {
                    key      = key,
                    name     = obj.Name:match("^Accessory %((.+)%)$") or obj.Name,
                    kind     = isAccessory and "Accessory" or obj.ClassName,
                    source   = "skin",
                    template = SafeClone(obj),
                    live     = obj,
                    equipped = true,
                }
                if isAccessory then
                    local id
                    pcall(function() id = tonumber(obj:GetAttribute("AssetId")) end)
                    if not id then pcall(function() id = tonumber(obj.SourceAssetId) end) end
                    if id and id > 0 then entry.assetId = id end
                elseif desc then
                    local id
                    pcall(function() id = tonumber(desc[CLOTHING_FIELD[obj.ClassName]]) end)
                    if id and id > 0 then entry.assetId = id end
                end
                LookupName(entry)
                byKey[key] = entry
                table.insert(items, entry)
                if removed[key] then Wardrobe.Remove(entry) end
            end
        end
    end

    if fresh then
        for _, entry in ipairs(items) do
            if entry.source == "catalog" and entry.equipped then
                pcall(Wardrobe.Equip, entry)
            end
        end
    end
    Wardrobe.Changed()
end

local function LoadCatalogItem(rawInput)
    local cleaned = Trim(rawInput)
    local assetId = tonumber(cleaned)
        or tonumber(cleaned:match("catalog/(%d+)") or "")
        or tonumber(cleaned:match("(%d+)") or "")
    if not assetId then return false, "Invalid Catalog ID or link" end
    if not LocalPlayer.Character then return false, "Character not found" end

    for _, entry in ipairs(Wardrobe.Items) do
        if entry.assetId == assetId then
            if entry.equipped then return false, "This item is already equipped" end
            return Wardrobe.Equip(entry)
        end
    end

    local itemObj
    local ok1, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(assetId)) end)
    if ok1 and type(objs) == "table" and objs[1] then
        itemObj = objs[1]
    else
        local ok2, model = pcall(function() return InsertService:LoadAsset(assetId) end)
        if ok2 and model then
            itemObj = model:GetChildren()[1]
            if itemObj then itemObj.Parent = nil end
            SafeDestroy(model)
        end
    end
    if not itemObj then return false, "Failed to load item (ID: " .. assetId .. ")" end

    local isAccessory = itemObj:IsA("Accoutrement")
    if not isAccessory and not CLOTHING[itemObj.ClassName] then
        SafeDestroy(itemObj)
        return false, "This item type is not supported"
    end

    local entry = {
        key      = "catalog:" .. assetId,
        name     = itemObj.Name,
        kind     = isAccessory and "Accessory" or itemObj.ClassName,
        source   = "catalog",
        assetId  = assetId,
        template = itemObj,
        equipped = false,
    }
    table.insert(Wardrobe.Items, entry)
    local ok, msg = Wardrobe.Equip(entry)
    if ok then LookupName(entry) else table.remove(Wardrobe.Items) end
    return ok, msg
end

local Copied = {}
local NUMBER_FIELDS = {
    "Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
    "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale",
}
local COLOR_FIELDS = { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }

pcall(function()
    if CanUseFiles() and isfile(COPIED_FILE) then
        local list = JSONDecodeSafe(readfile(COPIED_FILE))
        if type(list) == "table" then Copied = list end
    end
end)

local function SaveCopied()
    if not CanUseFiles() then return false end
    return (pcall(function() writefile(COPIED_FILE, JSONEncodeSafe(Copied)) end))
end

local function ReadDescription(desc)
    local data, items = { accessories = {} }, 0
    for _, field in ipairs(NUMBER_FIELDS) do
        pcall(function() data[field] = tonumber(desc[field]) end)
    end
    for _, field in ipairs(COLOR_FIELDS) do
        pcall(function()
            local c = desc[field]
            data[field] = { c.R, c.G, c.B }
        end)
    end
    pcall(function()
        for _, acc in ipairs(desc:GetAccessories(true)) do
            local saved = {
                AssetId = acc.AssetId, AccessoryType = acc.AccessoryType.Name,
                IsLayered = acc.IsLayered == true, Order = acc.Order, Puffiness = acc.Puffiness,
            }
            for _, k in ipairs({ "Position", "Rotation", "Scale" }) do
                local v = acc[k]
                if v then saved[k] = { v.X, v.Y, v.Z } end
            end
            table.insert(data.accessories, saved)
        end
    end)
    items = #data.accessories
    for _, field in ipairs({ "Shirt", "Pants", "GraphicTShirt" }) do
        if (data[field] or 0) > 0 then items = items + 1 end
    end
    return data, items
end

local function BuildDescription(data)
    local desc = Instance.new("HumanoidDescription")
    for _, field in ipairs(NUMBER_FIELDS) do
        if data[field] then pcall(function() desc[field] = data[field] end) end
    end
    for _, field in ipairs(COLOR_FIELDS) do
        local c = data[field]
        if c then pcall(function() desc[field] = Color3.new(c[1], c[2], c[3]) end) end
    end
    local list = {}
    for _, acc in ipairs(data.accessories or {}) do
        pcall(function()
            local item = {
                AssetId = acc.AssetId, AccessoryType = Enum.AccessoryType[acc.AccessoryType],
                IsLayered = acc.IsLayered, Order = acc.Order, Puffiness = acc.Puffiness,
            }
            for _, k in ipairs({ "Position", "Rotation", "Scale" }) do
                local v = acc[k]
                if v then item[k] = Vector3.new(v[1], v[2], v[3]) end
            end
            table.insert(list, item)
        end)
    end
    pcall(function() desc:SetAccessories(list, true) end)
    return desc
end

local function CopyAvatar(player)
    local desc
    pcall(function()
        desc = player.Character:FindFirstChildOfClass("Humanoid"):GetAppliedDescription()
    end)
    local data, items
    if desc then data, items = ReadDescription(desc) end
    if not data or items == 0 then

        local ok, profile = pcall(function() return Players:GetHumanoidDescriptionFromUserIdAsync(player.UserId) end)
        if ok and profile then data, items = ReadDescription(profile) end
    end
    if not data then return false, "Could not read this avatar" end

    table.insert(Copied, 1, {
        uid = HttpService:GenerateGUID(false), name = player.Name, userId = player.UserId, items = items, data = data,
    })
    local saved = SaveCopied()
    return true, "Copied " .. player.Name .. ": " .. items .. " items" .. (saved and "" or " (this executor can not save files)")
end

local function ApplySavedSkin()
    if SavedCopy then return ApplyAvatarByUserId(nil, BuildDescription(SavedCopy.data)) end
    if not SavedUserId then return false, "Apply a skin first" end
    return ApplyAvatarByUserId(SavedUserId)
end

local ANIMATION_PACKS = {
    { "Astronaut",  891636393, 891636393, 891627522, 891621366, 891633237, 891617961, 891639666, 891663592, 891609353 },
    { "Bubbly",     910025107, 910034870, 910016857, 910004836, 910009958, 910001910, 910028158, 910030921, 909997997 },
    { "Cartoony",   742638842, 742640026, 742637942, 742637544, 742638445, 742637151, 742639220, 742639812, 742636889 },
    { "Elder",      845386501, 845403856, 845398858, 845397899, 845400520, 845396048, 845401742, 845403127, 845392038 },
    { "Knight",     657564596, 657552124, 658409194, 657595757, 657568135, 657600338, 657560551, 657557095, 658360781 },
    { "Levitation", 616010382, 616013216, 616008936, 616006778, 616008087, 616005863, 616011509, 616012453, 616003713 },
    { "Mage",       707861613, 707897309, 707853694, 707742142, 707855907, 707829716, 707876443, 707894699, 707826056 },
    { "Ninja",      656118852, 656121766, 656117878, 656117400, 656118341, 656115606, 656119721, 656121397, 656114359 },
    { "Pirate",     750783738, 750785693, 750782230, 750781874, 750782770, 750780242, 750784579, 750785176, 750779899 },
    { "Robot",      616091570, 616095330, 616090535, 616088211, 616089559, 616087089, 616092998, 616094091, 616086039 },
    { "Rthro",      2510198475, 2510202577, 2510197830, 2510197257, 2510196951, 2510195892, 2510199791, 2510201162, 2510192778 },
    { "Stylish",    616140816, 616146177, 616139451, 616136790, 616138447, 616134815, 616143378, 616144772, 616133594 },
    { "Superhero",  616117076, 616122287, 616115533, 616111295, 616113536, 616108001, 616119360, 616120861, 616104706 },
    { "Toy",        782842708, 782843345, 782847020, 782841498, 782845736, 782846423, 782844582, 782845186, 782843869 },
    { "Vampire",    1083462077, 1083473930, 1083455352, 1083445855, 1083450166, 1083443587, 1083464683, 1083467779, 1083439238 },
    { "Werewolf",   1083216690, 1083178339, 1083218792, 1083195517, 1083214717, 1083189019, 1083222527, 1083225406, 1083182000 },
    { "Zombie",      616163682, 616168032, 616161997, 616158929, 616160636, 616157476, 616165109, 616166655, 616156119 },
}

-- Official Roblox Avatar Animation bundle IDs used for distinct catalog thumbnails.
local ANIMATION_BUNDLE_IDS = {
    Astronaut = 34, Bubbly = 39, Cartoony = 56, Elder = 48, Knight = 68,
    Levitation = 79, Mage = 63, Ninja = 75, Pirate = 55, Robot = 82,
    Rthro = 356, Stylish = 83, Superhero = 81, Toy = 43,
    Vampire = 33, Werewolf = 32, Zombie = 80,
}

local function IsR6Character()
    local character = LocalPlayer.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R6
end

local function ApplyAnimationPack(packName)
    local character = LocalPlayer.Character
    local humanoid  = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid then return false, "Character not found" end
    if humanoid.RigType ~= Enum.HumanoidRigType.R15 then
        return false, "Animation packs need an R15 character"
    end
    local animate = character:FindFirstChild("Animate")
    if not animate then return false, "This game uses its own animation system" end

    local pack
    for _, p in ipairs(ANIMATION_PACKS) do
        if p[1] == packName then pack = p end
    end
    if packName ~= "" and not pack then return false, "Unknown animation pack" end

    local slots = pack and {
        run  = { pack[2] }, walk = { pack[3] }, jump = { pack[4] }, idle = { pack[5], pack[6] },
        fall = { pack[7] }, swim = { pack[8] }, swimidle = { pack[9] }, climb = { pack[10] },
    }

    local ok, err = pcall(function()
        animate.Disabled = true
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                track:Stop(0)
            end
        end
        for _, slot in ipairs({"run", "walk", "jump", "idle", "fall", "swim", "swimidle", "climb"}) do
            local holder = animate:FindFirstChild(slot)
            for _, anim in ipairs(holder and holder:GetChildren() or {}) do
                if anim:IsA("Animation") then
                    if not anim:GetAttribute("SACOriginal") then
                        anim:SetAttribute("SACOriginal", anim.AnimationId)
                    end
                    if slots then
                        local ids = slots[slot]
                        local id  = (anim.Name == "Animation2" and ids[2]) or ids[1]
                        anim.AnimationId = "rbxassetid://" .. id
                    else
                        anim.AnimationId = anim:GetAttribute("SACOriginal")
                    end
                end
            end
        end
    end)
    task.wait()
    pcall(function() animate.Disabled = false end)
    if not ok then
        warn("[AvatarChanger Animations]:", err)
        return false, "Failed to change animations"
    end
    return true, pack and (packName .. " animations equipped") or "Animations removed"
end

Track(LocalPlayer.CharacterAdded:Connect(function(char)
    if closed then return end
    if not IsKeySessionValid() then return end
    char:WaitForChild("HumanoidRootPart", 8)
    char:WaitForChild("Humanoid", 8)
    task.wait(0.8)
    if closed or LocalPlayer.Character ~= char then return end
    if Config.ReapplyEnabled and SkinEquipped then
        ApplySavedSkin()
    else
        ApplyAllExtras(char)
    end
    Wardrobe.Scan(true)
    if Config.AnimationPack ~= "" then
        ApplyAnimationPack(Config.AnimationPack)
    end
    Spoof.Update()
end))

local function Hex(h) return Color3.fromHex(h) end

local THEMES = {
    { name = "Glass", group = "Base", bg = {"6E6862", "4A4643", "1B1B1B"}, panel = "0C0C0C", card = "1E1D1C",
      text = "FFFFFF", sub = "B9B4AF", accent = "FFFFFF", onAccent = "111111", glow = {"4C8DFF", "8FD3FF"}, fx = "none", fxc = {"FFFFFF"} },

    { name = "Bleach", group = "Anime", bg = {"2A2A2E", "131316", "060607"}, panel = "050506", card = "1B1B20",
      text = "FFFFFF", sub = "B4B4BE", accent = "FF7A1A", onAccent = "140800", glow = {"FF7A1A", "FFFFFF"}, fx = "embers", fxc = {"FF7A1A", "5A5A64", "FFFFFF"} },
    { name = "Code Geass", group = "Anime", bg = {"3B1556", "1E0B33", "0A0414"}, panel = "0D0518", card = "281140",
      text = "FBF4FF", sub = "C3A9DA", accent = "D9B04A", onAccent = "1C1200", glow = {"E0284F", "B65CFF"}, fx = "feathers", fxc = {"5B2A80", "8E3BD1"} },
    { name = "Re:Zero", group = "Anime", bg = {"6C6FA8", "3C3C70", "171732"}, panel = "11112A", card = "2B2B56",
      text = "FFFFFF", sub = "C4C6EE", accent = "CFC4FF", onAccent = "1C1740", glow = {"A78BFA", "8FE3FF"}, fx = "snow", fxc = {"E6E1FF", "A9DFFF"} },
    { name = "Attack on Titan", group = "Anime", bg = {"5E5A3E", "37371F", "17170D"}, panel = "11110A", card = "2F2E1C",
      text = "FAF5E4", sub = "C9BF9D", accent = "D8B36A", onAccent = "221703", glow = {"8C2F24", "D8B36A"}, fx = "leaves", fxc = {"7C8F4A", "B08B4A"} },
    { name = "Demon Slayer", group = "Anime", bg = {"14584F", "0B302C", "061413"}, panel = "04100F", card = "11322E",
      text = "F4FFFC", sub = "A3CFC6", accent = "2FC2A0", onAccent = "00201A", glow = {"FF5A36", "4FB7FF"}, fx = "petals", fxc = {"F4A6C6", "FFD3E2"} },
    { name = "Rimuru", group = "Anime", bg = {"3E9BD0", "1C5688", "0A2140"}, panel = "071A33", card = "154270",
      text = "FFFFFF", sub = "B9DDF5", accent = "8BE4FF", onAccent = "03263B", glow = {"5FD4FF", "FFD75F"}, fx = "bubbles", fxc = {"9BE7FF", "D5F6FF"} },

    { name = "Four Seasons", group = "Seasonal", bg = {"4F8F6A", "8A6A3A", "2B4A6E"}, panel = "0D1512", card = "22352C",
      text = "FFFFFF", sub = "D6DFD2", accent = "FFE08A", onAccent = "2B2000", glow = {"FF9EC4", "8FD8FF"}, fx = "seasons", fxc = {"FFB7D2", "8FD36A", "F08A32", "FFFFFF"} },
    { name = "Spring", group = "Seasonal", bg = {"C77F9E", "6F7F58", "24382A"}, panel = "16231A", card = "34482F",
      text = "FFFFFF", sub = "E6DCE0", accent = "FFC4DA", onAccent = "3E1224", glow = {"FF9EC4", "B4E08A"}, fx = "petals", fxc = {"FFC4DA", "FFFFFF"} },
    { name = "Summer", group = "Seasonal", bg = {"2F9FB8", "1E6E86", "0C3346"}, panel = "082633", card = "17506A",
      text = "FFFFFF", sub = "C4E6EE", accent = "FFD24D", onAccent = "2E2000", glow = {"FFD24D", "FF8F5A"}, fx = "bubbles", fxc = {"FFE9A0", "BFF3FF"} },
    { name = "Autumn", group = "Seasonal", bg = {"9A5424", "5C2E18", "21110C"}, panel = "170C08", card = "432317",
      text = "FFF6EA", sub = "E2C3A6", accent = "F2A541", onAccent = "2A1500", glow = {"F2A541", "C8452B"}, fx = "leaves", fxc = {"E8862E", "C8452B", "E7BE4A"} },
    { name = "Winter Frost", group = "Seasonal", bg = {"8FB3CE", "48708F", "152C40"}, panel = "0E2233", card = "27485F",
      text = "FFFFFF", sub = "CFE2F0", accent = "F2FAFF", onAccent = "12324A", glow = {"BFE9FF", "FFFFFF"}, fx = "snow", fxc = {"FFFFFF"} },
    { name = "New Year", group = "Seasonal", bg = {"1C5A3C", "0E3324", "07150F"}, panel = "06140E", card = "163C2A",
      text = "FFFDF5", sub = "B5D3C2", accent = "C93030", onAccent = "FFFFFF", glow = {"FFD75F", "D93A3A"}, fx = "snow", fxc = {"FFFFFF", "FFE9A8"} },
    { name = "Halloween", group = "Seasonal", bg = {"5A2A0C", "2A1410", "0C0709"}, panel = "0B0608", card = "2E1812",
      text = "FFF6EC", sub = "D9B79C", accent = "FF8A1F", onAccent = "1E0C00", glow = {"FF8A1F", "8B3DFF"}, fx = "embers", fxc = {"FF8A1F", "FFC15A"} },
    { name = "Witch Night", group = "Seasonal", bg = {"3D2468", "1B1238", "080612"}, panel = "0A0717", card = "251A48",
      text = "F7F3FF", sub = "BCAEDD", accent = "8BE04E", onAccent = "0F2300", glow = {"8BE04E", "A45CFF"}, fx = "leaves", fxc = {"8BE04E", "FF8A1F", "A45CFF"} },
}

local function FindTheme(name)
    for _, t in ipairs(THEMES) do
        if t.name == name then return t end
    end
    return THEMES[1]
end

local UI = { Theme = FindTheme(Config.Theme), Registry = {}, Refreshers = {}, Pages = {}, Nav = {} }
local FONT, FONT_MED, FONT_BOLD = Enum.Font.Gotham, Enum.Font.GothamMedium, Enum.Font.GothamBold

function UI.Color(role)
    if role == "good" then return Color3.fromRGB(130, 225, 155) end
    if role == "bad"  then return Color3.fromRGB(255, 120, 120) end
    if role == "warn" then return Color3.fromRGB(250, 210, 110) end
    if role == "line" then return Color3.new(1, 1, 1) end
    return Hex(UI.Theme[role])
end

function UI.Tween(obj, time, props)
    local ok = pcall(function()
        TweenService:Create(obj, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
    end)
    if not ok then
        for k, v in pairs(props) do obj[k] = v end
    end
end

function UI.Paint(obj, prop, role)
    local entry = UI.Registry[obj]
    if not entry then
        entry = {}
        UI.Registry[obj] = entry
        obj.Destroying:Connect(function() UI.Registry[obj] = nil end)
    end
    entry[prop] = role
    obj[prop] = UI.Color(role)
end

function UI.New(class, props)
    local obj = Instance.new(class)
    local parent, paint = props.Parent, props.Paint
    props.Parent, props.Paint = nil, nil
    if obj:IsA("GuiObject") then obj.BorderSizePixel = 0 end
    for k, v in pairs(props) do obj[k] = v end
    if paint then
        for prop, role in pairs(paint) do UI.Paint(obj, prop, role) end
    end
    obj.Parent = parent
    return obj
end

function UI.Corner(parent, radius)
    return UI.New("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

function UI.Stroke(parent, transparency)
    return UI.New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = transparency or 0.88,
        Paint = { Color = "line" }, Parent = parent,
    })
end

function UI.Box(parent, size, pos, role, transparency, radius)
    local f = UI.New("Frame", {
        Size = size, Position = pos or UDim2.new(), BackgroundTransparency = role and (transparency or 0) or 1,
        Paint = role and { BackgroundColor3 = role } or nil, Parent = parent,
    })
    if radius then UI.Corner(f, radius) end
    return f
end

function UI.Label(parent, text, size, pos, textSize, role, font)
    return UI.New("TextLabel", {
        Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 1, Text = text,
        TextSize = textSize or 12, Font = font or FONT, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Paint = { TextColor3 = role or "text" }, Parent = parent,
    })
end

function UI.Button(parent, text, size, pos, style, onClick)
    local b = UI.New("TextButton", {
        Size = size, Position = pos or UDim2.new(), Text = text, AutoButtonColor = false,
        Font = FONT_MED, TextSize = 12, Parent = parent,
    })
    UI.Corner(b, 8)
    local rest = 0
    local function Style(s)
        if s == "accent" or s == "good" then
            rest = 0
            UI.Paint(b, "BackgroundColor3", s == "good" and "good" or "accent")
            UI.Paint(b, "TextColor3", "onAccent")
        else
            rest = 0.9
            UI.Paint(b, "BackgroundColor3", s == "danger" and "bad" or "line")
            UI.Paint(b, "TextColor3", s == "danger" and "bad" or "text")
        end
        b.BackgroundTransparency = rest
    end
    Style(style or "ghost")
    b.MouseEnter:Connect(function() UI.Tween(b, 0.12, { BackgroundTransparency = rest == 0 and 0.15 or 0.8 }) end)
    b.MouseLeave:Connect(function() UI.Tween(b, 0.12, { BackgroundTransparency = rest }) end)
    if onClick then
        b.Activated:Connect(function()
            onClick()
        end)
    end
    return b, Style
end

function UI.Input(parent, placeholder, size, pos, text)
    local box = UI.New("TextBox", {
        Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 0.94, PlaceholderText = placeholder,
        Text = text or "", Font = FONT, TextSize = 12, ClearTextOnFocus = false, ClipsDescendants = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Paint = { BackgroundColor3 = "line", TextColor3 = "text", PlaceholderColor3 = "sub" }, Parent = parent,
    })
    UI.Corner(box, 8)
    UI.Stroke(box, 0.88)
    UI.New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = box })
    return box
end

local ICONS = {
    Avatar     = { {7, 2, 7, 7, 4}, {3, 11, 15, 7, 4} },
    Wardrobe   = { {3, 3, 4, 14, 1}, {8, 3, 4, 9, 1}, {13, 3, 4, 6, 1} },
    Animations = { {2, 4, 11, 3, 1}, {6, 9, 12, 3, 1}, {3, 14, 9, 3, 1} },
    Favourite  = { {4, 2, 12, 3, 1}, {4, 2, 3, 16, 1}, {13, 2, 3, 16, 1}, {7, 11, 6, 3, 1} },
    ["Copied Avatar"] = { {7, 2, 11, 3, 1}, {15, 5, 3, 8, 1}, {2, 7, 11, 11, 2} },
    Themes     = { {3, 3, 6, 6, 3}, {11, 3, 6, 6, 3}, {3, 11, 6, 6, 3}, {11, 11, 6, 6, 3} },
    Settings   = { {2, 5, 16, 2, 1}, {11, 3, 6, 6, 3}, {2, 13, 16, 2, 1}, {4, 11, 6, 6, 3} },
    Search     = { {3, 3, 11, 11, 6} },
}

function UI.Icon(parent, name, size, pos, role)
    local holder = UI.Box(parent, UDim2.fromOffset(size, size), pos)
    local k, parts = size / 20, {}
    for _, s in ipairs(ICONS[name]) do
        local p = UI.Box(holder, UDim2.fromOffset(s[3] * k, s[4] * k), UDim2.fromOffset(s[1] * k, s[2] * k), role, 0, s[5])
        table.insert(parts, p)
    end
    return holder, parts
end

local ScreenGui = UI.New("ScreenGui", {
    Name = "SafeAvatarChanger", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = GuiParent,
})

local WIN_W, WIN_H = 800, 540
local DOCK_H = 76

local SERIF = FONT_BOLD
for _, fontName in ipairs({ "Merriweather", "Garamond" }) do
    local okFont, font = pcall(function() return Enum.Font[fontName] end)
    if okFont and font then
        SERIF = font
        break
    end
end

UI.Logos = {}
function UI.Logo(parent, size, pos)
    local img = UI.New("ImageLabel", {
        Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit, Parent = parent,
    })
    local fallback = UI.Label(img, "R", UDim2.fromScale(1, 1), nil, math.floor(size * 0.6), "text", SERIF)
    fallback.Name = "Fallback"
    fallback.TextXAlignment = Enum.TextXAlignment.Center
    table.insert(UI.Logos, img)
    return img
end

local Window = UI.New("Frame", {
    Name = "Window", Size = UDim2.fromOffset(WIN_W, WIN_H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.12,
    Active = true, Visible = false, Parent = ScreenGui,
})
UI.Corner(Window, 16)
UI.New("UIStroke", {
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 6, Color = Color3.fromRGB(8, 8, 10), Parent = Window,
})
UI.WindowGradient = UI.New("UIGradient", { Rotation = 55, Parent = Window })
UI.Scale = UI.New("UIScale", { Parent = Window })

-- Resize only from the four outer edges. Drag the window from the inner left/right side grips.
do
    local MIN_W, MIN_H, MAX_W, MAX_H = 620, 430, 1280, 900
    local activeResize, activeDrag = nil, nil

    local function IsPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end

    local function beginResize(input, dx, dy)
        activeDrag = nil
        activeResize = {
            start = input.Position,
            size = Vector2.new(Window.Size.X.Offset, Window.Size.Y.Offset),
            pos = Window.Position,
            scale = math.max(UI.Scale.Scale, 0.4),
            dirX = dx, dirY = dy,
        }
    end

    local function beginDrag(input)
        activeResize = nil
        activeDrag = { start = input.Position, pos = Window.Position }
    end

    local function updateResize(input)
        if not activeResize then return end
        local delta = (input.Position - activeResize.start) / activeResize.scale
        local oldW, oldH = activeResize.size.X, activeResize.size.Y
        local newW = math.clamp(oldW + delta.X * activeResize.dirX, MIN_W, MAX_W)
        local newH = math.clamp(oldH + delta.Y * activeResize.dirY, MIN_H, MAX_H)
        local movedX = (activeResize.dirX ~= 0) and (newW - oldW) * activeResize.dirX * 0.5 or 0
        local movedY = (activeResize.dirY ~= 0) and (newH - oldH) * activeResize.dirY * 0.5 or 0
        Window.Size = UDim2.fromOffset(newW, newH)
        Window.Position = UDim2.new(activeResize.pos.X.Scale, activeResize.pos.X.Offset + movedX,
            activeResize.pos.Y.Scale, activeResize.pos.Y.Offset + movedY)
        UI.Scale.Scale = UI.FitScreen()
    end

    local edgeSpecs = {
        { "Left", -1, 0, UDim2.new(0, 0, 0, 18), UDim2.new(0, 6, 1, -36) },
        { "Right", 1, 0, UDim2.new(1, -6, 0, 18), UDim2.new(0, 6, 1, -36) },
        { "Top", 0, -1, UDim2.new(0, 18, 0, 0), UDim2.new(1, -36, 0, 6) },
        { "Bottom", 0, 1, UDim2.new(0, 18, 1, -6), UDim2.new(1, -36, 0, 6) },
    }
    for _, spec in ipairs(edgeSpecs) do
        local edge = UI.New("Frame", {
            Name = "Resize" .. spec[1], Position = spec[4], Size = spec[5],
            BackgroundTransparency = 1, Active = true, ZIndex = 120, Parent = Window,
        })
        edge.InputBegan:Connect(function(input)
            if IsPress(input) then beginResize(input, spec[2], spec[3]) end
        end)
    end

    local cornerSpecs = {
        { "TopLeft", -1, -1, UDim2.new(0, 0, 0, 0) },
        { "TopRight", 1, -1, UDim2.new(1, -14, 0, 0) },
        { "BottomLeft", -1, 1, UDim2.new(0, 0, 1, -14) },
        { "BottomRight", 1, 1, UDim2.new(1, -14, 1, -14) },
    }
    for _, spec in ipairs(cornerSpecs) do
        local cornerHandle = UI.New("Frame", {
            Name = "ResizeCorner" .. spec[1], Position = spec[4], Size = UDim2.fromOffset(14, 14),
            BackgroundColor3 = UI.Color("accent"), BackgroundTransparency = 0.72,
            Active = true, ZIndex = 125, Parent = Window,
        })
        UI.Corner(cornerHandle, 5)
        cornerHandle.InputBegan:Connect(function(input)
            if IsPress(input) then beginResize(input, spec[2], spec[3]) end
        end)
    end

    local dragSpecs = {
        { "LeftSideDrag", UDim2.new(0, 8, 0, 76), UDim2.new(0, 8, 1, -152) },
        { "RightSideDrag", UDim2.new(1, -16, 0, 76), UDim2.new(0, 8, 1, -152) },
    }
    for _, spec in ipairs(dragSpecs) do
        local grip = UI.New("Frame", {
            Name = spec[1], Position = spec[2], Size = spec[3], BackgroundTransparency = 1,
            Active = true, ZIndex = 110, Parent = Window,
        })
        grip.InputBegan:Connect(function(input)
            if IsPress(input) then beginDrag(input) end
        end)
    end

    Track(UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if activeResize then
                updateResize(input)
            elseif activeDrag then
                local delta = (input.Position - activeDrag.start) / math.max(UI.Scale.Scale, 0.4)
                Window.Position = UDim2.new(activeDrag.pos.X.Scale, activeDrag.pos.X.Offset + delta.X,
                    activeDrag.pos.Y.Scale, activeDrag.pos.Y.Offset + delta.Y)
            end
        end
    end))
    Track(UserInputService.InputEnded:Connect(function(input)
        if IsPress(input) then
            activeResize, activeDrag = nil, nil
        end
    end))
end

UI.Backdrop = UI.New("ImageLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.2,
    ScaleType = Enum.ScaleType.Crop, Visible = false, Parent = Window,
})
UI.Corner(UI.Backdrop, 16)
UI.ParticleLayer = UI.New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, Parent = Window,
})

local GlowEdge = UI.New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Window })
UI.Corner(GlowEdge, 16)
do
    local edge = UI.New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1.5, Transparency = 0.35,
        Color = Color3.new(1, 1, 1), Parent = GlowEdge,
    })
    UI.GlowGradient = UI.New("UIGradient", { Parent = edge })
end

local Content = UI.Box(Window, UDim2.fromScale(1, 1))

local TopBar = UI.New("Frame", {
    Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Parent = Content,
})
UI.Logo(TopBar, 34, UDim2.fromOffset(16, 11))
UI.Label(TopBar, "Roxo Changer", UDim2.fromOffset(130, 25), UDim2.fromOffset(56, 4), 16, "text", SERIF)
local OwnNameButton = UI.New("TextButton", {
    Size = UDim2.fromOffset(130, 18), Position = UDim2.fromOffset(56, 31), Text = "", BackgroundTransparency = 1,
    AutoButtonColor = false, Font = FONT_MED, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
    Paint = { TextColor3 = "sub" }, Parent = TopBar,
})
local OwnChipName, OwnChipAvatar, OwnChipBadge
local function RefreshOwnName()
    local private = Config.HideOwnName == true
    OwnNameButton.Text = private and "Anonymus" or ("@" .. LocalPlayer.Name)
    if OwnChipName then OwnChipName.Text = private and "Anonymus" or LocalPlayer.Name end
    if OwnChipAvatar then
        OwnChipAvatar.Image = private and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150")
        OwnChipAvatar.BackgroundTransparency = private and 1 or 0.88
    end
    if OwnChipBadge then OwnChipBadge.Visible = not private end
    if UI.OwnSkinImage and SavedUserId == nil then
        UI.OwnSkinImage.Image = private and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150")
    end
    if UI.OwnSkinName and SavedUserId == nil then
        UI.OwnSkinName.Text = private and "Anonymus" or LocalPlayer.Name
    end
end
local function ToggleOwnPrivacy()
    Config.HideOwnName = not Config.HideOwnName
    RefreshOwnName()
    SaveConfig()
    UI.Refresh()
end
OwnNameButton.Activated:Connect(ToggleOwnPrivacy)
RefreshOwnName()
local SearchBox = UI.Input(TopBar, "Search in this tab", UDim2.fromOffset(250, 32), UDim2.fromOffset(196, 12))
SearchBox:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 32)
do
    local ic, parts = UI.Icon(TopBar, "Search", 16, UDim2.fromOffset(206, 20), "sub")
    parts[1].BackgroundTransparency = 1
    UI.New("UIStroke", { Thickness = 1.5, Paint = { Color = "sub" }, Parent = parts[1] })
    local handle = UI.Box(ic, UDim2.fromOffset(5, 2), UDim2.fromOffset(10, 11), "sub", 0, 1)
    handle.Rotation = 45
end

local StatusLabel = UI.Label(Content, "Ready", UDim2.new(1, -220, 0, 22), UDim2.new(0, 18, 1, -(DOCK_H + 38)), 12, "sub")
local function SetStatus(text, isError)
    StatusLabel.Text = tostring(text)
    UI.Paint(StatusLabel, "TextColor3", isError == "wait" and "warn" or (isError and "bad" or "good"))
end

local PAGE_NAMES = { "Avatar", "Favourite", "Copied Avatar", "Wardrobe", "Animations", "Themes", "Settings" }
local DOCK_LABELS = {
    Avatar = "Avatar", Favourite = "Favs", ["Copied Avatar"] = "Copied", Wardrobe = "Wardrobe",
    Animations = "Anims", Themes = "Themes", Settings = "Settings",
}

UI.Filters = {}
function UI.Query()
    return Trim(SearchBox.Text):lower()
end
function UI.Match(text)
    local q = UI.Query()
    return q == "" or tostring(text):lower():find(q, 1, true) ~= nil
end
function UI.Filtered(list)
    local out = {}
    for _, entry in ipairs(list) do
        if UI.Match(entry.name) then table.insert(out, entry) end
    end
    return out
end
function UI.ApplyFilter()
    local fn = UI.Filters[UI.CurrentPage]
    if fn then fn() end
end
SearchBox:GetPropertyChangedSignal("Text"):Connect(function() UI.ApplyFilter() end)

function UI.SelectPage(name)
    for _, n in ipairs(PAGE_NAMES) do
        local active = n == name
        UI.Pages[n].Visible = active
        local nav = UI.Nav[n]
        for _, part in ipairs(nav.parts) do
            UI.Paint(part, "BackgroundColor3", active and "text" or "sub")
        end
        UI.Paint(nav.label, "TextColor3", active and "text" or "sub")
        nav.dot.Visible = active
        nav.button.BackgroundTransparency = active and 0.92 or 1
    end
    UI.CurrentPage = name
    if SearchBox.Text ~= "" then SearchBox.Text = "" end
    UI.ApplyFilter()
    if name == "Wardrobe" and not isWorking then Wardrobe.Scan(false) end
    if name == "Copied Avatar" and UI.RefreshPlayers then UI.RefreshPlayers() end
    if name == "Animations" then UI.Refresh() end
end

local Dock = UI.Box(Content, UDim2.new(1, -28, 0, DOCK_H), UDim2.new(0, 14, 1, -(DOCK_H + 12)), "panel", 0.3, 20)
UI.Stroke(Dock, 0.9)
local NavHolder = UI.Box(Dock, UDim2.new(1, -284, 1, 0), UDim2.fromOffset(142, 0))
UI.New("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder, Parent = NavHolder,
})

do
    local clock = UI.Box(Dock, UDim2.fromOffset(120, DOCK_H - 16), UDim2.fromOffset(8, 8), "card", 0.35, 14)
    UI.ClockLabel = UI.Label(clock, "", UDim2.new(1, -16, 0, 30), UDim2.fromOffset(12, 6), 22, "text", SERIF)
    UI.DateLabel = UI.Label(clock, "", UDim2.new(1, -16, 0, 14), UDim2.fromOffset(12, 38), 11, "sub")

    local keyBox = UI.Box(Dock, UDim2.fromOffset(120, DOCK_H - 16), UDim2.new(1, -128, 0, 8), "card", 0.35, 14)
    UI.Label(keyBox, "KEY", UDim2.new(1, -16, 0, 12), UDim2.fromOffset(12, 7), 10, "sub", FONT_BOLD)
    UI.KeyLabel = UI.Label(keyBox, "", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(12, 21), 15, "text", SERIF)
    local track = UI.Box(keyBox, UDim2.new(1, -24, 0, 4), UDim2.fromOffset(12, 46), "line", 0.85, 2)
    UI.KeyBar = UI.Box(track, UDim2.fromScale(1, 1), nil, "accent", 0, 2)
end

for i, name in ipairs(PAGE_NAMES) do
    local page = UI.Box(Content, UDim2.new(1, -36, 1, -(58 + DOCK_H + 40)), UDim2.fromOffset(18, 58))
    page.Name, page.Visible = name, false
    UI.Label(page, name, UDim2.fromOffset(180, 28), nil, 18, "text", SERIF)
    UI.Pages[name] = page

    local button = UI.New("TextButton", {
        Size = UDim2.fromOffset(56, 60), Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
        LayoutOrder = i, Paint = { BackgroundColor3 = "line" }, Parent = NavHolder,
    })
    UI.Corner(button, 12)
    local _, parts = UI.Icon(button, name, 20, UDim2.fromOffset(18, 9), "sub")
    local label = UI.Label(button, DOCK_LABELS[name], UDim2.fromOffset(56, 14), UDim2.fromOffset(0, 33), 9, "sub", FONT_MED)
    label.TextXAlignment = Enum.TextXAlignment.Center
    UI.Nav[name] = {
        button = button, parts = parts, label = label,
        dot = UI.Box(button, UDim2.fromOffset(4, 4), UDim2.fromOffset(26, 52), "text", 0, 2),
    }
    button.Activated:Connect(function() UI.SelectPage(name) end)
end

function UI.Pills(page, names, onSelect)
    local widths, total = {}, 4
    for i, n in ipairs(names) do
        widths[i] = #n * 7 + 22
        total = total + widths[i]
    end
    local bar = UI.Box(page, UDim2.fromOffset(total, 26), UDim2.fromOffset(#page.Name * 10 + 24, 1), "panel", 0.5, 13)
    local buttons, x = {}, 2
    local function Select(name)
        for n, b in pairs(buttons) do
            b.BackgroundTransparency = n == name and 0.05 or 1
            UI.Paint(b, "TextColor3", n == name and "text" or "sub")
        end
        onSelect(name)
    end
    for i, n in ipairs(names) do
        local b = UI.New("TextButton", {
            Size = UDim2.fromOffset(widths[i], 22), Position = UDim2.fromOffset(x, 2), Text = n, AutoButtonColor = false,
            Font = FONT_MED, TextSize = 11, Paint = { BackgroundColor3 = "panel" }, Parent = bar,
        })
        UI.Corner(b, 11)
        b.Activated:Connect(function()
            Select(n)
        end)
        buttons[n] = b
        x = x + widths[i]
    end
    return Select
end

local COLUMN_MAX = 320
function UI.Column(parent, index, title)
    local col = {}
    col.Panel = UI.Box(parent, UDim2.new(1 / 3, -8, 0, 60), UDim2.new((index - 1) / 3, (index - 1) * 4, 0, 40), "panel", 0.38, 12)
    UI.Label(col.Panel, title, UDim2.new(1, -56, 0, 38), UDim2.fromOffset(14, 0), 14, "text", SERIF)
    col.Bubble = UI.Box(col.Panel, UDim2.fromOffset(22, 18), UDim2.new(1, -34, 0, 10), "line", 0.88, 9)
    col.Count = UI.Label(col.Bubble, "0", UDim2.fromScale(1, 1), nil, 11, "text", FONT_MED)
    col.Count.TextXAlignment = Enum.TextXAlignment.Center
    col.List = UI.New("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -44), Position = UDim2.fromOffset(6, 38), BackgroundTransparency = 1,
        ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(),
        Paint = { ScrollBarImageColor3 = "text" }, Parent = col.Panel,
    })
    UI.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = col.List })

    function col.Card(height, order)
        local c = UI.Box(col.List, UDim2.new(1, 0, 0, height), nil, "card", 0.22, 9)
        c.LayoutOrder = order or #col.List:GetChildren()
        return c
    end
    function col.Clear()
        for _, c in ipairs(col.List:GetChildren()) do
            if c:IsA("GuiObject") then SafeDestroy(c) end
        end
    end

    function col.Fit(count)
        local h = 0
        for _, c in ipairs(col.List:GetChildren()) do
            if c:IsA("GuiObject") then h = h + c.Size.Y.Offset + 6 end
        end
        col.List.CanvasSize = UDim2.fromOffset(0, math.max(0, h - 6))
        col.Panel.Size = UDim2.new(1 / 3, -8, 0, math.clamp(h + 40, 46, COLUMN_MAX))
        col.Bubble.Visible = count ~= nil
        if count then col.Count.Text = tostring(count) end
    end
    return col
end

function UI.Grid(parent, cellHeight)
    local grid = UI.New("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -40), Position = UDim2.fromOffset(0, 40), BackgroundTransparency = 1,
        ScrollBarThickness = 3, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Paint = { ScrollBarImageColor3 = "text" }, Parent = parent,
    })
    UI.New("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2), Parent = grid })
    UI.New("UIGridLayout", {
        CellSize = UDim2.new(1 / 3, -11, 0, cellHeight), CellPadding = UDim2.fromOffset(12, 12),
        SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid,
    })
    return grid
end

function UI.Refresh()
    for _, fn in ipairs(UI.Refreshers) do fn() end
end

function UI.Switch(card, text, get, set)
    UI.Label(card, text, UDim2.new(1, -66, 1, 0), UDim2.fromOffset(12, 0), 12, "text")
    local track = UI.New("TextButton", {
        Size = UDim2.fromOffset(36, 20), Position = UDim2.new(1, -46, 0.5, -10), Text = "", AutoButtonColor = false,
        Paint = { BackgroundColor3 = "line" }, Parent = card,
    })
    UI.Corner(track, 10)
    local knob = UI.Box(track, UDim2.fromOffset(14, 14), UDim2.fromOffset(3, 3), "text", 0, 7)
    track.Activated:Connect(function()
        set(not get())
        SaveConfig()
        UI.Refresh()
    end)
    table.insert(UI.Refreshers, function()
        local on = get()
        track.BackgroundTransparency = on and 0 or 0.82
        UI.Paint(track, "BackgroundColor3", on and "accent" or "line")
        UI.Paint(knob, "BackgroundColor3", on and "onAccent" or "text")
        UI.Tween(knob, 0.14, { Position = UDim2.fromOffset(on and 19 or 3, 3) })
    end)
end

local OWNERS = { ["3loyforever"] = "OWNER" }
UI.Shimmers = {}

function UI.RoleBadge(parent, playerName, pos)
    local title = OWNERS[tostring(playerName or ""):lower()]
    if not title then
        local label = UI.Label(parent, "Member", UDim2.fromOffset(52, 16), pos, 11, "sub", FONT_MED)
        label.Name = "MemberBadge"
        return label
    end
    local badge = UI.New("TextLabel", {
        Name = "OwnerBadge", Size = UDim2.fromOffset(52, 16), Position = pos, BackgroundTransparency = 1,
        Text = title, Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = Color3.new(1, 1, 1),
        TextXAlignment = Enum.TextXAlignment.Left, Parent = parent,
    })
    local gradient = UI.New("UIGradient", {
        Rotation = 15, Parent = badge,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0,    Hex("FF2A2A")),
            ColorSequenceKeypoint.new(0.35, Hex("FF2A2A")),
            ColorSequenceKeypoint.new(0.5,  Hex("FFD0D0")),
            ColorSequenceKeypoint.new(0.65, Hex("FF2A2A")),
            ColorSequenceKeypoint.new(1,    Hex("FF2A2A")),
        }),
    })
    UI.Shimmers[gradient] = true
    gradient.Destroying:Connect(function() UI.Shimmers[gradient] = nil end)
    return badge
end

function UI.Avatar(parent, userId, size, pos)
    local img = UI.New("ImageLabel", {
        Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 0.88,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150",
        Paint = { BackgroundColor3 = "line" }, Parent = parent,
    })
    UI.Corner(img, size / 2)
    return img
end

do
    local nameW = math.max(68, math.min(130, #LocalPlayer.Name * 7 + 8))
    local w = 34 + nameW + 60
    local chip = UI.Box(Content, UDim2.fromOffset(w, 28), UDim2.new(1, -w - 18, 0, 58), "panel", 0.5, 14)
    OwnChipAvatar = UI.Avatar(chip, LocalPlayer.UserId, 22, UDim2.fromOffset(3, 3))
    OwnChipName = UI.New("TextButton", {
        Size = UDim2.fromOffset(nameW, 28), Position = UDim2.fromOffset(32, 0),
        BackgroundTransparency = 1, Text = LocalPlayer.Name, AutoButtonColor = false,
        Font = FONT_MED, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        Paint = { TextColor3 = "text" }, Parent = chip,
    })
    OwnChipBadge = UI.RoleBadge(chip, LocalPlayer.Name, UDim2.fromOffset(32 + nameW + 2, 6))
    OwnChipName.Activated:Connect(ToggleOwnPrivacy)
    RefreshOwnName()
end

local Fx = { Items = {} }
local FX_SHAPES = {
    snow     = { 4, 4, 2,   22, 10 },
    petals   = { 9, 6, 3,   20, 22 },
    leaves   = { 10, 5, 2,  24, 26 },
    feathers = { 14, 4, 2,  16, 30 },
    embers   = { 3, 3, 2,  -26, 12 },
    bubbles  = { 9, 9, 5,  -14, 10 },
    seasons  = { 8, 6, 3,   21, 20 },
}

function Fx.Rebuild()
    for _, p in ipairs(Fx.Items) do SafeDestroy(p.frame) end
    Fx.Items = {}
    local shape = FX_SHAPES[UI.Theme.fx]
    if not Config.WindowParticles or not shape then return end
    local rng = Random.new()
    for i = 1, 26 do
        local k = rng:NextNumber(0.6, 1.5)
        local frame = UI.New("Frame", {
            Size = UDim2.fromOffset(shape[1] * k, shape[2] * k), BackgroundTransparency = rng:NextNumber(0.35, 0.75),
            BackgroundColor3 = Hex(UI.Theme.fxc[(i - 1) % #UI.Theme.fxc + 1]), Parent = UI.ParticleLayer,
        })
        UI.Corner(frame, shape[3])
        table.insert(Fx.Items, {
            frame = frame, x = rng:NextNumber(), y = rng:NextNumber(0, WIN_H), speed = shape[4] * k,
            sway = shape[5], phase = rng:NextNumber(0, 6.28), spin = rng:NextNumber(-60, 60),
        })
    end
end

function Fx.Step(dt, now)
    for _, p in ipairs(Fx.Items) do
        p.y = p.y + p.speed * dt
        if p.y > WIN_H + 12 then p.y = -12 elseif p.y < -12 then p.y = WIN_H + 12 end
        p.frame.Position = UDim2.new(p.x, math.sin(now * 0.7 + p.phase) * p.sway, 0, p.y)
        p.frame.Rotation = now * p.spin % 360
    end
end

local Weather = { Part = nil, Emitter = nil, NextRoofCheck = 0 }
local WEATHER_KINDS = {
    Snow   = { colors = {"FFFFFF", "E4F3FF"}, size = 0.32, speed = 11, sway = 3,  texture = "sparkles_main", glow = 0.4, rate = 260 },
    Petals = { colors = {"FFC2DA", "F48FB5"}, size = 0.38, speed = 7,  sway = 7,  texture = "smoke_main",    glow = 0.1, rate = 110 },
    Leaves = { colors = {"E08A2E", "A8481C"}, size = 0.45, speed = 8,  sway = 8,  texture = "smoke_main",    glow = 0,   rate = 90 },
    Embers = { colors = {"FFB347", "FF4A1C"}, size = 0.28, speed = 5,  sway = 9,  texture = "sparkles_main", glow = 1,   rate = 120 },
}
local WEATHER_ORDER = { "Snow", "Petals", "Leaves", "Embers" }

function Weather.Stop()
    SafeDestroy(Weather.Part)
    Weather.Part, Weather.Emitter = nil, nil
end

function Weather.Step(now)
    local part, camera = Weather.Part, workspace.CurrentCamera
    if not part or not camera then return end
    local origin = camera.CFrame.Position
    part.CFrame = CFrame.new(origin + Vector3.new(0, 32, 0))

    if now >= Weather.NextRoofCheck then
        Weather.NextRoofCheck = now + 0.4
        pcall(function()
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { LocalPlayer.Character }
            Weather.Emitter.Enabled = workspace:Raycast(origin, Vector3.new(0, 80, 0), params) == nil
        end)
    end
end

function Weather.Update()
    Weather.Stop()
    if not Config.WorldWeather or closed then return end
    local kind = WEATHER_KINDS[Config.WeatherKind] or WEATHER_KINDS.Snow
    local part = Instance.new("Part")
    part.Name         = "SafeAvatarChangerWeather"
    part.Size         = Vector3.new(130, 1, 130)
    part.Anchored     = true
    part.Transparency = 1
    part.CanCollide   = false
    part.CanTouch     = false
    part.CanQuery     = false
    part.CastShadow   = false

    local e = Instance.new("ParticleEmitter")
    e.Texture           = "rbxasset://textures/particles/" .. kind.texture .. ".dds"
    e.Color             = ColorSequence.new(Hex(kind.colors[1]), Hex(kind.colors[2]))
    e.Size              = NumberSequence.new(kind.size)
    e.Transparency      = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.1),
        NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1),
    })
    e.EmissionDirection = Enum.NormalId.Bottom
    e.Speed             = NumberRange.new(kind.speed * 0.8, kind.speed * 1.25)
    e.Lifetime          = NumberRange.new(48 / kind.speed, 60 / kind.speed)
    e.SpreadAngle       = Vector2.new(kind.sway * 2, kind.sway * 2)
    e.Acceleration      = Vector3.new(kind.sway * 0.1, 0, kind.sway * 0.06)
    e.Rotation          = NumberRange.new(0, 360)
    e.RotSpeed          = NumberRange.new(-80, 80)
    e.LightEmission     = kind.glow
    e.LightInfluence    = 0.4
    e.Rate              = kind.rate
    e.Parent = part
    Weather.Part, Weather.Emitter = part, e
    Weather.Step(os.clock())
    part.Parent = workspace
end

local function ResolveImages(source)
    source = Trim(source)
    local list = {}
    if source == "" then return list end
    local customAsset = (typeof(getcustomasset) == "function" and getcustomasset)
        or (typeof(getsynasset) == "function" and getsynasset)

    local id = source:match("^%d+$") or source:match("^rbxassetid://(%d+)")
        or (source:match("roblox%.com") and source:match("(%d%d%d%d+)"))
    if id then

        pcall(function()
            local obj = game:GetObjects("rbxassetid://" .. id)[1]
            if obj and obj:IsA("Decal") then table.insert(list, obj.Texture) end
        end)
        table.insert(list, "rbxassetid://" .. id)
        table.insert(list, "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420")
    elseif customAsset and CanUseFiles() then
        pcall(function()
            local path = source
            if source:match("^https?://") then
                local sum = 0
                for i = 1, #source do sum = (sum * 31 + source:byte(i)) % 1000000007 end
                local ext = source:lower():match("%.(jpe?g)") or "png"
                path = FOLDER_NAME .. "/img_" .. sum .. "." .. ext
                if not isfile(path) then
                    local body = game:HttpGet(source)
                    local isPicture = body:sub(2, 4) == "PNG" or body:sub(1, 2) == string.char(255, 216)
                    if not isPicture then return end
                    writefile(path, body)
                end
            end
            if isfile(path) then table.insert(list, customAsset(path)) end
        end)
    end
    return list
end

local function LoadImage(label, source, done)
    local token = {}
    UI.ImageJobs = UI.ImageJobs or {}
    UI.ImageJobs[label] = token
    task.spawn(function()
        for _, image in ipairs(ResolveImages(source)) do
            if UI.ImageJobs[label] ~= token then return end
            label.Image = image
            label.Visible = true
            for _ = 1, 25 do
                if label.IsLoaded then break end
                task.wait(0.1)
            end
            if UI.ImageJobs[label] ~= token then return end
            if label.IsLoaded then return done(true) end
            local status
            pcall(function()
                ContentProvider:PreloadAsync({ label }, function(_, result) status = result end)
            end)
            if UI.ImageJobs[label] ~= token then return end
            if status == Enum.AssetFetchStatus.Success then return done(true) end
        end
        label.Visible = false
        done(false)
    end)
end

function UI.UpdateBackdrop(report)
    if Config.BackgroundImage == "" then
        if UI.ImageJobs then UI.ImageJobs[UI.Backdrop] = nil end
        UI.Backdrop.Visible = false
        if report then SetStatus("Background image cleared", false) end
        return
    end
    if report then SetStatus("Loading background image...", "wait") end
    LoadImage(UI.Backdrop, Config.BackgroundImage, function(ok)
        if report or not ok then
            SetStatus(ok and "Background image set" or "Background image did not load. Try another ID or a direct .png / .jpg link", not ok)
        end
    end)
end

local Characters = { Pictures = {}, Shown = { false, false }, Picks = {}, Data = {}, Themes = {
    ["Bleach"]          = { left = { "ichigo" },        right = { "rukia", "ulqui" } },
    ["Code Geass"]      = { left = { "lelouch" },       right = { "ccgreen" } },
    ["Re:Zero"]         = { left = { "rem", "subaru" }, right = { "ram", "emilia" } },
    ["Attack on Titan"] = { left = { "eren" },          right = { "mikasa", "mikasascarf" } },
    ["Demon Slayer"]    = { left = { "tanjiro" },       right = { "nezuko" } },
    ["Rimuru"]          = { left = { "rimuru", "shuna" }, right = { "slime" } },
} }

for side = 1, 2 do
    Characters.Pictures[side] = UI.New("ImageLabel", {
        Size = UDim2.fromOffset(100, 260), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Visible = false,
        Position = side == 1 and UDim2.new(0, -118, 0.5, -130) or UDim2.new(1, 18, 0.5, -130), Parent = Window,
    })
end

function Characters.Reserve()
    return (Characters.Shown[1] or Characters.Shown[2]) and 124 or 0
end

function Characters.Step(now)
    for side = 1, 2 do
        local y = -130 + math.sin(now * 1.2 + side * 1.6) * 7
        Characters.Pictures[side].Position = side == 1 and UDim2.new(0, -118, 0.5, y) or UDim2.new(1, 18, 0.5, y)
    end
end

local B64_INDEX = {}
do
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, #chars do B64_INDEX[chars:byte(i)] = i - 1 end
end

function Characters.Decode(text)
    text = text:gsub("%s", "")
    local out, n = {}, 0
    for i = 1, #text, 4 do
        local a, b, c, d = text:byte(i, i + 3)
        local v = (B64_INDEX[a] or 0) * 262144 + (B64_INDEX[b] or 0) * 4096
            + (B64_INDEX[c] or 0) * 64 + (B64_INDEX[d] or 0)
        local chunk = string.char(math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256)
        local pad = (c == 61 and 2) or (d == 61 and 1) or 0
        n = n + 1
        out[n] = pad > 0 and chunk:sub(1, 3 - pad) or chunk
    end
    return table.concat(out)
end

function Characters.BuiltinPath(id)
    local data = Characters.Data[id]
    if not data or not CanUseFiles() then return nil end
    local path = FOLDER_NAME .. "/Characters/builtin_" .. id .. "_v1.png"
    local okCheck, exists = pcall(isfile, path)
    if not (okCheck and exists) then
        local written = pcall(function() writefile(path, Characters.Decode(data)) end)
        if not written then return nil end
    end
    return path
end

function Characters.UserFile(side)
    if not CanUseFiles() then return nil end
    local base = FOLDER_NAME .. "/Characters/" .. (UI.Theme.name:gsub("[^%w]", ""))
    for _, ext in ipairs({ "png", "jpg", "jpeg" }) do
        local path = base .. (side == 1 and "_left." or "_right.") .. ext
        local ok, found = pcall(isfile, path)
        if ok and found then return path end
    end
    return nil
end

function Characters.Builtin(side)
    local entry = Characters.Themes[UI.Theme.name]
    if not entry then return nil end
    local picks = Characters.Picks[UI.Theme.name]
    if not picks then
        picks = {}
        local rng = Random.new()
        for _, key in ipairs({ "left", "right" }) do
            local list = entry[key]
            picks[key] = list[rng:NextInteger(1, #list)]
        end
        Characters.Picks[UI.Theme.name] = picks
    end
    return Characters.BuiltinPath(side == 1 and picks.left or picks.right)
end

function UI.SideSource(side)
    if Config.SideImage ~= "" then return Config.SideImage end
    local set = Config.CharacterImages[UI.Theme.name]
    local own = ""
    if type(set) == "table" then
        own = (side == 1) and (set.left or "") or (set.right or "")
    end
    if own ~= "" then return own end
    return Characters.UserFile(side) or Characters.Builtin(side)
        or (side == 2 and UI.SideSource(1)) or ""
end

function UI.UpdateSideImage(report)
    local function Finish()
        if Window.Visible then UI.Scale.Scale = UI.FitScreen() end
    end

    local sources, pending, failed = {}, 0, false
    for side = 1, 2 do
        local label = Characters.Pictures[side]
        sources[side] = UI.SideSource(side)
        Characters.Shown[side] = false
        if sources[side] == "" then
            if UI.ImageJobs then UI.ImageJobs[label] = nil end
            label.Visible = false
        else
            pending = pending + 1
        end
    end

    if pending == 0 then
        Finish()
        if report then SetStatus("Character pictures cleared", false) end
        return
    end
    if report then SetStatus("Loading character pictures...", "wait") end

    for side = 1, 2 do
        if sources[side] ~= "" then
            LoadImage(Characters.Pictures[side], sources[side], function(ok)
                Characters.Shown[side] = ok
                failed = failed or not ok
                pending = pending - 1
                Finish()
                if pending == 0 and (report or failed) then
                    SetStatus(failed
                        and "A character picture did not load. This executor needs writefile and getcustomasset, or try another ID or link"
                        or "Character pictures set", failed)
                end
            end)
        end
    end
end

function UI.ItemIcon(parent, entry, size, pos)
    local handle = entry.template and entry.template:FindFirstChild("Handle")
    if not entry.assetId and handle then
        local view = UI.New("ViewportFrame", {
            Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 0.9,
            Ambient = Color3.fromRGB(190, 190, 190), LightColor = Color3.new(1, 1, 1),
            Paint = { BackgroundColor3 = "line" }, Parent = parent,
        })
        UI.Corner(view, 8)
        pcall(function()
            local model = SafeClone(handle)
            for _, d in ipairs(model:GetDescendants()) do
                if IsJoint(d) or d:IsA("LuaSourceContainer") then SafeDestroy(d) end
            end
            model.Anchored = true
            model.CFrame = CFrame.new(0, 0, 0)
            model.Parent = view
            local camera = Instance.new("Camera")
            camera.FieldOfView = 40
            local distance = math.max(model.Size.Magnitude, 0.6) * 1.45
            camera.CFrame = CFrame.lookAt(Vector3.new(0.35, 0.25, -1).Unit * distance, Vector3.zero)
            camera.Parent = view
            view.CurrentCamera = camera
        end)
        return view
    end
    local image = ""
    if entry.assetId then
        image = "rbxthumb://type=Asset&id=" .. entry.assetId .. "&w=150&h=150"
    elseif entry.template then
        pcall(function()
            local t = entry.template
            image = (entry.kind == "Shirt" and t.ShirtTemplate) or (entry.kind == "Pants" and t.PantsTemplate) or t.Graphic
        end)
    end
    local icon = UI.New("ImageLabel", {
        Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 0.9, Image = image,
        ScaleType = Enum.ScaleType.Fit, Paint = { BackgroundColor3 = "line" }, Parent = parent,
    })
    UI.Corner(icon, 8)
    return icon
end

function UI.UpdateBlur()
    local want = Window.Visible and Config.BackgroundBlur and not closed
    if want and not UI.Blur then
        pcall(function()
            UI.Blur = Instance.new("BlurEffect")
            UI.Blur.Name = "SafeAvatarChangerBlur"
            UI.Blur.Size = 0
            UI.Blur.Parent = Lighting
            UI.Tween(UI.Blur, 0.2, { Size = 14 })
        end)
    elseif not want and UI.Blur then
        SafeDestroy(UI.Blur)
        UI.Blur = nil
    end
end

function UI.FitScreen()
    local camera = workspace.CurrentCamera
    local v = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local width = (Window and Window.Size.X.Offset > 0) and Window.Size.X.Offset or WIN_W
    local height = (Window and Window.Size.Y.Offset > 0) and Window.Size.Y.Offset or WIN_H
    return math.clamp(math.min(v.X * 0.96 / (width + 2 * Characters.Reserve()), v.Y * 0.9 / height), 0.4, 1)
end

local function ToggleWindowVisible(forceState)
    if closed then return end
    if forceState == nil then forceState = not Window.Visible end
    Window.Visible = forceState
    if forceState then
        local target = UI.FitScreen()
        UI.Scale.Scale = target * 0.95
        UI.Tween(UI.Scale, 0.16, { Scale = target })
    end
    UI.UpdateBlur()
end

function UI.ApplyTheme(name)
    UI.Theme = FindTheme(name)
    Config.Theme = UI.Theme.name
    local bg, g = UI.Theme.bg, UI.Theme.glow
    UI.WindowGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Hex(bg[1])), ColorSequenceKeypoint.new(0.5, Hex(bg[2])), ColorSequenceKeypoint.new(1, Hex(bg[3])),
    })
    for obj, entry in pairs(UI.Registry) do
        for prop, role in pairs(entry) do
            obj[prop] = UI.Color(role)
        end
    end
    UI.GlowGradient.Color = ColorSequence.new(Hex(g[1]), Hex(g[2]))
    for _, img in ipairs(UI.Logos) do
        pcall(function() img.ImageColor3 = Hex(UI.Theme.accent) end)
        local fallback = img:FindFirstChild("Fallback")
        if fallback then fallback.TextColor3 = Hex(UI.Theme.accent) end
    end
    Fx.Rebuild()
    Characters.Picks = {}
    UI.UpdateSideImage(false)
    if Window.Visible then UI.Scale.Scale = UI.FitScreen() end
end

local Favourite = {}

function Favourite.Find(entry)
    for i, item in ipairs(Favourites) do
        if entry.uid then
            if item.uid == entry.uid then return i end
        elseif not item.uid and tonumber(item.id) == tonumber(entry.id) then
            return i
        end
    end
    return nil
end

function Favourite.Toggle(entry)
    local index = Favourite.Find(entry)
    if index then
        table.remove(Favourites, index)
    else
        table.insert(Favourites, entry)
    end
    SaveFavourites()
    UI.RefreshFavourites()
    UI.RefreshCopied()
    UI.Refresh()
    SetStatus(index and "Deleted from favourite" or "Saved to favourite", false)
end

local function RunApply(queryText)
    if isWorking or closed then return end
    isWorking = true
    UI.ApplyButton.Text = "Working..."
    SetStatus("Searching user...", "wait")

    task.spawn(function()
        local userId, resolveErr = ResolveUserId(queryText)
        if userId then
            SetStatus("Loading skin (ID: " .. userId .. ")...", "wait")
            local ok, msg = ApplyAvatarByUserId(userId)
            if ok then
                SavedUserId, SavedCopy, SkinEquipped = userId, nil, true
                SavedUserName = GetUserName(userId)
                Wardrobe.Scan(true)
                Spoof.Update()
            end
            SetStatus(msg, not ok)
        else
            SetStatus(resolveErr, true)
        end
        UI.ApplyButton.Text = "Apply skin"
        isWorking = false
        UI.Refresh()
    end)
end

local function RunApplyCopy(entry)
    if isWorking or closed then return end
    isWorking = true
    SetStatus("Equipping " .. entry.name .. "...", "wait")
    task.spawn(function()
        local ok, msg = ApplyAvatarByUserId(nil, BuildDescription(entry.data))
        if ok then
            SavedUserId, SavedUserName, SavedCopy, SkinEquipped = entry.userId or LocalPlayer.UserId, entry.name, entry, true
            Wardrobe.Scan(true)
            Spoof.Update()
        end
        SetStatus(msg, not ok)
        isWorking = false
        UI.Refresh()
    end)
end

local function ToggleSkin()
    if isWorking then return end
    if not SavedUserId then
        SetStatus("Apply a skin first", true)
        return
    end
    isWorking = true
    local equip = not SkinEquipped
    SetStatus(equip and "Equipping skin..." or "Resetting avatar...", "wait")
    task.spawn(function()
        local ok, msg
        if equip then ok, msg = ApplySavedSkin() else ok, msg = ApplyAvatarByUserId(LocalPlayer.UserId) end
        if ok then
            SkinEquipped = equip
            Wardrobe.Scan(true)
            msg = equip and "Skin equipped" or "Avatar reset. Press Equip to put the skin back"
        end
        SetStatus(msg, not ok)
        isWorking = false
        UI.Refresh()
    end)
end

local ShowResetConfirmation

local function ResetAll()
    if isWorking then return end
    isWorking = true
    SetStatus("Resetting settings and local appearance...", "wait")
    task.spawn(function()
        SavedUserId, SavedUserName, SavedCopy, SkinEquipped = nil, nil, nil, false
        AutoSkinHeadless, AutoSkinKorblox = false, false
        SafeDestroy(SavedDescription)
        SavedDescription = nil
        Wardrobe.RemovedBySkin, Wardrobe.Items = {}, {}
        Spoof.Disable()
        Config = DeepCopy(DEFAULT_CONFIG)
        if ApplyPerformanceMode then ApplyPerformanceMode(false) end
        if ApplyFPSLimit then ApplyFPSLimit(Config.FpsLimit, false) end
        if UI.AutoLoadBox then UI.AutoLoadBox.Text = "" end
        if UI.SpoofNameBox then UI.SpoofNameBox.Text = "" end
        for _, inputBox in pairs(UI.ImageInputs or {}) do inputBox.Text = "" end
        SafeDestroy(UI.Blur)
        UI.Blur = nil
        pcall(function() ApplyAnimationPack("") end)
        local ok, msg = ApplyAvatarByUserId(LocalPlayer.UserId)
        UI.ApplyTheme(Config.Theme)
        UI.UpdateBackdrop(false)
        UI.UpdateBlur()
        Weather.Update()
        Spoof.Update()
        SaveConfig()
        if UI.RefreshFavourites then UI.RefreshFavourites() end
        if UI.SetWatermarkScale then UI.SetWatermarkScale() end
        Wardrobe.Scan(true)
        RefreshOwnName()
        SetStatus(ok and "Settings reset. Access key and saved favourites were preserved" or (msg .. " (settings reset)"), not ok)
        isWorking = false
        UI.Refresh()
    end)
end


do
    UI.Button(TopBar, "-", UDim2.fromOffset(32, 32), UDim2.new(1, -50, 0, 12), "ghost", function() ToggleWindowVisible(false) end)
    UI.Button(TopBar, "Reset all", UDim2.fromOffset(74, 32), UDim2.new(1, -132, 0, 12), "ghost", function()
        if ShowResetConfirmation then ShowResetConfirmation() end
    end)
    local resetOverlay = UI.Box(ScreenGui, UDim2.fromScale(1, 1), nil, "panel", 0.25, 0)
    resetOverlay.Visible = false
    resetOverlay.Active = true
    resetOverlay.ZIndex = 80
    local warning = UI.Box(resetOverlay, UDim2.fromOffset(340, 154), UDim2.new(0.5, -170, 0.5, -77), "card", 0.02, 14)
    warning.ZIndex = 81
    local heading = UI.Label(warning, "Reset all settings?", UDim2.new(1, -24, 0, 24), UDim2.fromOffset(12, 12), 16, "text", FONT_BOLD)
    heading.ZIndex = 82
    local message = UI.Label(warning, "This resets local settings and appearance. Your access key and saved favourites stay intact.",
        UDim2.new(1, -24, 0, 42), UDim2.fromOffset(12, 42), 11, "sub")
    message.TextWrapped = true
    message.ZIndex = 82
    local confirm = UI.Button(warning, "Confirm (10)", UDim2.fromOffset(142, 30), UDim2.fromOffset(12, 108), "danger", function()
        if resetOverlay:GetAttribute("Ready") == true then
            resetOverlay.Visible = false
            resetOverlay:SetAttribute("Ready", false)
            ResetAll()
        end
    end)
    confirm.ZIndex = 83
    local cancel = UI.Button(warning, "Cancel", UDim2.fromOffset(142, 30), UDim2.new(1, -154, 0, 108), "ghost", function()
        resetOverlay.Visible = false
        resetOverlay:SetAttribute("Ready", false)
    end)
    cancel.ZIndex = 83
    ShowResetConfirmation = function()
        if isWorking then return end
        resetOverlay.Visible = true
        resetOverlay:SetAttribute("Ready", false)
        local countdown = 10
        confirm.Text = "Confirm (10)"
        task.spawn(function()
            while resetOverlay.Visible and countdown > 0 and not closed do
                task.wait(1)
                countdown = countdown - 1
                if resetOverlay.Visible then confirm.Text = countdown > 0 and ("Confirm (" .. countdown .. ")") or "Confirm reset" end
            end
            if resetOverlay.Visible and not closed then resetOverlay:SetAttribute("Ready", true) end
        end)
    end
end

do
    local page = UI.Pages.Avatar
    local skin = UI.Column(page, 1, "Skin")
    local info = skin.Card(64)
    local img  = UI.Avatar(info, LocalPlayer.UserId, 40, UDim2.fromOffset(12, 12))
    UI.OwnSkinImage = img
    local name = UI.Label(info, "", UDim2.new(1, -72, 0, 18), UDim2.fromOffset(62, 14), 12, "text", FONT_MED)
    UI.OwnSkinName = name
    local sub  = UI.Label(info, "", UDim2.new(1, -72, 0, 16), UDim2.fromOffset(62, 32), 11, "sub")
    local applyCard = skin.Card(86, 5)
    UI.AvatarInput = UI.Input(applyCard, "Username or UserId", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 10))
    UI.ApplyButton = UI.Button(applyCard, "Apply skin", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 48), "accent", function()
        RunApply(UI.AvatarInput.Text)
    end)
    UI.AvatarInput.FocusLost:Connect(function(enter)
        if enter then RunApply(UI.AvatarInput.Text) end
    end)
    local skinBtn, styleSkin = UI.Button(skin.List, "Reset avatar", UDim2.new(1, 0, 0, 34), nil, "ghost", ToggleSkin)
    skinBtn.LayoutOrder = 10
    local favBtn = UI.Button(skin.List, "", UDim2.new(1, 0, 0, 34), nil, "ghost", function()
        if not SavedUserId then
            SetStatus("Apply a skin first", true)
            return
        end
        Favourite.Toggle(SavedCopy or { id = SavedUserId, name = SavedUserName or tostring(SavedUserId) })
    end)
    favBtn.LayoutOrder = 11
    skin.Fit()

    table.insert(UI.Refreshers, function()
        local privateOwn = SavedUserId == nil and Config.HideOwnName
        img.Image = privateOwn and "" or ("rbxthumb://type=AvatarHeadShot&id=" .. (SavedUserId or LocalPlayer.UserId) .. "&w=150&h=150")
        name.Text = privateOwn and "Anonymus" or (SavedUserId and (SavedUserName or tostring(SavedUserId)) or LocalPlayer.Name)
        sub.Text  = privateOwn and "No skin preview" or (not SavedUserId and "Your own avatar" or ((SkinEquipped and "Equipped" or "Not equipped") .. (SavedCopy and ", copied" or "")))
        local canEquip = SavedUserId ~= nil and not SkinEquipped
        skinBtn.Text = canEquip and "Equip" or "Reset avatar"
        local saved = SavedUserId and Favourite.Find(SavedCopy or { id = SavedUserId })
        favBtn.Text = saved and "Delete from favourite" or "Save to favourite"
        styleSkin(canEquip and "accent" or "ghost")
    end)

    local extras = UI.Column(page, 2, "Extras")
    UI.Switch(extras.Card(42), "Fake Headless", function() return Config.FakeHeadless end, function(on)
        Config.FakeHeadless = on
        if not on then AutoSkinHeadless = false end
        local ok = SetHeadTransparency(LocalPlayer.Character, on and 1 or 0)
        SetStatus(ok and ("Fake Headless " .. (on and "enabled" or "disabled")) or "No head found", not ok)
    end)
    UI.Switch(extras.Card(42), "Fake Korblox", function() return Config.FakeKorblox end, function(on)
        if isWorking then return end
        Config.FakeKorblox = on
        local char = LocalPlayer.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not on then
            AutoSkinKorblox = false
            RemoveFakeKorblox(char, hum)
            SetStatus("Fake Korblox disabled", false)
            return
        end
        isWorking = true
        SetStatus("Applying Fake Korblox...", "wait")
        task.spawn(function()
            local ok, msg = CreateFakeKorblox(char, hum)
            if not ok then
                Config.FakeKorblox = false
                SaveConfig()
            end
            SetStatus(msg, not ok)
            isWorking = false
            UI.Refresh()
        end)
    end)
    UI.Switch(extras.Card(42), "Keep on respawn", function() return Config.ReapplyEnabled end, function(on)
        Config.ReapplyEnabled = on
    end)
    extras.Fit()

    local auto = UI.Column(page, 3, "Auto-load")
    local box
    UI.Switch(auto.Card(42), "Load skin on start", function() return Config.AutoLoadEnabled end, function(on)
        Config.AutoLoadEnabled = on
        Config.AutoLoadQuery = Trim(box.Text)
        if UI.RefreshFavourites then UI.RefreshFavourites() end
    end)
    local card = auto.Card(86)
    box = UI.Input(card, "Username or UserId", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 10), Config.AutoLoadQuery)
    UI.AutoLoadBox = box
    UI.Button(card, "Save", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 48), "ghost", function()
        Config.AutoLoadQuery = Trim(box.Text)
        SaveConfig()
        if UI.RefreshFavourites then UI.RefreshFavourites() end
        SetStatus(Config.AutoLoadQuery ~= "" and ("Saved: " .. Config.AutoLoadQuery) or "Startup skin cleared", false)
    end)
    auto.Fit()
end

do
    local page = UI.Pages.Wardrobe
    local add      = UI.Column(page, 1, "Add item")
    local equipped = UI.Column(page, 2, "Equipped")
    local removed  = UI.Column(page, 3, "Removed")

    local card = add.Card(122)
    local box = UI.Input(card, "Catalog ID or link", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 8))
    UI.Button(card, "Equip", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 43), "accent", function()
        if isWorking then return end
        isWorking = true
        SetStatus("Loading item from catalog...", "wait")
        task.spawn(function()
            local ok, msg = LoadCatalogItem(box.Text)
            SetStatus(msg, not ok)
            isWorking = false
            Wardrobe.Changed()
        end)
    end)
    UI.Button(card, "Save modified outfit to Favourites", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 78), "ghost", function()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid then SetStatus("Character is not ready", true); return end

        -- Refresh live entries first, without discarding removed/equipped state.
        Wardrobe.Scan(false)

        local description
        if SavedDescription then
            pcall(function() description = SavedDescription:Clone() end)
        end
        if not description then
            pcall(function() description = humanoid:GetAppliedDescription() end)
        end
        if not description then SetStatus("Could not capture the modified outfit", true); return end

        local data = ReadDescription(description)
        SafeDestroy(description)
        if type(data) ~= "table" then SetStatus("Could not serialize outfit", true); return end

        local baseAccessories = data.accessories or {}
        local baseById, removedAccessoryIds = {}, {}
        for _, saved in ipairs(baseAccessories) do
            baseById[tostring(saved.AssetId)] = saved
        end

        -- Reconcile the description with the current Wardrobe state.
        -- Removed skin items must be removed from the base description; catalog items
        -- are added only while they are still equipped in the live Wardrobe list.
        for _, entry in ipairs(Wardrobe.Items) do
            local id = tonumber(entry.assetId)
            if entry.kind == "Accessory" and id and id > 0 then
                if entry.source == "skin" and not entry.equipped then
                    removedAccessoryIds[tostring(id)] = true
                end
            elseif CLOTHING[entry.kind] then
                local field = CLOTHING_FIELD[entry.kind]
                if id and id > 0 then
                    if entry.equipped then
                        data[field] = id
                    elseif entry.source == "skin" and tonumber(data[field]) == id then
                        data[field] = 0
                    elseif entry.source == "catalog" and tonumber(data[field]) == id then
                        data[field] = 0
                    end
                elseif not entry.equipped and entry.source == "skin" then
                    -- An item without a recoverable asset ID cannot be kept as a stale base clothing ID.
                    if field then data[field] = 0 end
                end
            end
        end

        data.accessories = {}
        local seenAccessoryIds = {}
        for _, saved in ipairs(baseAccessories) do
            local key = tostring(saved.AssetId)
            if not removedAccessoryIds[key] then
                table.insert(data.accessories, saved)
                seenAccessoryIds[key] = true
            end
        end

        for _, entry in ipairs(Wardrobe.Items) do
            local id = tonumber(entry.assetId)
            if entry.kind == "Accessory" and entry.source == "catalog" and entry.equipped and id and id > 0 then
                local key = tostring(id)
                if not seenAccessoryIds[key] then
                    local accessoryType = "Hat"
                    local isLayered = false
                    pcall(function()
                        if entry.template and entry.template:IsA("Accessory") then
                            accessoryType = entry.template.AccessoryType.Name
                            isLayered = entry.template:GetAttribute("IsLayered") == true
                        end
                    end)
                    table.insert(data.accessories, {
                        AssetId = id, AccessoryType = accessoryType, IsLayered = isLayered,
                        Order = #data.accessories + 1,
                    })
                    seenAccessoryIds[key] = true
                end
            end
        end

        local savedCount = #data.accessories
        for _, field in ipairs({ "Shirt", "Pants", "GraphicTShirt" }) do
            if (tonumber(data[field]) or 0) > 0 then savedCount = savedCount + 1 end
        end
        local favourite = {
            uid = HttpService:GenerateGUID(false), name = "Modified Wardrobe " .. os.date("%Y-%m-%d %H:%M"),
            userId = LocalPlayer.UserId, items = savedCount, data = data, wardrobe = true,
        }
        Favourite.Toggle(favourite)
        SetStatus("Saved the current modified Wardrobe outfit (removed items excluded)", false)
    end)
    add.Fit()

    local function ItemCard(col, entry, order)
        local c = col.Card(52, order)
        UI.ItemIcon(c, entry, 36, UDim2.fromOffset(8, 8))
        UI.Label(c, entry.name, UDim2.new(1, -124, 0, 18), UDim2.fromOffset(52, 9), 12, "text", FONT_MED)
        UI.Label(c, entry.kind .. (entry.source == "catalog" and ", catalog" or ""),
            UDim2.new(1, -124, 0, 14), UDim2.fromOffset(52, 28), 11, "sub")
        UI.Button(c, entry.equipped and "Remove" or "Equip", UDim2.fromOffset(60, 28), UDim2.new(1, -68, 0.5, -14),
            entry.equipped and "ghost" or "accent", function()
                if isWorking then return end
                if entry.equipped then
                    Wardrobe.Remove(entry)
                    SetStatus(entry.name .. " removed", false)
                else
                    local ok, msg = Wardrobe.Equip(entry)
                    SetStatus(msg, not ok)
                end
                Wardrobe.Changed()
            end)
    end

    function Wardrobe.OnChanged()
        equipped.Clear()
        removed.Clear()
        local on, off = 0, 0
        for i, entry in ipairs(UI.Filtered(Wardrobe.Items)) do
            if entry.equipped then on = on + 1 else off = off + 1 end
            ItemCard(entry.equipped and equipped or removed, entry, i)
        end
        equipped.Fit(on)
        removed.Fit(off)
    end
    Wardrobe.OnChanged()
end

do
    local page = UI.Pages.Animations
    UI.Label(page, "R15 packs", UDim2.fromOffset(120, 28), UDim2.fromOffset(116, 1), 12, "sub")
    local notice = UI.Label(page, "R6 character: animation packs are disabled", UDim2.new(1, -250, 0, 28), UDim2.fromOffset(240, 1), 12, "warn")
    local grid = UI.Grid(page, 60)
    local busy = false
    local packFrames = {}
    for i, pack in ipairs(ANIMATION_PACKS) do
        local name = pack[1]
        local c = UI.Box(grid, UDim2.new(), nil, "panel", 0.38, 10)
        table.insert(packFrames, { frame = c, name = name })
        c.LayoutOrder = i
        local bundleId = ANIMATION_BUNDLE_IDS[name]
        local animationIcon = UI.New("ImageLabel", {
            Size = UDim2.fromOffset(40, 40), Position = UDim2.fromOffset(6, 10),
            BackgroundTransparency = 0.18,
            Image = bundleId and ("rbxthumb://type=BundleThumbnail&id=" .. tostring(bundleId) .. "&w=150&h=150") or "",
            ScaleType = Enum.ScaleType.Crop, Paint = { BackgroundColor3 = "line" }, Parent = c,
        })
        UI.Corner(animationIcon, 7)
        UI.Label(c, name, UDim2.new(1, -130, 0, 18), UDim2.fromOffset(54, 11), 13, "text", FONT_MED)
        local sub = UI.Label(c, "", UDim2.new(1, -130, 0, 14), UDim2.fromOffset(54, 31), 11, "sub")
        local b, style = UI.Button(c, "Equip", UDim2.fromOffset(70, 30), UDim2.new(1, -82, 0.5, -15), "accent", function()
            if busy then return end
            if IsR6Character() then
                SetStatus("Animation packs need an R15 character", true)
                return
            end
            busy = true
            local target = Config.AnimationPack == name and "" or name
            local ok, msg = ApplyAnimationPack(target)

            if ok or target == "" then
                Config.AnimationPack = target
                SaveConfig()
            end
            SetStatus(msg, not ok)
            busy = false
            UI.Refresh()
        end)
        table.insert(UI.Refreshers, function()
            local r6 = IsR6Character()
            local on = Config.AnimationPack == name and not r6
            notice.Visible = r6
            b.Text = r6 and "R15 only" or (on and "Remove" or "Equip")
            sub.Text = r6 and "R6 character" or (on and "Equipped" or "9 animations")
            style((on or r6) and "ghost" or "accent")
        end)
    end
    UI.Filters.Animations = function()
        for _, entry in ipairs(packFrames) do
            entry.frame.Visible = UI.Match(entry.name)
        end
    end
end

do
    local grid = UI.Grid(UI.Pages.Favourite, 96)
    local empty = UI.Label(UI.Pages.Favourite, "No saved skins yet. Save a skin from Avatar, Copied Avatar or Wardrobe.",
        UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 44), 12, "sub")

    function UI.RefreshFavourites()
        for _, c in ipairs(grid:GetChildren()) do
            if c:IsA("GuiObject") then SafeDestroy(c) end
        end
        empty.Visible = #Favourites == 0
        for i, entry in ipairs(UI.Filtered(Favourites)) do
            local c = UI.Box(grid, UDim2.new(), nil, "panel", 0.38, 10)
            c.LayoutOrder = i
            UI.Avatar(c, entry.userId or entry.id, 36, UDim2.fromOffset(12, 12))
            UI.Label(c, tostring(entry.name), UDim2.new(1, -124, 0, 18), UDim2.fromOffset(58, 13), 12, "text", FONT_MED)
            UI.RoleBadge(c, entry.name, UDim2.new(1, -62, 0, 14))
            local detail = entry.wardrobe and ("Wardrobe outfit, " .. tostring(entry.items or 0) .. " items")
                or (entry.uid and ("Copied, " .. tostring(entry.items or 0) .. " items") or ("ID " .. tostring(entry.id)))
            UI.Label(c, detail, UDim2.new(1, -68, 0, 14), UDim2.fromOffset(58, 31), 11, "sub")
            UI.Button(c, "Equip", UDim2.fromOffset(74, 28), UDim2.fromOffset(12, 58), "accent", function()
                UI.SelectPage("Avatar")
                if entry.uid then
                    RunApplyCopy(entry)
                else
                    UI.AvatarInput.Text = tostring(entry.id)
                    RunApply(tostring(entry.id))
                end
            end)
            local function IsAutoFavourite()
                if entry.uid and Config.AutoLoadFavouriteUID == entry.uid then return true end
                return Config.AutoLoadFavouriteUID == "" and Config.AutoLoadEnabled
                    and Config.AutoLoadQuery == tostring(entry.id or entry.userId or "")
            end
            local autoButton, autoStyle = UI.Button(c, "Auto", UDim2.fromOffset(58, 28), UDim2.fromOffset(94, 58),
                IsAutoFavourite() and "good" or "ghost", function()
                    if IsAutoFavourite() then
                        Config.AutoLoadFavouriteUID = ""
                        Config.AutoLoadEnabled, Config.AutoLoadQuery = false, ""
                    elseif entry.uid then
                        Config.AutoLoadFavouriteUID = entry.uid
                        Config.AutoLoadEnabled, Config.AutoLoadQuery = false, ""
                    else
                        Config.AutoLoadFavouriteUID = ""
                        Config.AutoLoadEnabled = true
                        Config.AutoLoadQuery = tostring(entry.id or entry.userId or "")
                    end
                    SaveConfig()
                    SetStatus(IsAutoFavourite() and "Favourite set to auto-load" or "Auto-load cleared", false)
                    UI.RefreshFavourites()
                end)
            autoStyle(IsAutoFavourite() and "good" or "ghost")
            UI.Button(c, "Delete", UDim2.fromOffset(58, 28), UDim2.new(1, -70, 0, 58), "danger", function()
                local isSelectedAuto = (entry.uid and Config.AutoLoadFavouriteUID == entry.uid)
                    or (not entry.uid and Config.AutoLoadFavouriteUID == "" and Config.AutoLoadEnabled
                        and Config.AutoLoadQuery == tostring(entry.id or entry.userId or ""))
                if isSelectedAuto then
                    Config.AutoLoadFavouriteUID = ""
                    Config.AutoLoadEnabled, Config.AutoLoadQuery = false, ""
                    SaveConfig()
                end
                Favourite.Toggle(entry)
            end)
        end
    end
end

do
    local page = UI.Pages["Copied Avatar"]
    local people = UI.Column(page, 1, "Players here")
    local area = UI.Box(page, UDim2.new(2 / 3, -4, 1, 0), UDim2.new(1 / 3, 4, 0, 0))
    local grid = UI.Grid(area, 96)
    grid:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.new(0.5, -11, 0, 96)
    local empty = UI.Label(area, "Nothing copied yet. Press Copy avatar next to a player.",
        UDim2.new(1, -10, 0, 40), UDim2.fromOffset(6, 44), 12, "sub")

    function UI.RefreshPlayers()
        people.Clear()
        local list = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if UI.Match(player.Name) or UI.Match(player.DisplayName) then table.insert(list, player) end
        end
        table.sort(list, function(a, b)
            if (a == LocalPlayer) ~= (b == LocalPlayer) then return a == LocalPlayer end
            return a.Name:lower() < b.Name:lower()
        end)
        for i, player in ipairs(list) do
            local c = people.Card(52, i)
            UI.Avatar(c, player.UserId, 32, UDim2.fromOffset(8, 10))
            UI.Label(c, player.Name, UDim2.new(1, -144, 0, 18), UDim2.fromOffset(46, 9), 12, "text", FONT_MED)
            UI.RoleBadge(c, player.Name, UDim2.fromOffset(46, 28))
            UI.Button(c, "Copy avatar", UDim2.fromOffset(86, 28), UDim2.new(1, -94, 0.5, -14), "accent", function()
                SetStatus("Copying " .. player.Name .. "...", "wait")
                local ok, msg = CopyAvatar(player)
                SetStatus(msg, not ok)
                UI.RefreshCopied()
            end)
        end
        people.Fit(#list)
    end

    function UI.RefreshCopied()
        for _, c in ipairs(grid:GetChildren()) do
            if c:IsA("GuiObject") then SafeDestroy(c) end
        end
        empty.Visible = #Copied == 0
        for i, entry in ipairs(UI.Filtered(Copied)) do
            local c = UI.Box(grid, UDim2.new(), nil, "panel", 0.38, 10)
            c.LayoutOrder = i
            UI.Avatar(c, entry.userId, 36, UDim2.fromOffset(12, 12))
            UI.Label(c, tostring(entry.name), UDim2.new(1, -68, 0, 18), UDim2.fromOffset(58, 13), 12, "text", FONT_MED)
            UI.Label(c, tostring(entry.items or 0) .. " items", UDim2.new(1, -68, 0, 14), UDim2.fromOffset(58, 31), 11, "sub")
            UI.Button(c, "Equip", UDim2.new(1, -166, 0, 28), UDim2.fromOffset(12, 58), "accent", function() RunApplyCopy(entry) end)
            UI.Button(c, Favourite.Find(entry) and "Unfavourite" or "Favourite", UDim2.fromOffset(78, 28), UDim2.new(1, -148, 0, 58), "ghost",
                function() Favourite.Toggle(entry) end)
            UI.Button(c, "Delete", UDim2.fromOffset(52, 28), UDim2.new(1, -64, 0, 58), "danger", function()
                local index = table.find(Copied, entry)
                if index then table.remove(Copied, index) end
                SaveCopied()
                UI.RefreshCopied()
                SetStatus("Copied avatar deleted", false)
            end)
        end
    end

    local function PlayersChanged()
        task.defer(function()
            if not closed and page.Visible then UI.RefreshPlayers() end
        end)
    end
    Track(Players.PlayerAdded:Connect(PlayersChanged))
    Track(Players.PlayerRemoving:Connect(PlayersChanged))
end

do
    local page = UI.Pages.Themes
    local grid = UI.Grid(page, 88)
    local board = UI.Box(page, UDim2.fromScale(1, 1))
    local cards = {}

    for i, theme in ipairs(THEMES) do
        local c = UI.New("TextButton", {
            Text = "", AutoButtonColor = false, LayoutOrder = i, BackgroundTransparency = 0.05,
            BackgroundColor3 = Color3.new(1, 1, 1), Parent = grid,
        })
        UI.Corner(c, 10)
        UI.New("UIGradient", { Rotation = 35, Color = ColorSequence.new(Hex(theme.bg[1]), Hex(theme.bg[3])), Parent = c })
        local stroke = UI.New("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = Hex(theme.accent), Parent = c,
        })
        UI.New("TextLabel", {
            Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 12), BackgroundTransparency = 1, Text = theme.name,
            Font = FONT_BOLD, TextSize = 13, TextColor3 = Hex(theme.text), TextXAlignment = Enum.TextXAlignment.Left, Parent = c,
        })
        for j, color in ipairs({ theme.accent, theme.glow[1], theme.glow[2], theme.card }) do
            local dot = UI.New("Frame", {
                Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 12 + (j - 1) * 21, 1, -28),
                BackgroundColor3 = Hex(color), Parent = c,
            })
            UI.Corner(dot, 8)
        end
        c.Activated:Connect(function()
            UI.ApplyTheme(theme.name)
            SaveConfig()
            UI.Refresh()
            SetStatus("Theme: " .. theme.name, false)
        end)
        cards[c] = theme
        table.insert(UI.Refreshers, function()
            stroke.Transparency = Config.Theme == theme.name and 0 or 0.85
        end)
    end

    local window = UI.Column(board, 1, "Window")
    UI.Switch(window.Card(42), "Particles", function() return Config.WindowParticles end, function(on)
        Config.WindowParticles = on
        Fx.Rebuild()
    end)
    UI.Switch(window.Card(42), "Background blur", function() return Config.BackgroundBlur end, function(on)
        Config.BackgroundBlur = on
        UI.UpdateBlur()
    end)
    local function ImageCard(placeholder, key, update)
        local card = window.Card(86)
        local box = UI.Input(card, placeholder, UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 10), Config[key])
        UI.ImageInputs = UI.ImageInputs or {}
        UI.ImageInputs[key] = box
        UI.Button(card, "Set", UDim2.new(0.5, -13, 0, 28), UDim2.fromOffset(10, 48), "accent", function()
            Config[key] = Trim(box.Text)
            SaveConfig()
            update(true)
        end)
        UI.Button(card, "Clear", UDim2.new(0.5, -13, 0, 28), UDim2.new(0.5, 3, 0, 48), "ghost", function()
            Config[key], box.Text = "", ""
            SaveConfig()
            update(true)
        end)
    end
    ImageCard("Background: ID or link", "BackgroundImage", UI.UpdateBackdrop)
    ImageCard("Side picture for all themes: ID or link", "SideImage", UI.UpdateSideImage)

    do
        local card = window.Card(124)
        local title = UI.Label(card, "", UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 6), 11, "sub", FONT_MED)
        local leftBox  = UI.Input(card, "Left character: ID or link", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 24))
        local rightBox = UI.Input(card, "Right character (empty = same)", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 56))
        UI.Button(card, "Set", UDim2.new(0.5, -13, 0, 28), UDim2.fromOffset(10, 88), "accent", function()
            Config.CharacterImages[UI.Theme.name] = { left = Trim(leftBox.Text), right = Trim(rightBox.Text) }
            SaveConfig()
            UI.UpdateSideImage(true)
        end)
        UI.Button(card, "Clear", UDim2.new(0.5, -13, 0, 28), UDim2.new(0.5, 3, 0, 88), "ghost", function()
            Config.CharacterImages[UI.Theme.name] = nil
            leftBox.Text, rightBox.Text = "", ""
            SaveConfig()
            UI.UpdateSideImage(true)
        end)
        table.insert(UI.Refreshers, function()
            title.Text = "Characters for " .. UI.Theme.name
            local set = Config.CharacterImages[UI.Theme.name]
            if type(set) ~= "table" then set = {} end
            if not leftBox:IsFocused() then leftBox.Text = set.left or "" end
            if not rightBox:IsFocused() then rightBox.Text = set.right or "" end
        end)
    end
    window.Fit()

    local function Choice(col, names, key)
        for _, n in ipairs(names) do
            local b, style = UI.Button(col.List, n, UDim2.new(1, 0, 0, 34), nil, "ghost", function()
                Config[key] = n
                SaveConfig()
                Weather.Update()
                UI.Refresh()
            end)
            b.LayoutOrder = #col.List:GetChildren()
            table.insert(UI.Refreshers, function() style(Config[key] == n and "accent" or "ghost") end)
        end
    end
    local world = UI.Column(board, 2, "World weather")
    UI.Switch(world.Card(42), "Show in world", function() return Config.WorldWeather end, function(on)
        Config.WorldWeather = on
        Weather.Update()
        SetStatus(on and (Config.WeatherKind .. " is falling in the world") or "World weather disabled", false)
    end)
    Choice(world, WEATHER_ORDER, "WeatherKind")
    world.Fit()

    local themeTab = "All"
    local function ShowThemes()
        grid.Visible  = themeTab ~= "Effects"
        board.Visible = themeTab == "Effects"
        for card, theme in pairs(cards) do
            card.Visible = (themeTab == "All" or theme.group == themeTab) and UI.Match(theme.name)
        end
    end
    UI.Filters.Themes = ShowThemes
    local select = UI.Pills(page, { "All", "Anime", "Seasonal", "Effects" }, function(tab)
        themeTab = tab
        ShowThemes()
    end)
    select("All")
end

UI.Fps = 60
UI.Filters.Wardrobe = function() Wardrobe.Changed() end
UI.Filters.Favourite = function() UI.RefreshFavourites() end
UI.Filters["Copied Avatar"] = function()
    UI.RefreshPlayers()
    UI.RefreshCopied()
end

Track(LocalPlayer.Idled:Connect(function()
    if closed or not Config.AntiAfk or not IsKeySessionValid() then return end
    pcall(function()
        local camera = workspace.CurrentCamera
        local cframe = camera and camera.CFrame or CFrame.new()
        VirtualUser:CaptureController()
        VirtualUser:Button2Down(Vector2.new(0, 0), cframe)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), cframe)
    end)
end))

local RealName, RealDisplay = LocalPlayer.Name, LocalPlayer.DisplayName

local function ReplacePlain(text, find, replace)
    if find == "" or not text:find(find, 1, true) then return text end
    local out, startAt = {}, 1
    while true do
        local a, b = text:find(find, startAt, true)
        if not a then break end
        table.insert(out, text:sub(startAt, a - 1))
        table.insert(out, replace)
        startAt = b + 1
    end
    table.insert(out, text:sub(startAt))
    return table.concat(out)
end

function Spoof.FakeName()
    return Trim(Config.SpoofName)
end

function Spoof.Text(text)
    local fake = Spoof.FakeName()
    if fake == "" then return text end
    text = ReplacePlain(text, RealName, fake)
    text = ReplacePlain(text, RealDisplay, fake)
    return text
end

function Spoof.TargetAvatarId()
    if SavedCopy and SavedCopy.userId then return SavedCopy.userId end
    return SavedUserId or LocalPlayer.UserId
end

function Spoof.Hook(obj)
    if Spoof.Hooked[obj] then return end
    if not (obj:IsA("TextLabel") or obj:IsA("TextButton")) then return end
    if obj:IsDescendantOf(ScreenGui) then return end
    Spoof.Hooked[obj] = true
    local applying = false
    local function Apply()
        if applying or not Config.SpoofEnabled then return end
        local current = obj.Text
        local changed = Spoof.Text(current)
        if changed ~= current then
            if Spoof.Originals[obj] == nil then Spoof.Originals[obj] = current end
            applying = true
            obj.Text = changed
            applying = false
        end
    end
    Apply()
    table.insert(Spoof.Connections, obj:GetPropertyChangedSignal("Text"):Connect(Apply))
end

function Spoof.HookImage(obj)
    if Spoof.ImageHooked[obj] then return end
    if not (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) then return end
    if obj:IsDescendantOf(ScreenGui) then return end
    Spoof.ImageHooked[obj] = true
    local applying = false
    local function Apply()
        if applying or not Config.SpoofMenuEnabled then return end
        local image = tostring(obj.Image or "")
        local ownId = tostring(LocalPlayer.UserId)
        if image:find("id=" .. ownId, 1, true) then
            if Spoof.ImageOriginals[obj] == nil then Spoof.ImageOriginals[obj] = image end
            local targetId = Spoof.TargetAvatarId()
            applying = true
            obj.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(targetId) .. "&w=150&h=150"
            applying = false
        end
    end
    Apply()
    table.insert(Spoof.Connections, obj:GetPropertyChangedSignal("Image"):Connect(Apply))
end

function Spoof.Disable()
    for _, conn in ipairs(Spoof.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    Spoof.Connections, Spoof.Hooked, Spoof.ImageHooked = {}, {}, {}
    for obj, original in pairs(Spoof.Originals) do
        pcall(function() obj.Text = original end)
    end
    for obj, original in pairs(Spoof.ImageOriginals) do
        pcall(function() obj.Image = original end)
    end
    Spoof.Originals, Spoof.ImageOriginals = {}, {}
end

function Spoof.Update()
    Spoof.Disable()
    if closed then return end
    if not Config.SpoofEnabled and not Config.SpoofMenuEnabled then return end
    local roots = { CoreGui }
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then table.insert(roots, playerGui) end
    for _, root in ipairs(roots) do
        pcall(function()
            for _, obj in ipairs(root:GetDescendants()) do
                if Config.SpoofEnabled then Spoof.Hook(obj) end
                if Config.SpoofMenuEnabled then Spoof.HookImage(obj) end
            end
        end)
        table.insert(Spoof.Connections, root.DescendantAdded:Connect(function(obj)
            task.defer(function()
                if closed then return end
                if Config.SpoofEnabled then Spoof.Hook(obj) end
                if Config.SpoofMenuEnabled then Spoof.HookImage(obj) end
            end)
        end))
    end
end

local Performance = { Originals = {}, Connections = {}, Enabled = false }
local PERFORMANCE_EFFECTS = {
    ParticleEmitter = true, Trail = true, Beam = true, Fire = true,
    Smoke = true, Sparkles = true, BloomEffect = true, BlurEffect = true,
    ColorCorrectionEffect = true, DepthOfFieldEffect = true, SunRaysEffect = true,
}

local function SetEffectOptimised(obj, enabled)
    if not PERFORMANCE_EFFECTS[obj.ClassName] then return end
    local ok, current = pcall(function() return obj.Enabled end)
    if not ok then return end
    if enabled then
        if Performance.Originals[obj] == nil then Performance.Originals[obj] = current end
        pcall(function() obj.Enabled = false end)
    else
        local original = Performance.Originals[obj]
        if original ~= nil then
            pcall(function() obj.Enabled = original end)
            Performance.Originals[obj] = nil
        end
    end
end

ApplyPerformanceMode = function(enabled)
    enabled = enabled == true
    if Performance.Enabled == enabled then return end
    Performance.Enabled = enabled
    if enabled then
        local roots = { workspace, Lighting }
        for _, root in ipairs(roots) do
            pcall(function()
                for _, obj in ipairs(root:GetDescendants()) do SetEffectOptimised(obj, true) end
            end)
            table.insert(Performance.Connections, root.DescendantAdded:Connect(function(obj)
                if Performance.Enabled then SetEffectOptimised(obj, true) end
            end))
        end
    else
        for _, conn in ipairs(Performance.Connections) do pcall(function() conn:Disconnect() end) end
        table.clear(Performance.Connections)
        for obj, original in pairs(Performance.Originals) do
            pcall(function() if obj.Parent then obj.Enabled = original end end)
        end
        table.clear(Performance.Originals)
    end
end

ApplyFPSLimit = function(value, notify)
    local cap = math.clamp(math.floor(tonumber(value) or 120), 30, 240)
    Config.FpsLimit = cap
    local setter = rawget(ENV, "setfpscap") or rawget(_G, "setfpscap")
    if type(setter) ~= "function" then
        if notify then SetStatus("FPS cap API is not available in this executor", true) end
        return false
    end
    local ok = pcall(setter, cap)
    if notify then SetStatus(ok and ("FPS limit set to " .. cap) or "Could not set FPS limit", not ok) end
    return ok
end

local BIND_ACTION_NAME = "SafeAvatarChangerToggleBind"

local function RegisterToggleKeybind()
    pcall(function() ContextActionService:UnbindAction(BIND_ACTION_NAME) end)
    local keyEnum = Enum.KeyCode.RightShift
    pcall(function()
        local parsed = Enum.KeyCode[Config.ToggleKey]
        if parsed and parsed ~= Enum.KeyCode.Unknown then keyEnum = parsed end
    end)
    Config.ToggleKey = keyEnum.Name

    pcall(function()
        ContextActionService:BindActionAtPriority(BIND_ACTION_NAME, function(_, inputState)
            if inputState == Enum.UserInputState.Begin and not waitingForBind and not closed then
                if IsKeySessionValid() then ToggleWindowVisible() end
                return Enum.ContextActionResult.Sink
            end
            return Enum.ContextActionResult.Pass
        end, false, 3000, keyEnum)
    end)
end

local FullCleanup
do
    local page = UI.Pages.Settings
    local interface = UI.Column(page, 1, "Interface")
    local bindCard = interface.Card(42)
    UI.Label(bindCard, "Toggle key", UDim2.new(1, -110, 1, 0), UDim2.fromOffset(12, 0), 12, "text")
    UI.BindButton = UI.Button(bindCard, Config.ToggleKey, UDim2.fromOffset(88, 28), UDim2.new(1, -98, 0.5, -14), "ghost", function()
        if waitingForBind then return end
        waitingForBind = true
        UI.BindButton.Text = "Press a key"
    end)
    UI.Switch(interface.Card(42), "Auto Hide on start", function() return Config.AutoHideUI end, function(on) Config.AutoHideUI = on end)
    UI.Switch(interface.Card(42), "Watermark", function() return Config.Watermark end, function(on)
        Config.Watermark = on
        UI.UpdateWatermark()
    end)
    local scaleCard = interface.Card(42)
    UI.Label(scaleCard, "Watermark scale", UDim2.new(1, -118, 1, 0), UDim2.fromOffset(12, 0), 12, "text")
    UI.WatermarkScaleLabel = UI.Label(scaleCard, tostring(Config.WatermarkScale) .. "%", UDim2.fromOffset(50, 24), UDim2.new(1, -112, 0.5, -12), 12, "text", FONT_MED)
    UI.Button(scaleCard, "-", UDim2.fromOffset(24, 26), UDim2.new(1, -58, 0.5, -13), "ghost", function()
        Config.WatermarkScale = math.clamp((tonumber(Config.WatermarkScale) or 100) - 5, 100, 200)
        UI.SetWatermarkScale()
        SaveConfig()
    end)
    UI.Button(scaleCard, "+", UDim2.fromOffset(24, 26), UDim2.new(1, -30, 0.5, -13), "ghost", function()
        Config.WatermarkScale = math.clamp((tonumber(Config.WatermarkScale) or 100) + 5, 100, 200)
        UI.SetWatermarkScale()
        SaveConfig()
    end)
    interface.Fit()

    local session = UI.Column(page, 2, "Session")
    local card = session.Card(42)
    UI.SessionLabel = UI.Label(card, "", UDim2.new(1, -24, 1, 0), UDim2.fromOffset(12, 0), 12, "sub")
    local resetKey = UI.Button(session.List, "Reset key time", UDim2.new(1, 0, 0, 34), nil, "ghost", function()
        ResetKeyTime()
        SetStatus("Key time reset. The key will be asked on the next start", false)
    end)
    resetKey.LayoutOrder = 10
    local unload = UI.Button(session.List, "Unload script", UDim2.new(1, 0, 0, 34), nil, "danger", function() FullCleanup() end)
    unload.LayoutOrder = 20
    session.Fit()

    local extras = UI.Column(page, 3, "Extras")
    UI.Switch(extras.Card(42), "Anti AFK", function() return Config.AntiAfk end, function(on) Config.AntiAfk = on end)
    UI.Switch(extras.Card(42), "Name Spoofer (local UI text)", function() return Config.SpoofEnabled end, function(on)
        Config.SpoofEnabled = on
        Spoof.Update()
        SetStatus(on and "Local UI name spoof enabled" or "Name spoof disabled", false)
    end)
    local spoofCard = extras.Card(76)
    local nameBox = UI.Input(spoofCard, "Nickname", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 8), Config.SpoofName)
    UI.SpoofNameBox = nameBox
    UI.Button(spoofCard, "Apply nickname", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 42), "accent", function()
        Config.SpoofName = Trim(nameBox.Text)
        SaveConfig()
        Spoof.Update()
        SetStatus("Nickname saved for local UI text only", false)
    end)
    UI.Switch(extras.Card(42), "Spoof avatar icons in Tab / Esc", function() return Config.SpoofMenuEnabled end, function(on)
        Config.SpoofMenuEnabled = on
        Spoof.Update()
        SetStatus(on and "Local Tab / Esc avatar preview enabled" or "Menu avatar preview disabled", false)
    end)
    UI.Switch(extras.Card(42), "Performance optimisation", function() return Config.OptimizationEnabled end, function(on)
        Config.OptimizationEnabled = on
        ApplyPerformanceMode(on)
        SetStatus(on and "Visual effects reduced" or "Visual effects restored", false)
    end)
    local fpsCard = extras.Card(72)
    UI.Label(fpsCard, "FPS limit (30–240)", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 4), 11, "sub")
    local fpsBox = UI.Input(fpsCard, "120", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 24), tostring(Config.FpsLimit))
    UI.Button(fpsCard, "Apply FPS limit", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 48), "ghost", function()
        local value = tonumber(fpsBox.Text)
        if not value then SetStatus("Enter an FPS value from 30 to 240", true); return end
        Config.FpsLimit = math.clamp(math.floor(value), 30, 240)
        fpsBox.Text = tostring(Config.FpsLimit)
        local ok = ApplyFPSLimit(Config.FpsLimit, true)
        SaveConfig()
    end)
    extras.Fit()

    table.insert(UI.Refreshers, function()
        if not waitingForBind then UI.BindButton.Text = Config.ToggleKey end
        UI.SessionLabel.Text = KeySession.Lifetime and "Key active: lifetime" or (KeySession.Valid and ("Key active: " .. TimeRemainingString() .. " left") or "Key expired")
    end)
end

local MobileButton = UI.New("TextButton", {
    Name = "SafeAvatarChangerMobileBtn", Size = UDim2.fromOffset(48, 48), Position = UDim2.new(1, -66, 0, 100),
    BackgroundTransparency = 0.15, Text = "", Font = FONT_BOLD, TextSize = 14, AutoButtonColor = false, Visible = false,
    Paint = { BackgroundColor3 = "panel", TextColor3 = "text" }, Parent = ScreenGui,
})
UI.Corner(MobileButton, 14)
UI.Stroke(MobileButton, 0.75)
UI.Logo(MobileButton, 30, UDim2.fromOffset(9, 9))

local Watermark = UI.Box(ScreenGui, UDim2.fromOffset(280, 30), UDim2.new(0.5, -140, 0, 8), "panel", 0.25, 10)
Watermark.Visible = false
Watermark.Active = true
UI.WatermarkUIScale = UI.New("UIScale", { Scale = math.clamp((tonumber(Config.WatermarkScale) or 100) / 100, 1, 2), Parent = Watermark })
UI.Stroke(Watermark, 0.85)
UI.Logo(Watermark, 20, UDim2.fromOffset(8, 5))
local WatermarkLabel = UI.Label(Watermark, "", UDim2.new(1, -36, 1, 0), UDim2.fromOffset(34, 0), 12, "text", FONT_MED)
WatermarkLabel.TextTruncate = Enum.TextTruncate.None
WatermarkLabel.TextWrapped = false
WatermarkLabel.Active = true
local WatermarkDragged = false

function UI.UpdateWatermark()
    local ping = 0
    pcall(function()
        ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
    end)
    local text = string.format("Roxo Changer  |  %s  |  %d FPS  |  %d ms", os.date("%H:%M:%S"), math.floor(UI.Fps + 0.5), ping)
    WatermarkLabel.Text = text
    local scale = math.clamp((tonumber(Config.WatermarkScale) or 100) / 100, 1, 2)
    -- UIScale changes the GUI geometry, but TextSize must be changed explicitly.
    WatermarkLabel.TextSize = math.floor(12 * scale + 0.5)
    local measured = 0
    pcall(function()
        measured = TextService:GetTextSize(text, WatermarkLabel.TextSize, FONT_MED, Vector2.new(3000, 48)).X
    end)
    if measured <= 0 then measured = #text * WatermarkLabel.TextSize * 0.56 end
    local requiredPhysicalWidth = math.ceil(measured + 46 * scale)
    Watermark.Size = UDim2.fromOffset(math.ceil(requiredPhysicalWidth / scale), 30)
    if not WatermarkDragged then
        Watermark.Position = UDim2.new(0.5, -Watermark.Size.X.Offset / 2, 0, 8)
    end
    Watermark.Visible = Config.Watermark and IsKeySessionValid() and not closed
end

function UI.SetWatermarkScale()
    Config.WatermarkScale = math.clamp(math.floor(((tonumber(Config.WatermarkScale) or 100) + 2.5) / 5) * 5, 100, 200)
    UI.WatermarkUIScale.Scale = Config.WatermarkScale / 100
    if UI.WatermarkScaleLabel then UI.WatermarkScaleLabel.Text = tostring(Config.WatermarkScale) .. "%" end
    UI.UpdateWatermark()
end
UI.SetWatermarkScale()

do
    local function IsPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
    end
    local function MakeDraggable(handle, target, onClick)
        local active, start, origin, moved
        handle.InputBegan:Connect(function(input)
            if IsPress(input) then
                active, moved, start, origin = true, false, input.Position, target.Position
            end
        end)
        Track(UserInputService.InputChanged:Connect(function(input)
            if active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local d = input.Position - start
                if math.abs(d.X) + math.abs(d.Y) > 5 then moved = true end
                if moved then
                    if target == Watermark then WatermarkDragged = true end
                    target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X,
                        origin.Y.Scale, origin.Y.Offset + d.Y)
                end
            end
        end))
        Track(UserInputService.InputEnded:Connect(function(input)
            if active and IsPress(input) then
                active = false
                if not moved and onClick then onClick() end
            end
        end))
    end
    MakeDraggable(MobileButton, MobileButton, function() ToggleWindowVisible() end)
    MakeDraggable(Watermark, Watermark, nil)
    MakeDraggable(WatermarkLabel, Watermark, nil)
end

Track(UserInputService.InputBegan:Connect(function(input)
    if closed then return end
    if waitingForBind and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
        waitingForBind = false
        if input.KeyCode ~= Enum.KeyCode.Escape then
            Config.ToggleKey = input.KeyCode.Name
            SaveConfig()
            RegisterToggleKeybind()
            SetStatus("Bind updated: " .. Config.ToggleKey, false)
        end
        UI.Refresh()
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.Escape then
        if Window.Visible then ToggleWindowVisible(false) end
        -- Do not sink the input: Roblox's own Esc menu must still open/close normally.
    end
end))

pcall(function()
    Track(GuiService.MenuOpened:Connect(function()
        UI.WindowVisibleBeforeMenu = Window.Visible
        if Window.Visible then ToggleWindowVisible(false) end
        Watermark.Visible = false
    end))
    Track(GuiService.MenuClosed:Connect(function()
        if UI.WindowVisibleBeforeMenu and not closed then ToggleWindowVisible(true) end
        UI.WindowVisibleBeforeMenu = false
        if not closed then UI.UpdateWatermark() end
    end))
end)

Track(RunService.Heartbeat:Connect(function(dt)
    if closed then return end
    local now = os.clock()
    UI.Fps = UI.Fps * 0.92 + (1 / math.max(dt, 0.0001)) * 0.08
    if Window.Visible then
        Fx.Step(dt, now)
        Characters.Step(now)
        local offset = Vector2.new((now * 0.8 % 2) - 1, 0)
        for gradient in pairs(UI.Shimmers) do gradient.Offset = offset end
        UI.GlowGradient.Rotation = now * 60 % 360
    end
    Weather.Step(now)
end))

task.spawn(function()
    while not closed do
        pcall(function()
            UI.ClockLabel.Text = os.date("%H:%M")
            UI.DateLabel.Text = os.date("%a, %d %b")
            local valid = IsKeySessionValid()
            UI.KeyLabel.Text = valid and TimeRemainingString() or "Expired"
            UI.KeyBar.Size = UDim2.fromScale(valid and KeyFraction() or 0, 1)
            UI.UpdateWatermark()
            local r6 = IsR6Character()
            if r6 ~= UI.LastR6 then
                UI.LastR6 = r6
                UI.Refresh()
            end
        end)
        task.wait(0.5)
    end
end)

FullCleanup = function()
    if closed then return end
    closed = true
    pcall(function() ContextActionService:UnbindAction(BIND_ACTION_NAME) end)
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(connections)
    Weather.Stop()
    Spoof.Disable()
    if ApplyPerformanceMode then ApplyPerformanceMode(false) end
    if ApplyFPSLimit then ApplyFPSLimit(240, false) end
    SafeDestroy(UI.Blur)
    SafeDestroy(SavedDescription)
    SafeDestroy(ScreenGui)
    if rawget(ENV, "SafeAvatarChangerCleanup") == FullCleanup then
        ENV.SafeAvatarChangerCleanup = nil
    end
end
ENV.SafeAvatarChangerCleanup = FullCleanup

local KeyGate = UI.Box(ScreenGui, UDim2.fromScale(1, 1), nil, "panel", 0.35)
KeyGate.Visible = false
KeyGate.Active = true

local function Startup()
    KeyGate.Visible = false
    MobileButton.Visible = true
    ToggleWindowVisible(not Config.AutoHideUI)
    if Config.AutoHideUI then
        pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification", {
                Title = "Roxo Changer", Text = "Hidden on start. Press " .. Config.ToggleKey .. " or AV to open.", Duration = 6,
            })
        end)
    end
    UI.Refresh()
    Weather.Update()
    ApplyPerformanceMode(Config.OptimizationEnabled)
    ApplyFPSLimit(Config.FpsLimit, false)
    UI.UpdateWatermark()
    Spoof.Update()
    task.spawn(function()
        local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        char:WaitForChild("HumanoidRootPart", 15)
        char:WaitForChild("Humanoid", 15)
        task.wait(1.5)
        if closed or LocalPlayer.Character ~= char then return end
        if Config.AnimationPack ~= "" then ApplyAnimationPack(Config.AnimationPack) end
        if Config.AutoLoadFavouriteUID ~= "" then
            local favourite
            for _, item in ipairs(Favourites) do
                if item.uid == Config.AutoLoadFavouriteUID then favourite = item; break end
            end
            if favourite and favourite.data then
                RunApplyCopy(favourite)
            else
                Config.AutoLoadFavouriteUID = ""
                SaveConfig()
                ApplyAllExtras(char)
                Wardrobe.Scan(true)
            end
        elseif Config.AutoLoadEnabled and Config.AutoLoadQuery ~= "" then
            UI.AvatarInput.Text = Config.AutoLoadQuery
            RunApply(Config.AutoLoadQuery)
        else
            ApplyAllExtras(char)
            Wardrobe.Scan(true)
        end
    end)
end

do
    local card = UI.Box(KeyGate, UDim2.fromOffset(360, 262), UDim2.new(0.5, -180, 0.5, -131), "card", 0.05, 14)
    UI.Stroke(card, 0.85)
    UI.Label(card, "Roxo Changer", UDim2.new(1, -80, 0, 24), UDim2.fromOffset(20, 18), 18, "text", SERIF)
    UI.Logo(card, 30, UDim2.new(1, -50, 0, 16))
    UI.Label(card, "Press Get key, then paste the key below.", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(20, 44), 12, "sub")
    local input = UI.Input(card, "Key", UDim2.new(1, -40, 0, 38), UDim2.fromOffset(20, 76))
    local message = UI.Label(card, "", UDim2.new(1, -40, 0, 18), UDim2.fromOffset(20, 172), 11, "sub")
    local link = UI.Input(card, "", UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, 196), GET_KEY_URL)
    link.TextEditable = false
    link.TextSize = 10
    UI.Label(card, "The session lasts 6 hours.", UDim2.new(1, -40, 0, 16), UDim2.fromOffset(20, 232), 11, "sub")

    local function Message(text, isError)
        message.Text = text
        UI.Paint(message, "TextColor3", isError and "bad" or "good")
    end
    local function TryUnlock()
        local typed = Trim(input.Text):upper()
        if typed == OWNER_KEY:upper() then
            StartKeySession(true)
            message.Text, input.Text = "", ""
            SetStatus("Owner key accepted. Lifetime access", false)
            Startup()
        elseif typed == SECRET_KEY:upper() then
            StartKeySession()
            message.Text, input.Text = "", ""
            SetStatus("Access granted. Session active for 6 hours", false)
            Startup()
        else
            Message("Invalid key", true)
            input.Text = ""
        end
    end
    UI.Button(card, "Get key", UDim2.new(0.5, -25, 0, 38), UDim2.fromOffset(20, 124), "ghost", function()
        local opened = pcall(function() GuiService:OpenBrowserWindow(GET_KEY_URL) end)
        local copied = typeof(setclipboard) == "function" and pcall(setclipboard, GET_KEY_URL)
        Message(opened and "Link opened. Copy the key and paste it above."
            or copied and "Link copied. Open it in your browser."
            or "Copy the link below and open it in your browser.", false)
    end)
    UI.Button(card, "Unlock", UDim2.new(0.5, -25, 0, 38), UDim2.new(0.5, 5, 0, 124), "accent", TryUnlock)
    input.FocusLost:Connect(function(enter)
        if enter then TryUnlock() end
    end)
end

local function ShowKeyGate()
    ToggleWindowVisible(false)
    MobileButton.Visible = false
    Watermark.Visible = false
    KeyGate.Visible = true
end

task.spawn(function()
    while not closed do
        task.wait(60)
        if closed then break end
        if not IsKeySessionValid() then
            if not KeyGate.Visible then ShowKeyGate() end
        else
            UI.Refresh()
        end
    end
end)

Characters.Data = {
    lelouch = table.concat({
        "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",
    }),
    ccgreen = table.concat({
        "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",
        "gg==",
    }),
    ichigo = table.concat({
        "iVBORw0KGgoAAAANSUhEUgAAAHwAAADACAMAAADxyPeCAAABIFBMVEVbIR6VZFlqW1nw1KWmWTCrop3XsaHalV1mVVbh2dGoh3Wjl5hnQznn4OGrpabPczWIMCVsXl+JdnguIyBLPULehzViBgbJckuIbnCnWVo8PEJSMzb5xHnJtrc5ISVXPED/AADIsbOWfYT/f3/ZztB0XmI4KSmTdoOQPUSehY3IvsNTQT01IiRBPDpVAFVgO0OQeZCHfYGqqlXX0M4/QEMA//9VVQB3fIuLgH69vdfOu8L//wDKxL0AAAD2pk4nJivxm0T3y7T50rf+/v4tBgcaFhgdICcsFxhNR0nulTv7+fY3NDcdHSP22chMNzXmhzRNFxVNJybMl4h+fn4VBgfY1MptOC8kHSOPiYbSpZL45NCNeHBVVVVvV1CrmJDztm3LqntrAAAAYHRSTlP2/vj+/v7+/qD+/lj+Jif+/mxk9fX+BP6YBf6t/isEqwFJZwJDFKiG/58yoHB7A24t/gOS/wED/2Mn/wEnAP7+/v7+B/7+/v79/v79/v76/v76/wL+/v7+/v7+/gP+/v55UEEgAAAdjklEQVR42r18CXuiSNd2VSGLiGZfunt6enqWZ3339duUKBBQhIAa3IL5///ivU+Bu0nsmc5XV3diFOuus586dYA13x7O8PDbt4bT/KX5BwY76qrr/beGzc8pu6Xf7wnuNOvOAYyn5nnCE9A+fE/wYfM2qBGaswN+lnSmLtCvnfdk+63rGnUJ6Kxx/qn5z2lnNk0+1bfYMrx+cr4ruMG473+pFZNefxjKJYDyuNNR2llyjj8/OK9ryO8FB0o2a5tWyoyf15Q//eacs3ZHUZS5JL55PZSaUTNokc73Av/QPE/bAFFMHqfsy9l5o1xCzZ8qz8+K0s5To2DL04dmLU3Yz8eiH6NwdTZV5OhoJs9FHDPDOMMS2Fx5bj0/dxQtjxnekLbxJTXZsTbwNvh/Nh3GFaXVAs4PWABYTWvAChiTb+vPxJYcYiHpn/ntdgZ05/soHCw67YBGvVUMrOEHKYV0lONtOX5QOvSGbzR+dc3qsehHgGMeyeDtQVyY8s4P6zfAFdPyb1OwqWPdHsP4N8Ed55enpgHSwV99Bx8om4si/pvMFWCLxmpHoLP9KOIsUYdPT8s3IfVd0kv6n3fW07EyrKnKmeM0Pnz4",
        "MHS+mfLrTcrrtVrjr66ptI4ZQNc6OiTiN1bm8tPR4I3GivLG2ZnxiaVpHMepeyx6C0zHEtr+n51G7bxWl97wp6PAn+Al2BfjH4wC1eLcnCrtdlubzs3O85HoMAylkzAWZxncknQAw2PASbPdOccwTcwgPYtS/jwWXC6gk1kmfEJ7aor0U42oOoLtiN4prwJtJgGfn/W1Lh+PLe1eUaQ/UDTOiqD4tswRG1xO33neAP7m8aysNATa1xbZ1+ZPx2j7ddNwzefWHxz6il/6TYVbbvr5gNzZAYcGdP0Poy/BK9A8Mpjb4+y87jiGy78Luq4nrssWUXX27w3ndXDHoXDgGOmn28St6Pp3QH/WNNNyfaH9+34WeIDyH4e11E1j302+D7oMgMyNjTLdcA6DO/UyRalnqYa84buAywV0lKnl22W6cwj8ulmLGfv0yTCMa6Sr/IfvpXKl5Sk8Sy6Ms9pByofNhsvN+ZzneS6sLK20vutAwOlMuQW9v13nGZsyN7Kqshp663uPZ5kFpoZzvS/zYfOrbyrPd633HAri/NrbsC3XlrSVd8V+rqT1DU/HtnLkhCs/vB+0DuzaZnxjWzHl3F0oz+9Gts6Aff2Sh2s6AozX34lueJp680fnJQ83bP7KYuWdxP7ME3bmbDnZLcqHPzZ/dvN3Qn/udMw0pU3N9b6dO6QJTo22Ie+DfifhmYQfboFLy/9sXCRIvd5L5+6Ies7Yz04Z4tgya21iv+1ncw2ZV+sdHQ3cHE/TM7mjX1P+M/OtaUfpvCt0CW9mqSx0FOCg2hXtKly7fvfO2MR8wHBL1JbgRpJYAsm6/t7QEv5OV9oooy3Z7vytdv7PxifX1Vv/P9ArLEkRWrecTC0xlXcnXQeyf0kGt6J82ADvUXt5X3a39Cxxk7J+s6b8ibA15Z3ZfdVi7q3cuF5vUP4BJSeUd95Z1Wl6hmziqSwZFOA/Nusxa6+x795lFXdyWvZllcuUlH9Os8570y3B71p361I1k5uzrwlhd98V/a4cLT1ZFsoY/ar5FiJZ+Rn5IJLOLuuLZf/usf5q64YZRYEU4kfylM+U5eSFXlSuVuCrJf1B9Lu7co5uq8L+LNFBObakJfZduYLWSaW1Cbkc3bvWH0JfIVSSv0o7h3mbVaXVlXMvrzjVW5tr3Wfd7xsPDyVESTu79VPUfvQNFuOj09brYvu963ig",
        "0ZUQdEDCGrd/Z9gPM1apVE7Ka5h+eO5Kq1x5t6W/urSXRvdhOUB7EdWc+l8ZCgjsFJImc6usQLZnr3CC7NIlp5Ud9O5dZf1y+/ce6QU6T24ZMtbz1GUVvRRwlwi/OrTqlrXUhDsr43p3C7p7x1Z43e6L4HcPJxhgcoVlWY2hRFUz0qyyRO8S4Qd5pleeu4WXYCgSrpnTlWZQcXX54upK8q27MpntZYDdVB9in4zz+iqN+oSzkaxC39cZEdLa5ryUhinBW1eMT7m58blOHM8uT0ozgsZI29Gz1iH+J392HGcdWKSjdWpnhsta3RZJvnXHt+VOr61psQZmDjSAr8VRAXiFc0koZM9PlzArvdA3hFdhBfKHYUn5sNg6GihHkJkh2WC74FC35weJrQ6mM76yh27rhkCYxgt11eUrUoJWUlnZbmWtCTqdAzg7ZZEPP9ZjmuUGynB6Qta2hd7KprAvYA8GWifK9buV1TGoWiXT1EppElON6XK59IHUvxavdPUleOsUFv7TznaJDu/0O5acnlZu7gDe3QK/qjCFeJYNplqn3cmXcwE3qdx1malplpw7I6FAbboP+OSm1Eaz0l16t+7dyWqTvlkKY/xZr5zABk8eKtnzNjg0XL+S2O0O6u9CW4LrLLshctttq5C4pmcWh+wAvpKdmXUfrh4KFw5WLcsyG9Woz36hphKcBNzdQM+Y0jphbKoBGfBWCd69O+UVkrPWqVq6/JMzPphmFZR+KxWrkA4U/2HpWfG9k6QkfYNyI9Ukk7oPJ91NcKniGVdAY8IGnQhc16znruRMtyKgXrC9diey4JpOkiThM00fkNjJAjBJdw3+0KXRYpdFNsFWhDuJUB5oxitcxHjroeR7iT3VEz41GbMGUYfAHwr9ZQN+A2GAGZE4gSZDOtCJwQBiv7uxeIZpCNw6WbpV/NU9Sc4l6evU+dydPuNKMAuUM1OCl1K6YiYfJHxgYtIEZM406wc5KYQ9yKAOwGvPeOWhgot0OpLRCf0mw4dyggKcqMIPnaKKLEqx9dkK60BJroBNlOutgkUE0YU7zTJdG9DgGagz+Q+QClQqG+iVU8LudBaID1iYrs06nUgjsesZTJ7AH54BfkXgJ1cU2LoyjdvYn+NwowNiC2yAS4kWIqoIjbmZsHLsJAdT0MSSvFAJ0KwyYnpHQ2m1AqU34fZzC8dKgrMbgGeS",
        "8hU4LLlyondbhc6tFM5wtefu1Sl4Ttpegku53rio2LvuCMN1U2s+MK2E6w93D2RhHe5OB2bUBj9YJRMolY+KCzGSVCe+E3h2IpkOnWBJgth9kzFitkT+pVn3YwWutdCLApxYTqovoVdj5EKuoqITl9hAixiPNKsd8YzzhD7dGkzqO1F+VYIbTuMcZ99JKurNBisrn7fuVEFYpXB7dSXBC5lfnbCC6k38JIMlSqbj4KzajlRLiyK+iZpi+PLVKdSt+wx9IL7fnX4qKvuN2udlZUKq25Sf3FROwTz9BNQSODH9ocL4HEMVW/DkBqBoUGyYfTsCB/It9iwinKepC86tTAc4jlpOoehXXYS04fV2HU6WHjMrYyjGp5A6ioXQ9juklXdXTNUeq9VqlG9x1DoB0wtPSyOKrK2PR0EVlaXq43SgWRXYkI5eBuRHVw9F4dcZDj8MN+wcR8X/8r+pzyOF2BFR4Wn1RCfWDjTlcRY9+puzx5WTCtOg5PSPwK1RPIdwXB+DwO0Io6oMYO8Ab5lpR3MrxHh0c3x46YDnupZCMRIem893WAEsb6BrUbXaq44wLRIgltL8wlQSLp18CW7i+ErMJ8LHBfKKx161N1OmAE/gVHgGHwTSoUzGgdrr8MPTh+FPCKsMhLvtmCtI8TSeDnTdBNers2oU5ZiaRuqzBc+jdkF5h37OZtVerxdd+qk/9nGFq/awYo3rA8u96T5zjnXinBIRK97optg9Rf50qgNyhjiScPxnYJyFM7mesphNLpKUyfNBH5YSEeHlAOmznipMH6u7sFMCXxD4nA8GOKGDpfFOe5ahrqrfwLt8eKHqXE91pRdbM2FxNhA8hTVpfNHD1KMLKVAa2GSkUdTurMA7BL6AB1heQOCz6iynAMMz/TkeAJy7FrQwM14oeV+j02uqLrBx5G5iDpJ0wC61zlQAXHPhmijDRpKVuOlsJjW9pBsvsDyX8l+MjPkSvLfgbYDrTIeTl+Cpm6l0yOIcBjfS+O+3Pp9NXYQIxNGMgaUCPHwEPRSfsaeqcFf0NrheGBvAswqvwEnhKuZqYHs8bU+TbMp0KfIZT+vnRMH6PJntnNx/JYfDZ23ehqaCa+6i09biWa8aMy53GkDnzOxtSZwEUK0mywvIDiOSOAI7iMi4xSXlfwLC11sc5DsvnyI7n6wIjgvQCKIsw2tTVHsqpbVy5puK",
        "q21LvGB8cnpTot8wq9dbWG2twxMNxpYNJPgn58eXD3Kf0GzXQAp/llJiwgGNqOTCh3bmltaL2c2JnP2U+YtoDV2Ct+Fgs1NaHPZiSbWKr+BNBKGB7nLpE0jVnA/X1680bFBoT6ZELpIS+Ah3TgY9tXIxwt4uQ2bKF+1NO1uCI4MwZShnpyybxxIPXMcknGOOjlbmTi9QXqPzF6cUervN+RSkJ0zOjINQalshlxqVCr4DTvAwQG26oCs1uT6eDCgBEhpxcus8bzd1rsWxKLr4jISubtMcU+4O5OyzCHO3N8Y++Or91aXIObGFEFNyQ+UJ+iFw+JfYj/0AxFMpVEjnCTZy2FXUPjReAt+4AlynQVw4RPgG28/sOLerAsTTARefdWSsng5gs53fBx5B1/lAeqPIhMSHL/ZMOGdCeGqvJ1gD6Gc49ZjJWaFyPHqJtCX6CysgXS+u477xSsMGDGwiAlVVH1WLjn5qLAG7ZtFMg8p1XiZ7+dchwlVXH0xJCc3MR6fKTy+BU5OICEZi8t/qxBeEXjdSpGp8Ae/sTvfmlm5t641o75ooSzRzCitBd+Lngw2hq7z9TASXtheowgtt2V7crJ9/YpS5MteM9giPSKmj2XJEWr6nGRpCv4u92yfj6+v9cARu28E5u7TtCzu0z5cNJMjpbtievnfacDQdeM7lsBJrhxXQMRcR8PxvTrP5ZksagecNx7B9z7btEPrx25NsWzlBPrUjbeCIVIicm4vBlMZioc12Cae86SFrNFcnp6+BByIQuLR+6dkeaCfBX//WaKQA3+R7qWhwZW3ielSOA1rBTvUT9uGXxk9v9UCiUcWeBF+oh98xJO12IJsY/4XdnCYu28ZuHzDw3XcUTpVF9ttrTaAb2r4A4U90rQFoqJ1tnJ19/TVl+f9JXOns1+Dt1Y/O9livBanPn1l2FDghzgN5/ICLa+EI+H4KK7l0ea+XZq4623FrL40l01MW1+ssbRwHLsaXolGG1brw7vvo5UIOwnK1miJ/GMyOwi7QZxpST0rWap+Paro1hH0pVvEWgu/bfpwiec1EhiQmQVyPjkInh2MiVbxhzvDYjl8jtwOxvBpnm2ckeBt7E9Qi3CSrashlZ2/DU1BHC5hRyxhC1C9PR4KHcwrnzlL7mzWbBO9ZCKsiEb1ede7Hi2jWeYX7lMlFA1wND/nVMt68v2BlanVb",
        "jddRz2k2kEX7NngvoyvXaDck/GRO0ebAAqR7h5c1s+SyaDtz6sc2WpOdL+KVaqIiGHNkMT4Rb8dmZBI4UY8uQRTd5AI2WI3XsxnqMnTjw1eZBzafvqG53hGxsFdsx9ZFIAEamKkPwXs+F1GvHCisukyYmgwtywGSVY6K/Zf/5ax6HR3nSHDsFkTuB0twSuOg51OUnuLR2I/nPK72VqMqixAMYWzlanmKzfllTTJ6+K33sVBpIrCX4KRtvjlrRxriVez62ixKRYG7yOMcqhD7eeqjDVtGlWmeXsAq7Utg/zb89jt4CBx95AU4yha3Caet53RB+cig05m7fvCIFAvZxV9cOwjCoBfHQTBGmjSYWjG4NlGhG/Iuo+G33z4EryJ8o+whEP5cbhU6UVnxSUf+yEemw29OT5PL0PZED9iTAIoxmMaTPBgvVBsxuWjwHH4jOLJ2OwjrMrA42H9P+EamFE1RZIHmhZcpB7hvE3joS3CdwEU8qgrvMsBFolbcW/SNbA9zSus/NH+N4wtPzKfRKjOc8VEc2Ph3OeaolfkUb3vBaORfxNPpIL+4GI2CCFEwDMIYzDca3yrzhlQ4qAywF7EXmvNZ6aeRMtmXQUgGb3sZ+E7gdm8e+yOBwCN4PApNVaUYbIcioCuN2reCh3aMqIZ9GvY3nmcKTMvnZg49tIOPmHhMmH5Juvc4iTnKbfOc2yNrESPvxKd9op4S0WUOeKzC/TWvBUYdfUrzubbwvGAhxFwIkbphSXZfko5ISaR7qnYh4ADjHPRP5kKTjJHrCz8Gwvdr33TvEhxS/TM2bHN1LqyLC//CvvA8bzSOw5LlEtxOwXfmh56Y5fN4no68kVgITZ3IzGs56Au1I7RuZ39+7l94o5FHUwEaawjFckZJlu1nXPI9rKJgZcaeh5RjnivBenly4FuNt9E3KceB8q0LyNCyLmzbVBeLiQ8d3yLK9v/CCN2rqvHcH4XCGwWmudi+Zgzdte16c/htlBtpLlBjVkLPU01uCjcI7PF4c+L7jJPC+6JnwcKwubNHvhJuE94nvVuHqaPAqSYRgwxtMZ970tQzAt8lHQoPR+Mri9F8wecCHNiWeCF2fPHNe+Y2wem8gVGUmvEFxGrOF4kA2yXpG+T7UPjkwhdVkc/bs0Weqxs6sYveOBac6lBUEGkrppl7Xo7SZR4GxbxjfzWr/5e/nDLX",
        "9idKiJrDLMe1B8CX6D86x8r8H+cC2wOcFc1JhYSrCQku6d1lvH+hatZ0ZvKC6RuqXr6Eu/Pp1p2Xb1TdBv8HVUk6soIyjT3fFdXw8nIf3B6fgvG+FyuoNAt1C1F6ojXt4/i1OLcN/mneswUlZANzPnJTTVt6mG2tG2fwNO7YE1U114JdwteXEudfC7M7Mg96uO8yy7nFMtdXFdU+CG5fUM3fH3u5Us33Nd3fFrwtzuqH0bf72z/b1QlZmkBQsVVNmdvBgRnpL5zMEe1LK9skfOzv6B1ClnHQ4+zY+YWqiqpGp0lCrWrq+OMablubfSaVzt/H3nFKEv4yFPW3b5z6Ih4DDW4L9TjUjf1wA22b9HvQjpKLZ++D++N9jyNoN/R/XwVHzTeeCVUrsNWL0H4R3LZdeS66p2023O2eFtgfkV/tB5qdYr9jq5N5VZHYO17V3ZlvTN1cqFrc77pf/wC47S1u97duu8X+L6IaqMGk19v112N3T6kJHcUyb/PKe69I8nZGP1wYb9n5U7MRzkSMKuhktAs12hWlZ0u5E/zmgk4PgY/+VZy9wXbi/J8mOBfqidEe33a56UkWS/hC73GF/DPZt3zbX1gHAuz+fal21KsewI6D0R62VDtY/GmxAvp3miTueJ9wMTeOui/1T6Jq7WCPfX90u61XSxvrl8TTAk4LIbj7hI/V+Ag7p64Rf0d98Wd8eVa3kdp5Y/ov36L00hvJHyNqI5SDjvn9fa6PJuIf3/JwZb9MvE33eBzU6ugxCMSENhZw1oTn22FsBVZQjMuU9nIcNUxV1XbMnmp6iwun6RxzC3iztumc4SuL22mdC9qiVx/VYiBXR7I3mXMxX+D1XKWjZrmJj3Ypv/fU+OxgKnvoFnBjBd4HNCVCw8/Y0pT1gepjVX18xIlhJIJYVapqGNJHWNVjcUG8gz5SheEcef95o/m3MoR5fglN6V0jr25UJ9DJMBFqb0KAAqfXavVxWbfo5dtiG825Xz+cy7FDj3Yg8LHnh8bflmkAQn2uFQynmPcYzSaC3MFE0zQ66xRqRJ0VVbpm205hZSPfOPzkiUNsdwyvDw0/W2cgsmwCyc7NCbYSCyDEi15PmUwEcWCCHgUh8IEp8hzRe8MX9kE3jME/ax6lcNLRBLHYSn6GVInGijzpx0NEaCqNqYpCWxPQSsz3pXpC0wNUD+8xpODAB0uI",
        "JK0d/8yBer0sSq3rFvHHLV72pAKoaOMYaT0FEugF67xx7JVqjr1uOsDNpmmMY5t/O/5RD9sJr7FKocuhSvQJzH00KRRtHfwDuY7+yJ6raUYlo8E8M4P6m759SerWExJQnlxnsctBvSjVAGUQL5A82LAv7GxJPvNFTmepGKbG1QXb9zPHPUPIsIO9eArKVRHTZlztzYTY/DC4HFnUNCMGdA49QK1Dy6ti427Y48HhccPLj7v+WgTVmSU3DNgrBmov3srZfGHhpGI6WAx09CajOxltKmnttfPzbyB8LHqLIFSJ2Z66IA+3lXVB4a1JDp6r+dRaaDlOwxeKerG7az3m6UlOEO5xHclOVe2hDIQKiVQ4sRlOgsA3JwGn8qSpCdSs22Ye9cRuBf6Yx/jU7D11s22ltzSvAKlPVWwXZYSXTywcOOIxExF1EUTzOZq74p3jnqMeYLRHeGFss6h4hdQn2Akm+MLEmmqZBmiU8+ZWHj0+Vic7AYa9TXjjEOGwY7WUs6fsBTKo3OhfA6GhSZaqp5Y5V2aIhFGwrXNHyHxf3ZZyL3jtCbGfvAR+PsmtOEYPicURC0A4SDf//k2UI8aF4Uf7MLq3/XuX75OJmudabqIf8VGOqGptpXLszUeUvUT46yOkTgCgo1vWpH6EYsy2s3f2pp1dhMH970CHn1EJHRFXWWI/ztQtJ8vefHLSQcIPLWc7bwzCkMAF6DerS/DHyNpUOfYW4YLAx7so/TfB4WJNVWIj2VgN4vuxbF85mHBnw9A/ANsf76mcINaLiboGXzDneJkfUDekWP37A1un8daK+gFOxeYSewM8WmxuXdgbdmbH4T02uK8SvtzhbFpc2AffXR+dwqT0yhJcrQbnLzRgHvCsY1mB3AX33gK/D6nsHQSjOWGDdOgc/qnqLN8wNvaWg5HqFm6QStzdBR9v/irB+8GlX81HhcEBWWI/zubGsTI/k4Rvc73f35HuysV5mxoXeqEYTZboSomtzCZ/OgqcKuB2QHb1cVfkO+DlxtTfFjr4HlcfhUQn0oFdVaKFcF5rwNy2s3twfRfc29uHFgLZArfHweW4Vv/VIFeH7RQWoBD4xVHg0s6Q+3thuGFZ4319OwQOoXvQF9qpnPm5OtGIbiouHgdOxdD4I2nXf2x6U6//IviWukPoNh11DOlheflCEN1VopwdR7nhB7DoPtzM/RbO",
        "2HshuG5pHLQFhYT/R/vTc9sqsEG5eozMkTDTBMT1jzv17P4euL8PDjvxPhLfn+SDE3M8TEFSbh6n7bVxEEpw/Cz2feBAv1D24u/7pa9bUl7s6+Vn/ZCMLSytuuaLiNCVSBxl5zKekb6B9/f3Bfx9IfJ+sQu9vw/9FThZBf0qBzQOSSW2U6Urr/nziJ4O9BicNa/fApduHVy/lyJfgd8TZ71+Ob9d1o7u+0vw+/WAzPoQ+rLNt0CvamHtbfeKUgRQParqfuyvwftS38bFn/1wWbgaS/D7sbckmwa+ji1jweWfSs4/LuwjohqegIjGBIh3KXKMcZ/Ax/0lc+H5RrAGfEzg92vw8lPwXcRrywL6Y5R/OiKeU/MKbXvCtchJBB459v5SDoE/IpJJFcb3/fH9UiDFxRA6+B6u72Go2aIanx+TRmHBZ2ws7XU9ITjeHy8RSBtSgPfBEQLHojaFTr4dxhZvaDfqG+K4BJJ6rmvGCJ5qjU5JTH8FHoYxyl4A3QAvmFLYpqDizRZcHQ2wx6VRzj+hg2JMOVxfAmB4JOJS3+771GVB4KCc1AHga3WggW+ih3ajx3n4LcWBxlODnFf4MQxJ0wnXXgGArZ7AmcD9eHxfghNXilHUrOIRO9vqDRv+1/G7VDw7NjZR+rigVgEM6BXqYUS9dABipC5GpI4FqrS5sBhyufYorv+RB48a+QJ1PxR5wwu6OwbVlku7YEIfpjRSy3oEoEDoZXi56pmAneZzGPmPw98N7hih7V8EJtDxP6eTjhhNMx8vL0EdRFpv2GXRmziD0+2LAB0mgEWLC62Wvd48wF7fryAHFagteujKExO0hNFjOcNCBpdBYDTrAUgUeKDd2dl5rVEHoybBBTo3Yw+Vd7x8vWvjNfB/Q4WfSn2avXicYP+xkHsdusevVgNWrUa9pYBcE9eIJ4E/QREAdQsqDIrX+yDZG7vEHDV9M0atV4xQZn25CeEJY/iESOjbaPhIbWrwEXFQ+92U0+nmmPSMfozT2Jansbhn/6kc1O3YGDqbNVqIAcKPY5JMHBjOH9B2PAvgzJDj9hZ8frufsyllUo7GW9f/DyFd5ywEqXRZAAAAAElFTkSuQmCC",
    }),
    rukia = table.concat({
        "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",
    }),
    ulqui = table.concat({
        "iVBORw0KGgoAAAANSUhEUgAAAH8AAADACAMAAAAa/0yBAAABIFBMVEUaXiVRUVFjY2OTk5NYW2MWIRvf4N+an6SmpqbNpZ0sLCxiaIjmdIkjkDR6hJVpjGw3K0Q8QU00mUVELUbn19Wck35tbW2TnMU4OTiCfYS0wrY+QUB/gn+ndnzYu8bl5eUzMzMAAFUA/wB/AH9/fwBAUDt+fIKCf38AAAAFAwX6+PZUU1MrJSvx6+YrHC0WFRZNSEvu5tu0ppT+/v43NTaut9apm4xtaWnT2OqNiYiuqad/f3/Y1c/EuazKycxFOUd4dXHPxbiXlY9kWlLk2tCEeXCQhXq4ta5uZVujrNJzeIwbGSNEOjOSl60jGxqxu+ENRxYnJydXWGg4N0a6xORNRDw1NTVVVVUKJg7Ey+Xc4vCbptC7wtcoIh1paWk3NzdeB4mTAAAAYHRSTlP/m2NU9+0n/y//qP//////////////Nf9r//+hV///QgUDAQIC/4FQAP7//v7///z///4H/v///v///wL////////////////////+///////P/////8kD////////bbGN+PvgAAAglUlEQVR42sV8iXrayLa1wGA89MnQ4+lz7vwP15JKlBACIYVBSIgZ0gaT2I7tvP9b3LWrSkJgJyZpf32V7jhObK89T7VL2sVf8hQLRxcX9Sf+Qftr8As6L9SfIuCvwK8Tvq4/ScBfiK8XL/5X+df1o4t3/6v4l/VHBPyl+HrhkRP8RfZf1HUOfP5IA38R/t91nZmkgeM9Ar4bn37Mx3fv6gfj6/5SaODdS/Nfrx8kfz2KSAN7Avhu/ONisXh0ciyxnxXDA6A9i8ko9F9/Gv/dRZF+FtfZZeEo4//jl8j4T4EfGz75wH9f/J8/i1+/OL7Us6dceDjeAj9Fw0chf3Ng3ePD2U4Y1r6P/YK+87APZ2eF4lGqjcf4/wLvm/eN6FEY/kb8+jvxw0/w47jHPd8s56jg/MPn4kldhZwd/CN8wzIwhAXsCED7RpeTVPwTP2bcSeY1w2qyXVHwD8XjfQok/3pkSQso5iSkHcy48rWTh+LfS/gh907zNHH7hmFFJt8j4fO/1HcokPzrw4FhuPj4OScA7XBsuFzhLOM2cZrNU98dGZZhtH2me4mdI+NDMU+BtD993DaM0Z4AtEOyB/1+UvycZ3PecZr0",
        "i42MGiiwTL/TcYbxVhmXD/WcxgQ+vtYwzF0L0A7Qef24eHa5K2POzKHjCAL6Rq1WM7rzwDnt9DtBkpFweVTPRED+75oJ8Nt8RwDas4Kv7zJO2G9N03SZPSQChqwLCVhGMu44TqfTb/ejTfqVheNUBIRvJpsaCAhJElkhoD3D+3HhcsfRXds21ePem0RAwuAFllHbOKenwO+3a7WRnZJaVCIg+YckK8MY8HwM0L6KflTgeb4zaPUwN3Gc0/EG+HCtuCPw++2BZXXM1BCPBQGEPxzNm8A3vHwlpH0NPS/4R+D02Pdz3xnFMRFgbZodwu8OBgPIua8oKJMd1iHE++bI9Ai/TX/98HX8j4SeY901v/C4S88ZbULSgGP2hfwBTxZpjFz5zXB3Yt92nLFtGcoCUgFoX3C5ek7yT7KePdx2KpsmeaHdFPy3BT4IMlRsvDwiGwodZzgfEL7BthagPS37ow/Ps55Zwdxx5l3EoabdJ/5TfKIguhY/g35rwljngcAPtgLQnoKvF/nB6ETAZpSMyQTsUT+Vv4DHf+3UEF2Kl5uhwDd6mQCe4r+eZddD0IkAuxM7Rs0YhsDP4AUFhpHIH+URfhxKfMrDTFRiT+Afn6XMm4c+zHNiGMBgs49PIohImEsSv7NpSvwmOYYIwtojwz9i38a88EMWJD6YTYbtfXxj4DThCDHQYSZtiU9puHTxBH4O3ja/4WGJsxlA23FXmr+VPkaNgDecuHcSW8KLJFSoP9b/OxEphOx34Z8jZr7pxBEswAvae/gd5CjoXSQrZf6yCnh4bH/QyOcnuXftZxXgNE2rZgRebQffaJPYE1ska9+1FD4TrdjHPfxtn7gP/7wpsGHHRn1nmbv6rwHd8edkfM2OGRqSgPa2EdF2pH/En4K32QEGgHJwDAU0k1o7xTeU9O2xML6hq6xPFEGXsgbRdqT/4SnLt3fjr20/bQBB0yZYKQDF/kB6HQqFX8ZxksKLkHD2KP6+k1USdap5i7PZDvu2+6RZ2qzp2H1w7EdWpgCjQnw3TRRm4ahmGFbO/B/F/3pq+3xX5WyH/R1h5BVzP6QYCIMb17LwL4zPSeZx3DG26NL8f734v/v4D1vlb2HcnRSwq4uMNFsYgDc04ALJKMW3BPvOxm72KQ5mD6mfn+zl33cXxzyTvp2BumyX4R1iON/iu3ZnGKMUNUa+IfBriv0h",
        "KtNaCi/EEmbRd0f/yvekyu1M+e4X4RlPP5/bpj2HolF5WTVP2l+NjJ9ibugI9q1MBFQdftjDx6fl1PYBmiqW7RR9u5boov12s/iECOTYXQLy+lL8AxHzhq7j1BS41Q2GY1PTc8NIbbdFEdp3M6Zdnte+u2eJ0BXbBqj7aAQzA9uhwu8L55sngn0YY+SN47Qw1v/+qP4tptoHvAKyd9jPLNFWotmWxHMmIuC4KfDbEl/E3PEG7BPvkRlGjhOo7Abz28HPYo8rpM9S6efYz+KATAauGIAoQW1AB/M6Y5ie1Q7J/GrWQPj+fbNJPWrfjOmzZj+SXB6ljZGWWT9T4t+y7+bZhyzsXDLApyjrUnz7/q3pjjvDEBHYSQzCN/pNKX2nNugnc2pXnX7NqHE5iN3rP95dnKjYI9hXEmY59lOhqAjglvW5lxmAfe2aLiqsmPw/sEQEgvNXYtNpdvpDYl6gIwaJerD4uP9O1U/suyn72yrA3RKVGp8/JHxb8o9vRJYZQ+1eW8QfqjvCzQjAMRpFoAvvs0TtmxvFa7veb5sZ+xAEZznlu3kfgO+horrP8Nk1+O94sL+uir+k/rnvJ/GmBBo6NRkBEQb4Nvk9xs+Jf4f9HFEyPKOg/MXZZAbArm036ZhgMopqIv9A/Qm34zE1yZWBoRKyJRWwnUJqO+bPhfjZI/bTiJCKgS11yuljXc/wXddvoga2vK7kv4/OnEYEJHoZd1VO9nPRP8VPzZ8J8bsKkrv77CsreMt0Brv6pclTA2T3jDkJuotOWJPtT6f5CxwARt8Z5NCBP9If99+p+btb8bOc+N2tTJjyvQRu1XRcEYFsctoqG8WYr/jNFN8R3fCgZu0+0gMLu/gou6X5ZcGnlxO/vaVJyAahZ+PAyk+bY+D3JP5sHlD6GXdl+5uvgXfgLZH9z/b9T7rf1vvwUXf32HerrGoL9rnfAUC/ORQGYPfIWM3IMywSf4r/NAEy/e7jy5aPZ+onlvVtDs7+juSwZropaoya9EAqyYDvhREqO4fwjS+jWzICfNiZf6TmzzLvB6szTpol2fLqDH8U7DPJfiR57DgxGYDEH44xCRtT9zuI4O27BOQ+Mfr5AZSWT/6uKdUvzKDKSiWPHvx8u7QqpbKB9uO+FDApgC/XKAORqCO7bfTJ+gexvYkwaKhZmRRqRq4j6uYDgJavvVLzEx+l+a08",
        "SrdeGP4ehuFrnx6TB6mGSQG26eGX6zbjgeH4wB+HHd/exP2cFtrtbQiQ3cfJLv7RFh/2ZJPFQRvCtRivctIDkbYueaa5jFN4KMDUoyBymosodoA/bNas4Thwgk4zgThkHUj/B0EWBYwanQKc7M6fft1GXyhaYIlKzM7KAWifVV2h/a6V4pMCbC/0Et+LHXNgRKExwlAwQTt86ttS6kIGA3/eyQhws+4vw3+Q5t8jfFvgV/WewO9JrQsyiDZMmo2M/1rTgZwwhbMx37AHRjeuxZEzRmHgo/BFOWgIAkBBJ7lPCci3Hym+cr818dpzbfDKRSWY5cOewmdL3rYy/q0RFMCoLOZJYOMfvGA8SjhkRPMO304Q+lU1FHiso/C9x/hn2+yDaQ7JmqKvraoxW5JBtDE9NGoZARYpgOG7MIXr2Mh+Q388iucmlwQ4oT2mktQS8Tied7YB6O9P4a9EnmMCM4+vxA/1s+p928q0ig9QACcKmd5E9jeC8Rg4JoyHLRPRfZgepX6qBzD9agv8KJcA8vgzEeBthY+Y03PTgLwW+HACYr+2DSjo72OJz5lPhmHbAcIBGQXciSrA0yTuii/tNDdNWYlTACzt1P/1syz82Sk+GRsFdlaFISIa0b+5s2U7n01RZaLKkPhoW1HhNfUg5jbyIiVJuAHa/1+GqhefK/zOXv+Dqc82+8P3e1WFz1Lzk9ZPKLGxE1fR4w05SQZfv3QTtH++GfPemuuuq8NWReHpVMTXOvOmcAERAHfxZfiT+JC3wreZrXJOj0J/dY3MExi72QQhkL6kBzR8C9ISrIuzNbVmOoO1uuKUpiPivtscie+hE4DyDv6JnscnYVd1iV9VXl8Ffg//MNhPZ6cO8lMV3FYhcCq+0F4yd4bJrUjnnCfUBDpkg3O05uJ72C5+Wn2IuKNEXSX+q7ZQBYkf+GCHm8ZeXoUBbIDPehxe77GkXYN5g1ZwQxHMZfecjCAmWxmblQFZrjEXAfAih88lfjXDx48DuC0Ev6JaVBig3jT2s/nAMfkMOiP8YfPe68K8ucBnNElh7J4iAXVmhj93CL8mS+D8/E1OPnq2YDKHr3I+qBD4EP8+vlU7HfNZVWicRD2fBx2Brc/wvy1IR0ZwKDjCALvCacQZGObPH1N8WX0JaQuJS3wXZk1qX6X43H4Eb/3cSfhsSRpn3EfRH84h3SoCgE79",
        "+Qq0V1MBdDZJX3rtSE+bEE1UHyWJ75IiH+OX8LteleJPhyg5Axguq+SCepV7xgCHcMMQxshjnRp0Ebk5+gAfjtuJgS8nU446mKlrud67x7b4M4VP4WfFiP8q57o/CjrtWjpHSSPAPZyFtM1pvFzDIVCEkiEiqpasJFIGXMBu15x4WMsXodQGarnRi1B9hk/MS3ySAjXb+r0XjkUHbsf+qJuS0VwK6VApLMcstQChIJgjIoa66NXGp01UJzXHHmXuY8TiFIz4fyeO82GRAloIQeD3mJI/mSVxyNXpxaDf9DY0m/CCfjcIUQPD4sU0xpIDrv4Yyw4J8DuMxaaLVtUZJgjA9oByoaJAOMGDtjW/qsRP9b+Pz6+5Viq9jiqj7s9iiDzy0lMigc2h9EgR6CMShYjBvg0L6KFZcmJUY+OhOKm18mWAtu19yb+k/inYIYi6e/jXXD3XZa1UoWlud5zH5zPdDjqR56LA4/MN2oTxGF1Eb9k8RW9g9Yn9/jCN4MaQDIDw1dBfehkZAeHrVQTd3jonf7B/XVYP0XKthYHRpVF+VVchT4XxxGdwhVDvtJ1oifO5ztCjwQTYd8bjDepUql0SEYM0Mj/xfXxdhR2T1KsCn/JQr5fHL73if2yf8jU0wkiPchJWJf4xFaEzbmMc0Zh1ZFRGMOEExmdZwaZfG8YRuva50+4EagipIQjJ7FMVbG/xqyn+WuBDONNX13/kn+vSyIVJ4rSbvB2SXuoMg+ZRJXr9/8xK5fV9GJXcyJ07JmqmQYz53Lhp32NM5Y69exmCRfxL1U8BuPpG4FcJn1Xf9FKTIPwoutY07Q9ti99avLXoPJc7Sw43Y6hOcOQJ1aS2oo9HnkmNWS26T+Kmz5JkiSmgKYdwdP6VRT9IEQlIWJ+Sv4CuZvj6QuBvH+C3SgGdprmQAQpzk7eNrhtelyV5r19du8bPzCT4fjxOgubc74TwBuE4Z2JNBviq+OR00CzwxX+C/2oWEqFg3b8r/5HHLwM/8Ok0M+kPCd/X/2G4r0rKSq4rE/6LMUzQ8dQGw7jSEedApjoOLsjNBC2NfmI90JZ1HksDvsKn6I5gGraCkpajoPza6rZ9nDvro4Ezp+pDDypv2/BOTeIvyrVITOMHIzPsJDiqd7pzuZaQTiC1jyr6yQzEpAIonIs/CWuU+NV52G21rH+UtvLH8k0rGAEfGS3R",
        "q7aBXrRR4dk/T0ttU4TkjnOvz2MTbbvYvvhQzDZTtDT67eDjd05VDRmg/BsIJ05k5LMqKf8Ugqy24bhYd8AsaA6X861paiTlu9KoZgdBs+kPY0inE6Mfc7KTz7T+qRd28eVDDjhLDZDUofPxMJIpp6L9jR5NUwkoAH6tkuiMZt9GmPKv/QPMMxTBOH1eUhFgDqg6pd7/P3Lz17oaibsqA6ePTiqobvHRYcrT+9cS/m/lisLvj+k3NEJdA0cNtxWlodIoRC2mbLnH/IjOB22KOvX8/pk6cyyRF/beZPCIeLOqMgCJjzNc4Pz8WvuR0H/M2CcVIOcEMRXn8nzztab9Tav4geGRIbuU23rxEPGXev+9/buiWhUq7/JP3M+UAVQFflKhg5Sy9hr4P/74t+uKsfN0hrqffQIi//iHh5UQZH+24kQATkExHd5Wvim+UP9ZXYgBYLMUHxWQXpUGIPFRRSHYVPgfGjGfFgPZ0x65cfpnWIimVSJj1OtB9rZODWHPRW0eyMOH3P4ZeT8vqiDco6YtbwBZPuICv4lBTltDdC2Xgj14zP4iV/7p55L24+tyNEKKF+Zj41uXcE+U3m21hbzlv0j7MReyBEQFpOfwRT786ScpDYHvdEfhyOretY0nnm7b7Apz/OPHH1//QdbRRu3HCB/DibEL86jJBUReyBZGtQKnLTHZAVbf0G+7Cqj2FDVLwkcDiVFH6Puh/wi/1hYGaozggOVrmvVHVJgI/n/ZdAKUh+2BLDx1ls2fHo5EByQ6EKoh0DeIPCwUIASgPpmLeQI8WDPa7bb1hABqXWkTv2jaa6sPUnEspbNy1ebReNwZR5jTYEKdcLkBmOpfrswWxLKPrqhQOVA4AZMK0GNxmtkWpcXTDzpr8aESVQIT47dAH/pkRPbSt5uBbS556KjT76Od+a86+mYyEojcL3ieSQFIfLtD+H3rX08t4+tPN6j4yMSGW7I6epWs2pvbcQhlJONBk7ZF985/VAWu8hA5m9R5WQrgjcDHOSo2/E5/+OGH05+fIcD4+fSH0387xbpjV+KzuAkSuB6aY4/tLIFr+fH7tpyWGihXtwKoLgn/B/GcPgcvvwwz4I6sjUN7Mw7GnmtH3lL43975W12tPPGSqoSUBpQAxJ95k/gn9GcVYJ2mZP5OaWXJhkOzg+20RK3D7e0/pw0Q4pBwQ85TN1QCkApI",
        "pAL+dWA8+4CA09OfQSb69yUKZM9E8emI5Msf6vv71+n8A4Spcwg91YAwRuUKsTBAxzsAH0f/atPBxVkFusFxJUILQG23W9/ZUdey8avYFZVxSLaDqgqepRFp6VcIf9w9AD8I1KKHi72/5hLJn87mO4/Er/rfS52JKJiNQnSlAVGWp/FYt6PAqZRGT3n+3hPRPqJBrYnt/NIZ687QN0bWQN+LvgIf0//PD8dq7TLbAZIElLcCoBSgz8NgONwHa3tjfy8jDOmsGfC9alOcAIcbP5ybcv+edtR344+g593uGooyAREOeVqR0d+NzcGjzGu0d/EHyA5YNWAlWhM/jc0E6yG9wI4xA9R3b0Jp+7v175QxpqFYzPWylogI0u3Rc+rv+h0sQVdjZgcY/plhkgDX7cyxAEZhMLcBrz1xg2UbjKosJULWAFIM+Kuw/RX1tyu2bOd6jAx2aSe2PRwmy7iDtlhk4KI6/fjC/u2WABmKMm+kD2Ux3dNdr/lUEqz1I9rDZyWaf1dp+Jp4wRAnRoO+ryej+YbC/+ev3n+o50vyapqWJT7YL4uIiKqJRo62FwX9Ubc76oxGQZSUenTH6KfqT6UetxH2aOkCjjcKxCmIrfudyNy9BPXk/qucSPBC5gdUFlA+lHMG0FDuVUqVynS6ert2dZbfT8eB8E9vSow3E3lFATshYiMFY08cVnq2WAl/5v4FnIC88KiYE4JeFgIQ7jArVRrvf3szuWq8v7pZvGks1jS80dH+l3rwuZ9KbD4aya2/Id166dDegxy76pfF+vP3Xz6KfYAPdUWAionIQfSRlyuNxqdP7xfrSmPSeH++bjQaK9AYe+Rw+L/Efrfaw4T2jxJ3jMLc6Hqe7D1Ez//u+fs36EovaUL7z52sLASwmkynjU+TyaTx29vF+8nVdH3VaFxVdD0YirkvxqUI/m0HGxDN2DMda9hPNkM7FIUPJi4XJ4fc/wEBZbiJmk1kA4KqXno/mZSIcfVfA/LH07pzXYw9lwnvsQgRKUoib8PnyHtDO07isDN3xLnH5+OD7/+d8LNsJzFzh1kw+dR4df6ekOUzmS3ubm5vrRZHiZ0ES+ZbwTL9+k0zYeHIo8tvsVy8R46vH3j/6dcPENXR7t0enWTfWP2WwTe664VYs+7CtTDoXGINZ9tPj+O42bTF3Zd4NOiL9TP3+ND7R/WT7VqgUsKb",
        "GVTfqJw3JvRA7i0jlGu1Db99HwRO4tj5Ui5Mr+REw82QvI/yfP3w+1e0Ec0KdNtLMvT+/BWgGytA0zRE5Hq1VR1aGDsOHbr9wgrlPbGhfB7H97u7X8/zL/NR+d/hdP8uSkT4PYz9xloscsmGyTg8cow0dR5dHD+cZXn0wwM1t+OmqTZv6t94/61Yf8B5FRnCuvGJ4FvWbb775SofDuVylzpcrR8/fIYULgsnub1q2vquf/v9u/qljEVTcP/+pnVrWWEu97hRVvS46TVjdWvr11/r+SsN5eL+1byD8NEeFqhPZ2RxV1D7Lr68VkNZXwhAXfJNb60RLfiFvX5eOP6++9+4bynYL4H9mxbYRxmRk7+frvX7YrU4193U0wu6FPYKJ999/1xlxAXyDcFbRivffgfuturMn60/vkX37jvxZVXoNiYS3iJR5x0gXWyOxA3LyyffNFB/Av3w+4/C+ijcyGsdo0W+/OKqGiOtRF+46P+FR/sm8Qt8IfKdEpSlwyAqw78ogO/Hlw0iQ7q7VVvUftYE0TGc7efaHv9RjPvT+FL8yLyEr2JtCh9O24ZnppVvaIgFzw8HC0A7TPwUfFFsNNId8sz8vGmw6gapAQq6wm8RgHaw+MsU+hV8O8PvYjXNm2b4UfCNAjhM/g8i9U0y/Jz7WVhRs/V21gqqC45HL8e/sv5zsJ/ij3LTT8vrLWwv/azUktdrDnWBg/DFbLqSw99xPxDgTVdE1evAeFVRFwweXox/eS9mJootKwu0+cc7hxHgb6Oo3fDU/cLPL+h/YjxSIfxbJf98+G1HrLxarMz2yIf/r1ryflXhhfnXS1dUZqccZzsIETLe2+lqtVqs3e7vXdxAk/gPL2l/1I2Vif+bNNBJAQQmlgAwZzcaq+kksINVYPhTZEe+XTB8Mf/TX+UFYLblfAnvIAixo4otTS9YhYzf3nl31GiUX87+UwGs74B/lwaaVyR8xuWojDaAqmuGa/isVWrcRi/qf9lMpoJ+t5Gm2hUSTwPI2LxwxTPTfQ9LX6+mixb875/1l82/lABYg0KwEsB00b51Jb4ggNkLH0v4rPxq2p0dXgIcWv8IAfgkAGUBd15rTfAp/8wLxB90exroL42vRjKs8X4rgNDWZ3zL/8zH8Qb+xPjKzl8weJn8//Hi/5MAznMCiHS5YqD4n4WB+oOuv3j+Q/1JP3a9bly9",
        "T13AWttrNoMIZrMZLQzh8BifluUhSvnk4gXtPx1I3a2mN5kAum6lhUnIYuFPp/Z6tfLWa8+brplsf/nRxUEa0L7h/UlTrHuQAkgAaOW53/IaVqvVumlVSq271uS8dXfTWE89eYBQPIgA7eDyT39717gpVW4QhFD1oJ/1uo2pkEQL86dbq9tYoThuLdaLBRYv5RnbxxfAB/fibJiM/2pRumlcYdql8ygetSoS32rcrW6N26tz2vfuvlp3fd03pRH+eXz18gidB+/hfDelRWtBR0pNHAPeVBYK/2aFeX93Sn1w66a0anm6T33I5fNWqB0Az7Pg27ha2FOdh/4It72tm6kqg0AW/tRdCHHcNdY+IrBJSz68+Cf5z2bBUyQfCj43a92f+t0Y+de6m6pkcHczRdZvTUQVCAHMGlgLY4G/c9Pte/C38MQ9yX+qT29uFmtfmN00LYevSPS3jZX4/MbX7W4Aofn05oHCn8DP4CnuUfa/murrG9if0HtrMlWhuHVVIXl0S/L8d4FlFwtLWdj9E5X4xz+BL8aPHk1dKPmviJRPpYXgs/VpkeEL1beUPTSwx7doubI2eKYS0J5v+/UVdN+6QveBmAM7TFcfWou0C7i9WpDqb33lD2vOMZTmioDC15xAe77wQuV710KMaVC+ndEIRKKCorQIvROmZy1UWbzCsHqFKKAO1I++Egifwaewb99dtW4bkxtbry51+6pxQ288smBujawLaDRK4sM0fb0Eri/83sJiNn9OA9rz6n+FmUur0lpg+s3JEVoUcWD0OfyuxL9T+AFlgHXwb0zVh4Xv07/cy+cYetyCaezbzvhsItjvAn9bCwp8SxigdMguVD8jDXAmVLD/0reD5S/63tuW1e2iq0dpo7+FJaK+n9zB+7NKBC5/J/AtFZAswuWzKdIUz5b9vsf/CuKtXUixVldsGNMIirqNVzcIszn8lgqF6VjGpTs5+noR8C+9d/AAfFX2391C/jg7oZ8zm0wgfuS9lkXRMMO/vZsK5IXyCJMKQTiuWPTkX3r35vP4NHNtEfsjOT1eNSYteNvi1W1rkWuGKBUJ/NQife66xLqfHkV8sR7VvlZzUt5f3xK+OjZeED7i/uK2QaPo1nYEuRDILfU3I+4Kva9DfSuAb9c/Jf4V1G/5En7doAlUo3H+6bayeJ9144Qv1rGxjqlacsIsqaVCQcCX",
        "YsCz+B7wu0qK5xj/W63J5LxxdZ6bBggHFO+6MXIvWCkfZy+Q4l9WgPbc3MG3biykHUY75QucfYH9386vFmIatMVvE37uTJzWLE9E8jhTRw/Fp9Pgs/iLVqtCXkjXeXDqedXC8dsUGtjlv0WGnxvKiCtO4vuL6gSv+B36p+8PWi3aWKLVmVcT4F99gvlV5AHg1v5ahJ2jRxyEFDG3gt3JBc/vwScFBiR9vQBSZpVPwIcKzifTCk5B4QvZIchtN+d96RueLutF8fqzwp/Bb4hDy2MxAAb/E/w6n5yL07/JzW32XpG2qDxzUylqQuv14+x21/fon/BX8psFE+cg4NNkcQ7r+ySOH8VxQOZ4eYWQAgr1bRj9Ugp6Fj/bFSczmk5++zSpTM8rDSJk0ri7SSkg39tOZ8QMtnwsj8HE7d7v8n+1lUaXpdUdMQBPXp2fA12d/t60MhkYV9uMEOReMigEUPge/MJ2WUfVApDAZHo+fT/5bTH1SuvZzJu01JGQ5S+yiqTLd94yWT/74jjuAPyCrEV+lXckSovS2l6tWXa6avsNOpShN5uwte35AS7AUK7OR/xfi9+R/1TjJyWn+MeYaYaxS7oqqsLrW79BibYs7i3JkcyhI5Bn859SXHpHMgzprp8vX/nJ9949KgdRLq4xhIdOALVn5u7pga16Q8WS3vjgeqbaGT/eviVQEYTbkiFeBeMdOgH9ev1xmb2nIB3BxJ6Ly37MKwuXpneSfpYlpnhdIg2CPE53V/mL4JfyUUu8xRCad80wJPmf1T/KAHN8VMQ7X4upAHCHk8YPhReYP52c5HnIv5Nx6xfZ1+6uPJSPX2z+tH0n5XExXYfhl9keqXgn7zt6Uen2Jan8snjYAFL7tveIYyXloXCGlw0fPSXd+lGB/vGsUDg6PvBn/g+a350qmdCttwAAAABJRU5ErkJggg==",
    }),
    rem = table.concat({
        "iVBORw0KGgoAAAANSUhEUgAAAH4AAADACAMAAAD1PSe/AAABIFBMVEVcVmKlnqpcbJje3eJbV1jaq6qJc3VwhZpqZ2eotdCrx9mmpKLMs8kyOU44Rl1FQT2KaJWVk5FIPEUiHR3c29iLgX1al83Hwb2Ce3tDOTtiYGE8NTU4Wo84NjRBPDtqAABEQT2KfIOFg33/AACDfHs9OjcfH2oAAP+qqlW6wL3BuLjGu8D//wA6PkM5PEs/QTg8RUlKNj1JOUJVVQBGQz5VVap/dYF+gH9/hYV///+qVVWqVaqBgXu/yMj/f3/At7TEvcHIyL8AAACXvuX36+r49vSYweZKR0mlxuiXt9ZteI/+/v5tZ2zS5/eNh4s6NjXOyMiuqKmNqMe31e5COzlxiaWLeI13dHTY1dR5lLBXVFRVVVWJma9+fn6YlZQwKiiu3w8NAAAAYHRSTlP0/v7+n/7+/mX+/i7+/Pr2/k/7+iD+//5j2DcE/5ymAqlfYwGCWwMBA/8pLwFyqKi/dbkDYgNq/y4CAwOKHAJSRhwA/v7+/vz+/v4F/v/+/v7+/v/9/v7+/v/8A/4C/v4b1YhfAAAdeklEQVR42sV8CWObyLZmFSCwdlu24k53377r25fZ9+XN2EABQiwSAglj6f//i/edKkDIlhM5cWaqu9NOYuursy91qtjDu9bTw41h3D182GLvRB+W81Bc/f+BXzwMb0MnKco38BdPT0/PPwx+8bBgPC1MO8mGD8+LM7yR629+EPzTwxVznP0e/xkS/Imo7WxjcXP1V0Pa5g9i/h/2znbv2E4iFi9AiOk3t9PSLI3FD6F+Ad7+jgMb/+rxH4zSMH66+dPNXYv2P6dREjlOAfx//Fj4xbOU68IoHIfg05Dzez4XmcAyGP65Gt4I7jjRdjufDhst+Fb4Uw1WXy6uDCYOe0Lnhe3IfQB8Gu8Tnu7DKf7K3hbF3i6MD2H+0/F/iyGwizRJkigl0dMeHGcbEfEilVvZhmD8iOPPo3dI/wz8n0mDr4YLUmFJ+NBgWVwmEiXZA4Dvt1u+D0Us4eNiK/8q2irJ7I2Hi7l/Bv754SdRZvH0T+q3N8Z0KrJSUrgPY1J8fc/KPYvHQq1YFOmWmOHYNjYXTm8Wl26AnUEfisThUTQ1JOFKv0QxL0JWCMUDx44sj7NxvYEYbCiLPTgP/L2YHtjNw2Xmf4b6",
        "hVH27AgSLo0rEfGtnRKTY/Df25DkbaIxYZ7rVwGbYAvM6vNilGzpz7fQPZ2L2Li5iAHstWe9K7e8IB7fx6EUJ5sRiVm58jaBUnlnwFaPj4+e5/PdbtX3PB4ouSdz+Q06izNjcQED2BnPGkJ9CFcvbSK2IO5PJqHvPrq7oErsbRow7j3ScmnRRjQ4JGJMGErx6OU0Iwk8k894XrwLvqBPwuIRqVkYg3gm8VzXI4YXQeVJdLfeAOB9JrcK+7MKnuhOAWFlVy9cx4XUS6sG2bpjp0G1Wq18f+DWcGC467mPL5e3C5VcqlU1zspyKtIiiykzWQyH76Aeil+qD9L53mTQsEe3gZbEPp5bLvBZlaa8ClZeNYG0Zgl09yDIVYqp8feXq94DK5Mt1NjppdstSfwI4rZfuO7LP/f8jbXZ7fD9HhdjMQvBv7AU6VY3efgqQr4Bj2+6KlNuRrbyq+zRPUusW/Oj3Qf+yKMl/8jXJpMYEchme3KHtsN+Om+G7FVCY5Sk9Ry/gAHRxnv84jrCH9nhPva9ik3IRe0T8sK2zYyL4J+R0EDhnL9TDjRhg8fL4U8k4q3AeCdKyFOb+/C3S2T//HAjiGxeqvDRmPc3wLu7VI/SPUXhLbj4u8tUz0idbWUFAX5qsGeV9+i+D75WCP/RC0CBrifKiMNLmI8iYhqKsvLhXUPGNv7XaP/C8iyFLNG34uZvvgr/t4h1WTxZkfbC03ie+83g5AeUG3Y4396HYvhl6lUuhxiu+e5bvuVd+O7KUmnpvsCK2HnDP1K/WCyMmKT9+Pj96GR8wVJaDyVB/Qj579Pb8JRHTtk46n8Acu0HvZ0mg19KPryK2NU59rM6zJRplObhB5GuPsVbsQg2lwaW7jhWdVb8rLW3pIp898Pg/UfXdwc7VhRBfxWkSVgwcffw39+AR/mSTFbfSW73dyuosEvRedV34YEjnoczdvdK/RrqWcQC7zvhuz7PrTTFSzCBhz2e5zkPX6u/hP/9w5WpM999H5VHF6ugXct3u3av9VVc9Db8GhLoa/y1+jWqVww23iXIJ1HebfIttYOd5nfd3kbzfLmtXZ73PXdd5bmhCsYX8NQ3YP4lzma1cU/5AObuGqLhqrsxwtN2noRf5blP6pDz2eLh1Pwbuzcs7wKd9zYdHrkq6UDO7dbs9zTpsOu/7/u1+H0tIHj/mseUfC7uXjH/",
        "5jLJ4/Nfcd9nmzbf8TX3ZLPgBiKHH4TYluvnvCzvULSJn15QfwHxhIWPPzEu2otX8UiGCbmXzc6rfR7ilY/d+kHge0HIXUk9fJ8hcnbM/Fid3Pr+1wP7o1t1jVNJwrPu+abeOxBlxCKPt6GccxdwzrV+FVYKnldj1huNjhagqDcC72thjj7Vs6ou76UkENftwG826O3kVrzqOiCReBqhBVEYoDoA8zlno5yNTKPD/OeHO2iPe9bduifwfteyIIk+/VSgO+nOazSxT+QDfZTDh5K/44yPGCMfCPgoGJksxJ813Geqrjlv8zCqE01bdXmvfodfEVatdlteZbkez0fXnLgA3xfwIEhRo0l4xvND4jCO8PPcMn+hovwZ+F0Hj/xH1zW5O6LZ21TUapKaSwm251mrDdDVD3rcDPrYDRcWNp+bjAfh3gmP7o8pxTsveNfaeR3P6m6qjld1N1L0gcypAi2Qa7PhActHoeXRD7puEKES9+D2GKLAtXmt9TlzTM5+buFR1rA3/C0p17GukmrdlnouKYL7OEALAPBga7PyfNRjOW0EqhFwFpDXz9lmXZn41fNYEuVd+AXbvQHfVTUArjS3rTRr0T/6oWx26CbLteAace16NMpJxXmUa6t+wHPas2eFLGDQQLghq+jCK96/DCzKja60ozOiynHTmgc2IxXBq3LVbLFD5MarVZ+xkSasTRBoWg57Cnhk7VxK/AQz2Vj63lJ0mP8LeO+eWtgxZgYn8Ltd5xs96eA8i0t42xnR93qBOdIsuCF34K8q7hM81+j7VsK8ZvLjPPa5J46qJ33Oa5uXHuVE8wDY+S4vUJrXU/BIqHeeF0DrNp6UmfTCgM9V4PECdh1WHjoTg9Dk4q61e4j+jMvxdyrAdBU/6MYbT+qh0jy1ij7QoVx+s0+o5obnK3AfcTEQOeQfwTpg/m3fk6GyWZ0pLIgC8mBdzde6OuJrAwr2RQNOXXagk7eBVpJRUBsGJp9DFisemJD9DD2iPA/C2T80zR4G0fvnlD7ov/CxiJsDt5tLSqAjPHoIeagqYhKM6y+dAT6ip2kww5zlUHxgs7Dy/W7IuTqbYvqBLxFOXK57lJFUfLiSwDnC66L+KAQeKDsKXN+FB6QsV+RaiH4LD0A894oOvHEO3iX4k/AKeq2OikozcL1N5HTIR+gDrGQURGc7S8jA0pBDF3lQIdFl",
        "/qAKco3vj7JfsM2ZTEPC76wT+GrjNcl0bQZwJ2kHHtZX88sLLGK+PZC1MpqQSHd4aCLuen0rj9gx4i0mUlvcU/WT8JuN2/UHpwFnIxW2tbsaP61DzQ5Z7hq9V/rOgcbJhACfkzJ5XMtnd03Eu1OK/7JVRvDWiTN+AU98fnTZ9gTediSLKAH0H3196cu4xa+pS8LDmXktPWU34g0FPmflv4RfBeBgBRse+Ofgayt0qQ91ih/tZOwFvf7A81WaLXuTVT5DXAAbBiE/ej2yu25ka+GRIfbdNbT3JL63S1LvM9226yZ3i0+kutam7v0hIocyAbxGi/Q6DzwXha8wjvBwrHBM/trzT6wM8Ctv6TheV9e7wqFNhqTvW8S3xG43kJMyVUGbfCLFWpETQbzNr/Ndn0V50CR7BP9ISjYAkP8Cng/woeta/VSMaXpYyq+v0PzmYRHKldr1BrDtx1XtsiClPECGCicCr5Rfc40yg4q18BSGdkjQnCOfFXUdeJnEnsCvKON3+5Et4jCiZYaCJXXwJaVpPLSL/IoBvgLt8Ipmb4QQyCcNvMyxueajA7HsVKgK3pXwdfxrmC+NVHpEt4qQvum2kryT6I37sSyvjk/QGJ4L5F5aVORRHl2zCD5g1cLLIIy9wkrtl/A7d0m269bwG+8Ir6L4LtKPSneUPrrIQaB4hbLXI08bhDkq3ArJ1wZucfVvT6gHPJjvnKjWiuA9Z9mv2/lHw3ObVKtNNl4tJ50pl0me2wuuI2QdfsA3q1yWRKvG7UnqZWnahQeBgIewfYqaNTzvZt0KPkjfgEfyGXiNq4a/RfJVQZgBznyCFX66SfQl9YDvKxtrE1lv02+qabeTW7bRv295TZZ9Hn4r6zbUOYCHx0AN6RL8CvhuB/6fJDyQ1kcTpx8D6ZXCO8J3hFMp6pM34fVAelLkpx5tgZQHNYBMvzYeZVvPreFJRR4snc5ZCf2IivdNjDuprr2d9QL+1T6gu7QkvMxooKjYkq+NUGuMF127J92Di276JXV095lKtuqA5HdyrzrNVvDqSD/pul4qfCT8mm/Waz6WsRqqj1OwDSrNanzi9egY0GubR6ppAWPQqm6q6dW1+0t4x7nf95x70dOxWutzLAVf7dbrHZO5PIIPnMFAGyHp7MJ3mjau79dg1so7jXHdzor6K5fgnQTnvI6exocMS5i173UiRBGC",
        "r9brjSa7TICvZKOrN2vSHfYz66vEtd9U7X6TznirwO/CW8eY41ktfDrXHX2e3R7kur09CN7C45+Kr3WUPJps7uT0UyD/ug05iPcqbe97x56FdCwQ/kknqRvyZOLnEvPvcVQWHQAeAzzOGItvb+VpFOCxdMtf69pEI6J8pPn0U1U+ag1voY6LvKpJ0zY7ZW4kfFUv1KmIu9p4Xc2EeeC8GKSzW8K+lWva6xWHWwFf3MAPdB3EaztZ80hT7qPLULs9tjCUgJsQ1daVLoS/sk4yIKvdjOtLeFCP6uL2kB0iO7odj4FfbvU0u0UPP+/rhG+tlzojfAVfF1xNd6nN84/KV3Nc+qrTwibw27SwhdfD7DZkmK1YTsaTCTaAuY6euI0IHsuz9OUAvNeYLLnqeu/Q45kcDJFVjn9Cfq3vQPBfVZVejY58Gf2LNZyuzm9ZkoUSntatwMFdkh30aLDUAV0tl1xT3Hc5kk4Jf2uOUOf9XtZ4pX/SMD16Nyp02jCjvCaRrFZAVoWQ44RZkhzGul1NJhMNW7jlzhZ7mkfrJVYf8LA7jHkgy6vySLbbUG71+OwG5DPV3HA7sBRtWiUM/OMxIYmjQVfwVGXgqBTwgGaH8ebTr+NbTDZttxinIXSd9/VlIESUMkFVG6e44Zd/ov6Pcazv3Q75ta+XSlgbm+Q3Ym/gtcsakFHjjLQHxwOt0z5NDgf2CfiCHF90GxL8ElMYSxFSUmIyzw8p3Ln+ZHjFRpxaq+yp01nSVsfOgWwRroAI4MeW5H7z1XrTh1rL8QqbqP/1kzW5vZ18+vRpMpHnV7eFTvDR0ukLdRgfVsjwKW4g3i0Emo04VEdvR9Y5DdkyNKFrr5LLDbXpjhSvd1w6UrLnHZl1Xx10b2OJq+B/nRDW6BA54P2AhvtozI3r6H55rAev71oweoNJ10e+32jOCLygZr8lVRx2N4Dpd+B9a63Q13rF9fVgYEl4e0K42kHCaxI+OVSAd/rcWeL43uYmHCFDo4sjgSOpD0WPuM8e/vrhSmviGrGbvLtMbCBt1OJeIENHI3EFvl4vOV+udT2oGwuEa03YjuDl6Ac/DAi+GmDKC7+b9xALQ9/KIXyfRj0X1Oq9Ul1N1kZS0jaZ61QSjX672ih4YHqK5RK+vyOztmSN5+wJ/tNgMFgPlkFIst+j6bN0ltbS2acOsvtej+D5dU/zKlD9",
        "y4MRKng6TEA/aOXW509HuyLDXq1Jx5ul+7sl/Y/8iUXwlco3thML8BDGeumUXOYdpPLOoML0op6EPYK3Q596LYMA0fZ/gOYRTpZURxszEs05gBZIYhXNaz+Aeu/0I75F2KTTOrwpzFqluo6lffrkrrHPgcXU1M0c3+PwPo1hSOJ7to4pmAC6x67qoVfOZFMVX65Iy+vxp50E3uxkuEa8XAcN+UTuaikNarm0BkqzVaLH4FQHBK9KbuQgUvS6Q1Ep4r2e7vRCD36TB3WwNfKeuGtPM1aqYEc41KoamIgeIGLxzVKv13LAFTgI5/pS3+7rpqZesA1kP+Cq3+CkUHnagxxsNSV8gCi14z3BFuroEH7/Z3WW81+ZT80EBd/XNjoUbRAoDYeKBTJ6HImW8AOyrGVQp7jQbgs7a1I9J4LiO5UUjZOahJ4wqq4o0aJQSxIfsT/WJ1n/vGvSasl/Syfd3ujEb6uvc6vh+NJOq/qrZWSDvVHivKzwJDP+i70ER9T8oIkkFOIh8qB7KtI/P/xMQb8+x/uZyG+7FwhJ+hKEV0T0GjoWDJbtCuqdOHsikL8qNEhGmLcCz0eq75TIDYXjvnRsXJ2k0kxkL7xqDlEnnZIcbmccDoBfcRUznb7VUA9A7kg2OIOBc6a6kCpi653SQ35XJOQpLWIunSP9GfBw+6aCl5LwVJ6hMh3M5HEwHJ5VAVot+XA19peWRD+W3Gr1SoR4GsxwKzZq5rf+fQu/UMdJR/KD0J6TkCF1rGo7IDtq5HoxvKNjsnebpOFY0yZy/soNZu0pnsHNf8eOw+d9agXUztef6GgR6EubkzrrA2fb7Z1ethwMrY4xZTkeU6o5kce7A/aZ87qpaIShwY6j9zgOaNo3jwNynXxfYznOC8xLdoAkdKy1i2mU57gctoY0D/DPD//A2A07DouVVH7WDT5w/wjpvO5dJM7X0UUHXZN1Dj7WgMY15C8Wx7GhZzADgadJd7kg9W11+MVHJ1+Fx5jWODhC/xrQKRaaKsMHg7LcV1NLsAQ6ZdvUeZ4vek7taM99+FfREzHpEP6rpo03rk/Eq0RDkt+lXjoC7nro9ciES0TOm+gv7eq1dHoz1uU7Y2JcqZ7KL0R+9ySrWX/98BN8n2wF0HFX+GV4AtV7qTy4TF4qJldibxiAOeqbcoUxiyu6RHE346bxGl4ep6KncLCoAR2I",
        "Fy7kBUKCeVLTnFMk5+YLsTcqX8NPxsZiyBTrict/ZMf2wsNL/P5YoJXt8njrvG3RBN1rl3lqFuMalqn/s/GNPCe2JkrhMQ8qjHPwNCUreMCNknuDyds9u14XG+i8e55UjBu6mZK/uKF8LqgmN+3Q0F1nfOAlPma78AuH8N/qWJ6AA14/Bt1UavxYbUHio5b85Rnjt+Lm7Ym1Dv6QQS//F10DecO469ytWfMWHdm9kvq4ZFLfhKDfUG61KOWNgdbKFl+4HjAcyhtGMXuL+ydyb9ABngvp3ccYkNFEGYv/YzBNelh82uLiyxH1xYa/HMLzzl1pHidwSi1Ua89OQyXqCfIvuq1zg7nwhSHGDc+fLr0c8STt4xeMbpbpeQcHu+vd6008cBThMwkuTPT449kf6TP+E/DrJs7T4v23km7YQcx79hm3Zre+Tk7SQ8p5kqKHcJiWYYQjM4PGbiXw4jsuRS2GRnYQIa4b2Ge8qywnEjocjUajUX+UFlHBeo6Tp9FvR1X+dngS192V8fkQY/QBtcL26OXJ5SYp4DLG+0lS9fsjjhsBSO/tqEqq41zi91Bf6yG2YLDP1DJlLCzMaD6PcEkHl1XCEF0SEK7l/X5fhLKyS4JRv2oa5t99I+35qZkivhve/AXjvIwdMAmQ7qMUIyr9GR8BmeO/ArPtSdHrRXw0Ktji4y7ELZ6fTjyTwRPwOAzAb0Q8XI4D5/WkTJ19xIt5maNtc/PNl6Le2gM2gUVf/Ruuo1kU4U4eQwI9E3tc1eGYxB/hThqyBBEK4+H5R1yEra9EprgPCEZHsyg8HMzosE2KkHoYKf2Lfc0uvqr7DfBIV7ZUvvFCsOkcHfzMDIuUHL4t4ZMsYsYPg18M/yUr9IJuPsZxeY/raFmBKXR7PqXkmL5io/CNefiPgGdiatosNhH3S8EyUYY9tFH3cYzzZD3SaX4sy64u071vgWeHmGXFHNIOzXuBdgZUoeBpXCBHuEc8ig7Zpfcxv0H2v3Eu2KHnwLmX905YoIMxt+n6XIH7iHRTkIsiuZD774XHp05NdMwPexg/xw4KMd/fSyc8DZP9PLmPIspDL1S+91NvZNlhnxZpSmdWcDuoYXtRyvf6XCQmXEGKqzW4ynkZ+e+ERy1ClwOzSMZZ6BzSDHM+11OeRHvBcRMYl4EKHuMC5803XYb86vV/eflzq7qJZprOozoM",
        "bunWIs7Q6NomXQ/+0w+Ax01NMRNZ6NRXL82w01oyDwK3ANXN1Sy7ucTxvlf2VAkSvMrvslLMjnU4z0Q2jZu7uYsfAS870JnQ1YUnDGKUbWNPT0VnTa9+APNr+rOcav+kn/ZT3uR9yajCreAs/tHwzwuRzSi9QbwX4WiE9pGeIOkYhWPJdbky9sMiHkwf+odx2xDEllEKZKw0HNdSV/A/RvayCwblzmZxER5wV3w2K4sAQ0tiJjrwIv7pklvY3wCPyV4JEUfRQaRZzzxwirqNztVfZbKw/UGqBxMTMS9iMcWV35hHHZWPG/JjdBOePt7w7uBcJHyxj0U8w6G9SMoj+OEwbb7+Ov43MN+IGxGnWRyVUYEI1NK+xzMMRzkwaiV9rNe7yWTQEWIcpcgrSm7ekhTkGhcYn5t38KfDD454N4SMf+dChGD+AUoXFw31Y0p94yxrFHEaT68WH5puGKwUcYkqOhtHPM7CEqp3lH1aUk9jOs2UAk7jMrx6+A8fBU/3w+Hxs6LgZZxyIQ5mmaYHYoNcLD2Ydpm1BlAKc/5F58veHe5jeuoiTON9eoi24HU2hfWXM+UJikOBPF8ZPnIOVALtJZTvh4fkZzOKt2aWgmh6AWWLIjvCTZtQ8R5ywbFNY/mlmUVfTrrYO01ewiTTDNl0/cwGhbs45GMifh8XyLsbeNoo/zB4OnIQfIJB8/sDVGvv2MdTuwOPgMlZ3CvtbXYM+iy7Wiw+6rUhIxRkYgxpTZE4Den0PsS0TKARUEK77LEjPJtefZTdw9fHPRLylO1Nvb7bXfdZnBSeL+bhgeuMt6yngfyv5NvsXbwv9iyN4/vUdDrd/Jr9SPUPzOGh0/p/Md7zg/Fxbud3kU0kJlvmvDhMcGz4AcRABzXOUfPGeJSq/PnDDO9K6JFIRKmzVvKt+O3ygBLXQWOthY95Ag/xcW4HHtcW4T3MKeyKvt5BWerOfYkzpAY92oIl0e1HMR+N6c89WxRcOGx/ii/5D30s0205O6IfQvPLus/emeWJ/T7eYyx+mir2d6bz6YWNsNH7iUgTcYh4NvzQeG/cpqnYR/At+1rnjwxw0syuI/+kSGAiUcLERxleXeGA7KjkwtyW6jGeY4mHXg/0blY/v4QsOElnwlh84BtrD0zQsErB7vEwB1op+6SlfstLuPukfvwJz+REKHavv9ZlYO9M8xL5DE8o",
        "EHLTJJX3EkxcDijKaZnqOi8Vul0cqMXIPhQe5wvy4mWI9il6alEoG+rp3sQGMLGyncosMBZ7cB5tx5xdfyD808NPcaoCTFgkeOKLiWKbirl8lwhdPplwzeJxmKQCoYfPgP5x8HhYUMZYic9Lmg9m8aFMYGspQ86DEDyh167uk+JA30jg19fiK3Uuuzzg/BapdzywB70KUzyotI2mYj4v6JE1NHfQY8KgRBEf5nSOKuG12fDLhSa73OOEKr+QprYtDtN4jjnVCEk3AiE11vcRnj1D5r9NclMo4tnX+vrs8sLuGGbQ1MmMu7+UGT0mtEWOQ/PR0+alsVTg7KOGv/qgGo+e1rM74UU+4jW8+szut+gubJMtvS0HIcAQ/4DSdjjTpOi/wvsL4SnBrt+vUfNpNIWgdjVFRh/tOS6W5yaIL373LGtwQ1zC+8vgoXefI6dNLIEuL7I+P/9C50wGw3tweHtvBBdog145lnInlNV/RIX7JN9AqhNbOFajbZwQdZ/b4Au5s8Wzmof7z7NrNvvqedaFsjeY+ninRh8ez6LvsqSd3XKae37yKY0L2srswi622OpbuQG6ytehCcNuxJjGIIwOw2az4Yd0N9BJzaiOlpNM8WnL5vftk2wEX/xVC4jHg4yP6e38b/kGEwsPt/ueuHklF94SvxX/9+Hj31QdUhs7MxFqDtmLdhXJOGndwd54ePj4F2X/G5iPThJLo9h48z06wi+vLn/Q812vilLdlsWHV61K9RhgTTy/XbznOdeL4WUrbzqdlq9PKBa/HUVfvJv4C6kHvvGZGa88eO2PGsUbvlPxLnY7v5fzZef8UdQSH71b8S6PeM8PZx5ohEOob0Grd9Tezft35Hp//vM54ou60rGdubH40S9Jv6r5EG3p3JT8bXz3bsl/HzxyXxGZ8UFGvPA/vp/13wX/j0g2Mkq7Dzi3LKbvtvnvhCdvEIcYnBDCnMY330L898CD95RpoXOaqQdc/1/DX7UttG9j/XfCD6d1+/bz8Bu0/jvh6QlQtMyzqTC+Ff27DO+BHlo2rm6G3/7z/woyFNuabTf9vwAAAABJRU5ErkJggg==",
    }),
    subaru = table.concat({
        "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",
    }),
    ram = table.concat({
        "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",
    }),
    emilia = table.concat({
        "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",
    }),
    eren = table.concat({
        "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",
    }),
    mikasa = table.concat({
        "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",
    }),
    mikasascarf = table.concat({
        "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",
    }),
    tanjiro = table.concat({
        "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",
    }),
    nezuko = table.concat({
        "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",
    }),
    rimuru = table.concat({
        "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",
        "9PT/AU7Nj7dDaLZBAAAAAElFTkSuQmCC",
    }),
    shuna = table.concat({
        "iVBORw0KGgoAAAANSUhEUgAAALYAAADACAMAAACeVWnqAAABIFBMVEWomJxjGybPy9zjVV7lo6UdERPbKllpXl+SY2jxtrkbGxv0tLclJSXj0NFgX2CPMzLvubr/fn72w7foq8SlpKSXe4KqRDrnSzuhLUu9wt9SPEL/AADtu8Y5ODeztczoaJCvdXXphXpOTU5RQT7hxLmfgn3xusFXKSl////8yM06O0U9Q0cA//92d4Sxf7Gn9/f/dLn//398g4f/AP//f/8dS0tqH2q0tP+/778+Qz49QD9BNz5INzdHR0l/gH9/v7+be3+Udnm7wb/oPTD/fwD//wD1xs4AAAADAgL9/fz9rrH8tbT91Nn87OTwVkbu1OUvJygYFRX86Nz+/v5SR0gnGRnKp61GNzjrvMR0ZmmriIxrVleOdHfVs7k4NDX/qqrd8da3AAAAYHRSTlP+/v7+6+j//v5hoKBhEh7+HgL//w7+/v7///4BJjH//wX/VP8f/04SAlz//wH/CQQDAv8BAhMDAwY1/0q3iP8EQLL//wIB/gD+//79/v7+//79/gL+/v7+/v7+/v7+/gM4aozTAAAifUlEQVR42s1dB2OjSLIGCQbJsoJteeyxJ4e93cv57uWMWqKxQAih7P//L15VB+iGRmFmd9/ru/U4IPFRXbmqS9boR1zd3i8uLy9cbV1cwrrAr73eb4c/1p2sH+l9kl8ANpfwFbtRls29OawM1j6KxR/gKeABet3/F7CT3qVEHD94W2ux9H2qLt8Pdov1drOX8C8ue8n/LeyhhBxnK2vhc5Smxf6wsFoZx+5evEn+r2Anby44+bLWAoH5RxeAX1rbh/gbkVvfRGhG53i+Xp6CWMW+tDYpQ37Z+5lh9zihz8YskfvWhtH84s3PCJuDjlq70zBTM81v95zkPxNsAXrtn0ZnulvXPY0155rlZ4A9vDwLtE/XMclqmWWxYcB7PzVsJojp7amgATXismovpwtO8eFPCTth/LHypycLnwWYLbKaHrpkfyaLnwu7h6TeL6an64xdTLxxg2T0oMTenkfwM2Ezrm6dpeoiQD0OSXpMapFT3N5PAZsxSHQOqX06J/sxrJgsT2AmQi5/fNhM7c39c4wL3ZIoRNgRuTmuJpHDLwz2/rJiS60z2Xp7nhVfENJA1OM9WZxwvWdShWyPh18Lu4d7uJ76ZzK2",
        "NT4D9pQxSs9g2i6/EjaiThfneR/A2KvxObABd1zCfcldzK+C/Rf26ujmPNTTLRfHM2ADg0cq7iGSOra+ltpD4OtoeaaXtyBx41zYvn+j4GYGeR82vhb2BaI+1z/NGfss2L6/F7gZqfE9vpbawCLpubSebtDOyBWR5TnPi7g5qXG/EHby5mzYKI5nSiM6UPMC9QnmpsQnLudq9uIVIQA6ORf2xSEHrs4VIXFYoA5JdM4j73iY7DUkhxHnh38bPZ8HG1hke6a+9umDwtjjY65UaS2nC1RcVv7MJA4Cpz16fjwDNrDI5lzUoPsUxkbu3JwBm95A6LAKixeTLJgEQbugt3WK/xT5/tm6b6+iHntneQW3QhTzF5NWMOG4H0+FDSyyOBt2RBoa7PnpwkEXmRTFXJyJA7ABeEfS+yjsxCWtc8WRrjTGBu6MyO7El/qgNrxQZzDkEbaA3skx2I8JJ3Z6Nq0tnbHH45tT+YxaKZnrGwU7RVrLCSe35O862Mkz/DkZ/PU9ORgF1rBIHOp3tsicnqT45iX+YEqIxACa0ztwuleP9bDxkZIu5+zduVqkVWLsMFydwtrU36r6QxFID/VIzibPtbCvRp/bHSfodNou8c4jdgCGpkSw6TQ6QaqpFWn6o1DaKJACNZI7ScywganbToALn/88Yu9WYTYv3Xh6AmvTpYE/hGGfS8wFuQ2w4Wk6AV+T9CwzgQrbWscl1H54e1QZ0VsTf3DOFtpPwu7UwL4adZYB46Zge64LRdertMwijaM8Ml1muf8xrqiRjYoauQSUYBX2cPRdzv/RWa6ESWMjaovsD6Nex3szaNTZZK3BngQDIKxlIrZE7cBrzoRdZuzptBF6B/XIdJFFlhn0uIGeYFYIZM7cFdjJ6HVO7E/EPVdlp690aYTVIHGdr20tp/4mrQMdTudknpbIHZhhD0btgOMOJjFZ0XNdqEYJdQOUdt270NXO2hslkW0UbFNKW4VpP0RthC0s6fZsJwoSYqFOasAd1+pQepvVSCJTQJiqpcu4rEqOwc7OFUifekQB3QDQPhC71mDR29U4rOGPxvQmBm93OQXFvVkehT1E2FIgt+fCziKN0rAgOLupzxCuQn8ahhXM+MiNiD8vBGhpoEhl8PmgSAatGh6h23rFkHoFofl6OBDQTW/n4loJPQzlAzf2wv2icxYl5NY9MOvtPwsFiDxi",
        "tt/z+iAQTN1UWQ3gz+iQcYrEdcUr5Nc9eSgSyIpQgpU0+iRDILfgEaPLOvVqyQd3sDTU4I0ckmpqxVPTajBaq2kThUfaIH5Gn4RxN/KIkRkW9eQDbXWjA9gf9EbgMRtG1JAoKVCjUG4LHnkNBtHoAf4eXamlZ7YS0029JwtsqMEAxTs/oi8tA+pw56oeHCbJcy7hPGL2t69G3znB3hyRLNMDu55G2u1XRxxWM2zU17oKK7gEBDLpHQgTum1i3N9pK6IHJHIeKqhvSbo7ZlStCoMgT+jcCf4ZyzgUwU1dUNbDaMzI2nFreoB4qzDnEkS9OJpxs8ISqW/2ZL+bVopR3OKA1/rn5GAIDLCXxoTk4lB9yQobBdHS3XEXRoMNr7KwVFvZxZhEQe5rH4RtzkWBGaSHah5v8/t7UHw4alUdSIkooJHUkWmPMx68gxYZHk7vQFbHJJG7gz5hKhRJA+8/P8EZ0GCHjZWJ1NzVAe81cAZ5ErAO9tBobIANFgcTf8VWn+TOKLDD6W1M5uZSLTYbrP3O6+OpyzfGwIZGJc6xFloYy0CEbx/MW216UA+FAdhjCumotPZFO8iV/KAm5q0DCUt6lEc0rwpY2wL+QAVGTixwM9gMdEz2+/30APtdjH6RjE6BvTOlBXSCTDfqzynZMQCb1qnhBcIW7GFNbw/USfalorZVW/dIjaqi/AuFhRfEbUBmyXOunVOLkGuI829WkbuCKtwh3Qo3do/BTnrwP7P+K4c7NCrqDCCucWRvg+sgWJ+YzQakHkS5FuupAaNSmybAiLJ3CHYyeBbU3pv2tGzv00JLAkU+OQgaNNWJeQpAOm/ldfyFLjgLZSOBJKS+wPf4/CfsC+52B0DtqtoG1nbKmkW5KiXr60nAYZ8WzYGz4fhkT6W8a4m75VzXgLWwkc6vIdOK93YNyb9pVhYagD0ttoI4InXonJiogA1aX2e57OssSOcLzSupgZ1cjX7dljnLICUerXZNRBU9/kCLfcyCHPaJCc+MONctadeWuhYAcZ8q7FkDGzges8PMp2Wp1jLB8IkrjBPlLgpQDgNVnqglD/TEypRzHYCZsZbYPapXiulKIX4dtcHD7hRhPQaSZenDymzFA48KAsU5jwTBiaWagMTONmPtvdFmDcIR6I6Efww2lA8gO6xkY0mF2hGJKgqC5rBhLyL21CzFHMcnWht1RXr6",
        "CsRwdwR2b9TVE1ZV2HuSeVV7kKaFZt0w5XeN67R+BnzU1ma7hVRjq7XJoB99UXLG6UHeTq6GHT09WCkjQDgHFeWKvY9ThU0DZ72F+282X7KTzCSwAT4qNHZtQ2DtaelVu0KNolxVzc0z1A8meu67BBtQW5A9MHhmy7yhYRPJ7U6jk8wk3XApdkSOINOZUPHbgGGqxv2ZJ3S0pcOOmBsbxYaOwwWvzc3lWY9ss11DrvakyvEenX9YGbmlDHakB9SbQ7CTRGdsATvX2/SGo/bjiNbAxn6yNNu0vghl8uWk8ulSGqgvDC/0cuibVJgfYKeLctPRMxRrJkEFdlZkvIiL/vOykjfGTACDvZ6DHpHVNSbR0UkSmYIPc83IDXgpdLtkNbA3VdjJqFMhdlDAhtaOjeC1CmxgDUu0j2yvHYmaSfTupEbSlpdlDnI3vnXk6kJZbBlsRBk2GJqgDDvIqQ2kzsTO7aokjOS2xmQiqQ36L7hWq0y03iNhhgZrvIzccbbW1K5yv6jUmmYBj7SrxHakIQcNsQulZKfV/AWDB9u9kc4faEAPVXAhk+s6csNF3JUIrpHcS6itk1hl/UhR21XYHSNsLsYodS3eGl+l9kI07wPdpGFfSw2Y5e1H82mdjXRxZyaO46wdUH5L0NMbZZeK+6Hf2qswiRm2IBdKZLrCU1dVakOdlKmYXe78OQiCe5DSv6hr7AC7+mm9+RSlUtmDhG42SilgkcsSiL6u/0ZWMjKoPzW5TZd4VCOzduDqLMsx1YZVhTaE+Y7StOO/krlpfYC2J/oS5+R2SuhDcwf3ogL7dUUiJ4hUkSl+OCYqVwZAFbTQAHNiA1o07sDYUZpG0lzRrBwRmf2oYkmhoEU3G8jQZfKL5Di1My3fAEK+2s7BQyulGyAOBNEHzl5cT9atT652+1SCM1Mbw0PjkjaNtqRPIkOyZx22Qf/FmvhBEAlSCaXkbSlLQpx0A62G2TaLq/dnwrqqbdiMamDLLaV5NxsIaup02l0FtwVNLxVqoz5QrTPkWblgbMqwA/shzGpuzwQqqoHND1AUXO1GuNxY4ZKinQOSLz5vuzyoSZC1VV9oybQB7NW+LFSLLLPIAbI5deebgJb8zCSsbWi5VoOtt289SbCd5FN8Qke0LyaHzE0QCaNdlFio5qbmKYaUxHEt7AeWlinBXkqB/KVFbL6glOr+pvGK",
        "A7eEF0vzLhRIE2d5O91VQe1ByZGCEFa1VsgMeR+5BtutwQsxbbpvYCYTfFENNn1Yy9KutULYru26t1Bk+pWA/aohbgIiKyP6OK/cBN3HpNaVQq2tOZ4iPUzLLRZpgdTdeyvccaSee4ttN41XEPrErtYDg2USKojd4BfbXvgAL4k4rQG2aIfFlmT5mlSppf62cFxLXBJA8v6WamEGe25a8keX4jDy/DfW21e4vWLTXSi8g5WGX2zIZqMZAJk1j8jbt4TDvl/c2303zmGLwuIy3/AImy4FtaGd7lHAfqyECalmWCRrcy7RJJWQX/7GepWTSYDe2faDTf6ID0KcjRJpSdcLFP6qeEr2IvK28QpX4y3hMcO64PGinwT7BHoyKBuOBqrqRvWX6cHArgjPNdjxWwSMdwPYvxQ4WrjrNrSavW1YdqDAZp4q/ARl3X1Dh20ToUrwUWNxrUP5N15RcIf+rl5NCAx30popaJbL542erI9dgZnvrqvh8OBvjUCBDbGE7bGfUmxNKlH7Ou8N3eM9dvIg2EJt3tFh82gyKCIb3fmI86gGynaqP5dKjmS4Yx32HH8ZgHgL2CAZnGXA2rZA53lx63a9brXw4r6d9+HtI0zDwg7P2c6CT6P0AWpMgumdgSMCKua0atHXUoGKUUOxDXuiwJYilsNGELSAfQMtzpCntMIW6LPZOO82atz3XzTvc9jkAdLzUwgRLEQBLB4FWsvllZ5MG8itQB65pTXZIaBCkYnNYb969fZtBTbr8p8VlYUM9Bg8xA7cxuBa7TFa3zcL2A0oU8NmbKGgx0TTlTpbK7nnqctkNOiI+NXVOzJAlBea0rMUEWPyz6CHr6LtrkFpY9HisF0OW+S6QXlAUsRvEUxpU60l3dZht3ygTByhBKAn76ltUs7fuP4rEsVXIlFcdqMURSKcyEixnm/DsNpatrbvXzQ57PCaw2axXXA9A83v0Nl4hgAb0BdFHXhIgJ0fd8ECDtmCVUJ7A+FTzOIPZroB9evCuCuNxN22M4HN1L2IUnkMFVLhERu7+Kx+sylgj68ncPpliVnmTRDMqLP2Z7NwNmMqowWX3cPGvGg2bQX2NMZbLEFyFzHp/ZD3gGLx+spcBBl+14lLISON0rKjLNQjq89VW/jWtgKbBhFLgUATdkDHM4q9Z4CbAQQqA2B2tQqbRiyrD7scYwg5kBUOKF4n",
        "xpJT8szqqKXyR6rn0CAUltuxUGGH++3kZoKbjrveFAdv6PUngjvEUANDAa1DzligtxE26hGE3ZCwb6fcBcJ8LATsgHTQ7nQwSshpXSnwYUGynOStFCMtWdheaic+YtJ8AYvDvucKMJxdQ1EADR3SGggtYIcofAw2X6nsVb8mrWmLy9LOYumRngT7fKB43SPlbMiyUj8C5kh3lG+EAntPGII+Y9Z7dpwW4F1P4ijeclojf4QSNpxFhKvfvXPe4d78Yw67uNtUZHWSwfurq+eDVWDgkVJX0a5aM8Ok44KndUL1FAFj1hd9/IdrNJC9WdACYbyejXPEEjbK5LsbWE7zRb5tlCjZoF3tuXeresZwUU69V6t1bC7DdImtA2pnu83I9+5dzqzAEmNMm1CFzqHKJQ7Cvnl3L1gbeF9lyZNhA4/sK/kMQ0mXLqACiK6cwtxh7AJqh5Gv6ca8YxWofA2KuoJ6xrkKLl7C9a44OAdPqSbRMT9yEuzLatuNETbkqh7Iw3KqnWdCLnFuHAD+roWsnbNDaFpse26c6Xjsi01jj6Pl/qNSfrgOdpVHamDz/AwM8LDUwybuuxvnxgfyMR4JD6/x+I8QtzDuYm8y4++hVmLd06gNjV1RtaxUU4nGE2DbKA017r65gX+XjHxheBS3FXs+fLXgWkpn1fOg7mnU7hkau3b1BXSKmaUtJ5PA7THyuVaVm6sL9YxFUZPDtClB7ZW2tyfCNrVa7urLR5DBsDw4XVD4U9Yczzo26Pg4aGZ7APiMDygD3Qe4Z6nGpNHJsKs1l7zhw9hay5UIpXLfKWI5CTWDLUBjpQSxb3UmTU+DbWw1ig+c84wjTmjUcRwAw3IS6hy2788Cn07g0Xf6bgfkJNjmVsu0voAOudAdp/a3wAbE/oQGftgoDXI6EXbXNbTd0EMFdLQ3ISL2KSeYwH0ebDCjPtLaVSNVbiVPhH1LDRQ90LAVERrivTnBgvNhz+TQQNCGJNZbJhcnw65mddHvpQfOOX5BZTADxEBu/ytgc9whtt+WxrZQ6zSfxAz74LnBZRyHDSZX9CBvo1qelUzQTOKGcAdaXMm8NLYFix9fDbua1taPs5AVKjyqoa7AHlsNQG190TSjvBaMTkQMjbnoPpwI2+R/HOwOgYeKVxYFuZzVowbEkC27BrUzK5Eb3ZBthO9RndqCfHMibAMbg0weOH09",
        "ZQPmyN5D6OOwhkdm41U2jlYF6hmHPKaWxwsmU3NRvneK3r4wndlTUyOGBQft5rwJZu5ZDW7lwyp4sEjWWOAVrgC1tnN2/HTOkhKmbXaHp1lJ0xEhzET5h2Z6wFNZK14wi7wvVoOqA1Vyes+UX9KdtfrEsvop9FLPzZZhGZdr1vU+ialHfn6wi5Jis9DUx4mhol0qjjLPs6zdNUWeF1BnKLeNa8vaenNZkwTW8ilEuvu6OvFpsIfEyCUWOdjXt0zhqEwxqdWaqyXHyN1/yj7NP2VRpBXVovkKyviU53GMgQjqv4vR10Y3IhF1+EQbTASQGTbol7duiN16CUlr7NDQCoBRGj3MV2ywbjGntuYYPKiC2oF11RDY0J4KtjA6PAkllTEoxpiWjOJfknh9HTi4oNzFUmZTvzJYd0Gi2vJ2b3RywsHkgaQGZ6U0gYF1VNGFy13w/yTk5dPTS8i68F7MNTzH05Mt2q5KDQdm/QoWwe2eADtJ3veA3AZlAtrCPdqvBQeE8MDNb/KT9X2G22Op3i/w091T3zBilGY15W3J2o8wKwVWYp4rJbJVl8R4ljY6Nl0Fj4BA/QI0oFAdUGC0GW57wrLmQOwmgUJYZfRarDUSl1k7edb74qvU7r4etNvdfyam/n7r6Jn3KTI4JCw9Od8t3CM/t1zoqggY7CamDCu4F3Vyk+Lwwvej0ffdHwaDQbvbNVD7T928Uz4jhvNgYMP3J8zES4u0Bx/k8hKyqSiYkYuUt8YV3Ni5VNe5AUeEIEuct4U77W4ZdjJkXefsv8zIJ9HxISOQ/efAvGImCkgiKMIWMowbiV+quEEojNLOeCRhkxlkOcHvDJMykyTF7AbEHe1odWzlsTZhtEs84z4P80Ed9hMoPkL6zX4xQDLzq90DZVcH9AibJ6FW96q8nVx9n5f4EHdsTSsNcNGpM8cgsihwA4P3CbA2EclwL1ZwYzFsYX4n4JG2qDfxMtkoMRRBnvPhDbw1o3p0cX5Cn7AoCxS4YRIWMPjLl0+yPAMsBL+T/IxqblcjkG+6QTHiaKKOTFMrZY9/U4rba3hZdjPVVcXxGVO45UIaI8hWWRZ4VCkyCii/fWit4Ecs6jRyo7omRthwLg6I3VFZxPneXATRukaDiYeMovTVQvtlSog1PdaTvRrnuIsGRRuIPRc/inmKrHENUceGHl5s4eh1qxOOjLAH",
        "ap04WAOH7y3leID74v64WEZRrv1idKhsm/X4sC/2y7ySBwecl1PeCxjnE8Qz3dR0lko3VNBOKrCZ/fyfK70jcDlGF3QukwApgTJY34hbcY2mm1gZvwVuCXpU6AsSgG/3W6Lu54M2ny8y3su5Q9BIpLxqhB2ZPa2FK4D5Hv999TxUitfiMX6tNTLCt5AFxcHYGwC+BKf4/gXHXZmcG6zZByaISD5WSmcpek+ouwEl/B/b/HjdoHnX5ByzCmOMIzF0V5yhCInd1kfudFUnxGKgv8eKpdNxtMebYKo6tD4hxaFTwn7xwoybdSKm2ZZpeoXaqERsO/7VygXcNgGSN6Qhcu64Mo+gcwRMlMWjHamn8FjuRbnxDP1fKKoOcGANzCcBondz+1kIJFsQUQUg9h5Gt4zYWL+7r5zRoiKceYBtoQq10QvcM/lLQaGmL8lcTjcEt+rpCXWVP4FDBKnSXSqjjmG1zU+18BY7S6Zvh/iKXMI4hQF3AbUDz+G8uIfxb345V5e2kHpbaITd69OsPBSQlzbIJ17BiR0ianQOya1oVJ8jN+5yc0ycxufvAgmmBM8BkludQEMtjvCJTgj4zxfiBTzyjn37DurT5dnhEfOtAdYmjLzyFC7XbvWxGcd+klOtOWxkezyHZlmQsgrzZuAbF3s4gCeCSYE50Knesdra4RXEydI0vuhAmgTsRg8Ie8K+nWBdXW/wweNKjH6QaC5N5MLxmk1sYoeSvJ0PpG3e4eVNPllMjnTjhhMbVb2lOP6IdVjITviTSWkiljXScft5isMXuCmfuAawHS5OKJjAKPOdenq5z+gH2iIal6dcusC7G6yKkdyj/XAnyZ0t+X7KxkYcCO2FkoLFkKnSHC/rWfGyguJCTBrxXy1z2E1OKa5RbHRaisZ2m+97090YJuOtGsJPyUnSfJLkdoKlgI0CzVCPhZlRe5N8ZdQR2EtrpHiHkiUU3PCnkKlgFMl3fkjfvRDrHsRsy4FDZC9gP901DUPm5t5+P4/UAdEOJ3efhZr8Kigk4EQEuChUtlmuQKX179HcDLBJykRu9ogcNmjSewG36eTAId5iwMGn7UvYH0zzE0WqR8mxOYy971wkN4cNha0WHzsbmpHknUeD/ASf9LUCw84AiXEcjjA3L/xxjhs5JcXuz1UBO6i2IUEs3Gq1vHxgO3/vDxgTY3+74G0Xbb0HpVXG",
        "yGV+lWq50y1GdD7nx5fVy0N+SJb9FsItIqC+WzZz2KA5VnFmhXPSFLCfQuPgRw+6KyuNVZB5beA4cikCYI39QllPAkU7BPyAjPPdSJ29k+CMoJzDWcI09KUSx9fgRwPYL8oLLYyFU5AjcoDY3Ey20rhmKORCGFQYipAf3RaahAGhedAFBjLRh9iAxXQkn0yC3OCgL/AZHBY8G0L6JdR9EuNHeYCsCYm8e5qYp+TBJLGWziOKwIpC8o6D7rRfv3YCxfLlcRlEZaOu7m/DM3QKNSiOLEn3HL2XH9DJtMu0Xodgmh8i8ivnA8L+IATDpyVw0BrbKngkUNiWSoNPA0FPWN8FipuhNF12Rtpo5WSAnoliKvEtOm05PDp5fo/JKvAa7PsXiv5D/xjbOVNUEVh2l7AqShCMpVvokbDZRPMXznjHFDNQS0bpz9A0B2mzPzCfNWhjnKAPQ/3d6DnvKIaOtddO6eT1svN3FoDCmZFH0bCGh+IA+L0EzcwadjW7aqMXOFtN3yiVyo8f7sCXRHvTxBGPDZR+RqHR4Io3rjKSdStHa7BdlHUDMmoP2uWDTqBoHodOPoCZdwfyD3fBgxNs8PtOdIW3ckJCqc53mv/lGHjY0/VI0LxjBufujvkrAVdtV6Ll7xFxA8Sr0ukD5kUN5AGW74IKauczG/gmx4u/EY4OXXjs8/Ri+Dg1KuMQj8GeTUARNwHHnWOcAhnr48/HE7yWu91bVHAd7cwYmMAl9mqr7fBSXbThVALAfhyo6Yh8Mi1Mj2Sj9/QiA8RniwUUL6YyX5+SB+hCox8EiCczaiR3uY2XBg5AB38qY8x4legjqeHugKFyTg/6/B/Z+FnWcl5GPZQKRpR0ahJSMcQtrhs7T3dCbz85dZNCjQqQOpCxgmOL342ek/K0ubytXA8SPst5gENm3IuG446YTJbnrnqkJisKDmsTAxdBaIgQ6bhuFUNH9ceBQ+44UXHw/Pxeg87v/ofR34skD2ftfB7gFYsnuYWadNpq665M1ZtrIDFmrV3CTDtgdvxx/bLMzd6gZOJ/L9cGtFmQozyFjeEYx2YVT/a63W6zfuPHpNr4airoALHtJxaDt5A7ZuPDC8Zrh371ohkhf+liq3OnM+iORpWyb/JnVHWAjJmiknG/ei+xXj2bhuwZO2Ei7kE1wf/7UA8aRa8JLL/yxhR7dx1R4KZ+QPmn",
        "nBSJd+SBCsHZICP+naFb/mo4+P37316ZR3q1jFVWWwQpdlAL+hqBMnyNPQM7YbB91jQ94UxfTLxH9fZYrfz+4f3g+f3wD+d8JkjyPvkPYkwRR5gsw+X+yjhk+JoTNWfuSBu7rMiqoyXff3f1+CN84NcQUoixQQFi87lwV223BNkPPjQZY+RyZ3l7D0rxMdas+cLzY5BI3kOMnBROM4w07YySb4eNM4uxWCoHOayVXJQMafolJeE0PzjXBTkb/wpeGHyIQ7xZbCsHl1P2kTwDJ6hJCX8l7AT8cGi1FVwyLaYm7Uge0jSlz+w7E50BkMwxdjI00EfdUAcSQVBagIMAJO3b/ZegP/ustDRQlDMcivxW2OxQYsBOx1Gtl5FpP7mgFXc8Qb74UMhmCIjnvE8AP1lghscONiTPTNgyIHqJ7RfvtZLA66PkPgZ7wN4PazmZyP4LwwM151YOuw9NjI5TpIYKxHCqBrM4nhXyCD5/1Jf5AzAu6XUVcnewivpNsEVlBLkbDwlluXeyI26OGmgnSbyzrJXscrGheiDTISQC/nb7zeI1qeQxG5PZKrmLz4f5WtjJIy/7sVhywZKh/KgG+H79AsKTbVl/9IoPiU6BbV821ccCDyBNlQfFZ7HlN3i6JmkrzP39Y/JtsEe/47Axn7sP+dyFDaZ0MtJUcfXFeUOEa5PmU2XB1X2p5yVz8MvueJX6dZCnV53fjb4Ntpw5EOAxU0wsEPYRkxY0OM1tu6njks/hkifj6msbBFzSl9+4yV9xcIdINgSdXyc/Bm9DBgubFFDFXmCkA/J5C59utUrtftOEzjbDfqn/wZawgbnBS2Kw2Y2+nbfFYP82xsjBxGVdQD0+TCBaWWtQFyWaMxR2HbVt01NAbxK+7Wsen+DtOjKq+gZq4/tAkQdrJT9cvuEeYf7B7bEQwKbGs62TYDdZH9LTXT9lsNssPhm+1j/Z66t5+zMrrmGasGgxgE8WL81vKKC/rCN2BbZrgyS7+Ll1l8MrFnDDbSB4hNtdfatxf+w6S4enCQdtEPgc+fDNpVjyEVJmrY16RGdmxhm2LT7X/Z94hqwtXG0YdPfrx2/2Sd6P2j4/pl2/ccN/uLwoXKNU19mq6kB9c4ceiazpXVwmeisUUN2X8yW+BTYO+RKSnRziuN6lzjcpV+PKgljZTpVrLi4v1fYnHkai5no96n27vw1v",
        "dFQh9cS43TeXFxx8VD9sheW1Li7fDL/6bqdFN0n38yGjleikSYYf/wXzY41Gq/XFnntg8j1v82nVb0ErCUrfx4/D6hMrZvlzN0l+so+hL2Mf9j4CpYHW0LxMeJ4y+DDB1GuERxAhbmC57DiGDCJeB/B7smGrN/pJPoY+OaiOusjV5XE2LOHXbLI0iMWK7CxELzPLxcXHXpm0V8lP9DH06vp4YebiOSzbXq08GHIPA8HTyJvPaxj9rA9y/3FgfyQ/woJ2ht7PC7t3EX876ovuz01tMDUfL9yvhx67Fx+7o9HPD5urkcvLi/PQoz4BZdL9ylt+M+yeBr/38eMlU4QXbnVxxXf58U1vOEyU+Qtfcdf/BaoRbf3zKOhLAAAAAElFTkSuQmCC",
    }),
    slime = table.concat({
        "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",
    }),
    icon = table.concat({
        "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",
    }),
}

function UI.FillLogos()
    local path = Characters.BuiltinPath("icon")
    local getAsset = (typeof(getcustomasset) == "function" and getcustomasset)
        or (typeof(getsynasset) == "function" and getsynasset)
    if not path or not getAsset then return end
    local ok, asset = pcall(function() return getAsset(path) end)
    if not ok or not asset then return end
    for _, img in ipairs(UI.Logos) do
        img.Image = asset
        img.ImageColor3 = UI.Color("accent")
        local fallback = img:FindFirstChild("Fallback")
        if fallback then fallback.Visible = false end
    end
end
UI.FillLogos()

UI.ApplyTheme(Config.Theme)
UI.SetWatermarkScale()
RefreshOwnName()
UI.UpdateBackdrop(false)
UI.RefreshFavourites()
UI.RefreshCopied()
UI.SelectPage("Avatar")
UI.Refresh()
RegisterToggleKeybind()
SetStatus("Ready. Press " .. Config.ToggleKey .. " to open or hide", false)

if IsKeySessionValid() then
    Startup()
else
    ShowKeyGate()
end
