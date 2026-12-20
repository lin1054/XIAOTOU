-- Artifact presentation is derived from actual configuration, not screenshot values.
package.path='map/script/?.lua;map/script/?/init.lua;'..package.path
local available={['custom/kept.blp']=true}
package.preload['jass.storm']=function()return {load=function(path)return available[path]and 'BLP1mock'or nil end}end
local G=require '界面.提示框神器数据'
local C=require 'game.map.thief.config'
local phoenix_id,phoenix
for id,d in pairs(C.artifacts)do if d.name=='凤凰羽翼'then phoenix_id,phoenix=id,d end end
assert(phoenix,'Phoenix artifact fixture missing')
local store_card={title=phoenix.name,tip=phoenix.text..'|n本局持有：0',blocks={},level=1}
G.apply(store_card,{tooltip_artifact=true,tooltip_artifact_id=phoenix_id,thief_product=true,thief_state={artifacts={[phoenix_id]=2}}},'store')
assert(store_card.attributes:find('杀敌力量',1,true) and store_card.attributes:find('最大生命值',1,true))
assert(not store_card.attributes:find('每秒',1,true) and #store_card.blocks>0)
assert(store_card.blocks[1].text:find('凤凰',1,true) and not store_card.blocks[1].text:find('本局持有',1,true))
assert(store_card.footer:find('本局持有：2',1,true) and store_card.footer:find('满栏不扣款',1,true))
local function plain(value)return tostring(value or ''):gsub('|[cC]%x%x%x%x%x%x%x%x',''):gsub('|[rR]',''):gsub('|n','\n')end
local function section(d)return {title=d.name,tip=d.text,art=d.raw['图标'],blocks={},level=1,cost='消耗：1000钻石'}end
local diamond=section(C.artifacts.IC01)
G.apply(diamond,{name='小偷_神器_IC01'},'item')
assert(diamond.category=='神器'and diamond.badge=='神器'and diamond.subtitle=='被动 · 收益神器')
assert(plain(diamond.attributes)=='偷钱+16666'and #diamond.blocks==2)
assert(diamond.blocks[1].title=='特殊效果1'and plain(diamond.blocks[1].text)=='每3秒，获得1钻石')
assert(diamond.blocks[2].title=='特殊效果2'and plain(diamond.blocks[2].text)=='每10钻石提供666每秒黄金')
assert(plain(diamond.footer)=='购买：1000钻石 · 最多穿戴1件'and diamond.cost==nil and diamond.level==nil)
assert(diamond.art==[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]],'Missing custom icon must resolve to a usable native image')
for _,text in ipairs({diamond.attributes,diamond.blocks[1].text,diamond.blocks[2].text,diamond.footer})do
 assert(text:find('|cff76ef52',1,true),'Artifact numbers use the requested green emphasis')
 for _,mark in ipairs({'「','」','≤','≥','技能：'})do assert(not text:find(mark,1,true),'Raw planning markers cannot reach the card')end
end
local crown=section(C.artifacts.IC04);crown.title='国王之冠 ×3';crown.art='custom/kept.blp'
local physical={type='item',thief_uid=9,_thief_level=3}
physical.thief_state={inventory={{uid=9,id='IC04',artifact=true,level=3,physical=physical}}}
G.apply(crown,{item=physical},'item',physical)
assert(crown.title=='国王之冠 ×3'and crown.art=='custom/kept.blp','Actual item title and available art stay authoritative')
assert(plain(crown.attributes)=='全属性+45000'and plain(crown.footer):match('^[^\n]+')=='购买：1000钻石 · 最高叠加10层')
assert(plain(crown.footer):find('\n右键选中；左键整理或丢下；右键或Esc取消。',1,true),'Real carried items retain a concise operation footer')
assert(not crown.footer:find('穿戴',1,true),'Stack layers cannot be mislabeled as item count')
assert(#crown.blocks==1 and plain(crown.blocks[1].text):find('最高叠加10层',1,true))
local chicken=section(C.artifacts.IC20);G.apply(chicken,{artifact_id='IC20'},'store')
assert(plain(chicken.footer)=='购买：1000钻石 · 最多穿戴7件','Carry limits use the raw artifact record')
local discounted=section(C.artifacts.IC01)
G.apply(discounted,{name='小偷_神器_IC01',get_pay_price=function()return '钻石',750 end},'store')
assert(plain(discounted.footer)=='购买：750钻石 · 最多穿戴1件','Live store price takes priority over catalog base price')
local custom={title='外部神器',tip='自定义说明与「标记」|n技能：特殊效果:|n每2秒造成3点伤害。',art='custom/kept.blp',blocks={{title='操作权限',text='未开启共享'}}}
G.apply(custom,{artifact=true},'store')
assert(custom.title=='外部神器'and custom.art=='custom/kept.blp'and custom.footer==nil,'Unknown artifacts must not invent price/cap')
assert(plain(custom.attributes)=='自定义说明与标记'and #custom.blocks==2 and custom.blocks[2].title=='操作权限')
local plain_custom={title='未知被动',tip='获得护甲，并减少受到的伤害。',blocks={}}
G.apply(plain_custom,{artifact=true},'item')
assert(plain_custom.attributes==''and #plain_custom.blocks==1 and plain_custom.blocks[1].title=='神器效果')
local no_state_title=section(C.artifacts.IC01);G.apply(no_state_title,{artifact=true},'item')
assert(no_state_title.artifact_id=='IC01','Catalog identity also resolves from the actual displayed title')
local combined=section(C.artifacts.IC22);G.apply(combined,{artifact_id='IC22'},'item')
assert(plain(combined.footer)=='合成获得 · 最多穿戴1件','A crafting-only artifact must not advertise a purchase action')
local unrelated={title='未登记神器',tip='自定义说明',blocks={}}
G.apply(unrelated,{artifact=true,thief_state={inventory={{artifact=true,id='IC01',uid=8}}},price='unknown_price'},'store')
assert(unrelated.artifact_id==nil and unrelated.footer==nil,'Missing physical handles/unknown expressions cannot invent artifact identity or price')
local unknown_cost={title='未知神器',tip='说明',blocks={},cost='消耗：220木材'}
G.apply(unknown_cost,{artifact=true},'item')
assert(unknown_cost.cost=='消耗：220木材','Explicit costs must survive an unknown artifact catalog identity')
local active_mana=section(C.artifacts.IC01);active_mana.cost='消耗：30魔法'
G.apply(active_mana,{name='小偷_神器_IC01'},'item')
assert(active_mana.cost=='消耗：30魔法'and plain(active_mana.footer):find('1000钻石',1,true),'Activation mana and purchase price remain separate')
local A=require '界面.自适应提示框'
for _,object in ipairs({{name='小偷_神器_IC01'},{item_type={['小偷神器']=true}},{tooltip_artifact=true},{name='ordinary'}})do
 for route,expected in pairs({skill='adaptive_skill',skill_icon='adaptive_skill',item='adaptive_item',store='adaptive_store'})do
  assert(A.route(object,route)==expected,'Artifact and ordinary public entries must reach the same gold renderer')
 end
 assert(A.route(object,'adaptive_item')=='adaptive_item','Explicit adaptive class retains the new renderer')
end
local actual=A.sections({name='小偷_神器_IC01',title='永恒钻石',tip=C.artifacts.IC01.text},'item')[1]
assert(plain(actual.attributes)=='偷钱+16666'and #actual.blocks==2 and actual.level==nil,'Real section adapter invokes the artifact data helper')
local artifact_count=0
for id,d in pairs(C.artifacts)do
 local parsed=section(d);G.apply(parsed,{name='小偷_神器_'..id},'item')
 assert(parsed.artifact_id==id and parsed.art~=''and (parsed.attributes~=''or #parsed.blocks>0),'Configured artifact content cannot disappear: '..id)
 for _,block in ipairs(parsed.blocks)do assert(not plain(block.text):find('技能:',1,true),'Raw skill marker remains in '..id)end
 artifact_count=artifact_count+1
end
assert(artifact_count==24)
-- Data extraction has no control constructors and does not write gameplay rows.
assert(C.artifacts.IC01.raw['提示扩展']:find('「16666」',1,true)and C.artifacts.IC04.raw['最高叠加层数']==10)
print('PASS: gold artifact card uses actual IC01 values, separate effects/footer, real crown layers, configured carry limits, live prices, safe icons and unknown-artifact fallback')
