package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local tags,loops,handlers={}, {}, {}
local owner={}
game={player={self=owner},float_font_parent={},config={['伤害飘字上限']=90},instance={}}
package.loaded['jass.common']={CreateTextTag=function()error('Floating text must explicitly use the UI font')end}
class={text={}}
function class.text:builder(data)
 assert(data.font_path=='resource\\fonts.ttf' and data.parent==game.float_font_parent)
 local t={_id=#tags+1,text=data.text,config=data}
 function t:set_font_size(size,path)assert(path=='resource\\fonts.ttf');self.size=size;self.font=path end
 function t:set_world_position(x,y,z,anchor)assert(not self.dead);self.x,self.y,self.z=x,y,z;assert(anchor=='center')end
 function t:set_alpha(a)self.alpha=math.floor(a*255+.5)end
 function t:update_world_position()self.projected=true end
 function t:unbind_world()self.unbound=true end
 function t:destroy()assert(not self.dead,'Double destroy');self._id=nil;self.dead=true end
 tags[#tags+1]=t;return t
end
ui={loop=function(_,fn)local t={fn=fn,remove=function(self)self.removed=true end};loops[#loops+1]=t;return t end}
local function advance(ms) local timer=loops[#loops];timer.interval=ms;timer.fn(timer) end
local function point(x,y,z)return {get=function()return x,y,z end}end
local target={get_point=function()return point(100,200,0)end,is_visible=function()return true end}
local source={get_point=function()return point(0,200,0)end}
local F=require '界面.预置.参考漂浮文字'
assert(F.damage_number(9999.9)=='9999' and F.damage_number(10000)=='1万' and F.damage_number(123456789)=='1亿')
local hit={player1=owner,player2={},source=source,target=target,point=point(100,200,0),num=123.9,damage_type='物理'}
F.damage(hit);assert(#tags==0,'Ordinary noncrit hits stay hidden')
hit.crit=true;F.damage(hit)
assert(#tags==1 and tags[1].text=='|cffff8b8b暴击123|r')
assert(tags[1].size==12 and tags[1].font=='resource\\fonts.ttf' and tags[1].projected)
advance(300);assert(math.abs(tags[1].x-130)<1e-8 and math.abs(tags[1].y-350)<1e-8,'Exact quadratic apex')
advance(400);assert(tags[1].x>130 and tags[1].y<350 and tags[1].alpha==153,'Descend and fade after half life')
advance(300);assert(tags[1].dead and F.count()==0 and loops[#loops].removed)
target.thief_boss=true;hit.damage_type='法术';F.damage(hit)
assert(tags[2].text=='|cff5ac3ff暴击123|r' and tags[2].size==20)
advance(1000)
target.thief_boss=false;hit.crit=false;hit.damage_type='真实';F.damage(hit)
assert(tags[3].text=='|cffff83e8123|r')
advance(720);assert(math.abs(tags[3].y-350)<1e-8,'True damage apex at 60 percent')
advance(480)
hit.player1={};hit.player2={};F.damage(hit);assert(#tags==3,'Foreign combat stays private')
target.is_visible=function()return false end;hit.player1=owner;F.damage(hit);assert(#tags==3,'No fog leak')
target.is_visible=function()return true end
local item=F.resource{player1=owner,target=target,point=point(100,200),resource_type='黄金',num=7.7,crit=true}
local tag=item.label
assert(tag.text=='|cffffcc00+7.7(暴)|r')
advance(250);assert(tag.y==222.5 and tag.alpha==255)
advance(125);assert(tag.alpha==128)
advance(125);assert(tag.dead)
F.status{point=point(0,0),text='闪避',size=9}
tag=tags[#tags];assert(tag.size==34)
advance(200);assert(tag.size==8 and tag.y==0)
advance(800);assert(tag.dead)
F.show{point=point(0,0),mode='reward',text='神器',size=8,duration=1000,fade=.6}
tag=tags[#tags];advance(300);assert(tag.size==12 and math.abs(tag.y-61.2)<1e-8)
advance(700);assert(tag.dead)
F.show{point=point(0,0),mode='growth',text='+10木材',size=8,duration=4000,height=100}
tag=tags[#tags];advance(1200);assert(tag.size==10 and math.abs(tag.y-65.7)<1e-8)
advance(2800);assert(tag.dead)
-- One local timer, bounded live handles, oldest-first eviction, all released after a long frame.
local baseline=#loops
for i=1,250 do F.show{point=point(i,0),text=i} end
assert(F.count()==90 and #loops==baseline+1)
advance(5000);assert(F.count()==0 and loops[#loops].removed)
for _,t in ipairs(tags)do assert(t.dead and t.unbound)end
game.hide_jump_text=true;local count=#tags;F.show{point=point(0,0),text='hidden'};assert(#tags==count)
-- Exercise actual UI event adapter for the two reward animations and native damage.
function game.instance:event_path()return function(name)return function(fn)handlers[name]=fn end end end
japi={DzIsWindowActive=function()return true end}
dofile('map/script/界面/预置/UI飘字.lua')
game.hide_jump_text=false
handlers['UI飘字'](nil,{type='获得神器',player=owner,target=target,point=point(0,0),text='神器'})
assert(tags[#tags].text=='|cfffed312神器|r')
handlers['UI飘字'](nil,{type='成长奖励',player=owner,target=target,point=point(0,0),text='主线 1/120'})
assert(ui.get_jumptext_count()==2)
advance(4000);assert(F.count()==0)
print('PASS: all floating text explicitly uses fonts.ttf UI controls; crit/true/BOSS paths, local/fog guards, rise/fade/scale, 250 events and complete projection/frame/timer cleanup')
