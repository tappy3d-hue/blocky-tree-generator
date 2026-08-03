if not plugin then
	return
end

local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PACKAGE = script.Parent
local TEMPLATES = PACKAGE:WaitForChild("Templates")
local VERSION = "1.5.2"

local STYLE_DEFINITIONS = {
	{ label = "ベーシック", template = "BlockyTree_PartsOnly" },
	{ label = "傘型", template = "BlockyTree_01_UmbrellaCrown" },
	{ label = "キューブ樹冠", template = "BlockyTree_02_SingleCubeCrown" },
	{ label = "積み重ね型", template = "BlockyTree_03_StackedTopiary" },
	{ label = "段差型", template = "BlockyTree_04_SteppedTaper" },
	{ label = "縦長型", template = "BlockyTree_05_ColumnCrown" },
	{ label = "横広型", template = "BlockyTree_06_WideBlockCluster" },
	{ label = "疎らな枝型", template = "BlockyTree_07_SparseBranchCubes" },
	{ label = "3方向樹冠", template = "BlockyTree_08_ThreeLobedCrown" },
}

local DETAIL_DEFINITIONS = {
	{ key = "randomHeightMin", label = "ランダム高さ 最小", default = 1, min = 0.4, max = 2, step = 0.05, digits = 2, suffix = "倍" },
	{ key = "randomHeightMax", label = "ランダム高さ 最大", default = 1, min = 0.4, max = 2, step = 0.05, digits = 2, suffix = "倍" },
	{ key = "randomSizeMin", label = "ランダムサイズ 最小", default = 1, min = 0.4, max = 2, step = 0.05, digits = 2, suffix = "倍" },
	{ key = "randomSizeMax", label = "ランダムサイズ 最大", default = 1, min = 0.4, max = 2, step = 0.05, digits = 2, suffix = "倍" },
	{ key = "trunkHeight", label = "幹の高さ", default = 1, min = 0.4, max = 3, step = 0.1, digits = 1, suffix = "倍" },
	{ key = "trunkThickness", label = "幹の太さ", default = 1, min = 0.35, max = 2.5, step = 0.05, digits = 2, suffix = "倍" },
	{ key = "trunkTaper", label = "幹の先細り", default = 0.1, min = 0, max = 0.7, step = 0.05, digits = 2, percent = true },
	{ key = "branchSpread", label = "枝の広がり", default = 1, min = 0.4, max = 2.5, step = 0.1, digits = 1, suffix = "倍" },
	{ key = "crownWidth", label = "樹冠の横幅", default = 1, min = 0.4, max = 3, step = 0.1, digits = 1, suffix = "倍" },
	{ key = "crownHeight", label = "樹冠の高さ", default = 1, min = 0.4, max = 3, step = 0.1, digits = 1, suffix = "倍" },
	{ key = "crownLift", label = "樹冠の上下位置", default = 0, min = -8, max = 12, step = 0.5, digits = 1, suffix = "studs" },
	{ key = "crownOffsetX", label = "樹冠の左右位置", default = 0, min = -8, max = 8, step = 0.5, digits = 1, suffix = "studs" },
	{ key = "crownOffsetZ", label = "樹冠の前後位置", default = 0, min = -8, max = 8, step = 0.5, digits = 1, suffix = "studs" },
	{ key = "leafBlockScale", label = "葉ブロックの大きさ", default = 1, min = 0.4, max = 2, step = 0.1, digits = 1, suffix = "倍" },
	{ key = "leafDensity", label = "葉の密度", default = 1, min = 0.2, max = 1, step = 0.05, digits = 0, percent = true },
	{ key = "irregularity", label = "葉の不規則さ", default = 0.25, min = 0, max = 2, step = 0.05, digits = 2, suffix = "studs" },
	{ key = "leafSizeVariance", label = "葉サイズのばらつき", default = 0.12, min = 0, max = 0.5, step = 0.05, digits = 0, percent = true },
}

local DETAIL_CATEGORIES = {
	{
		title = "ランダム範囲",
		description = "生成・再生成する木ごとの高さと全体サイズ",
		expanded = true,
		keys = { "randomHeightMin", "randomHeightMax", "randomSizeMin", "randomSizeMax" },
	},
	{
		title = "幹と枝",
		description = "幹の比率、先細り、枝の広がり",
		expanded = false,
		keys = { "trunkHeight", "trunkThickness", "trunkTaper", "branchSpread" },
	},
	{
		title = "樹冠",
		description = "葉全体の幅、高さ、位置",
		expanded = false,
		keys = { "crownWidth", "crownHeight", "crownLift", "crownOffsetX", "crownOffsetZ" },
	},
	{
		title = "葉ブロック",
		description = "葉の大きさ、密度、不規則さ",
		expanded = false,
		keys = { "leafBlockScale", "leafDensity", "irregularity", "leafSizeVariance" },
	},
}

local DETAIL_BY_KEY = {}
local detailValues = {}
for _, definition in ipairs(DETAIL_DEFINITIONS) do
	DETAIL_BY_KEY[definition.key] = definition
	detailValues[definition.key] = definition.default
end

local LEAF_COLOR = Color3.fromRGB(44, 101, 29)
local TRUNK_COLOR = Color3.fromRGB(105, 64, 40)
local SURFACES = {
	"TopSurface",
	"BottomSurface",
	"LeftSurface",
	"RightSurface",
	"FrontSurface",
	"BackSurface",
}

local currentStyle = 0
local treeScale = 1
local forestCount = 30
local minimumSpacing = 14
local snapValues = { 0, 1, 2, 4 }
local snapIndex = 2
local randomRotation = true
local livePreview = true
local placementActive = false
local previewModel = nil
local previewSeed = 12345
local previewYaw = 0
local previewGroundPosition = nil
local previewPinned = false
local mouseMoveConnection = nil
local mouseDownConnection = nil
local generatedCounter = 0
local uiUpdating = false
local previewRevision = 0
local placementButton
local managerActive = false
local managerRows = {}
local managerRefreshRevision = 0
local managerDeleteArmed = false

local randomSource = Random.new(DateTime.now().UnixTimestampMillis % 2147483647)
local mouse = plugin:GetMouse()

local toolbar = plugin:CreateToolbar("Blocky Trees")
local toolbarButton = toolbar:CreateButton(
	"BlockyTreeGeneratorOpen",
	"Blocky Tree Generatorを開く",
	"",
	"Blocky Trees"
)

local widgetInfo = DockWidgetPluginGuiInfo.new(
	Enum.InitialDockState.Left,
	false,
	false,
	350,
	720,
	310,
	480
)

local widget = plugin:CreateDockWidgetPluginGuiAsync("BlockyTreeGeneratorDockV1", widgetInfo)
widget.Title = "Blocky Tree Generator"

local COLORS = {
	background = Color3.fromRGB(30, 32, 36),
	panel = Color3.fromRGB(42, 45, 50),
	panelHover = Color3.fromRGB(55, 59, 65),
	field = Color3.fromRGB(25, 27, 31),
	accent = Color3.fromRGB(61, 128, 37),
	accentHover = Color3.fromRGB(75, 151, 47),
	text = Color3.fromRGB(238, 240, 243),
	muted = Color3.fromRGB(170, 176, 184),
	border = Color3.fromRGB(73, 78, 86),
	danger = Color3.fromRGB(176, 76, 70),
}

local function applyCorner(guiObject, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = guiObject
end

local function applyStroke(guiObject)
	local stroke = Instance.new("UIStroke")
	stroke.Color = COLORS.border
	stroke.Thickness = 1
	stroke.Parent = guiObject
end

local function makeLabel(parent, text, height, textSize, color)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, height or 24)
	label.Font = Enum.Font.Gotham
	label.Text = text
	label.TextColor3 = color or COLORS.text
	label.TextSize = textSize or 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.Parent = parent
	return label
end

local function makeButton(parent, text, height, accent)
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BackgroundColor3 = accent and COLORS.accent or COLORS.panel
	button.Size = UDim2.new(1, 0, 0, height or 38)
	button.Font = Enum.Font.GothamMedium
	button.Text = text
	button.TextColor3 = COLORS.text
	button.TextSize = 14
	button.Parent = parent
	applyCorner(button, 6)
	applyStroke(button)

	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = accent and COLORS.accentHover or COLORS.panelHover
	end)
	button.MouseLeave:Connect(function()
		if button == placementButton and placementActive then
			button.BackgroundColor3 = COLORS.danger
		else
			button.BackgroundColor3 = accent and COLORS.accent or COLORS.panel
		end
	end)

	return button
end

local function makeDivider(parent)
	local divider = Instance.new("Frame")
	divider.BackgroundColor3 = COLORS.border
	divider.BorderSizePixel = 0
	divider.Size = UDim2.new(1, 0, 0, 1)
	divider.Parent = parent
	return divider
end

local function makeNumberRow(parent, labelText)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = COLORS.panel
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	applyCorner(row, 6)
	applyStroke(row)

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(10, 0)
	label.Size = UDim2.new(0.45, -10, 1, 0)
	label.Font = Enum.Font.Gotham
	label.Text = labelText
	label.TextColor3 = COLORS.text
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local minus = Instance.new("TextButton")
	minus.AutoButtonColor = true
	minus.BackgroundColor3 = COLORS.background
	minus.Position = UDim2.new(0.48, 0, 0, 6)
	minus.Size = UDim2.fromOffset(30, 30)
	minus.Font = Enum.Font.GothamBold
	minus.Text = "−"
	minus.TextColor3 = COLORS.text
	minus.TextSize = 16
	minus.Parent = row
	applyCorner(minus, 5)

	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Position = UDim2.new(0.48, 34, 0, 0)
	value.Size = UDim2.new(0.52, -70, 1, 0)
	value.Font = Enum.Font.GothamMedium
	value.TextColor3 = COLORS.text
	value.TextSize = 13
	value.Parent = row

	local plus = Instance.new("TextButton")
	plus.AutoButtonColor = true
	plus.AnchorPoint = Vector2.new(1, 0)
	plus.BackgroundColor3 = COLORS.background
	plus.Position = UDim2.new(1, -6, 0, 6)
	plus.Size = UDim2.fromOffset(30, 30)
	plus.Font = Enum.Font.GothamBold
	plus.Text = "+"
	plus.TextColor3 = COLORS.text
	plus.TextSize = 16
	plus.Parent = row
	applyCorner(plus, 5)

	return minus, value, plus
end

local function makeEditableRow(parent, definition)
	local row = Instance.new("Frame")
	row.Name = "Property_" .. definition.key
	row.BackgroundColor3 = COLORS.background
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, 0, 0, 56)
	row.Parent = parent

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(8, 1)
	label.Size = UDim2.new(0.62, -8, 0, 24)
	label.Font = Enum.Font.Gotham
	label.Text = definition.label
	label.TextColor3 = COLORS.text
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local field = Instance.new("TextBox")
	field.Name = "Value_" .. definition.key
	field.BackgroundColor3 = COLORS.field
	field.ClearTextOnFocus = false
	field.AnchorPoint = Vector2.new(1, 0)
	field.Position = UDim2.new(1, -7, 0, 2)
	field.Size = UDim2.new(0.34, 0, 0, 23)
	field.Font = Enum.Font.GothamMedium
	field.TextColor3 = COLORS.text
	field.PlaceholderColor3 = COLORS.muted
	field.TextSize = 12
	field.TextXAlignment = Enum.TextXAlignment.Center
	field.Parent = row
	applyCorner(field, 5)

	local sliderButton = Instance.new("TextButton")
	sliderButton.Name = "Slider_" .. definition.key
	sliderButton.Active = true
	sliderButton.AutoButtonColor = false
	sliderButton.BackgroundTransparency = 1
	sliderButton.Position = UDim2.fromOffset(8, 28)
	sliderButton.Size = UDim2.new(1, -16, 0, 24)
	sliderButton.Text = ""
	sliderButton.ZIndex = 3
	sliderButton.Parent = row

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.BackgroundColor3 = COLORS.field
	track.BorderSizePixel = 0
	track.Position = UDim2.new(0, 0, 0.5, 0)
	track.Size = UDim2.new(1, 0, 0, 6)
	track.ZIndex = 3
	track.Parent = sliderButton
	applyCorner(track, 4)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = COLORS.accent
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.ZIndex = 4
	fill.Parent = track
	applyCorner(fill, 4)

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = COLORS.text
	knob.BorderSizePixel = 0
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.ZIndex = 5
	knob.Parent = track
	applyCorner(knob, 8)
	applyStroke(knob)

	return field, sliderButton, fill, knob
end

local function makePropertyCategory(parent, titleText, descriptionText, expandedByDefault)
	local category = Instance.new("Frame")
	category.Name = "Category_" .. titleText
	category.BackgroundColor3 = COLORS.panel
	category.BorderSizePixel = 0
	category.Size = UDim2.new(1, 0, 0, 0)
	category.AutomaticSize = Enum.AutomaticSize.Y
	category.Parent = parent
	applyCorner(category, 5)
	applyStroke(category)

	local categoryLayout = Instance.new("UIListLayout")
	categoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
	categoryLayout.Parent = category

	local header = Instance.new("TextButton")
	header.Name = "Header"
	header.AutoButtonColor = false
	header.BackgroundColor3 = COLORS.panel
	header.BorderSizePixel = 0
	header.Size = UDim2.new(1, 0, 0, 34)
	header.Font = Enum.Font.GothamMedium
	header.TextColor3 = COLORS.text
	header.TextSize = 13
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = category

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundColor3 = COLORS.background
	content.BorderSizePixel = 0
	content.Size = UDim2.new(1, 0, 0, 0)
	content.AutomaticSize = Enum.AutomaticSize.Y
	content.Parent = category

	local contentPadding = Instance.new("UIPadding")
	contentPadding.PaddingTop = UDim.new(0, 4)
	contentPadding.PaddingBottom = UDim.new(0, 5)
	contentPadding.PaddingLeft = UDim.new(0, 5)
	contentPadding.PaddingRight = UDim.new(0, 5)
	contentPadding.Parent = content

	local contentLayout = Instance.new("UIListLayout")
	contentLayout.Padding = UDim.new(0, 2)
	contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
	contentLayout.Parent = content

	local description = Instance.new("TextLabel")
	description.Name = "Description"
	description.BackgroundTransparency = 1
	description.Size = UDim2.new(1, 0, 0, 22)
	description.Font = Enum.Font.Gotham
	description.Text = descriptionText
	description.TextColor3 = COLORS.muted
	description.TextSize = 10
	description.TextXAlignment = Enum.TextXAlignment.Left
	description.Parent = content

	local expanded = expandedByDefault == true
	local function render()
		content.Visible = expanded
		header.Text = (expanded and "  ▼  " or "  ▶  ") .. titleText
		header.BackgroundColor3 = expanded and COLORS.panelHover or COLORS.panel
	end

	header.Activated:Connect(function()
		expanded = not expanded
		render()
	end)
	render()

	return content, header
end

local rootFrame = Instance.new("Frame")
rootFrame.BackgroundColor3 = COLORS.background
rootFrame.BorderSizePixel = 0
rootFrame.Size = UDim2.fromScale(1, 1)
rootFrame.Parent = widget

local tabBar = Instance.new("Frame")
tabBar.BackgroundTransparency = 1
tabBar.Position = UDim2.fromOffset(10, 8)
tabBar.Size = UDim2.new(1, -20, 0, 36)
tabBar.Parent = rootFrame

local function makeTabButton(text, position)
	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.BackgroundColor3 = COLORS.panel
	button.Position = position
	button.Size = UDim2.new(0.5, -3, 1, 0)
	button.Font = Enum.Font.GothamBold
	button.Text = text
	button.TextColor3 = COLORS.text
	button.TextSize = 13
	button.Parent = tabBar
	applyCorner(button, 6)
	applyStroke(button)
	return button
end

local generationTabButton = makeTabButton("生成", UDim2.fromScale(0, 0))
local managerTabButton = makeTabButton("生成物を管理", UDim2.new(0.5, 3, 0, 0))

local scroll = Instance.new("ScrollingFrame")
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.Position = UDim2.fromOffset(10, 52)
scroll.Size = UDim2.new(1, -20, 1, -62)
scroll.ScrollBarThickness = 6
scroll.ScrollBarImageColor3 = COLORS.border
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = rootFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scroll

local managerPanel = Instance.new("Frame")
managerPanel.BackgroundTransparency = 1
managerPanel.Position = UDim2.fromOffset(10, 52)
managerPanel.Size = UDim2.new(1, -20, 1, -62)
managerPanel.Visible = false
managerPanel.Parent = rootFrame

local managerTitle = makeLabel(managerPanel, "生成済みの木と森", 28, 16)
managerTitle.Font = Enum.Font.GothamBold

local managerRefreshButton = makeButton(managerPanel, "一覧を更新", 30, false)
managerRefreshButton.AnchorPoint = Vector2.new(1, 0)
managerRefreshButton.Position = UDim2.new(1, 0, 0, 0)
managerRefreshButton.Size = UDim2.fromOffset(96, 30)
managerRefreshButton.TextSize = 12

local managerSummaryLabel = makeLabel(managerPanel, "読み込み中…", 28, 11, COLORS.muted)
managerSummaryLabel.Position = UDim2.fromOffset(0, 30)

local managerList = Instance.new("ScrollingFrame")
managerList.BackgroundColor3 = COLORS.field
managerList.BorderSizePixel = 0
managerList.Position = UDim2.fromOffset(0, 62)
managerList.Size = UDim2.new(1, 0, 1, -158)
managerList.ScrollBarThickness = 6
managerList.ScrollBarImageColor3 = COLORS.border
managerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
managerList.CanvasSize = UDim2.new()
managerList.Parent = managerPanel
applyCorner(managerList, 6)
applyStroke(managerList)

local managerListPadding = Instance.new("UIPadding")
managerListPadding.PaddingTop = UDim.new(0, 6)
managerListPadding.PaddingBottom = UDim.new(0, 6)
managerListPadding.PaddingLeft = UDim.new(0, 6)
managerListPadding.PaddingRight = UDim.new(0, 6)
managerListPadding.Parent = managerList

local managerListLayout = Instance.new("UIListLayout")
managerListLayout.Padding = UDim.new(0, 5)
managerListLayout.SortOrder = Enum.SortOrder.LayoutOrder
managerListLayout.Parent = managerList

local managerActions = Instance.new("Frame")
managerActions.BackgroundTransparency = 1
managerActions.AnchorPoint = Vector2.new(0, 1)
managerActions.Position = UDim2.new(0, 0, 1, -48)
managerActions.Size = UDim2.new(1, 0, 0, 40)
managerActions.Parent = managerPanel

local managerFocusButton = makeButton(managerActions, "カメラ移動", 40, false)
managerFocusButton.Position = UDim2.fromScale(0, 0)
managerFocusButton.Size = UDim2.new(0.32, -3, 1, 0)
managerFocusButton.TextSize = 11

local managerRegenerateButton = makeButton(managerActions, "一括再生成", 40, true)
managerRegenerateButton.Position = UDim2.new(0.32, 3, 0, 0)
managerRegenerateButton.Size = UDim2.new(0.36, -6, 1, 0)
managerRegenerateButton.TextSize = 11

local managerDeleteButton = makeButton(managerActions, "削除", 40, false)
managerDeleteButton.Position = UDim2.new(0.68, 3, 0, 0)
managerDeleteButton.Size = UDim2.new(0.32, -3, 1, 0)
managerDeleteButton.TextSize = 11
managerDeleteButton.BackgroundColor3 = COLORS.danger

local managerInfoLabel = makeLabel(managerPanel, "一覧から木を選択してください", 40, 11, COLORS.muted)
managerInfoLabel.AnchorPoint = Vector2.new(0, 1)
managerInfoLabel.Position = UDim2.new(0, 0, 1, 0)
managerInfoLabel.BackgroundColor3 = COLORS.panel
managerInfoLabel.BackgroundTransparency = 0
managerInfoLabel.TextXAlignment = Enum.TextXAlignment.Center
managerInfoLabel.TextYAlignment = Enum.TextYAlignment.Center
applyCorner(managerInfoLabel, 6)
applyStroke(managerInfoLabel)

local title = makeLabel(scroll, "BLOCKY TREE GENERATOR", 28, 17)
title.Font = Enum.Font.GothamBold
makeLabel(scroll, "通常Partだけで、好きな場所に木や森を生成します。", 34, 12, COLORS.muted)

local styleButton = makeButton(scroll, "", 40, false)
local scaleMinus, scaleValue, scalePlus = makeNumberRow(scroll, "木のサイズ")
placementButton = makeButton(scroll, "クリック配置を開始", 42, true)
local selectionButton = makeButton(scroll, "選択位置に1本生成", 38, false)

makeDivider(scroll)
local forestTitle = makeLabel(scroll, "選択範囲に森を生成", 24, 14)
forestTitle.Font = Enum.Font.GothamBold
local countMinus, countValue, countPlus = makeNumberRow(scroll, "木の本数")
local spacingMinus, spacingValue, spacingPlus = makeNumberRow(scroll, "最小間隔")
local forestButton = makeButton(scroll, "選択した地面に森を生成", 42, true)

makeDivider(scroll)
local regenerateButton = makeButton(scroll, "選択した木を現在の範囲で再生成", 40, false)
local advancedToggle = makeButton(scroll, "詳細設定モード ▼", 36, false)
advancedToggle.Name = "AdvancedToggle"

local advancedFrame = Instance.new("Frame")
advancedFrame.Name = "AdvancedSettings"
advancedFrame.BackgroundTransparency = 1
advancedFrame.Size = UDim2.new(1, 0, 0, 0)
advancedFrame.AutomaticSize = Enum.AutomaticSize.Y
advancedFrame.Visible = false
advancedFrame.Parent = scroll

local advancedLayout = Instance.new("UIListLayout")
advancedLayout.Padding = UDim.new(0, 7)
advancedLayout.SortOrder = Enum.SortOrder.LayoutOrder
advancedLayout.Parent = advancedFrame

local advancedHelp = makeLabel(
	advancedFrame,
	"カテゴリをクリックして展開します。スライダーはクリックまたはドラッグ、右側の欄は数値を直接入力できます。",
	44,
	11,
	COLORS.muted
)
advancedHelp.TextYAlignment = Enum.TextYAlignment.Top

local detailControls = {}
for _, categoryDefinition in ipairs(DETAIL_CATEGORIES) do
	local categoryContent = makePropertyCategory(
		advancedFrame,
		categoryDefinition.title,
		categoryDefinition.description,
		categoryDefinition.expanded
	)
	for _, key in ipairs(categoryDefinition.keys) do
		local definition = DETAIL_BY_KEY[key]
		local field, sliderButton, fill, knob = makeEditableRow(categoryContent, definition)
		detailControls[key] = {
			field = field,
			sliderButton = sliderButton,
			fill = fill,
			knob = knob,
		}
	end
end

local previewCategory = makePropertyCategory(
	advancedFrame,
	"プレビューと配置",
	"リアルタイム表示、スナップ、回転",
	true
)
local livePreviewButton = makeButton(previewCategory, "", 36, false)
local previewNowButton = makeButton(previewCategory, "3Dプレビュー／配置モードを開始", 38, true)
local snapButton = makeButton(previewCategory, "", 38, false)
local rotationButton = makeButton(previewCategory, "", 38, false)

local operationCategory = makePropertyCategory(
	advancedFrame,
	"設定と再生成",
	"再抽選、初期化、選択した木への適用",
	false
)
local rerollButton = makeButton(operationCategory, "形のシードを再抽選", 36, false)
local randomizeButton = makeButton(operationCategory, "詳細パラメーターをランダム化", 36, false)
local resetButton = makeButton(operationCategory, "詳細パラメーターを初期値へ戻す", 36, false)
local loadSelectedButton = makeButton(operationCategory, "選択した木から設定を読み込む", 36, false)
local applySelectedButton = makeButton(operationCategory, "現在の設定を選択した木へ適用", 38, true)

local statusLabel = makeLabel(scroll, "準備完了", 58, 12, COLORS.muted)
statusLabel.BackgroundColor3 = COLORS.panel
statusLabel.BackgroundTransparency = 0
statusLabel.TextXAlignment = Enum.TextXAlignment.Center
statusLabel.TextYAlignment = Enum.TextYAlignment.Center
applyCorner(statusLabel, 6)
applyStroke(statusLabel)

local function setStatus(text, isError)
	statusLabel.Text = text
	statusLabel.TextColor3 = isError and Color3.fromRGB(255, 166, 158) or COLORS.muted
	statusLabel.BackgroundColor3 = isError and Color3.fromRGB(72, 42, 42) or COLORS.panel
end

local function styleLabel()
	if currentStyle == 0 then
		return "ランダムミックス"
	end
	return STYLE_DEFINITIONS[currentStyle].label
end

local function roundToStep(value, step)
	if step <= 0 then
		return value
	end
	return math.floor(value / step + 0.5) * step
end

local function clampDetailValue(key, value)
	local definition = DETAIL_BY_KEY[key]
	if not definition then
		return value
	end
	return math.clamp(roundToStep(value, definition.step), definition.min, definition.max)
end

local function formatDetailValue(definition, value, includeSuffix)
	if definition.percent then
		local number = tostring(math.floor(value * 100 + 0.5))
		return includeSuffix and (number .. "%") or number
	end
	local number = string.format("%." .. tostring(definition.digits or 1) .. "f", value)
	if includeSuffix and definition.suffix then
		return number .. " " .. definition.suffix
	end
	return number
end

local function snapshotDetails()
	local snapshot = {}
	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		snapshot[definition.key] = detailValues[definition.key]
	end
	return snapshot
end

local function normalizeDetails(source)
	local normalized = {}
	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		local value = source and source[definition.key]
		if type(value) ~= "number" then
			value = definition.default
		end
		normalized[definition.key] = clampDetailValue(definition.key, value)
	end
	return normalized
end

local function updateSliderVisual(key)
	local definition = DETAIL_BY_KEY[key]
	local controls = detailControls[key]
	if not definition or not controls then
		return
	end
	local ratio = (detailValues[key] - definition.min) / (definition.max - definition.min)
	ratio = math.clamp(ratio, 0, 1)
	controls.fill.Size = UDim2.new(ratio, 0, 1, 0)
	controls.knob.Position = UDim2.new(ratio, 0, 0.5, 0)
end

local function updateUI()
	uiUpdating = true
	styleButton.Text = "スタイル: " .. styleLabel() .. "  ▶"
	scaleValue.Text = string.format("%.1f 倍", treeScale)
	countValue.Text = tostring(forestCount) .. " 本"
	spacingValue.Text = tostring(minimumSpacing) .. " studs"
	local snap = snapValues[snapIndex]
	snapButton.Text = snap == 0 and "位置スナップ: OFF" or ("位置スナップ: " .. tostring(snap) .. " studs")
	rotationButton.Text = randomRotation and "ランダム回転: ON" or "ランダム回転: OFF"
	livePreviewButton.Text = livePreview and "設定変更のリアルタイム反映: ON" or "設定変更のリアルタイム反映: OFF"
	placementButton.Text = placementActive and "配置モードを終了" or "クリック配置を開始"
	placementButton.BackgroundColor3 = placementActive and COLORS.danger or COLORS.accent
	if not placementActive then
		previewNowButton.Text = "3Dプレビューを開始（マウス追従）"
	elseif previewPinned then
		previewNowButton.Text = "プレビュー固定中：マウス追従へ戻す"
	else
		previewNowButton.Text = "現在位置にプレビューを固定"
	end

	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		local field = detailControls[definition.key].field
		if not field:IsFocused() then
			field.Text = formatDetailValue(definition, detailValues[definition.key], false)
			field.PlaceholderText = definition.percent and "%" or (definition.suffix or "")
		end
		updateSliderVisual(definition.key)
	end
	uiUpdating = false
end

local function quantizeSize(value)
	return math.max(0.25, math.floor(value * 4 + 0.5) / 4)
end

local function setAllSurfaces(part, surfaceType)
	if not part:IsA("Part") then
		return
	end
	for _, propertyName in ipairs(SURFACES) do
		part[propertyName] = surfaceType
	end
end

local function nextSeed()
	return randomSource:NextInteger(1, 2147483000)
end

local function yawForSeed(seed)
	if not randomRotation then
		return 0
	end
	local yawRng = Random.new((seed + 7919) % 2147483000)
	return yawRng:NextNumber(0, 360)
end

local function outputFolder()
	local folder = Workspace:FindFirstChild("GeneratedBlockyTrees")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "GeneratedBlockyTrees"
		folder.Parent = Workspace
	end
	return folder
end

local function chooseStyle(requestedStyle, rng)
	if requestedStyle == 0 then
		return rng:NextInteger(1, #STYLE_DEFINITIONS)
	end
	return math.clamp(requestedStyle, 1, #STYLE_DEFINITIONS)
end

local function detailSeed(seed)
	return ((seed * 1103515245 + 12345) % 2147483000) + 1
end

local function collectParts(folder)
	local parts = {}
	if folder then
		for _, descendant in ipairs(folder:GetDescendants()) do
			if descendant:IsA("BasePart") then
				table.insert(parts, descendant)
			end
		end
	end
	return parts
end

local function localPartData(parts, pivot)
	local result = {}
	for _, part in ipairs(parts) do
		table.insert(result, {
			part = part,
			cframe = pivot:ToObjectSpace(part.CFrame),
			size = part.Size,
		})
	end
	return result
end

local function setModelAttributes(model, requestedStyle, actualStyle, scale, seed, yawDegrees, details)
	local definition = STYLE_DEFINITIONS[actualStyle]
	model:SetAttribute("BlockyTreeGenerated", true)
	model:SetAttribute("GeneratorVersion", VERSION)
	model:SetAttribute("RequestedStyleIndex", requestedStyle)
	model:SetAttribute("StyleIndex", actualStyle)
	model:SetAttribute("StyleName", definition.label)
	model:SetAttribute("Seed", seed)
	model:SetAttribute("TreeScale", scale)
	model:SetAttribute("YawDegrees", yawDegrees or 0)
	for _, detailDefinition in ipairs(DETAIL_DEFINITIONS) do
		model:SetAttribute("Advanced_" .. detailDefinition.key, details[detailDefinition.key])
	end
end

local function buildTree(requestedStyle, scale, seed, details, isPreview)
	local styleRng = Random.new(seed)
	local actualStyle = chooseStyle(requestedStyle, styleRng)
	local definition = STYLE_DEFINITIONS[actualStyle]
	local template = TEMPLATES:FindFirstChild(definition.template)
	if not template or not template:IsA("Model") then
		return nil, "テンプレートが見つかりません: " .. definition.template
	end

	local settings = normalizeDetails(details)
	local rng = Random.new(detailSeed(seed))
	local model = template:Clone()
	model.Name = "BlockyTree"
	model:ScaleTo(scale)

	local basePivot = model:GetPivot()
	local leafFolder = model:FindFirstChild("LeafParts")
	local trunkFolder = model:FindFirstChild("TrunkParts")
	local leafParts = collectParts(leafFolder)
	local trunkParts = collectParts(trunkFolder)
	local leafData = localPartData(leafParts, basePivot)
	local trunkData = localPartData(trunkParts, basePivot)

	local trunkBaseY = math.huge
	local trunkTopY = -math.huge
	for _, item in ipairs(trunkData) do
		local halfHeight = item.size.Y / 2
		trunkBaseY = math.min(trunkBaseY, item.cframe.Position.Y - halfHeight)
		trunkTopY = math.max(trunkTopY, item.cframe.Position.Y + halfHeight)
	end
	if trunkBaseY == math.huge then
		trunkBaseY = 0
		trunkTopY = 1
	end
	local trunkRange = math.max(0.001, trunkTopY - trunkBaseY)

	local primaryPart = nil
	for _, item in ipairs(trunkData) do
		local part = item.part
		local localPosition = item.cframe.Position
		local heightRatio = math.clamp((localPosition.Y - trunkBaseY) / trunkRange, 0, 1)
		local taperFactor = math.max(0.25, 1 - settings.trunkTaper * heightRatio)
		local newPosition = Vector3.new(
			localPosition.X * settings.branchSpread,
			trunkBaseY + (localPosition.Y - trunkBaseY) * settings.trunkHeight,
			localPosition.Z * settings.branchSpread
		)
		part.CFrame = basePivot * CFrame.new(newPosition) * item.cframe.Rotation
		part.Size = Vector3.new(
			quantizeSize(item.size.X * settings.trunkThickness * taperFactor),
			quantizeSize(item.size.Y * settings.trunkHeight),
			quantizeSize(item.size.Z * settings.trunkThickness * taperFactor)
		)
		part.Color = TRUNK_COLOR
		part.Material = Enum.Material.Plastic
		part.Anchored = true
		part.CanCollide = not isPreview
		part.CanTouch = not isPreview
		part.CanQuery = not isPreview
		part.CastShadow = true
		setAllSurfaces(part, Enum.SurfaceType.Smooth)
		if part.Name == "Trunk" then
			primaryPart = part
		end
		primaryPart = primaryPart or part
	end

	local keptLeafParts = 0
	for index, item in ipairs(leafData) do
		local keep = rng:NextNumber() <= settings.leafDensity
		if index == #leafData and keptLeafParts == 0 then
			keep = true
		end

		if not keep then
			item.part:Destroy()
		else
			keptLeafParts += 1
			local part = item.part
			local localPosition = item.cframe.Position
			local sizeVarianceFactor = 1 + rng:NextNumber(-settings.leafSizeVariance, settings.leafSizeVariance)
			local jitter = Vector3.new(
				rng:NextNumber(-settings.irregularity, settings.irregularity) * scale,
				rng:NextNumber(-settings.irregularity * 0.6, settings.irregularity) * scale,
				rng:NextNumber(-settings.irregularity, settings.irregularity) * scale
			)
			local newPosition = Vector3.new(
				localPosition.X * settings.crownWidth + settings.crownOffsetX * scale,
				trunkBaseY
					+ trunkRange * settings.trunkHeight
					+ (localPosition.Y - trunkTopY) * settings.crownHeight
					+ settings.crownLift * scale,
				localPosition.Z * settings.crownWidth + settings.crownOffsetZ * scale
			) + jitter
			part.CFrame = basePivot * CFrame.new(newPosition) * item.cframe.Rotation
			part.Size = Vector3.new(
				quantizeSize(item.size.X * settings.crownWidth * settings.leafBlockScale * sizeVarianceFactor),
				quantizeSize(item.size.Y * settings.crownHeight * settings.leafBlockScale * sizeVarianceFactor),
				quantizeSize(item.size.Z * settings.crownWidth * settings.leafBlockScale * sizeVarianceFactor)
			)
			part.Color = LEAF_COLOR
			part.Material = Enum.Material.Plastic
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = true
			setAllSurfaces(part, Enum.SurfaceType.Studs)
			primaryPart = primaryPart or part
		end
	end

	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
			if isPreview then
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
			end
			primaryPart = primaryPart or part
		end
	end

	if primaryPart then
		model.PrimaryPart = primaryPart
	end

	if not isPreview then
		setModelAttributes(model, requestedStyle, actualStyle, scale, seed, 0, settings)
	end

	return model, actualStyle
end

local function randomMultipliersForSeed(seed, details)
	local settings = normalizeDetails(details)
	local heightMin = math.min(settings.randomHeightMin, settings.randomHeightMax)
	local heightMax = math.max(settings.randomHeightMin, settings.randomHeightMax)
	local sizeMin = math.min(settings.randomSizeMin, settings.randomSizeMax)
	local sizeMax = math.max(settings.randomSizeMin, settings.randomSizeMax)
	local rng = Random.new((seed + 104729) % 2147483000)
	local heightMultiplier = heightMin == heightMax and heightMin or rng:NextNumber(heightMin, heightMax)
	local sizeMultiplier = sizeMin == sizeMax and sizeMin or rng:NextNumber(sizeMin, sizeMax)
	return heightMultiplier, sizeMultiplier, settings
end

local function applyHeightMultiplier(model, heightMultiplier)
	if math.abs(heightMultiplier - 1) < 0.0001 then
		return
	end
	local boundingCFrame, boundingSize = model:GetBoundingBox()
	local bottomY = boundingCFrame.Position.Y - boundingSize.Y / 2
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			local position = part.Position
			local scaledY = bottomY + (position.Y - bottomY) * heightMultiplier
			part.CFrame = CFrame.new(position.X, scaledY, position.Z) * part.CFrame.Rotation
			part.Size = Vector3.new(
				part.Size.X,
				quantizeSize(part.Size.Y * heightMultiplier),
				part.Size.Z
			)
		end
	end
end

local function buildRandomizedTree(requestedStyle, baseScale, seed, details, isPreview)
	local heightMultiplier, sizeMultiplier, settings = randomMultipliersForSeed(seed, details)
	local actualScale = baseScale * sizeMultiplier
	local model, result = buildTree(requestedStyle, actualScale, seed, settings, isPreview)
	if not model then
		return nil, result
	end
	applyHeightMultiplier(model, heightMultiplier)
	if not isPreview then
		model:SetAttribute("BaseTreeScale", baseScale)
		model:SetAttribute("RandomHeightMultiplier", heightMultiplier)
		model:SetAttribute("RandomSizeMultiplier", sizeMultiplier)
	end
	return model, result
end

local function snappedPosition(position)
	local snap = snapValues[snapIndex]
	if snap <= 0 then
		return position
	end
	return Vector3.new(
		math.floor(position.X / snap + 0.5) * snap,
		position.Y,
		math.floor(position.Z / snap + 0.5) * snap
	)
end

local function positionTree(model, groundPosition, yawDegrees)
	local yaw = math.rad(yawDegrees or 0)
	model:PivotTo(CFrame.new(groundPosition) * CFrame.Angles(0, yaw, 0))
	local boundingCFrame, boundingSize = model:GetBoundingBox()
	local bottomY = boundingCFrame.Position.Y - boundingSize.Y / 2
	model:PivotTo(model:GetPivot() + Vector3.new(0, groundPosition.Y - bottomY, 0))
	if model:GetAttribute("BlockyTreeGenerated") then
		model:SetAttribute("YawDegrees", yawDegrees or 0)
	end
end

local function nextTreeName()
	generatedCounter += 1
	return string.format("BlockyTree_%03d", generatedCounter)
end

local function createPlacedTree(position, requestedStyle, scale, seed, yawDegrees, details, parent)
	local model, result = buildRandomizedTree(requestedStyle, scale, seed, details, false)
	if not model then
		return nil, result
	end
	model.Name = nextTreeName()
	model.Parent = parent or outputFolder()
	positionTree(model, position, yawDegrees)
	return model
end

local function destroyPreview()
	if previewModel then
		previewModel:Destroy()
		previewModel = nil
	end
	mouse.TargetFilter = nil
end

local function rebuildPreview()
	local previousGroundPosition = previewGroundPosition
	destroyPreview()
	if not placementActive then
		return
	end

	local model, errorMessage = buildRandomizedTree(currentStyle, treeScale, previewSeed, snapshotDetails(), true)
	if not model then
		setStatus(errorMessage, true)
		return
	end
	model.Name = "__BlockyTreePreview"
	model.Parent = Workspace

	local highlight = Instance.new("Highlight")
	highlight.Name = "PlacementPreview"
	highlight.Adornee = model
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromRGB(202, 255, 194)
	highlight.OutlineTransparency = 0.1
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = model

	previewModel = model
	mouse.TargetFilter = previewModel
	if previousGroundPosition then
		positionTree(previewModel, previousGroundPosition, previewYaw)
	end
end

local function schedulePreviewRefresh()
	if not placementActive or not livePreview then
		return
	end
	previewRevision += 1
	local revision = previewRevision
	task.delay(0.08, function()
		if placementActive and livePreview and revision == previewRevision then
			rebuildPreview()
		end
	end)
end

local function currentMousePosition()
	if not mouse.Target then
		return nil
	end
	return snappedPosition(mouse.Hit.Position)
end

local function updatePreviewPosition()
	if not placementActive or previewPinned or not previewModel then
		return
	end
	local position = currentMousePosition()
	if position then
		previewGroundPosition = position
		positionTree(previewModel, position, previewYaw)
	end
end

local function prepareNextPreview()
	previewPinned = false
	previewSeed = nextSeed()
	previewYaw = yawForSeed(previewSeed)
	rebuildPreview()
	updatePreviewPosition()
end

local function stopPlacement(deactivatePlugin)
	if not placementActive then
		return
	end
	placementActive = false
	previewPinned = false
	previewGroundPosition = nil
	if mouseMoveConnection then
		mouseMoveConnection:Disconnect()
		mouseMoveConnection = nil
	end
	if mouseDownConnection then
		mouseDownConnection:Disconnect()
		mouseDownConnection = nil
	end
	destroyPreview()
	if deactivatePlugin then
		plugin:Deactivate()
	end
	setStatus("配置モードを終了しました")
	updateUI()
end

local function startPlacement()
	if placementActive then
		stopPlacement(true)
		return
	end

	placementActive = true
	previewPinned = false
	previewGroundPosition = nil
	previewSeed = nextSeed()
	previewYaw = yawForSeed(previewSeed)
	plugin:Activate(true)
	rebuildPreview()

	mouseMoveConnection = mouse.Move:Connect(updatePreviewPosition)
	mouseDownConnection = mouse.Button1Down:Connect(function()
		if previewPinned then
			return
		end
		local position = currentMousePosition()
		if not position then
			setStatus("地面にカーソルを合わせてください", true)
			return
		end

		ChangeHistoryService:SetWaypoint("Before Place Blocky Tree")
		local model, errorMessage = createPlacedTree(
			position,
			currentStyle,
			treeScale,
			previewSeed,
			previewYaw,
			snapshotDetails(),
			outputFolder()
		)
		if not model then
			setStatus(errorMessage, true)
			return
		end
		Selection:Set({ model })
		ChangeHistoryService:SetWaypoint("Place Blocky Tree")
		setStatus("プレビューと同じ木を配置しました。続けてクリックできます。")
		prepareNextPreview()
	end)

	setStatus("地面をクリックして配置。設定変更はプレビューへ即時反映されます。")
	updateUI()
end

local function selectedPlacementPosition(instance)
	if instance:IsA("BasePart") then
		return instance.CFrame:PointToWorldSpace(Vector3.new(0, instance.Size.Y / 2, 0))
	end
	if instance:IsA("Model") then
		local boundingCFrame, boundingSize = instance:GetBoundingBox()
		return boundingCFrame.Position + Vector3.new(0, boundingSize.Y / 2, 0)
	end
	return nil
end

local function generateAtSelection()
	stopPlacement(true)
	local selected = Selection:Get()
	if #selected == 0 then
		setStatus("PartまたはModelを1つ選択してください", true)
		return
	end

	local position = selectedPlacementPosition(selected[1])
	if not position then
		setStatus("選択対象の位置を取得できません", true)
		return
	end

	local seed = nextSeed()
	local yaw = yawForSeed(seed)
	ChangeHistoryService:SetWaypoint("Before Generate Blocky Tree")
	local model, errorMessage = createPlacedTree(
		position,
		currentStyle,
		treeScale,
		seed,
		yaw,
		snapshotDetails(),
		outputFolder()
	)
	if not model then
		setStatus(errorMessage, true)
		return
	end
	Selection:Set({ model })
	ChangeHistoryService:SetWaypoint("Generate Blocky Tree")
	setStatus("選択位置に木を生成しました")
end

local function generateForest()
	stopPlacement(true)
	local selected = Selection:Get()
	if #selected == 0 or not selected[1]:IsA("BasePart") then
		setStatus("森を生成する地面Partを選択してください", true)
		return
	end

	local groundPart = selected[1]
	local forestFolder = Instance.new("Folder")
	forestFolder.Name = "BlockyForest_" .. tostring(DateTime.now().UnixTimestampMillis)
	forestFolder.Parent = outputFolder()

	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Include
	raycastParams.FilterDescendantsInstances = { groundPart }
	raycastParams.IgnoreWater = false

	local placedPositions = {}
	local createdTrees = {}
	local attempts = 0
	local maxAttempts = math.max(forestCount * 80, 200)
	local marginX = math.min(4, groundPart.Size.X * 0.1)
	local marginZ = math.min(4, groundPart.Size.Z * 0.1)
	local details = snapshotDetails()

	ChangeHistoryService:SetWaypoint("Before Generate Blocky Forest")

	while #createdTrees < forestCount and attempts < maxAttempts do
		attempts += 1
		local localX = randomSource:NextNumber(
			-groundPart.Size.X / 2 + marginX,
			groundPart.Size.X / 2 - marginX
		)
		local localZ = randomSource:NextNumber(
			-groundPart.Size.Z / 2 + marginZ,
			groundPart.Size.Z / 2 - marginZ
		)
		local rayOrigin = groundPart.CFrame:PointToWorldSpace(
			Vector3.new(localX, groundPart.Size.Y / 2 + 20, localZ)
		)
		local rayDirection = -groundPart.CFrame.UpVector * (groundPart.Size.Y + 40)
		local result = Workspace:Raycast(rayOrigin, rayDirection, raycastParams)

		if result then
			local candidate = result.Position
			local clear = true
			for _, existing in ipairs(placedPositions) do
				local delta = Vector2.new(candidate.X - existing.X, candidate.Z - existing.Z)
				if delta.Magnitude < minimumSpacing then
					clear = false
					break
				end
			end

			if clear then
				local seed = nextSeed()
				local tree = createPlacedTree(
					candidate,
					currentStyle,
					treeScale,
					seed,
					yawForSeed(seed),
					details,
					forestFolder
				)
				if tree then
					table.insert(placedPositions, candidate)
					table.insert(createdTrees, tree)
				end
			end
		end

		if attempts % 40 == 0 then
			task.wait()
		end
	end

	if #createdTrees == 0 then
		forestFolder:Destroy()
		setStatus("配置できませんでした。範囲か間隔を確認してください。", true)
		return
	end

	Selection:Set(createdTrees)
	ChangeHistoryService:SetWaypoint("Generate Blocky Forest")
	if #createdTrees < forestCount then
		setStatus(
			string.format("%d/%d本を配置しました。間隔を小さくすると増やせます。", #createdTrees, forestCount),
			true
		)
	else
		setStatus(string.format("森を生成しました: %d本", #createdTrees))
	end
end

local function generatedTreeAncestor(instance)
	local current = instance
	while current and current ~= Workspace do
		if current:IsA("Model") and current:GetAttribute("BlockyTreeGenerated") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function selectedGeneratedTrees()
	local seen = {}
	local targets = {}
	for _, instance in ipairs(Selection:Get()) do
		local model = generatedTreeAncestor(instance)
		if model and not seen[model] then
			seen[model] = true
			table.insert(targets, model)
		end
	end
	return targets
end

local function detailsFromModel(model)
	local result = {}
	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		local value = model:GetAttribute("Advanced_" .. definition.key)
		if type(value) ~= "number" then
			value = definition.default
		end
		result[definition.key] = clampDetailValue(definition.key, value)
	end
	return result
end

local function groundPositionOf(model)
	local boundingCFrame, boundingSize = model:GetBoundingBox()
	return Vector3.new(
		model:GetPivot().Position.X,
		boundingCFrame.Position.Y - boundingSize.Y / 2,
		model:GetPivot().Position.Z
	)
end

local function replaceGeneratedTree(oldModel, requestedStyle, scale, seed, yaw, details)
	local oldName = oldModel.Name
	local parent = oldModel.Parent
	local position = groundPositionOf(oldModel)
	local newModel, errorMessage = buildRandomizedTree(requestedStyle, scale, seed, details, false)
	if not newModel then
		return nil, errorMessage
	end
	oldModel.Name = oldName .. "_Replacing"
	newModel.Name = oldName
	newModel.Parent = parent
	positionTree(newModel, position, yaw)
	oldModel:Destroy()
	return newModel
end

local function regenerateSelected()
	stopPlacement(true)
	local targets = selectedGeneratedTrees()
	if #targets == 0 then
		setStatus("このプラグインで生成した木を選択してください", true)
		return
	end

	ChangeHistoryService:SetWaypoint("Before Regenerate Blocky Trees")
	local replacements = {}
	for _, oldModel in ipairs(targets) do
		local requestedStyle = oldModel:GetAttribute("RequestedStyleIndex") or oldModel:GetAttribute("StyleIndex") or 0
		local previousSizeMultiplier = oldModel:GetAttribute("RandomSizeMultiplier") or 1
		local scale = oldModel:GetAttribute("BaseTreeScale")
			or ((oldModel:GetAttribute("TreeScale") or 1) / previousSizeMultiplier)
		local yaw = oldModel:GetAttribute("YawDegrees") or 0
		local details = detailsFromModel(oldModel)
		details.randomHeightMin = detailValues.randomHeightMin
		details.randomHeightMax = detailValues.randomHeightMax
		details.randomSizeMin = detailValues.randomSizeMin
		details.randomSizeMax = detailValues.randomSizeMax
		local replacement, errorMessage = replaceGeneratedTree(
			oldModel,
			requestedStyle,
			scale,
			nextSeed(),
			yaw,
			details
		)
		if replacement then
			table.insert(replacements, replacement)
		else
			setStatus(errorMessage, true)
		end
	end
	if #replacements > 0 then
		Selection:Set(replacements)
		ChangeHistoryService:SetWaypoint("Regenerate Blocky Trees")
		setStatus(string.format("%d本を現在の高さ・サイズ範囲で再生成しました", #replacements))
	end
end

local function setManagerInfo(text, isError)
	managerInfoLabel.Text = text
	managerInfoLabel.TextColor3 = isError and Color3.fromRGB(255, 166, 158) or COLORS.muted
	managerInfoLabel.BackgroundColor3 = isError and Color3.fromRGB(72, 42, 42) or COLORS.panel
end

local function collectGeneratedTrees()
	local trees = {}
	for _, descendant in ipairs(Workspace:GetDescendants()) do
		if descendant:IsA("Model") and descendant:GetAttribute("BlockyTreeGenerated") then
			table.insert(trees, descendant)
		end
	end
	table.sort(trees, function(a, b)
		local aPath = a:GetFullName()
		local bPath = b:GetFullName()
		return aPath < bPath
	end)
	return trees
end

local function updateManagerSelectionHighlight()
	local selectedSet = {}
	for _, tree in ipairs(selectedGeneratedTrees()) do
		selectedSet[tree] = true
	end
	for tree, row in pairs(managerRows) do
		if not tree.Parent or not row.Parent then
			managerRows[tree] = nil
		else
			local selected = selectedSet[tree] == true
			row.BackgroundColor3 = selected and COLORS.accent or COLORS.panel
			local stroke = row:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = selected and COLORS.accentHover or COLORS.border
			end
		end
	end
	local count = 0
	for _ in pairs(selectedSet) do
		count += 1
	end
	if count > 0 then
		setManagerInfo(string.format("%d本を選択中", count))
	elseif managerActive then
		setManagerInfo("一覧から木を選択してください")
	end
end

local function focusGeneratedTrees(trees)
	if #trees == 0 then
		setManagerInfo("カメラを移動する木を選択してください", true)
		return
	end
	local minimum = Vector3.new(math.huge, math.huge, math.huge)
	local maximum = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, tree in ipairs(trees) do
		if tree.Parent then
			local boundingCFrame, boundingSize = tree:GetBoundingBox()
			local half = boundingSize / 2
			for _, x in ipairs({ -1, 1 }) do
				for _, y in ipairs({ -1, 1 }) do
					for _, z in ipairs({ -1, 1 }) do
						local corner = boundingCFrame:PointToWorldSpace(Vector3.new(
							half.X * x,
							half.Y * y,
							half.Z * z
						))
						minimum = Vector3.new(
							math.min(minimum.X, corner.X),
							math.min(minimum.Y, corner.Y),
							math.min(minimum.Z, corner.Z)
						)
						maximum = Vector3.new(
							math.max(maximum.X, corner.X),
							math.max(maximum.Y, corner.Y),
							math.max(maximum.Z, corner.Z)
						)
					end
				end
			end
		end
	end
	if minimum.X == math.huge then
		setManagerInfo("対象の位置を取得できませんでした", true)
		return
	end
	local center = (minimum + maximum) / 2
	local size = maximum - minimum
	size = Vector3.new(
		math.max(size.X, 4),
		math.max(size.Y, 4),
		math.max(size.Z, 4)
	) * 1.15
	local camera = Workspace.CurrentCamera
	if camera then
		camera:ZoomToExtents(CFrame.new(center), size)
		camera.Focus = CFrame.new(center)
		setManagerInfo(string.format("%d本が見える位置へ移動しました", #trees))
	else
		setManagerInfo("Studioのカメラを取得できませんでした", true)
	end
end

local function selectManagerTrees(trees)
	Selection:Set(trees)
	updateManagerSelectionHighlight()
end

local function toggleManagerTreeSelection(tree)
	local controlHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	if not controlHeld then
		selectManagerTrees({ tree })
		return
	end

	local currentTrees = selectedGeneratedTrees()
	local newSelection = {}
	local alreadySelected = false
	for _, currentTree in ipairs(currentTrees) do
		if currentTree == tree then
			alreadySelected = true
		else
			table.insert(newSelection, currentTree)
		end
	end
	if not alreadySelected then
		table.insert(newSelection, tree)
	end
	selectManagerTrees(newSelection)
end

local lastManagerClickTree = nil
local lastManagerClickTime = 0

local function makeManagerHeader(text, trees)
	local header = Instance.new("TextButton")
	header.AutoButtonColor = false
	header.BackgroundColor3 = COLORS.field
	header.Size = UDim2.new(1, 0, 0, 32)
	header.Font = Enum.Font.GothamBold
	header.Text = "▼  " .. text .. "  (" .. tostring(#trees) .. "本)"
	header.TextColor3 = COLORS.text
	header.TextSize = 12
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = managerList
	applyCorner(header, 5)
	header.Activated:Connect(function()
		selectManagerTrees(trees)
	end)
	return header
end

local function makeManagerTreeRow(tree)
	local row = Instance.new("TextButton")
	row.AutoButtonColor = false
	row.BackgroundColor3 = COLORS.panel
	row.Size = UDim2.new(1, 0, 0, 52)
	row.Font = Enum.Font.Gotham
	row.TextColor3 = COLORS.text
	row.TextSize = 11
	row.TextWrapped = true
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextYAlignment = Enum.TextYAlignment.Center
	local styleName = tree:GetAttribute("StyleName") or "不明なスタイル"
	local heightMultiplier = tree:GetAttribute("RandomHeightMultiplier") or 1
	local sizeMultiplier = tree:GetAttribute("RandomSizeMultiplier") or 1
	row.Text = string.format(
		"  └ %s\n     %s  •  高さ %.2f  •  サイズ %.2f",
		tree.Name,
		styleName,
		heightMultiplier,
		sizeMultiplier
	)
	row.Parent = managerList
	applyCorner(row, 5)
	applyStroke(row)
	managerRows[tree] = row

	row.Activated:Connect(function()
		local now = os.clock()
		local doubleClick = lastManagerClickTree == tree and now - lastManagerClickTime <= 0.35
		lastManagerClickTree = tree
		lastManagerClickTime = now
		toggleManagerTreeSelection(tree)
		if doubleClick then
			focusGeneratedTrees({ tree })
		end
	end)
end

local function refreshManager()
	for _, child in ipairs(managerList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	managerRows = {}

	local trees = collectGeneratedTrees()
	local output = Workspace:FindFirstChild("GeneratedBlockyTrees")
	local forestGroups = {}
	local standalone = {}

	for _, tree in ipairs(trees) do
		local parent = tree.Parent
		if output and parent and parent:IsA("Folder") and parent.Parent == output then
			forestGroups[parent] = forestGroups[parent] or {}
			table.insert(forestGroups[parent], tree)
		else
			table.insert(standalone, tree)
		end
	end

	local forests = {}
	for folder in pairs(forestGroups) do
		table.insert(forests, folder)
	end
	table.sort(forests, function(a, b)
		return a.Name < b.Name
	end)

	for _, folder in ipairs(forests) do
		local groupTrees = forestGroups[folder]
		table.sort(groupTrees, function(a, b)
			return a.Name < b.Name
		end)
		makeManagerHeader(folder.Name, groupTrees)
		for _, tree in ipairs(groupTrees) do
			makeManagerTreeRow(tree)
		end
	end

	if #standalone > 0 then
		makeManagerHeader("単体の木", standalone)
		for _, tree in ipairs(standalone) do
			makeManagerTreeRow(tree)
		end
	end

	if #trees == 0 then
		local empty = makeLabel(managerList, "生成済みの木はありません", 60, 12, COLORS.muted)
		empty.TextXAlignment = Enum.TextXAlignment.Center
		empty.TextYAlignment = Enum.TextYAlignment.Center
	end

	managerSummaryLabel.Text = string.format("森 %d件・木 %d本", #forests, #trees)
	updateManagerSelectionHighlight()
end

local function scheduleManagerRefresh()
	managerRefreshRevision += 1
	local revision = managerRefreshRevision
	task.delay(0.12, function()
		if managerActive and revision == managerRefreshRevision then
			refreshManager()
		end
	end)
end

local function switchMainTab(showManager)
	managerActive = showManager
	if managerActive then
		stopPlacement(true)
	end
	scroll.Visible = not managerActive
	managerPanel.Visible = managerActive
	generationTabButton.BackgroundColor3 = managerActive and COLORS.panel or COLORS.accent
	managerTabButton.BackgroundColor3 = managerActive and COLORS.accent or COLORS.panel
	if managerActive then
		refreshManager()
	end
end

local function deleteSelectedManagedTrees()
	local targets = selectedGeneratedTrees()
	if #targets == 0 then
		setManagerInfo("削除する木を選択してください", true)
		return
	end
	if not managerDeleteArmed then
		managerDeleteArmed = true
		managerDeleteButton.Text = "もう一度押して削除"
		managerDeleteButton.BackgroundColor3 = COLORS.danger
		setManagerInfo(string.format("%d本を削除します。もう一度押してください。", #targets), true)
		task.delay(3, function()
			if managerDeleteArmed then
				managerDeleteArmed = false
				managerDeleteButton.Text = "削除"
				managerDeleteButton.BackgroundColor3 = COLORS.panel
			end
		end)
		return
	end

	managerDeleteArmed = false
	managerDeleteButton.Text = "削除"
	ChangeHistoryService:SetWaypoint("Before Delete Managed Blocky Trees")
	for _, tree in ipairs(targets) do
		if tree.Parent then
			tree:Destroy()
		end
	end
	Selection:Set({})
	ChangeHistoryService:SetWaypoint("Delete Managed Blocky Trees")
	setManagerInfo(string.format("%d本を削除しました。Undoで戻せます。", #targets))
	refreshManager()
end

local function loadSettingsFromSelection()
	local targets = selectedGeneratedTrees()
	if #targets == 0 then
		setStatus("設定を読み込む生成済みの木を選択してください", true)
		return
	end
	local model = targets[1]
	currentStyle = model:GetAttribute("RequestedStyleIndex") or model:GetAttribute("StyleIndex") or 0
	local previousSizeMultiplier = model:GetAttribute("RandomSizeMultiplier") or 1
	treeScale = math.clamp(
		model:GetAttribute("BaseTreeScale") or ((model:GetAttribute("TreeScale") or 1) / previousSizeMultiplier),
		0.4,
		3
	)
	detailValues = detailsFromModel(model)
	previewSeed = model:GetAttribute("Seed") or previewSeed
	previewYaw = model:GetAttribute("YawDegrees") or yawForSeed(previewSeed)
	updateUI()
	schedulePreviewRefresh()
	setStatus("選択した木から詳細設定を読み込みました")
end

local function applySettingsToSelection()
	stopPlacement(true)
	local targets = selectedGeneratedTrees()
	if #targets == 0 then
		setStatus("現在の設定を適用する木を選択してください", true)
		return
	end

	ChangeHistoryService:SetWaypoint("Before Apply Blocky Tree Settings")
	local replacements = {}
	local details = snapshotDetails()
	for _, oldModel in ipairs(targets) do
		local seed = oldModel:GetAttribute("Seed") or nextSeed()
		local yaw = oldModel:GetAttribute("YawDegrees") or yawForSeed(seed)
		local replacement, errorMessage = replaceGeneratedTree(
			oldModel,
			currentStyle,
			treeScale,
			seed,
			yaw,
			details
		)
		if replacement then
			table.insert(replacements, replacement)
		else
			setStatus(errorMessage, true)
		end
	end
	if #replacements > 0 then
		Selection:Set(replacements)
		ChangeHistoryService:SetWaypoint("Apply Blocky Tree Settings")
		setStatus(string.format("%d本へ現在の詳細設定を適用しました", #replacements))
	end
end

local function changeDetailValue(key, value, refreshField)
	detailValues[key] = clampDetailValue(key, value)
	local pairedKey = nil
	if key == "randomHeightMin" and detailValues.randomHeightMin > detailValues.randomHeightMax then
		pairedKey = "randomHeightMax"
		detailValues.randomHeightMax = detailValues.randomHeightMin
	elseif key == "randomHeightMax" and detailValues.randomHeightMax < detailValues.randomHeightMin then
		pairedKey = "randomHeightMin"
		detailValues.randomHeightMin = detailValues.randomHeightMax
	elseif key == "randomSizeMin" and detailValues.randomSizeMin > detailValues.randomSizeMax then
		pairedKey = "randomSizeMax"
		detailValues.randomSizeMax = detailValues.randomSizeMin
	elseif key == "randomSizeMax" and detailValues.randomSizeMax < detailValues.randomSizeMin then
		pairedKey = "randomSizeMin"
		detailValues.randomSizeMin = detailValues.randomSizeMax
	end
	if refreshField then
		local definition = DETAIL_BY_KEY[key]
		uiUpdating = true
		detailControls[key].field.Text = formatDetailValue(definition, detailValues[key], false)
		if pairedKey then
			local pairedDefinition = DETAIL_BY_KEY[pairedKey]
			detailControls[pairedKey].field.Text =
				formatDetailValue(pairedDefinition, detailValues[pairedKey], false)
		end
		uiUpdating = false
	end
	updateSliderVisual(key)
	if pairedKey then
		updateSliderVisual(pairedKey)
	end
	schedulePreviewRefresh()
end

local function sliderValueFromDelta(definition, startValue, deltaPixels, width)
	if width <= 0 then
		return startValue
	end
	local startRatio = (startValue - definition.min) / (definition.max - definition.min)
	local ratio = math.clamp(startRatio + deltaPixels / width, 0, 1)
	local value = definition.min + (definition.max - definition.min) * ratio
	return math.clamp(roundToStep(value, definition.step), definition.min, definition.max)
end

local function sliderValueFromPointer(definition, sliderButton, pointerX)
	local width = sliderButton.AbsoluteSize.X
	if width <= 0 then
		return nil
	end
	local ratio = math.clamp((pointerX - sliderButton.AbsolutePosition.X) / width, 0, 1)
	local value = definition.min + (definition.max - definition.min) * ratio
	return math.clamp(roundToStep(value, definition.step), definition.min, definition.max)
end

local activeSliderDrag = nil

local function stopActiveSliderDrag()
	if activeSliderDrag then
		activeSliderDrag.controls.knob.BackgroundColor3 = COLORS.text
	end
	activeSliderDrag = nil
end

local function moveActiveSliderBy(deltaX)
	local drag = activeSliderDrag
	if not drag or deltaX == 0 then
		return
	end
	local width = drag.controls.sliderButton.AbsoluteSize.X
	if width <= 0 then
		return
	end
	drag.pixelOffset += deltaX
	local value = sliderValueFromDelta(drag.definition, drag.startValue, drag.pixelOffset, width)
	changeDetailValue(drag.key, value, true)
end

local function beginSliderDrag(key, definition, controls, pointerX, pressInput)
	stopActiveSliderDrag()
	local clickedValue = sliderValueFromPointer(definition, controls.sliderButton, pointerX)
	if clickedValue then
		changeDetailValue(key, clickedValue, true)
	end
	activeSliderDrag = {
		key = key,
		definition = definition,
		controls = controls,
		startValue = detailValues[key],
		pixelOffset = 0,
		lastPointerX = nil,
		pressInput = pressInput,
	}
	controls.knob.BackgroundColor3 = COLORS.accentHover
end

local function handleActiveSliderMovement(input)
	local drag = activeSliderDrag
	if not drag then
		return
	end
	local isMouseMovement = input.UserInputType == Enum.UserInputType.MouseMovement
	local isActiveTouch = input.UserInputType == Enum.UserInputType.Touch and input == drag.pressInput
	if not isMouseMovement and not isActiveTouch then
		return
	end
	if drag.pressInput and drag.pressInput.UserInputState == Enum.UserInputState.End then
		stopActiveSliderDrag()
		return
	end
	local pointerX = input.Position.X
	if drag.lastPointerX then
		moveActiveSliderBy(pointerX - drag.lastPointerX)
	end
	if activeSliderDrag then
		activeSliderDrag.lastPointerX = pointerX
	end
end

for _, definition in ipairs(DETAIL_DEFINITIONS) do
	local key = definition.key
	local controls = detailControls[key]

	controls.sliderButton.MouseButton1Up:Connect(function()
		if activeSliderDrag and activeSliderDrag.controls == controls then
			stopActiveSliderDrag()
		end
	end)

	controls.sliderButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			beginSliderDrag(key, definition, controls, input.Position.X, input)
			input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End
					and activeSliderDrag
					and activeSliderDrag.pressInput == input
				then
					stopActiveSliderDrag()
				end
			end)
		end
	end)

	controls.sliderButton.InputChanged:Connect(handleActiveSliderMovement)

	controls.sliderButton.MouseEnter:Connect(function()
		controls.knob.BackgroundColor3 = COLORS.accentHover
	end)
	controls.sliderButton.MouseLeave:Connect(function()
		if not activeSliderDrag or activeSliderDrag.controls ~= controls then
			controls.knob.BackgroundColor3 = COLORS.text
		end
	end)

	controls.field:GetPropertyChangedSignal("Text"):Connect(function()
		if uiUpdating then
			return
		end
		local entered = tonumber(controls.field.Text)
		if entered then
			if definition.percent then
				entered /= 100
			end
			detailValues[key] = math.clamp(entered, definition.min, definition.max)
			updateSliderVisual(key)
			schedulePreviewRefresh()
		end
	end)
	controls.field.FocusLost:Connect(function()
		local entered = tonumber(controls.field.Text)
		if entered then
			if definition.percent then
				entered /= 100
			end
			changeDetailValue(key, entered, false)
		end
		controls.field.Text = formatDetailValue(definition, detailValues[key], false)
	end)
end

UserInputService.InputChanged:Connect(function(input)
	handleActiveSliderMovement(input)
end)

UserInputService.InputEnded:Connect(function(input)
	local drag = activeSliderDrag
	if not drag then
		return
	end
	if input == drag.pressInput then
		stopActiveSliderDrag()
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		stopActiveSliderDrag()
	end
end)

UserInputService.WindowFocusReleased:Connect(stopActiveSliderDrag)

styleButton.Activated:Connect(function()
	currentStyle += 1
	if currentStyle > #STYLE_DEFINITIONS then
		currentStyle = 0
	end
	previewSeed = nextSeed()
	previewYaw = yawForSeed(previewSeed)
	schedulePreviewRefresh()
	updateUI()
end)

scaleMinus.Activated:Connect(function()
	treeScale = math.max(0.4, math.floor((treeScale - 0.1) * 10 + 0.5) / 10)
	schedulePreviewRefresh()
	updateUI()
end)

scalePlus.Activated:Connect(function()
	treeScale = math.min(3, math.floor((treeScale + 0.1) * 10 + 0.5) / 10)
	schedulePreviewRefresh()
	updateUI()
end)

countMinus.Activated:Connect(function()
	forestCount = math.max(1, forestCount - 5)
	updateUI()
end)

countPlus.Activated:Connect(function()
	forestCount = math.min(300, forestCount + 5)
	updateUI()
end)

spacingMinus.Activated:Connect(function()
	minimumSpacing = math.max(4, minimumSpacing - 1)
	updateUI()
end)

spacingPlus.Activated:Connect(function()
	minimumSpacing = math.min(100, minimumSpacing + 1)
	updateUI()
end)

snapButton.Activated:Connect(function()
	snapIndex = snapIndex % #snapValues + 1
	updatePreviewPosition()
	updateUI()
end)

rotationButton.Activated:Connect(function()
	randomRotation = not randomRotation
	previewYaw = yawForSeed(previewSeed)
	schedulePreviewRefresh()
	updateUI()
end)

livePreviewButton.Activated:Connect(function()
	livePreview = not livePreview
	if livePreview and placementActive then
		rebuildPreview()
	end
	updateUI()
end)

previewNowButton.Activated:Connect(function()
	if not placementActive then
		startPlacement()
		return
	end

	if previewPinned then
		previewPinned = false
		updatePreviewPosition()
		setStatus("プレビューをマウス追従へ戻しました")
	else
		updatePreviewPosition()
		if not previewGroundPosition then
			setStatus("先にビューポート上でプレビュー位置を決めてください", true)
			return
		end
		previewPinned = true
		setStatus("プレビューを現在位置に固定しました。スライダー調整中も移動しません。")
	end
	updateUI()
end)

rerollButton.Activated:Connect(function()
	previewSeed = nextSeed()
	previewYaw = yawForSeed(previewSeed)
	if placementActive then
		rebuildPreview()
		updatePreviewPosition()
	end
	setStatus("次に生成する木の形を再抽選しました")
end)

randomizeButton.Activated:Connect(function()
	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		local value
		if string.sub(definition.key, 1, 6) == "random" then
			value = detailValues[definition.key]
		elseif definition.key == "leafDensity" then
			value = randomSource:NextNumber(0.55, 1)
		elseif definition.key == "crownLift" or definition.key == "crownOffsetX" or definition.key == "crownOffsetZ" then
			value = randomSource:NextNumber(math.max(definition.min, -2), math.min(definition.max, 2))
		elseif definition.key == "trunkTaper" then
			value = randomSource:NextNumber(0, 0.4)
		else
			local center = definition.default
			local radius = (definition.max - definition.min) * 0.22
			value = randomSource:NextNumber(
				math.max(definition.min, center - radius),
				math.min(definition.max, center + radius)
			)
		end
		detailValues[definition.key] = clampDetailValue(definition.key, value)
	end
	previewSeed = nextSeed()
	previewYaw = yawForSeed(previewSeed)
	updateUI()
	schedulePreviewRefresh()
	setStatus("詳細パラメーターをランダム化しました")
end)

resetButton.Activated:Connect(function()
	for _, definition in ipairs(DETAIL_DEFINITIONS) do
		detailValues[definition.key] = definition.default
	end
	updateUI()
	schedulePreviewRefresh()
	setStatus("詳細パラメーターを初期値へ戻しました")
end)

advancedToggle.Activated:Connect(function()
	advancedFrame.Visible = not advancedFrame.Visible
	advancedToggle.Text = advancedFrame.Visible and "詳細設定モード ▲" or "詳細設定モード ▼"
end)

placementButton.Activated:Connect(startPlacement)
selectionButton.Activated:Connect(generateAtSelection)
forestButton.Activated:Connect(generateForest)
regenerateButton.Activated:Connect(regenerateSelected)
loadSelectedButton.Activated:Connect(loadSettingsFromSelection)
applySelectedButton.Activated:Connect(applySettingsToSelection)

generationTabButton.Activated:Connect(function()
	switchMainTab(false)
end)

managerTabButton.Activated:Connect(function()
	switchMainTab(true)
end)

managerRefreshButton.Activated:Connect(refreshManager)
managerFocusButton.Activated:Connect(function()
	focusGeneratedTrees(selectedGeneratedTrees())
end)
managerRegenerateButton.Activated:Connect(function()
	regenerateSelected()
	scheduleManagerRefresh()
end)
managerDeleteButton.Activated:Connect(deleteSelectedManagedTrees)

Selection.SelectionChanged:Connect(function()
	if managerActive then
		updateManagerSelectionHighlight()
	end
end)

local managedOutputFolder = outputFolder()
managedOutputFolder.DescendantAdded:Connect(scheduleManagerRefresh)
managedOutputFolder.DescendantRemoving:Connect(scheduleManagerRefresh)

toolbarButton.Click:Connect(function()
	widget.Enabled = not widget.Enabled
	toolbarButton:SetActive(widget.Enabled)
end)

widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toolbarButton:SetActive(widget.Enabled)
	if not widget.Enabled then
		stopPlacement(true)
	end
end)

plugin.Deactivation:Connect(function()
	stopPlacement(false)
end)

plugin.Unloading:Connect(function()
	stopPlacement(false)
end)

switchMainTab(false)
updateUI()
