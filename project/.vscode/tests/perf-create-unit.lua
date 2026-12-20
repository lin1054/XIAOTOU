-- Execute the real create_unit method in a minimal native boundary harness.
local f=assert(io.open('map/script/game/map/unit/base.lua','rb'));local source=f:read('a');f:close()
local first=assert(source:find('function player.__index:create_unit',1,true))
local last=assert(source:find('function player.__index:create_dummy',first,true))
local mode='error';local refs=0;local noop=function()end
game={data={unit={test={id='hfoo'}}}}
jass={CreateUnit=function()if mode=='error' then error('native failure')elseif mode=='zero' then return 0 else return 42 end end,
 SetUnitX=noop,SetUnitY=noop}
war3={string2id=function(id)assert(id=='hfoo');return 123 end}
dbg={handle_ref=function()refs=refs+1 end}
local player,getflag=assert(load('local create_trace=dofile("map/script/game/map/unit/create_trace.lua");local ignore_flag=false;local player={__index={}};local unit={region_enter_wait={},init_unit=function(h)return {handle=h}end};'..
 source:sub(first,last-1)..'\nreturn player,function()return ignore_flag end'))()
local p=setmetatable({handle=7},{__index=player.__index})
local point={type='point',get=function()return 10,20 end}
local ok,err=pcall(function()p:create_unit('test',point,180)end)
assert(not ok and err:find('id=hfoo owner=7 x=10 y=20 face=180',1,true) and not getflag() and refs==0)
mode='zero';assert(not pcall(function()p:create_unit('test',point)end) and not getflag() and refs==0)
mode='ok';assert(p:create_unit('test',point).handle==42 and refs==1 and not getflag())
print('PASS: native create exception and zero handle restore event guard, preserve diagnostics and allow later successful creation')
