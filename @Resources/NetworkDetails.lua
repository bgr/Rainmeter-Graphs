-- The text of the network skin: download and upload speed, and the top processes of the graph under the mouse. Rainmeter
-- has no network usage per process, so it comes from NetworkHelper. Without that program there are no top processes.

local VALUE_LABELS = { Download = 'D', Upload = 'U' }
local TOP_PROCESS_COUNT = 3
local MIN_SPEED = 500  -- bytes per second, less would be shown as 0 KB/s
local HELPER_TIMEOUT = 3  -- seconds, the values stay in the registry after the helper exits

local details
local defaultGraph
local ignoredProcesses = {}

local function FormatSpeed(bytes)
	if bytes < 1e6 then
		return string.format('%.0f KB/s', bytes / 1e3)
	end
	return string.format('%.1f MB/s', bytes / 1e6)
end

-- Pads the number with spaces as wide as a digit, so that the unit stays in place when the number of digits changes
local function SetValueText(graph, speedText)
	local _, digitCount = speedText:gsub('%d', '')
	local padding = string.rep('[\\x2007]', 3 - digitCount)
	SKIN:Bang('!SetOption', 'Meter' .. graph.name .. 'Value', 'Text',
		padding .. speedText .. ' ' .. VALUE_LABELS[graph.name])
end

-- The format is in NetworkHelper/Program.cs
local function ReadProcesses(graph)
	local processes = {}
	local time, list = SKIN:GetMeasure('Measure' .. graph.name .. 'Processes'):GetStringValue():match('^(%d+)(.*)$')
	if time and os.time() - tonumber(time) <= HELPER_TIMEOUT then
		for name, bytes in list:gmatch('|([^|]+)|(%d+)') do
			local speed = tonumber(bytes)
			if #processes < TOP_PROCESS_COUNT and speed >= MIN_SPEED and not ignoredProcesses[name:lower()] then
				processes[#processes + 1] = { name = name, value = FormatSpeed(speed) }
			end
		end
	end
	return processes
end

local function ReadSample(graphs)
	defaultGraph = graphs[1]
	local sample = { speeds = {}, processes = {} }
	for i, graph in ipairs(graphs) do
		local bytes = SKIN:GetMeasure('Measure' .. graph.name .. 'Bytes'):GetValue()
		sample.speeds[i] = { label = graph.name, value = FormatSpeed(bytes) }
		sample.processes[graph.name] = ReadProcesses(graph)
		SetValueText(graph, sample.speeds[i].value)
	end
	return sample
end

local function GetText(sample, hoveredGraph)
	return sample.processes[(hoveredGraph or defaultGraph).name], { unpack(sample.speeds) }
end

-- The helper exits when the skin is closed, or right away when it's already running
local function StartHelper()
	local path = SELF:GetOption('Helper')
	local file = io.open(path, 'rb')
	if not file then return end
	file:close()
	local skinPath = SKIN:GetVariable('CURRENTPATH') .. SKIN:GetVariable('CURRENTFILE')
	SKIN:Bang(string.format('["%s" "%s"]', path, skinPath))
end

function Initialize()
	details = dofile(SKIN:GetVariable('@') .. 'Details.lua')(SKIN, SELF:GetOption('Graphs'), ReadSample, GetText)
	for name in SKIN:GetVariable('NetworkIgnoredProcesses', ''):gmatch('[^|]+') do
		ignoredProcesses[name:lower()] = true
	end
	StartHelper()
end

function Update()
	details.Update()
end

function MouseMove(x, y)
	details.MouseMove(x, y)
end

function MouseLeave()
	details.MouseLeave()
end
