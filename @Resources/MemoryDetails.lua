-- The text of the RAM and VRAM skins: a total for every name in the Totals option, read from Measure<name>Bytes, and the
-- top processes of the graph under the mouse, read from Measure<graph>Process<n>.

local TOP_PROCESS_COUNT = 3

local details
local defaultGraph

local function FormatBytes(bytes)
	return string.format('%.1f GB', bytes / 1024 ^ 3)
end

local function ReadSample(graphs)
	defaultGraph = graphs[1]
	local sample = { totals = {}, processes = {} }
	for name in SELF:GetOption('Totals'):gmatch('[^|]+') do
		sample.totals[#sample.totals + 1] = {
			label = name,
			value = FormatBytes(SKIN:GetMeasure('Measure' .. name .. 'Bytes'):GetValue()),
		}
	end
	for _, graph in ipairs(graphs) do
		local processes = {}
		for i = 1, TOP_PROCESS_COUNT do
			local measure = SKIN:GetMeasure('Measure' .. graph.name .. 'Process' .. i)
			processes[i] = { name = measure:GetStringValue(), value = FormatBytes(measure:GetValue()) }
		end
		sample.processes[graph.name] = processes
	end
	return sample
end

local function GetText(sample, hoveredGraph)
	return sample.processes[(hoveredGraph or defaultGraph).name], { unpack(sample.totals) }
end

function Initialize()
	details = dofile(SKIN:GetVariable('@') .. 'Details.lua')(SKIN, SELF:GetOption('Graphs'), ReadSample, GetText)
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
