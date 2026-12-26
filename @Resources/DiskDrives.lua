-- Writes the measures and the text for every drive in DiskDrives to DiskDrives.inc.

-- MeasureDrive<drive> is for Fade.lua, which uses the warning color at 50 and the busy color at 100
local DRIVE_TEMPLATE = [[
[MeasureDrive{drive}Free]
Measure=FreeDiskSpace
Drive={drive}:
IgnoreRemovable=0
UpdateDivider=10

[MeasureDrive{drive}Total]
Measure=FreeDiskSpace
Drive={drive}:
IgnoreRemovable=0
Total=1
UpdateDivider=10

[MeasureDrive{drive}]
Measure=Calc
Formula=Clamp(50+50*({warningFree}-MeasureDrive{drive}Free/1073741824)/({warningFree}-{busyFree}),0,100)

; DiskSpace.lua sets the text
[MeterDrive{drive}Value]
Meter=String
MeterStyle=StyleGraphValue
WarningColor=#DiskWarningColor#
BusyColor=#DiskBusyColor#
X=#GraphWPad#
Y=({row}*#RowH#)

]]

function Initialize()
	local names, sections = {}, {}
	for drive, warningFree, busyFree in SKIN:GetVariable('DiskDrives', ''):upper():gmatch('(%a)%s+(%d+)%s+(%d+)') do
		sections[#sections + 1] = DRIVE_TEMPLATE:gsub('{(%w+)}', {
			drive = drive,
			row = #names,
			warningFree = warningFree,
			busyFree = busyFree,
		})
		names[#names + 1] = 'Drive' .. drive
	end
	local variables = string.format('[Variables]\nDiskTexts=%s\nDiskDriveCount=%d\n\n', table.concat(names, '|'), #names)
	dofile(SKIN:GetVariable('@') .. 'GeneratedInclude.lua')(SKIN, 'DiskDrives.inc', variables .. table.concat(sections))
end
