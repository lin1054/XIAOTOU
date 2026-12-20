local mt = {}
local marco = {}
local split = function(str, p)
    local rt = {}
    str:gsub("[^" .. p .. "]+", function(w)
      table.insert(rt, w)
    end)
    return rt
  end
  function mt:searcher(name, callback)
    local searcher = marco[name .. "Searcher"]
    if searcher == "" then
      callback("")
      return
    end
    for _, path in ipairs(split(searcher, ";")) do
      local fullpath = path:gsub("%$(.-)%$", function(v)
        return marco[v] or ""
      end)
      callback(fullpath)
    end
  end
function mt:packager(name, loadfile)
    local result = {}
    local ok = {}
    
    local function package(path, default, enum)

      ok[path] = true
      local config = loadfile('' .. path .. ".iniconfig")
        for _, dir in ipairs(split(config, "\n")) do
          local name = dir:gsub("^%s", ""):gsub("%s$", "")
          if name ~= "" then
            local name = path .. name .. "\\"
            if not ok[name] then
              package(name, default, enum)
            end
          end
        end
    end
    
    self:searcher("Table", package)
    return result
  end
  
  function mt:set_marco(key, value)
    marco[key] = value
  end
  return mt