-- Fills the details area of a skin, which is hidden while the mouse is outside of the skin. While the mouse is on a graph,
-- it shows the values at the time under the mouse and marks that time on all graphs. While the mouse is on the details
-- area, it shows the current values.
--
-- ReadSample(graphs) returns the current values, it's called once per update.
-- GetText(sample, hoveredGraph) returns the lines on the left as a list of { name, value } and the lines on the right as a
-- list of { label, value }. hoveredGraph is nil while the mouse is on the details area.
-- SKIN is a parameter, because files loaded with dofile don't see the one of the script.
return function(SKIN, graphNames, ReadSample, GetText)
	local LoadGraphs = dofile(SKIN:GetVariable('@') .. 'Graphs.lua')
	local graphW = SKIN:ParseFormula('(' .. SKIN:GetVariable('GraphW') .. ')')
	local graphH = tonumber(SKIN:GetVariable('GraphH'))

	local graphs = {}
	-- Ring buffer with one sample per pixel of the graph width, like in the graph meters
	local history = {}
	local sampleCount = 0

	local isVisible = false
	local hoveredGraph  -- nil while the mouse is on the details area
	local hoveredX

	local function CreateTimeLines()
		for i, graph in ipairs(graphs) do
			SKIN:Bang('!SetOption', 'MeterTimeLine', i == 1 and 'Shape' or 'Shape' .. i,
				string.format('Rectangle %d,%d,1,%d | Extend LineStyle', graph.x, graph.y, graphH))
		end
	end

	-- The newest sample is at the right edge of the graph
	local function GetSample(graphX)
		local index = sampleCount - graphW + graphX
		return index >= 0 and history[index % graphW] or nil
	end

	local function SetLines(meter, lines, field)
		local texts = {}
		for i, line in ipairs(lines) do
			texts[i] = line[field]
		end
		SKIN:Bang('!SetOption', meter, 'Text', table.concat(texts, '#CRLF#'))
	end

	local function UpdateText()
		local processes, totals = { { name = 'No data yet', value = '' } }, {}
		local sample = GetSample(hoveredGraph and hoveredX or graphW - 1)
		if sample then
			processes, totals = GetText(sample, hoveredGraph)
			if hoveredGraph then
				totals[#totals + 1] = { label = '', value = os.date('%H:%M:%S', sample.time) }
			end
		end
		SetLines('MeterDetailsProcessNames', processes, 'name')
		SetLines('MeterDetailsProcessValues', processes, 'value')
		SetLines('MeterDetailsLabels', totals, 'label')
		SetLines('MeterDetailsValues', totals, 'value')
	end

	local function FindGraph(x, y)
		for _, graph in ipairs(graphs) do
			if x >= graph.x and x < graph.x + graphW and y >= graph.y and y < graph.y + graphH then
				return graph
			end
		end
	end

	local function IsOnDetailsArea(x, y)
		local area = SKIN:GetMeter('MeterDetailsArea')
		local areaX, areaY = area:GetX(true), area:GetY(true)
		return x >= areaX and x < areaX + area:GetW() and y >= areaY and y < areaY + area:GetH()
	end

	-- The values are in the same place as the details
	local function SetValuesVisible(value)
		for _, graph in ipairs(graphs) do
			if graph.hasValue then
				SKIN:Bang(value and '!ShowMeter' or '!HideMeter', 'Meter' .. graph.name .. 'Value')
			end
		end
	end

	local function Update()
		if #graphs == 0 then
			graphs = LoadGraphs(SKIN, graphNames)
			if #graphs == 0 then return end
			CreateTimeLines()
		end

		local sample = ReadSample(graphs)
		sample.time = os.time()
		history[sampleCount % graphW] = sample
		sampleCount = sampleCount + 1
		if isVisible then UpdateText() end
	end

	local function MouseMove(x, y)
		local graph = FindGraph(x, y)
		-- Keep the last text while the mouse is between graphs, so that it doesn't flicker
		if not graph and not IsOnDetailsArea(x, y) then return end
		local graphX = graph and math.floor(x - graph.x)
		if isVisible and graph == hoveredGraph and graphX == hoveredX then return end

		isVisible, hoveredGraph, hoveredX = true, graph, graphX
		UpdateText()
		SetValuesVisible(false)
		SKIN:Bang('!ShowMeterGroup', 'Details')
		SKIN:Bang('!UpdateMeterGroup', 'Details')
		if graph then
			SKIN:Bang('!SetOption', 'MeterTimeLine', 'X', graphX)
			SKIN:Bang('!ShowMeter', 'MeterTimeLine')
			SKIN:Bang('!UpdateMeter', 'MeterTimeLine')
		else
			SKIN:Bang('!HideMeter', 'MeterTimeLine')
		end
		SKIN:Bang('!CommandMeasure', 'ScriptFade', 'SetHovering(' .. tostring(graph ~= nil) .. ')')
		SKIN:Bang('!Redraw')
	end

	local function MouseLeave()
		isVisible = false
		SKIN:Bang('!HideMeterGroup', 'Details')
		SKIN:Bang('!HideMeter', 'MeterTimeLine')
		SetValuesVisible(true)
		SKIN:Bang('!CommandMeasure', 'ScriptFade', 'SetHovering(false)')
		SKIN:Bang('!Redraw')
	end

	return { Update = Update, MouseMove = MouseMove, MouseLeave = MouseLeave }
end
