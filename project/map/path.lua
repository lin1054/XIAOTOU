-- Portable distribution. Always load the scripts that were tested inside the map.
package.path = package.path .. ';?\\init.lua;script\\?.lua;script\\?\\init.lua;script\\core\\?.lua;script\\core\\?\\init.lua;'
package.local_map_path = nil
return false
