
for key, value in pairs(game.data.buff) do
  if value.auto_register_attr_buff then
    local mt = game.attr_buff[key]
  end
  if value.auto_register_shield_buff then
    local mt = game.shield_buff[key]
  end
  if not value.title or value.title == "BUFF标题" then
    value.title = key
  end
end
