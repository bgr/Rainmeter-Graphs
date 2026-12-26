-- Writes the content to an include file in @Resources. Rainmeter can't add sections to a loaded skin, so the skin is
-- refreshed when the file changes.
-- SKIN is a parameter, because files loaded with dofile don't see the one of the script.
return function(SKIN, fileName, content)
	local path = SKIN:GetVariable('@') .. fileName
	local file = io.open(path, 'r')
	if file then
		local oldContent = file:read('*a')
		file:close()
		if content == oldContent then return end
	end

	local message
	file, message = io.open(path, 'w')
	if not file then
		error('Can\'t write ' .. fileName .. ': ' .. message)
	end
	file:write(content)
	file:close()
	SKIN:Bang('!Refresh')
end
