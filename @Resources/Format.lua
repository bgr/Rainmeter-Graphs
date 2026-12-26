local function Speed(bytes)
	if bytes < 1e6 then
		return string.format('%.0f KB/s', bytes / 1e3)
	elseif bytes < 1e9 then
		return string.format('%.1f MB/s', bytes / 1e6)
	end
	return string.format('%.1f GB/s', bytes / 1e9)
end

-- Pads a number with spaces as wide as a digit, so that the unit stays in place when the number of digits changes. Works
-- only in options, because Rainmeter replaces [\x2007] there.
local function PadDigits(text, digitCount)
	local _, count = text:gsub('%d', '')
	return string.rep('[\\x2007]', digitCount - count) .. text
end

return { Speed = Speed, PadDigits = PadDigits }
