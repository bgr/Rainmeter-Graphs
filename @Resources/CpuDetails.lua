-- Fills the area below the CPU graphs. While the mouse is on a graph, it shows the top processes, the usage of the whole
-- CPU and the usage of that core at the time under the mouse. While the mouse is below the graphs, it shows the current
-- top processes and usage of the whole CPU.
-- Windows doesn't tell which process ran on which core, so the processes are always those of the whole PC.

local TOP_PROCESS_COUNT = 3

local columns, coreCount, rows
local graphW, graphH, padW, padH

-- Ring buffer with one sample per pixel of the graph width, like in the graph meters
local history = {}
local sampleCount = 0

local isVisible = false
local hoveredCore  -- nil while the mouse is below the graphs
local hoveredX

function Initialize()
	columns = math.max(1, tonumber(SKIN:GetVariable('CpuColumns')) or 1)
	coreCount = tonumber(os.getenv('NUMBER_OF_PROCESSORS'))
	rows = math.ceil(coreCount / columns)
	graphW = tonumber(SKIN:GetVariable('GraphW'))
	graphH = tonumber(SKIN:GetVariable('GraphH'))
	padW = tonumber(SKIN:GetVariable('GraphWPad'))
	padH = tonumber(SKIN:GetVariable('GraphHPad'))

	for core = 0, coreCount - 1 do
		local x = core % columns * (graphW + padW)
		local y = math.floor(core / columns) * (graphH + padH)
		SKIN:Bang('!SetOption', 'MeterTimeLine', core == 0 and 'Shape' or 'Shape' .. core + 1,
			string.format('Rectangle %d,%d,1,%d | Extend LineStyle', x, y, graphH))
	end
end

local function AddSample()
	local sample = { time = os.time(), usages = {}, processes = {} }
	local usageSum = 0
	for core = 0, coreCount - 1 do
		local measure = SKIN:GetMeasure('MeasureCpu' .. core)
		-- The measures don't exist on the first load, before CpuCores.inc is generated
		if not measure then return end
		usageSum = usageSum + measure:GetValue()
		sample.usages[core] = math.min(measure:GetValue(), 100)
	end
	sample.totalUsage = math.min(usageSum / coreCount, 100)
	for i = 1, TOP_PROCESS_COUNT do
		local measure = SKIN:GetMeasure('MeasureTopProcess' .. i)
		sample.processes[i] = { name = measure:GetStringValue(), usage = measure:GetValue() }
	end
	history[sampleCount % graphW] = sample
	sampleCount = sampleCount + 1
end

-- The newest sample is at the right edge of the graph
local function GetSample(graphX)
	local index = sampleCount - graphW + graphX
	return index >= 0 and history[index % graphW] or nil
end

local function FormatUsage(usage)
	return string.format('%.0f%%', usage)
end

local function SetLines(meter, lines)
	SKIN:Bang('!SetOption', meter, 'Text', table.concat(lines, '#CRLF#'))
end

local function UpdateText()
	local names, usages = {}, {}
	local cpuLabels, cpuValues = {}, {}
	local sample = GetSample(hoveredCore and hoveredX or graphW - 1)
	if sample then
		for i, process in ipairs(sample.processes) do
			names[i] = process.name
			usages[i] = FormatUsage(process.usage)
		end
		cpuLabels[1], cpuValues[1] = 'Total', FormatUsage(sample.totalUsage)
		if hoveredCore then
			cpuLabels[2], cpuValues[2] = 'CPU ' .. hoveredCore, FormatUsage(sample.usages[hoveredCore])
			cpuValues[3] = os.date('%H:%M:%S', sample.time)
		end
	else
		names[1] = 'No data yet'
	end
	SetLines('MeterDetailsNames', names)
	SetLines('MeterDetailsUsages', usages)
	SetLines('MeterDetailsCpuLabels', cpuLabels)
	SetLines('MeterDetailsCpuValues', cpuValues)
end

function Update()
	AddSample()
	if isVisible then UpdateText() end
end

function MouseMove(x, y)
	local column = math.floor((x - padW) / (graphW + padW))
	local row = math.floor((y - padH) / (graphH + padH))
	local core, graphX
	if row < rows then
		core = row * columns + column
		graphX = math.floor(x - padW - column * (graphW + padW))
		local graphY = y - padH - row * (graphH + padH)
		-- Keep the last text while the mouse is between graphs, so that it doesn't flicker
		if row < 0 or column < 0 or column >= columns or core >= coreCount or graphX >= graphW or graphY >= graphH then
			return
		end
	end
	if isVisible and core == hoveredCore and graphX == hoveredX then return end

	isVisible, hoveredCore, hoveredX = true, core, graphX
	UpdateText()
	SKIN:Bang('!ShowMeterGroup', 'Details')
	SKIN:Bang('!UpdateMeterGroup', 'Details')
	if core then
		SKIN:Bang('!SetOption', 'MeterTimeLine', 'X', padW + graphX)
		SKIN:Bang('!ShowMeter', 'MeterTimeLine')
		SKIN:Bang('!UpdateMeter', 'MeterTimeLine')
	else
		SKIN:Bang('!HideMeter', 'MeterTimeLine')
	end
	SKIN:Bang('!CommandMeasure', 'ScriptCpuFade', 'SetHovering(' .. tostring(core ~= nil) .. ')')
	SKIN:Bang('!Redraw')
end

function MouseLeave()
	isVisible = false
	SKIN:Bang('!HideMeterGroup', 'Details')
	SKIN:Bang('!HideMeter', 'MeterTimeLine')
	SKIN:Bang('!CommandMeasure', 'ScriptCpuFade', 'SetHovering(false)')
	SKIN:Bang('!Redraw')
end
