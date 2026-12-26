-- The text of the disk space skin: the free space of every drive, and next to them the details of the drive under the
-- mouse.

local HISTORY_MINUTES = 60

local Format
local drives = {}
local rowH
local hoveredRow

local function FormatSize(bytes)
	local gigabytes = bytes / 1024 ^ 3
	if gigabytes < 1000 then
		return string.format('%.0f GB', gigabytes)
	end
	return string.format('%.1f TB', gigabytes / 1024)
end

local function UpdateDetails()
	local drive = drives[hoveredRow]
	local text = string.format('%s: %s free of %s', drive.letter, FormatSize(drive.free), FormatSize(drive.total))
	local minutes = #drive.freeHistory - 1
	if minutes >= 1 then
		text = text .. string.format(', %+.1f GB in the last %s', (drive.free - drive.freeHistory[1]) / 1024 ^ 3,
			minutes < HISTORY_MINUTES and minutes .. ' min' or 'hour')
	end
	SKIN:Bang('!SetOption', 'MeterDetails', 'Text', text)
end

function Initialize()
	Format = dofile(SKIN:GetVariable('@') .. 'Format.lua')
	rowH = SKIN:ParseFormula('(' .. SKIN:GetVariable('RowH') .. ')')
	for name in SELF:GetOption('Texts'):gmatch('[^|]+') do
		-- The measures don't exist on the first load, before DiskDrives.inc is generated
		if SKIN:GetMeasure('Measure' .. name .. 'Free') then
			drives[#drives + 1] = { name = name, letter = name:match('%a$'), freeHistory = {} }
		end
	end
end

function Update()
	local texts, maxDigitCount = {}, 0
	for i, drive in ipairs(drives) do
		drive.free = SKIN:GetMeasure('Measure' .. drive.name .. 'Free'):GetValue()
		drive.total = SKIN:GetMeasure('Measure' .. drive.name .. 'Total'):GetValue()
		if not drive.historyTime or os.time() - drive.historyTime >= 60 then
			drive.historyTime = os.time()
			table.insert(drive.freeHistory, drive.free)
			if #drive.freeHistory > HISTORY_MINUTES + 1 then
				table.remove(drive.freeHistory, 1)
			end
		end
		texts[i] = FormatSize(drive.free)
		local _, digitCount = texts[i]:gsub('%d', '')
		maxDigitCount = math.max(maxDigitCount, digitCount)
	end
	for i, drive in ipairs(drives) do
		SKIN:Bang('!SetOption', 'Meter' .. drive.name .. 'Value', 'Text',
			Format.PadDigits(texts[i], maxDigitCount) .. ' ' .. drive.letter)
	end
	if hoveredRow then UpdateDetails() end
end

function MouseMove(y)
	local row = math.floor(y / rowH) + 1
	local drive = drives[row]
	if not drive or not drive.free or row == hoveredRow then return end

	hoveredRow = row
	UpdateDetails()
	SKIN:Bang('!SetOption', 'MeterDetails', 'Y', (row - 1) * rowH)
	SKIN:Bang('!ShowMeter', 'MeterDetails')
	SKIN:Bang('!UpdateMeter', 'MeterDetails')
	SKIN:Bang('!Redraw')
end

function MouseLeave()
	hoveredRow = nil
	SKIN:Bang('!HideMeter', 'MeterDetails')
	SKIN:Bang('!Redraw')
end
