-- Writes a measure and a graph for every logical processor to CpuCores.inc. Rainmeter can't add sections to a
-- loaded skin, so the skin is refreshed when the file changes.

-- "% Processor Utility" is what Task Manager shows. Measure=CPU returns processor time, which ignores the clock speed.
-- Utility goes above 100 when a core boosts, the graph clips it.
local CORE_TEMPLATE = [[
[MeasureCpu{core}]
Measure=UsageMonitor
Category=Processor Information
Counter=% Processor Utility
Name=0,{core}
MaxValue=100

[MeterCpu{core}Background]
Meter=Shape
MeterStyle={backgroundStyle}
X=({column}*(#GraphW#+#GraphWPad#)+#GraphWPad#)
Y=({row}*(#GraphH#+#GraphHPad#)+#GraphHPad#)

[MeterCpu{core}Frame]
Meter=Shape
MeterStyle=StyleGraphFrame
X=0r
Y=0r

[MeterCpu{core}Graph]
Meter=#GraphMeter#
MeterStyle={style}
MeasureName=MeasureCpu{core}
Container=MeterCpu{core}Frame

]]

local function ParseCoreList(list)
	local cores = {}
	for first, last in list:gsub('%s', ''):gmatch('(%d+)%-?(%d*)') do
		for core = tonumber(first), tonumber(last) or tonumber(first) do
			cores[core] = true
		end
	end
	return cores
end

local function GenerateCores()
	local columns = math.max(1, tonumber(SKIN:GetVariable('CpuColumns')) or 1)
	local eCores = ParseCoreList(SKIN:GetVariable('CpuECores', ''))

	local names, sections = {}, {}
	for core = 0, tonumber(os.getenv('NUMBER_OF_PROCESSORS')) - 1 do
		names[#names + 1] = 'Cpu' .. core
		sections[#sections + 1] = CORE_TEMPLATE:gsub('{(%w+)}', {
			core = core,
			column = core % columns,
			row = math.floor(core / columns),
			style = eCores[core] and 'StyleGraph | StyleCpuECore' or 'StyleGraph',
			backgroundStyle = eCores[core] and 'StyleGraphBackground | StyleCpuECoreBackground' or 'StyleGraphBackground',
		})
	end
	return '[Variables]\nCpuGraphs=' .. table.concat(names, '|') .. '\n\n' .. table.concat(sections)
end

local function ReadFile(path)
	local file = io.open(path, 'r')
	if not file then return nil end
	local content = file:read('*a')
	file:close()
	return content
end

function Initialize()
	local path = SKIN:GetVariable('@') .. 'CpuCores.inc'
	local content = GenerateCores()
	if content == ReadFile(path) then return end

	local file, message = io.open(path, 'w')
	if not file then
		error('Can\'t write CpuCores.inc: ' .. message)
	end
	file:write(content)
	file:close()
	SKIN:Bang('!Refresh')
end
