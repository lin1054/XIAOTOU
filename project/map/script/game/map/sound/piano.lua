
local sound = game.sound
local id = 1
for i = 0, 2 do
  for _, key in ipairs({
    "c",
    "d",
    "e",
    "f",
    "g",
    "a",
    "b"
  }) do
    sound.add_path(key .. i, "music(" .. id .. ").wav")
    id = id + 1
  end
end
