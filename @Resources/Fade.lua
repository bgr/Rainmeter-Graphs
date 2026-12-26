-- Fades every graph with its usage, and the values in the Texts option, which have no graph. Update sets the target once
-- per second, TimerFade calls Step for the animation frames in between.

-- A redraw of the skin takes about 3 ms, so slow fades get fewer frames. They still go through every alpha value.
local SLOW_FRAME_TIME = 0.03
local FAST_FRAME_MIN_CHANGE = 4  -- of 255
local FADE_TIME = 1  -- the time between updates, a shorter fade would pause before the next one
local JUMP_FADE_TIME = 0.3
local MIN_RISE = 0.1  -- so that a small lasting increase shows up eventually

local idleOpacity, valueIdleOpacity, hoverOpacity, idleUsage, backgroundUsage, busyUsage, jumpUsage
-- Part of a drop in usage that is applied per update
local fallRate

local LoadGraphs
local graphs = {}

-- Indexed like graphs, opacities are from 0 to 1
local smoothUsages = {}
local startOpacities, targetOpacities = {}, {}
local startBackgroundOpacities, targetBackgroundOpacities = {}, {}
-- 0 at IdleUsage, 1 at BusyUsage. Unlike the opacity, it doesn't change while hovering.
local startLevels, targetLevels = {}, {}
local fadeTimes = {}
local startTime
local lastFrameTime = 0
local isHovering = false
-- What the meters have now, to update only the ones that change
local shownAlphas, shownBackgroundAlphas, shownValueColors = {}, {}, {}
-- At full opacity
local backgroundColors = {}
-- Colors of the value, spread evenly over the levels
local valueColors = {}

function Initialize()
	LoadGraphs = dofile(SKIN:GetVariable('@') .. 'Graphs.lua')
	idleOpacity = tonumber(SKIN:GetVariable('GraphIdleOpacity')) / 100
	valueIdleOpacity = tonumber(SKIN:GetVariable('ValueIdleOpacity')) / 100
	hoverOpacity = tonumber(SKIN:GetVariable('GraphHoverOpacity')) / 100
	idleUsage = SELF:GetNumberOption('IdleUsage')
	backgroundUsage = SELF:GetNumberOption('BackgroundUsage')
	busyUsage = SELF:GetNumberOption('BusyUsage')
	jumpUsage = SELF:GetNumberOption('JumpUsage')
	fallRate = 1 - math.exp(-1 / SELF:GetNumberOption('FadeOutTime'))
end

local function Lerp(from, to, t)
	return from + (to - from) * math.max(0, math.min(1, t))
end

-- Returns the opacity of the graph and of its background, and the level. os.clock returns wall time on Windows.
local function GetOpacities(i)
	local t = (os.clock() - startTime) / fadeTimes[i]
	return Lerp(startOpacities[i], targetOpacities[i], t),
		Lerp(startBackgroundOpacities[i], targetBackgroundOpacities[i], t),
		Lerp(startLevels[i], targetLevels[i], t)
end

local function Round(value)
	return math.floor(value + 0.5)
end

local function ReadColor(graph, meterSuffix, option)
	local value = SKIN:GetMeter('Meter' .. graph.name .. meterSuffix):GetOption(option)
	local r, g, b, a = value:match('(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*,?%s*(%d*)')
	r, g, b, a = tonumber(r), tonumber(g), tonumber(b), tonumber(a) or 255
	if not r then return nil end
	return { r, g, b, a, rgb = string.format('%d,%d,%d,', r, g, b), brightest = math.max(r, g, b), alpha = a }
end

-- WarningColor and BusyColor are optional options of the value
local function ReadValueColors(graph)
	local colors = {}
	for _, option in ipairs({ 'FontColor', 'WarningColor', 'BusyColor' }) do
		colors[#colors + 1] = ReadColor(graph, 'Value', option)
	end
	return colors
end

local function GetValueColor(i, level)
	local colors = valueColors[i]
	local position = 1 + level * (#colors - 1)
	local index = math.floor(position)
	local from, to = colors[index], colors[index + 1] or colors[index]
	local color = {}
	for channel = 1, 4 do
		color[channel] = Lerp(from[channel], to[channel], position - index)
	end
	return { Round(color[1]), Round(color[2]), Round(color[3]), Round(color[4] * Lerp(valueIdleOpacity, 1, level)) }
end

local function GetMaxDifference(color, otherColor)
	local maxDifference = 0
	for channel = 1, 4 do
		maxDifference = math.max(maxDifference, math.abs(color[channel] - otherColor[channel]))
	end
	return maxDifference
end

-- Windows blends 8-bit premultiplied colors. When the alpha rises but the color multiplied by it still rounds to the
-- same value, the pixel gets darker, so a fade through every alpha flickers. Use only the alphas where the color changes
-- too.
local function GetBackgroundAlpha(i, opacity)
	local color = backgroundColors[i]
	local alpha = color.alpha * opacity
	if color.brightest > 0 then
		alpha = Round(alpha * color.brightest / 255) * 255 / color.brightest
	end
	return Round(alpha)
end

local function SetMeterOption(graph, meterSuffix, option, value)
	local meter = 'Meter' .. graph.name .. meterSuffix
	SKIN:Bang('!SetOption', meter, option, value)
	SKIN:Bang('!UpdateMeter', meter)
end

-- Returns false and leaves the meters alone when no alpha would change by at least minChange
local function ApplyOpacities(minChange)
	local alphas, backgroundAlphas, newValueColors = {}, {}, {}
	local maxChange = 0
	for i, graph in ipairs(graphs) do
		local opacity, backgroundOpacity, level = GetOpacities(i)
		if not graph.isText then
			alphas[i] = Round(opacity * 255)
			backgroundAlphas[i] = GetBackgroundAlpha(i, backgroundOpacity)
			maxChange = math.max(maxChange, math.abs(alphas[i] - (shownAlphas[i] or 255)),
				math.abs(backgroundAlphas[i] - (shownBackgroundAlphas[i] or 255)))
		end
		if graph.hasValue then
			newValueColors[i] = GetValueColor(i, level)
			maxChange = math.max(maxChange,
				shownValueColors[i] and GetMaxDifference(newValueColors[i], shownValueColors[i]) or 255)
		end
	end
	if maxChange < minChange then return false end

	for i, graph in ipairs(graphs) do
		if alphas[i] ~= shownAlphas[i] then
			SetMeterOption(graph, 'Frame', 'FrameFill', 'Fill Color 255,255,255,' .. alphas[i])
			shownAlphas[i] = alphas[i]
		end
		if graph.hasValue and (not shownValueColors[i] or GetMaxDifference(newValueColors[i], shownValueColors[i]) > 0) then
			SetMeterOption(graph, 'Value', 'FontColor', table.concat(newValueColors[i], ','))
			shownValueColors[i] = newValueColors[i]
		end
		if backgroundAlphas[i] ~= shownBackgroundAlphas[i] then
			SetMeterOption(graph, 'Background', 'BackgroundFill',
				'Fill Color ' .. backgroundColors[i].rgb .. backgroundAlphas[i])
			shownBackgroundAlphas[i] = backgroundAlphas[i]
		end
	end
	return true
end

local function SetTargetOpacities(i)
	targetLevels[i] = Lerp(0, 1, (smoothUsages[i] - idleUsage) / (busyUsage - idleUsage))
	targetOpacities[i] = isHovering and hoverOpacity or Lerp(idleOpacity, 1, targetLevels[i])
	targetBackgroundOpacities[i] =
		Lerp(0, 1, (smoothUsages[i] - backgroundUsage) / (busyUsage - backgroundUsage))
end

-- Keeps the opacity steady while the usage fluctuates. The bigger the rise, the more of it is applied at once. All drops
-- are applied gradually, because work that moves between cores makes their usage alternate between high and low.
local function SetTarget(i, usage)
	local smoothUsage = smoothUsages[i] or 0
	local change = math.min(usage, 100) - smoothUsage
	local rate = fallRate
	if change > 0 then
		rate = math.max(MIN_RISE, math.min(1, (change / jumpUsage) ^ 2))
		fadeTimes[i] = Lerp(FADE_TIME, JUMP_FADE_TIME, rate)
	else
		fadeTimes[i] = FADE_TIME
	end
	smoothUsages[i] = smoothUsage + change * rate
	SetTargetOpacities(i)
end

function Update()
	if #graphs == 0 then
		graphs = LoadGraphs(SKIN, SELF:GetOption('Graphs', ''))
		for i, graph in ipairs(graphs) do
			backgroundColors[i] = ReadColor(graph, 'Background', 'BackgroundFill')
			valueColors[i] = graph.hasValue and ReadValueColors(graph)
		end
		for name in SELF:GetOption('Texts', ''):gmatch('[^|]+') do
			-- The meters don't exist on the first load, before DiskDrives.inc is generated
			if SKIN:GetMeter('Meter' .. name .. 'Value') then
				graphs[#graphs + 1] = { name = name, isText = true, hasValue = true }
				valueColors[#graphs] = ReadValueColors(graphs[#graphs])
			end
		end
		if #graphs == 0 then return end
	end

	if startTime then
		-- The skin is redrawn after Update anyway, so apply also the changes that were too small for a frame
		ApplyOpacities(1)
	end
	for i, graph in ipairs(graphs) do
		-- Continue from the current opacity, the previous fade may not be finished
		if startTime then
			startOpacities[i], startBackgroundOpacities[i], startLevels[i] = GetOpacities(i)
		else
			startOpacities[i], startBackgroundOpacities[i], startLevels[i] = idleOpacity, 0, 0
		end
		SetTarget(i, SKIN:GetMeasure('Measure' .. graph.name):GetValue())
	end
	local isFirstUpdate = not startTime
	startTime = os.clock()
	if isFirstUpdate then
		ApplyOpacities(0)
	end
	SKIN:Bang('!CommandMeasure', 'TimerFade', 'Stop 1')
	SKIN:Bang('!CommandMeasure', 'TimerFade', 'Execute 1')
end

-- Called by Details.lua. Changes the opacity instead of the color of the graph, because the color needs an !UpdateMeter,
-- which adds a value to the graph.
function SetHovering(value)
	if value == isHovering then return end
	isHovering = value
	if not startTime then return end

	for i = 1, #graphs do
		startOpacities[i], startBackgroundOpacities[i], startLevels[i] = GetOpacities(i)
		SetTargetOpacities(i)
		fadeTimes[i] = JUMP_FADE_TIME
	end
	startTime = os.clock()
end

function Step()
	local isSlowFrameDue = os.clock() - lastFrameTime >= SLOW_FRAME_TIME
	if ApplyOpacities(isSlowFrameDue and 1 or FAST_FRAME_MIN_CHANGE) then
		SKIN:Bang('!Redraw')
		lastFrameTime = os.clock()
	end
end
