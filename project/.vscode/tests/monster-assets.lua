-- Read-only asset verification against installed Warcraft archives. Optional --packed.
local root,tool,game_dir=assert(arg[1],'Pass project root'),assert(arg[2],'Pass W2l root'),assert(arg[3],'Pass Warcraft root')
package.path=root..'/map/script/?.lua;'..root..'/map/script/?/init.lua;'..tool..'/script/?.lua;'..tool..'/script/?/init.lua;'..package.path
package.cpath=tool..'/bin/?.dll;'..package.cpath
require 'filesystem'
local storm=require 'ffi.stormlib'
local archives={}
for _,name in ipairs({'War3Patch.mpq','War3xLocal.mpq','War3x.mpq','war3.mpq'})do
 local archive=storm.open(fs.path(game_dir..'/'..name),true)
 if archive then archives[#archives+1]=archive end
end
assert(#archives>0,'No installed game archives are readable')
local function project_file(path)
 local f=io.open(root..'/resource/'..path:gsub(string.char(92),'/'),'rb')
 if not f then return end
 local b=f:read('a');f:close();return b
end
local function native_file(path)
 for _,archive in ipairs(archives)do local data=archive:load_file(path);if data then return data end end
end
package.preload['jass.storm']=function()return {load=function(path)return project_file(path) or native_file(path)end}end
package.preload['jass.japi']=function()return {}end
local M=require 'game.map.thief.monster_models'
local textures,checked,project_models={},{},{}
local function dependencies(model,label)
 assert(model:sub(1,4)=='MDLX','Invalid model bytes: '..label)
 local p=5
 while p<=#model do
  local tag=model:sub(p,p+3);local size=string.unpack('<I4',model,p+4);local first,finish=p+8,p+8+size
  assert(finish-1<=#model,'Invalid model chunk: '..label)
  if tag=='TEXS'then
   assert(size%268==0,'Invalid texture records: '..label)
   for q=first,finish-268,268 do
    local texture=model:sub(q+4,q+263):match('^[^%z]*')
    if texture~=''then
     assert(project_file(texture) or native_file(texture),'Missing texture '..texture..' used by '..label)
     textures[texture:lower()]=true
    end
   end
  end
  p=finish
 end
 assert(p==#model+1,'Unexpected trailing model bytes: '..label)
end
local function check(path,label,native_only)
 path=assert(M.normalize(path),'Invalid model path in '..label)
 local key=path:lower()
 if checked[key]then return end
 local project=not native_only and project_file(path)
 local bytes=project or native_file(path)
 dependencies(assert(bytes,'Missing active model '..path..' declared by '..label),path)
 checked[key]=true
 if project then project_models[path]=project end
end
for _,path in ipairs(M.native_paths)do check(path,'monster_models native manifest',true)end
for _,path in ipairs(M.custom_paths)do check(path,'monster_models custom manifest')end
-- Load declarations in isolation: skill/passive constructors are not invoked, and
-- none of their game/config dependencies need to initialize to audit model bytes.
local active_models=0
for _,name in ipairs({'monster_skills','monsters'})do
 local filename=root..'/map/script/game/map/thief/'..name..'.lua'
 local f=assert(io.open(filename,'rb'));local source=f:read('a');f:close()
 local env=setmetatable({require=function()return {}end},{__index=_G})
 local module=assert(load(source,'@'..filename,'t',env))()
 assert(type(module.models)=='table',name..' must expose its active model declarations')
 for key,path in pairs(module.models)do
  assert(type(path)=='string',name..'.models.'..key..' must be a path')
  check(path,name..'.models.'..key);active_models=active_models+1
 end
 -- Catch inline unit/FX paths as well, so a newly added literal cannot bypass the
 -- public model table and its dependency audit.
 for path in source:gmatch('%[%[(.-)%]%]')do
  if path:lower():match('%.md[lx]$')then check(path,name..' inline model')end
 end
end
if arg[4]=='--packed'then
 local archive=assert(storm.open(fs.path(root..'/.vscode/build/new_SLK.w3x'),true),'Cannot open built map')
 local parser=require 'w3xparser'
 for path,source in pairs(project_models)do
  assert(archive:load_file(path)==parser.mdxopt(source),'Packaged custom monster/effect model differs from source: '..path)
 end
 for _,path in ipairs({'script/game/map/thief/monster_models.lua','script/game/map/thief/monster_reference.lua','script/game/map/thief/monster_skills.lua','script/game/map/thief/monsters.lua'})do
  local f=assert(io.open(root..'/map/'..path,'rb'));local source=f:read('a');f:close()
  assert(archive:load_file(path:gsub('/',string.char(92)))==source,'Packaged monster module differs from source: '..path)
 end
 archive:close()
end
for _,archive in ipairs(archives)do archive:close()end
local texture_count=0;for _ in pairs(textures)do texture_count=texture_count+1 end
local model_count=0;for _ in pairs(checked)do model_count=model_count+1 end
print(('PASS: %d unique monster/effect models, %d active skill/passive declarations and %d texture dependencies exist; no reference custom asset is assumed present'):format(model_count,active_models,texture_count))
