local distance = ...
if distance ~= nil then
	distance = tonumber (distance)
	for i = 1, distance do
		turtle.forward()
	end
else
	print ("Did not specify distance.")
end
