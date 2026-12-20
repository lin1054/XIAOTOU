package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
-- Exercise actual attribute registration and add/remove symmetry.
dofile('.vscode/tests/hero-mana.lua')
local hero=setmetatable({handle={}}, {__index=game.unit.__index})
hero:set('固定物伤',25);hero:add('固定物理伤害',10)
hero:set('固定法术伤害',40);hero:add('固定法伤',-5)
assert(hero:get('固定物伤')==35 and hero:get('固定法伤')==35)
local fixed=require 'game.map.thief.fixed_damage'
local function hit(kind,base,event,support)
    local data={['类型']=kind,['基础伤害']=base}
    fixed.apply(hero,event or {},data,support)
    assert(data['基础伤害']==base,'Fixed damage must not enter the multiplier pipeline')
    return base+(data['固定附伤'] or 0)
end
assert(hit('物理',100)==135 and hit('法术',100)==135)
assert(hit('真实',100)==100 and hit('异常',100)==100)
assert(hit('物理',0)==0 and hit('物理',100,{},true)==100)
assert(hit('物理',100,{thief_punch_suppressed=true})==100)
assert(fixed.total({physical_flat=100,physical_flat_green=20,physical_flat_percent=50,physical_flat_ex=10},'physical')==185)
assert(fixed.total({physical_flat=100,physical_flat_green=20,physical_flat_percent=50,physical_flat_ex=10,physical_flat_final=10},'physical')==200)
hero:add('固定物伤',-35);assert(hit('物理',100)==100)
hero:set('固定物伤',-10);assert(hit('物理',100)==100)
-- UI uses real module, simulated controls and input only; getters are read-only.
local frames,keys,loop={},nil,nil
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,set_text=function(s,v)s.text=v end}
methods.set_level=function(s,n)s.level=n;s.priority_applied=true end
local function builder(_,data)
    local f=setmetatable(data,{__index=methods});f.shown=data.is_show~=false
    for k,v in pairs(data) do if type(v)=='table' and v.type then v.parent=f;f[k]=builder(nil,v) end end
    frames[#frames+1]=f;return f
end
class={panel={builder=builder},text={builder=builder},button={builder=builder}}
local chat,active=false,true
japi={GetChatState=function()return chat end,IsWindowActive=function()return active end}
KEY={TAB=9,ESC=27}
ui={register_event=function(e)keys=e end,loop=function(_,fn)loop=fn end}
local values={['固定物伤']=150,['固定法伤']=320,['护甲']=100,['生命']=800,['生命上限']=1000}
local reads=0
hero={get=function(_,key)reads=reads+1;return values[key] or 0 end,get_xls_name=function()return '小偷' end,get_level=function()return 5 end}
game={player={self={hero=hero,thief={stats={},equipment={}}}},ui_base_parent={l10={}},wait=function(_,fn)fn()end}
local V=dofile('map/script/界面/英雄属性.lua')
assert(#frames==0 and not loop,'Closed attribute panel must allocate no frames or timer at startup')
keys.on_key_down(KEY.TAB)
local root;for _,f in ipairs(frames) do if f.role=='hero-attributes' then root=f end end
assert(root and root.shown)
assert(root.x>=370 and root.x+root.w<=1400 and root.y+root.h<=800,'Panel must clear navigation, right HUD and bottom console')
assert(root.level>=20,'Panel must have explicit priority above the later-created HUD')
assert(root.priority_applied,'The native frame priority must be set, not only the Lua metadata')
keys.on_key_down(KEY.TAB);assert(root.shown)
keys.on_key_down(KEY.TAB);assert(root.shown,'Repeated keydown must not toggle')
keys.on_key_up(KEY.TAB)
local snapshot=V.snapshot(hero,game.player.self.thief)
assert(table.concat(snapshot[2]):find('物理固伤：|cffffffff150',1,true))
assert(#snapshot==6 and snapshot[6][1]=='Ex属性（最终加成）')
values['固定物伤']=555;loop()
local found=false
for _,f in ipairs(frames) do
    if f.text=='|cff78d6cd555|r' then found=true;assert(f.align=='right') end
    if f.parent==root then assert(f.x>=0 and f.y>=0 and f.x+f.w<=root.w and f.y+f.h<=root.h) end
    if f.font_size then assert(f.font_path==[[resource\fonts.ttf]]) end
end
assert(found,'Open panel must refresh live values')
for _,f in ipairs(frames) do
    if f.parent and f.parent~=game.ui_base_parent.l10 then
        assert(f.x>=0 and f.y>=0 and f.x+f.w<=f.parent.w and f.y+f.h<=f.parent.h,'Nested controls must remain within their card')
    end
end
if arg[1] then
    local function encode(v)
        if type(v)=='string' then return '"'..v:gsub('\\','\\\\'):gsub('"','\\"'):gsub('\n','\\n'):gsub('\r','')..'"' end
        if type(v)=='number' or type(v)=='boolean' then return tostring(v) end
        local out={};for k,value in pairs(v) do out[#out+1]=encode(k)..':'..encode(value) end
        return '{'..table.concat(out,',')..'}'
    end
    local ids,output={},{}
    local function emit(f)
        if ids[f] then return end
        if f~=root then emit(f.parent) end
        local id=#output+1;ids[f]=id
        local record={id=id,parent=f==root and 0 or ids[f.parent]}
        for _,key in ipairs({'x','y','w','h','text','font_size','normal_image','alpha','align'}) do record[key]=f[key] end
        output[#output+1]=encode(record)
    end
    for _,f in ipairs(frames) do emit(f) end
    local file=assert(io.open(arg[1],'wb'))
    file:write('{"snapshots":[{"label":"英雄属性 · 六区卡片布局","root":{"w":'..root.w..',"h":'..root.h..'},"frames":['..table.concat(output,',')..']}]}')
    file:close()
end
local count=#frames;for _=1,100 do loop() end;assert(#frames==count)
keys.on_key_down(KEY.ESC);assert(not root.shown)
local before=reads;loop();assert(reads==before,'Hidden panel must not read attributes')
chat=true;keys.on_key_down(KEY.TAB);assert(not root.shown);chat=false
active=false;keys.on_key_down(KEY.TAB);assert(not root.shown);active=true
keys.on_key_down(KEY.TAB);assert(root.shown);active=false;loop();assert(not root.shown)
active=true;keys.on_key_down(KEY.TAB);assert(root.shown,'Focus loss clears held state');keys.on_key_up(KEY.TAB)
hero.removed=true;loop();assert(not root.shown)
hero.removed=false;game.player.self.hero=nil;keys.on_key_down(KEY.TAB);assert(not root.shown)
print('PASS: fixed damage attributes, typed hits/exclusions, live Tab panel, bounds/fonts, chat/focus/held keys, missing hero and stable control count')
