-- Returns the visible graphs from a list of names like Cpu0|Cpu1, with their positions in the skin. A graph consists of
-- Measure<name> with values from 0 to 100, and Meter<name>Background, Meter<name>Frame and Meter<name>Graph.
-- Meter<name>Value is optional, it shows the current value while the details are hidden.
-- SKIN is a parameter, because files loaded with dofile don't see the one of the script.
return function(SKIN, names)
	local graphs = {}
	for name in names:gmatch('[^|]+') do
		local frame = SKIN:GetMeter('Meter' .. name .. 'Frame')
		-- The meters don't exist on the first load, before CpuCores.inc is generated
		if frame and SKIN:ParseFormula('(' .. frame:GetOption('Hidden', '0') .. ')') ~= 1 then
			graphs[#graphs + 1] = {
				name = name,
				x = frame:GetX(true),
				y = frame:GetY(true),
				hasValue = SKIN:GetMeter('Meter' .. name .. 'Value') ~= nil,
			}
		end
	end
	return graphs
end
