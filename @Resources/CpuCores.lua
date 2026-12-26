-- Writes a measure and a graph for every logical processor to CpuCores.inc.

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

[MeterCpu{core}Shadow]
Meter=Line
MeterStyle=StyleGraphShadow
MeasureName=MeasureCpu{core}

[MeterCpu{core}Frame]
Meter=Shape
MeterStyle=StyleGraphFrame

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

function Initialize()
	dofile(SKIN:GetVariable('@') .. 'GeneratedInclude.lua')(SKIN, 'CpuCores.inc', GenerateCores())
end
