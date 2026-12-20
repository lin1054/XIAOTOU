package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local R=require('game.map.thief.rules')
local frames,loops,handlers,sent={},{},{},{}
local methods={show=function(s)s.shown=true end,hide=function(s)s.shown=false end,
 set_text=function(s,v)s.text=v end,set_alpha=function(s,v)s.alpha=v end,set_normal_image=function(s,v)s.normal_image=v end}
local function builder(_,data)
 local f=setmetatable(data,{__index=methods});f.shown=data.is_show~=false
 frames[#frames+1]=f;return f
end
class={panel={builder=builder},button={builder=builder},text={builder=builder}}
local player={thief=R.new(1,246)}
game={player={self=player},ui_base_parent={l10={}},instance={},wait=function(_,fn)fn()end}
game.thief={phase='mode'}
function game.instance:event_path()return function(name)return function(fn)handlers[name]=fn end end end
ui={loop=function(_,fn)loops[#loops+1]=fn end}
package.preload['ui.client.util']=function()return {send_message=function(msg)sent[#sent+1]=msg end}end
dofile('map/script/界面/开局天赋.lua')
local root=frames[1];assert(not root.shown,'Talent must remain hidden before difficulty selection')
local cards={}
for _,f in ipairs(frames) do if f.w==360 and f.h==440 and f.on_button_clicked then cards[#cards+1]=f end end
assert(#cards==2)
cards[1].on_button_clicked();assert(#sent==0,'Premature talent clicks cannot submit before difficulty')
game.thief.phase='talent';loops[1]();assert(root.shown and not player.thief.hero,'Talent opens after difficulty and before hero creation')
assert(cards[1].name.text~=cards[2].name.text and cards[1].icon.normal_image~=cards[2].icon.normal_image)
cards[1].on_button_mouse_enter(cards[1]);assert(cards[1].glow.shown)
cards[1].on_button_mouse_leave(cards[1]);assert(not cards[1].glow.shown)
cards[1].on_button_clicked();cards[1].on_button_clicked();assert(#sent==1,'Repeated click must send only once')
local offer=player.thief.opening_talent
assert(sent[1].params[1]=='choose_talent' and sent[1].params[2]==offer.token and sent[1].params[3]==1)
assert(not player.thief.talent,'UI must not apply synchronized talent effects itself')
assert(R.choose_talent(player.thief,offer.token,1))
handlers['小偷-天赋选择成功'](nil,player,player.thief.talent_results)
loops[1]();assert(not root.shown,'Successful selection closes only the opening panel')
local choice_count=#player.thief.choices
loops[1]();assert(not root.shown and #player.thief.choices==choice_count,'Opening UI must not consume growth choices or reopen')
player.thief=R.new(1,333);game.thief.phase='mode';loops[1]();assert(not root.shown,'New session starts with difficulty')
game.thief.phase='talent';loops[1]();assert(root.shown,'New session gets its opening choice after difficulty')
-- 覆盖截图中的经济齿轮/重生及全部天赋：换行不截字、不拆颜色或小数。
local C=require('game.map.thief.config')
local function plain(text)return text:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('|n','\n')end
for _,id in ipairs(C.talent_order) do
 player.thief.opening_talent.options={id,'bag'};loops[1]()
 local card=cards[1];local body=card.description;local raw=C.talents[id].text
 assert(body.align=='auto_newline' and body.x>=0 and body.x+body.w<=card.w)
 assert(body.y+body.h<398,'Description must not overlap the selection prompt')
 local displayed=plain(body.text)
 assert(displayed:gsub('\n','')==raw:gsub('\n',''),'Wrapping must preserve the full description: '..id)
 local rows=0
 for line in (displayed..'\n'):gmatch('(.-)\n') do
  rows=rows+1;local width=0
  for _,cp in utf8.codes(line) do width=width+(cp<128 and (cp==32 and .6 or 1.4) or 2) end
  assert(width<=math.floor(body.w/body.font_size)+.001,'Line exceeds card width: '..id)
 end
 assert(rows<=7 and rows*body.font_size*2<=body.h,'Description exceeds card height: '..id)
 if id=='gear' then assert(body.text:find('|cff76ef520.35|r',1,true),'Preserve decimal highlight across wrapping') end
 assert(card.name.font_size==16 and card.name.x+card.name.w<=card.w)
end
print('PASS: separate automatic two-card opening UI, distinct names/icons, gold hover effect, synchronized one-time selection, success receipt, independent growth queue and new-session reopen')
print('PASS: all eight talent descriptions wrap within card bounds, retain full text, blank paragraphs and numeric color tokens; maximum seven lines')
