local original_path = package.path
package.local_map_path='stale'
package.preload['jass.storm'] = function() error('Unexpected local lookup') end
assert(dofile('map/path.lua') == false)
assert(package.local_map_path == nil, 'Packed mode retained local directory')
assert(package.path:find('script\\?.lua', 1, true), 'Packed search template missing')
package.path = original_path
local config = dofile('map/script/data/region_config.lua')
local rows = dofile('map/script/data/region_rows.lua')
local count = 0
for row, name in pairs(rows) do
    assert(type(row) == 'number' and row >= 2)
    assert(config[name], 'Missing rectangle for row ' .. row)
    count = count + 1
end
assert(count == 36)
for row = 31, 37 do assert(rows[row] and config[rows[row]]) end
print('PASS: portable package path loading, 36 regions and tower rows')
