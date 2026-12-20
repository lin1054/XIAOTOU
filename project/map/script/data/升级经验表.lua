local t = {
  [0] = {0, 0}
}
local sum = 0
for i = 1, #XLS['升级经验By等级']-1 do
  local need = XLS['升级经验By等级'][i+1]['经验值']
  sum = sum + need
  t[i] = {sum, need}
end
setmetatable(t, {
  __index = function()
    return {1.795E308, 1.795E308}
  end
})
return t
