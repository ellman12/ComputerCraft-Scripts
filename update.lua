-- Pull the latest copy of each script from GitHub
local BASE = "https://raw.githubusercontent.com/ellman12/ComputerCraft-Scripts/main/"
local FILES = { "startup.lua", "update.lua", "digging/tunnel.lua", "lib/stringutils.lua", "lib/fuelutils.lua", "lib/invutils.lua" }

-- Download everything first, so a failure never leaves a half-updated turtle
local downloaded = {}
for _, name in ipairs(FILES) do
  local response, err = http.get(BASE .. name)
  if not response then
    print("Update skipped, couldn't get " .. name .. ": " .. tostring(err))
    return
  end
  downloaded[name] = response.readAll()
  response.close()
end

for name, body in pairs(downloaded) do
  local dir = fs.getDir(name)
  if dir ~= "" and not fs.exists(dir) then fs.makeDir(dir) end

  local file = fs.open(name, "w")
  file.write(body)
  file.close()
end

print("Scripts are up to date")

