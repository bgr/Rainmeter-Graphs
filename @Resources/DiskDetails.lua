-- The text of the disk skin: read and write speed of all drives, and the top processes of the graph under the mouse. The
-- processes are approximate, Windows counts all their reads and writes, not only those on disks.

local VALUE_LABELS = { Read = 'R', Write = 'W' }
local TOP_PROCESS_COUNT = 3
local MIN_SPEED = 500  -- bytes per second, less would be shown as 0 KB/s

local Format
local details
local defaultGraph

local function ReadProcesses(graph)
	local processes = {}
	for i = 1, TOP_PROCESS_COUNT do
		local measure = SKIN:GetMeasure('Measure' .. graph.name .. 'Process' .. i)
		if measure:GetValue() >= MIN_SPEED then
			processes[i] = { name = measure:GetStringValue(), value = Format.Speed(measure:GetValue()) }
		end
	end
	return processes
end

local function ReadSample(graphs)
	defaultGraph = graphs[1]
	local sample = { speeds = {}, processes = {} }
	for i, graph in ipairs(graphs) do
		local speed = Format.Speed(SKIN:GetMeasure('Measure' .. graph.name .. 'Bytes'):GetValue())
		sample.speeds[i] = { label = graph.name, value = speed }
		sample.processes[graph.name] = ReadProcesses(graph)
		SKIN:Bang('!SetOption', 'Meter' .. graph.name .. 'Value', 'Text',
			Format.PadDigits(speed, 3) .. ' ' .. VALUE_LABELS[graph.name])
	end
	return sample
end

local function GetText(sample, hoveredGraph)
	return sample.processes[(hoveredGraph or defaultGraph).name], { unpack(sample.speeds) }
end

function Initialize()
	Format = dofile(SKIN:GetVariable('@') .. 'Format.lua')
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
