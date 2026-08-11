--!strict

local HttpService = game:GetService("HttpService")
local Selection = game:GetService("Selection")

local BASE_URL = "http://127.0.0.1:8787"

local toolbar = plugin:CreateToolbar("AI Bridge")
local openButton = toolbar:CreateButton("Open AI Bridge", "Review or refactor selected Luau", "")

local widget = plugin:CreateDockWidgetPluginGui(
    "RobloxStudioAIBridge",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 420, 520, 320, 360)
)
widget.Title = "Roblox Studio AI Bridge"

local root = Instance.new("Frame")
root.Size = UDim2.fromScale(1, 1)
root.BackgroundTransparency = 1
root.Parent = widget

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = root

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = root

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 38)
status.BackgroundTransparency = 1
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "Select one Script, LocalScript, or ModuleScript."
status.Parent = root

local promptBox = Instance.new("TextBox")
promptBox.Size = UDim2.new(1, 0, 0, 90)
promptBox.MultiLine = true
promptBox.ClearTextOnFocus = false
promptBox.TextWrapped = true
promptBox.TextXAlignment = Enum.TextXAlignment.Left
promptBox.TextYAlignment = Enum.TextYAlignment.Top
promptBox.PlaceholderText = "Review for exploit risks, refactor for readability, explain this system..."
promptBox.Parent = root

local buttonRow = Instance.new("Frame")
buttonRow.Size = UDim2.new(1, 0, 0, 36)
buttonRow.BackgroundTransparency = 1
buttonRow.Parent = root

local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.Padding = UDim.new(0, 8)
rowLayout.Parent = buttonRow

local function actionButton(text: string): TextButton
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.33, -6, 1, 0)
    button.Text = text
    button.Parent = buttonRow
    return button
end

local reviewButton = actionButton("Review")
local refactorButton = actionButton("Refactor")
local applyButton = actionButton("Apply")
applyButton.Active = false
applyButton.AutoButtonColor = false

local output = Instance.new("TextBox")
output.Size = UDim2.new(1, 0, 1, -190)
output.MultiLine = true
output.TextEditable = false
output.ClearTextOnFocus = false
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Font = Enum.Font.Code
output.TextSize = 13
output.Text = ""
output.Parent = root

local pendingSource: string? = nil
local pendingScript: LuaSourceContainer? = nil

local function getSelectedScript(): LuaSourceContainer?
    local selected = Selection:Get()
    if #selected ~= 1 then return nil end
    local item = selected[1]
    if item:IsA("Script") or item:IsA("LocalScript") or item:IsA("ModuleScript") then
        return item
    end
    return nil
end

local function post(path: string, payload: {[string]: any}): {[string]: any}?
    status.Text = "Contacting local bridge..."
    local ok, response = pcall(function()
        return HttpService:RequestAsync({
            Url = BASE_URL .. path,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode(payload),
        })
    end)

    if not ok then
        status.Text = "Bridge unavailable. Start the Node server first."
        output.Text = tostring(response)
        return nil
    end

    if not response.Success then
        status.Text = "Bridge error: HTTP " .. tostring(response.StatusCode)
        output.Text = response.Body
        return nil
    end

    local decoded = HttpService:JSONDecode(response.Body)
    return decoded
end

reviewButton.Activated:Connect(function()
    local scriptObject = getSelectedScript()
    if not scriptObject then
        status.Text = "Select exactly one Luau script."
        return
    end

    pendingSource = nil
    pendingScript = nil
    applyButton.Active = false
    applyButton.AutoButtonColor = false

    local response = post("/v1/review", {
        source = scriptObject.Source,
        instruction = promptBox.Text,
    })

    if response and typeof(response.result) == "string" then
        output.Text = response.result
        status.Text = "Review complete."
    end
end)

refactorButton.Activated:Connect(function()
    local scriptObject = getSelectedScript()
    if not scriptObject then
        status.Text = "Select exactly one Luau script."
        return
    end

    local response = post("/v1/refactor", {
        source = scriptObject.Source,
        instruction = promptBox.Text,
    })

    if response and typeof(response.source) == "string" then
        pendingSource = response.source
        pendingScript = scriptObject
        output.Text = response.source
        applyButton.Active = true
        applyButton.AutoButtonColor = true
        status.Text = "Refactor ready. Review before applying."
    end
end)

applyButton.Activated:Connect(function()
    if not pendingSource or not pendingScript or not pendingScript.Parent then
        status.Text = "No valid pending refactor."
        return
    end

    pendingScript.Source = pendingSource
    status.Text = "Refactor applied."
    pendingSource = nil
    pendingScript = nil
    applyButton.Active = false
    applyButton.AutoButtonColor = false
end)

openButton.Click:Connect(function()
    widget.Enabled = not widget.Enabled
end)
