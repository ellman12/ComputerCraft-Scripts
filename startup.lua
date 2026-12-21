-- Runs on every boot
shell.run("update")

-- Load every module in /lib as a global named after its file:
-- /lib/fuelutils.lua becomes `fuelutils`, so programs can use it without require.
-- (`require` can't be made global: every program gets its own package.path.)
_G.LIB_NAMES = _G.LIB_NAMES or {}  -- remembers ours, so re-running reloads them

if fs.isDir("/lib") then
  for _, file in ipairs(fs.list("/lib")) do
    local name = file:match("^([%a_][%w_]*)%.lua$")
    if name then
      if _G[name] ~= nil and not _G.LIB_NAMES[name] then
        print("lib: skipped " .. name .. ", a global with that name already exists")
      else
        local ok, result = pcall(dofile, "/lib/" .. file)
        if ok and result ~= nil then
          _G[name] = result
          _G.LIB_NAMES[name] = true
        else
          print("lib: couldn't load " .. file .. ": " .. tostring(result or "returned nothing"))
        end
      end
    end
  end
end

