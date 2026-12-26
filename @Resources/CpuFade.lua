-- Fades the graph of every core with its usage. Update sets the target once per second, TimerCpuFade calls Step for the
-- animation frames in between.

-- A redraw of the skin takes about 3 ms, so slow fades get fewer frames. They still go through every alpha value.
local SLOW_FRAME_TIME = 0.03
local FAST_FRAME_MIN_CHANGE = 4  -- of 255
local FADE_TIME = 1  -- the time between updates, a shorter fade would pause before the next one
local JUMP_FADE_TIME = 0.3
local MIN_RISE = 0.1  -- so that a small lasting increase shows up eventually

local coreCount
local idleOpacity, hoverOpacity, idleUsage, backgroundUsage, busyUsage, jumpUsage
-- Part of a drop in usage that is applied per update
local fallRate

-- Indexed by core, opacities are from 0 to 1
local smoothUsages = {}
local startOpacities, targetOpacities = {}, {}
local startBackgroundOpacities, targetBackgroundOpacities = {}, {}
local fadeTimes = {}
local startTime
local lastFrameTime = 0
local isHovering = false
-- What the meters have now, to update only the ones that change
local shownAlphas, shownBackgroundAlphas = {}, {}
-- At full opacity
local backgroundColors = {}

function Initialize()
	coreCount = tonumber(os.getenv('NUMBER_OF_PROCESSORS'))
	idleOpacity = tonumber(SKIN:GetVariable('CpuIdleOpacity')) / 100
	hoverOpacity = tonumber(SKIN:GetVariable('CpuHoverOpacity')) / 100
	idleUsage = tonumber(SKIN:GetVariable('CpuIdleUsage'))
	backgroundUsage = tonumber(SKIN:GetVariable('CpuBackgroundUsage'))
	busyUsage = tonumber(SKIN:GetVariable('CpuBusyUsage'))
	jumpUsage = tonumber(SKIN:GetVariable('CpuJumpUsage'))
	fallRate = 1 - math.exp(-1 / tonumber(SKIN:GetVariable('CpuFadeOutTime')))
end

local function Lerp(from, to, t)
	return from + (to - from) * math.max(0, math.min(1, t))
end

-- Returns the opacity of the graph and of its background. os.clock returns wall time on Windows.
local function GetOpacities(core)
	local t = (os.clock() - startTime) / fadeTimes[core]
	return Lerp(startOpacities[core], targetOpacities[core], t),
		Lerp(startBackgroundOpacities[core], targetBackgroundOpacities[core], t)
end

local function Round(value)
	return math.floor(value + 0.5)
end

local function ReadBackgroundColor(core)
	local fill = SKIN:GetMeter('MeterCpu' .. core .. 'Background'):GetOption('BackgroundFill')
	local r, g, b, a = fill:match('(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*,?%s*(%d*)')
	r, g, b, a = tonumber(r), tonumber(g), tonumber(b), tonumber(a) or 255
	return { rgb = string.format('%d,%d,%d,', r, g, b), brightest = math.max(r, g, b), alpha = a }
end

-- Windows blends 8-bit premultiplied colors. When the alpha rises but the color multiplied by it still rounds to the same
-- value, the pixel gets darker, so a fade through every alpha flickers. Use only the alphas where the color changes too.
local function GetBackgroundAlpha(core, opacity)
	local color = backgroundColors[core]
	local alpha = color.alpha * opacity
	if color.brightest > 0 then
		alpha = Round(alpha * color.brightest / 255) * 255 / color.brightest
	end
	return Round(alpha)
end

local function SetFill(core, meterSuffix, option, color)
	local meter = 'MeterCpu' .. core .. meterSuffix
	SKIN:Bang('!SetOption', meter, option, 'Fill Color ' .. color)
	SKIN:Bang('!UpdateMeter', meter)
end

-- Returns false and leaves the meters alone when no alpha would change by at least minChange
local function ApplyOpacities(minChange)
	local alphas, backgroundAlphas = {}, {}
	local maxChange = 0
	for core = 0, coreCount - 1 do
		local opacity, backgroundOpacity = GetOpacities(core)
		alphas[core] = Round(opacity * 255)
		backgroundAlphas[core] = GetBackgroundAlpha(core, backgroundOpacity)
		maxChange = math.max(maxChange, math.abs(alphas[core] - (shownAlphas[core] or 255)),
			math.abs(backgroundAlphas[core] - (shownBackgroundAlphas[core] or 255)))
	end
	if maxChange < minChange then return false end

	for core = 0, coreCount - 1 do
		if alphas[core] ~= shownAlphas[core] then
			SetFill(core, 'Frame', 'FrameFill', '255,255,255,' .. alphas[core])
			shownAlphas[core] = alphas[core]
		end
		if backgroundAlphas[core] ~= shownBackgroundAlphas[core] then
			SetFill(core, 'Background', 'BackgroundFill', backgroundColors[core].rgb .. backgroundAlphas[core])
			shownBackgroundAlphas[core] = backgroundAlphas[core]
		end
	end
	return true
end

local function SetTargetOpacities(core)
	targetOpacities[core] = isHovering and hoverOpacity or
		Lerp(idleOpacity, 1, (smoothUsages[core] - idleUsage) / (busyUsage - idleUsage))
	targetBackgroundOpacities[core] =
		Lerp(0, 1, (smoothUsages[core] - backgroundUsage) / (busyUsage - backgroundUsage))
end

-- Keeps the opacity steady while the usage fluctuates. The bigger the rise, the more of it is applied at once. All drops
-- are applied gradually, because work that moves between cores makes their usage alternate between high and low.
local function SetTarget(core, usage)
	local smoothUsage = smoothUsages[core] or 0
	local change = math.min(usage, 100) - smoothUsage
	local rate = fallRate
	if change > 0 then
		rate = math.max(MIN_RISE, math.min(1, (change / jumpUsage) ^ 2))
		fadeTimes[core] = Lerp(FADE_TIME, JUMP_FADE_TIME, rate)
	else
		fadeTimes[core] = FADE_TIME
	end
	smoothUsages[core] = smoothUsage + change * rate
	SetTargetOpacities(core)
end

function Update()
	-- The measures don't exist on the first load, before CpuCores.inc is generated
	if not SKIN:GetMeasure('MeasureCpu0') then return end

	if startTime then
		-- The skin is redrawn after Update anyway, so apply also the changes that were too small for a frame
		ApplyOpacities(1)
	end
	for core = 0, coreCount - 1 do
		backgroundColors[core] = backgroundColors[core] or ReadBackgroundColor(core)
		-- Continue from the current opacity, the previous fade may not be finished
		if startTime then
			startOpacities[core], startBackgroundOpacities[core] = GetOpacities(core)
		else
			startOpacities[core], startBackgroundOpacities[core] = idleOpacity, 0
		end
		SetTarget(core, SKIN:GetMeasure('MeasureCpu' .. core):GetValue())
	end
	local isFirstUpdate = not startTime
	startTime = os.clock()
	if isFirstUpdate then
		ApplyOpacities(0)
	end
	SKIN:Bang('!CommandMeasure', 'TimerCpuFade', 'Stop 1')
	SKIN:Bang('!CommandMeasure', 'TimerCpuFade', 'Execute 1')
end

-- Called by CpuDetails.lua. Changes the opacity instead of the color of the graph, because the color needs an !UpdateMeter,
-- which adds a value to the graph.
function SetHovering(value)
	if value == isHovering then return end
	isHovering = value
	if not startTime then return end

	for core = 0, coreCount - 1 do
		startOpacities[core], startBackgroundOpacities[core] = GetOpacities(core)
		SetTargetOpacities(core)
		fadeTimes[core] = JUMP_FADE_TIME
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
