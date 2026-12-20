local tool,game_dir=assert(arg[1]),assert(arg[2])
package.path='map/script/?.lua;map/script/?/init.lua;'..tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
package.cpath=tool..'/bin/?.dll;'..package.cpath
local ok,fs=pcall(require,'bee.filesystem');if not ok then require('filesystem');fs=_G.fs end
local storm=require 'ffi.stormlib';local archives={}
for _,name in ipairs({'War3Patch.mpq','War3xLocal.mpq','War3x.mpq','war3.mpq'})do archives[#archives+1]=assert(storm.open(fs.path(game_dir..'/'..name),true))end
local X=dofile('map/script/xlsx.lua').init({});local count,missing=0,{}
local function check(path,label)
 local key=path:gsub('%.mdl$','.mdx');local found=false
 for _,archive in ipairs(archives)do if archive:load_file(key)then found=true;break end end
 local f=io.open('resource/'..path,'rb');if f then f:close();found=true end
 if not found then missing[#missing+1]=label..': missing '..path end;count=count+1
end
for i=1,20 do local d=X['技能类型'][string.format('AB%02d',i)];check(d.thief_model,d['英雄名字']);check(d['英雄图标'],d['英雄名字'])end
for name,d in pairs(X['学习技能'])do if d.thief_id then check(d['图标'],name)end end
for _,path in ipairs({[[units\orc\SpiritWolf\SpiritWolf.mdl]],[[units\undead\Scarab\Scarab.mdl]],[[Abilities\Spells\Other\BreathOfFire\BreathOfFireMissile.mdl]]})do check(path,'new skill')end
for _,name in ipairs({'learning_v2','evolution'})do
 local file=assert(io.open('map/script/game/map/thief/'..name..'.lua','rb'));local source=file:read('a');file:close()
 for path in source:gmatch('%[%[([^%]]+)%]%]')do if path:match('%.md[lx]$')then check(path,name)end end
end
for _,archive in ipairs(archives)do archive:close()end
assert(#missing==0,table.concat(missing,'\n'))
print('PASS: '..count..' new hero/skill assets exist in installed Warcraft archives or project resources')
