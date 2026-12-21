local stringutils = {}

function stringutils.ensureNamespace(name, defaultNamespace)
  defaultNamespace = defaultNamespace or "minecraft"
  if name:find(":") then
    return name  -- already namespaced (minecraft:, create:, etc.)
  else
    return defaultNamespace .. ":" .. name
  end
end

return stringutils
