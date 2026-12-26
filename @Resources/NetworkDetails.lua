-- The text of the network skin: download and upload speed. Windows has no network counter per process, so there are no top
-- processes.

local details

local function FormatSpeed(bytes)
	if bytes < 1e6 then
		return string.format('%.0f KB/s', bytes / 1e3)
	end
	return string.format('%.1f MB/s', bytes / 1e6)
end

local function ReadSample(graphs)
	local sample = { speeds = {} }
	for i, graph in ipairs(graphs) do
		local bytes = SKIN:GetMeasure('Measure' .. graph.name .. 'Bytes'):GetValue()
		sample.speeds[i] = { label = graph.name, value = FormatSpeed(bytes) }
	end
	return sample
end

local function GetText(sample)
	return {}, { unpack(sample.speeds) }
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
