-- The text of the CPU skin: top processes, usage of the whole CPU and of the core under the mouse. Windows doesn't tell
-- which process ran on which core, so the processes are always those of the whole PC.

local TOP_PROCESS_COUNT = 3

local details

local function FormatUsage(usage)
	return string.format('%.0f%%', usage)
end

local function ReadSample(graphs)
	local sample = { usages = {}, processes = {} }
	local usageSum = 0
	for _, graph in ipairs(graphs) do
		local usage = SKIN:GetMeasure('Measure' .. graph.name):GetValue()
		usageSum = usageSum + usage
		sample.usages[graph.name] = math.min(usage, 100)
	end
	sample.totalUsage = math.min(usageSum / #graphs, 100)
	for i = 1, TOP_PROCESS_COUNT do
		local measure = SKIN:GetMeasure('MeasureTopProcess' .. i)
		sample.processes[i] = { name = measure:GetStringValue(), value = FormatUsage(measure:GetValue()) }
	end
	return sample
end

local function GetText(sample, hoveredGraph)
	local totals = { { label = 'Total', value = FormatUsage(sample.totalUsage) } }
	if hoveredGraph then
		local name = hoveredGraph.name
		totals[2] = { label = 'CPU ' .. name:match('%d+'), value = FormatUsage(sample.usages[name]) }
	end
	return sample.processes, totals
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
