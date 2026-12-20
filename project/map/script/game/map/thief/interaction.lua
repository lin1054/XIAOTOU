-- 建筑商品、英雄成长入口与实物装备。资源/等级仍由 rules 原子结算。
local C=require('game.map.thief.config')
local R=require('game.map.thief.rules')
local T=require('game.map.thief.talents')
local Description=require('game.map.thief.description')
local jass=require('jass.common')
local client=require('ui.client.util')
local Slots=require('game.map.thief.inventory_slots')
local Field=require 'game.map.thief.loot_field'
local I={}
local plan=C.flow.coop
local hero_cooldown_fields={AB01='rain_at',AB04='hand_at',AB09='dragon_at',AB14='fireball_at',AB15='tranquil_at'}
-- 技能栏已有冷却模型；图标只读取真实释放截止时间，不启动原生技能冷却。
function I.skill_cooldown(s,id)
 if not s or not id or not R.active(s) or s.support_mode or not s.hero or s.hero.removed or not s.hero:is_alive() then return 0,0 end
 local deadline=0;local duration_id=id
 if C.skills[id] then
  if not s.skills[id] or not C.skills[id].raw.TriggerSystemData.jn1.CD then return 0,0 end
  deadline=s.cooldowns and s.cooldowns[id] or 0
  if id=='missile' and deadline<=game.clock()/1000 and (s.vars['循环魔弹数量'] or 0)>0 and (s.vars['循环魔弹间隔'] or 0)>0 then deadline=s.cycle_at or 0;duration_id='missile_cycle' end
 elseif hero_cooldown_fields[id] and s.heroes[id] then deadline=s[hero_cooldown_fields[id]] or 0
 else return 0,0 end
 local remaining=math.max(0,deadline-game.clock()/1000)
 if remaining==0 then return 0,0 end
 local duration=s.cooldown_durations and s.cooldown_durations[duration_id] or remaining
 return remaining,math.max(remaining,duration)
end
local function bind_skill_display(proto)
 function proto:get_cd() return (I.skill_cooldown(self.thief_state,self.thief_skill_id)) end
 function proto:get_show_cd() return I.skill_cooldown(self.thief_state,self.thief_skill_id) end
 proto.dynamic_tooltip=true
 function proto:get_tip()
  local s,id=self.thief_state,self.thief_skill_id
  if s and C.skills[id] then return Description.skill(s,id) end
  if s and C.heroes[id] then return Description.render(s,C.heroes[id],{color=true}) end
  return self.tip or self.describe or ''
 end
end
I.selection='小偷_成长选择'
I.items={gem='小偷_贪婪宝石',gloves='小偷_攻速手套',wand='小偷_治疗妖棒',staff='小偷_极速法杖'}
local icons={gem=[[ReplaceableTextures\CommandButtons\BTNGem.blp]],
 staff=[[ReplaceableTextures\CommandButtons\BTNStaffOfSanctuary.blp]],
 gloves=[[ReplaceableTextures\CommandButtons\BTNGlove.blp]],
 wand=[[ReplaceableTextures\CommandButtons\BTNHealingWard.blp]],
 choice=[[ReplaceableTextures\CommandButtons\BTNSelectHeroOn.blp]],
 multishot=[[ReplaceableTextures\CommandButtons\BTNImprovedBows.blp]],
 book=[[ReplaceableTextures\CommandButtons\BTNTome.blp]],
 worker=[[ReplaceableTextures\CommandButtons\BTNPeasant.blp]],
 cargo=[[ReplaceableTextures\CommandButtons\BTNHumanLumberUpgrade1.blp]],
 swallow=[[ReplaceableTextures\CommandButtons\BTNDevour.blp]],
 exchange=[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]],
 investment=[[ReplaceableTextures\CommandButtons\BTNMGExchange.blp]]}

icons.summon=icons.exchange
local equipment={table.unpack(C.equipment_order)}
for i,id in ipairs(C.loot_order) do
 equipment[#equipment+1]=id
 I.items[id]='小偷_战利装备_'..i
 icons[id]=({icons.multishot,icons.staff,icons.exchange,icons.wand})[i] or icons.gem
end
local function local_send(skill,action,id)
 local owner=skill.owner_player or skill.owner and skill.owner:get_owner()
 if owner~=game.player.self or not R.active(owner.thief) then return true end
 local now=os.clock()
 -- 同一帧原生按钮和自定义遮罩可能同时上报，只发送一次。
 if skill._thief_click_at and now-skill._thief_click_at<0.12 then return true end
 skill._thief_click_at=now
 client.send_message({type='小偷初版',func_name='action',params={action,id}},false)
 return true
end

local function define(name,title,tip,art,extra)
 local data={name=name,title=title,tip=tip,describe=tip,art=art,need_blend=false,target_type=0,
  instant=1,cost=0,cool=0,level=1,max_level=1,attribute={},key='',show_stack=0}
 for key,value in pairs(extra or {}) do data[key]=value end
 game.data.skill[name]=data
 return game.skill[name]
end

function I.register()
 if I.registered then return end
 I.registered=true
 local select=define(I.selection,'技能选择','消耗免费次数或木材，抽取普通技能、辅助技能或专属强化。',icons.choice,{key='F'})
 function select:on_local_mouse_click()
  return local_send(self,'buy_skill')
 end
 function select:on_cast_start()
  if self.owner and R.active(self.owner:get_owner().thief) and self.owner:get_owner().thief.talent then
   game.thief.action(self.owner:get_owner(),'buy_skill')
  end
 end
 for _,id in ipairs(C.auxiliary_order) do
  local d=C.auxiliary[id]
  define('小偷_辅助_'..id,d.name,d.text,d.art,{passive=true})
 end
 define('小偷_天赋展示','开局天赋','已选择的开局天赋。',C.talents.thief.art,{passive=true})
 for _,id in ipairs(equipment) do
  local name=I.items[id]
  local d=C.equipment[id]
  local item=define(name,d.name,'点击升级，按新旧等级成本补差；满级停止扣费。',icons[id])
  game.data.item[name]={name=name,can_drop=true,pawnable=false,auto_use=false,max_stack=1,
   item_type={'小偷装备'},model=[[Objects\InventoryItems\TreasureChest\treasurechest.mdl]]}
  function item:on_local_mouse_click()
   if self.item then return local_send(self,'use_item',self.item.thief_uid) end
   return true
  end
  function item:on_cast_start()
   local physical=self.item
   if physical and physical.thief_state and physical.owner==physical.thief_state.hero then
    game.thief.action(physical.thief_state.player,'use_item',physical.thief_uid)
   end
  end
 end
 for i,id in ipairs(C.skill_order) do
  local d=C.skills[id]
  local arts={[[ReplaceableTextures\CommandButtons\BTNClusterRockets.blp]],
   [[ReplaceableTextures\CommandButtons\BTNForceOfNature.blp]],[[ReplaceableTextures\CommandButtons\BTNHolyBolt.blp]]}
  bind_skill_display(define('小偷_已学_'..id,d.name,d.text,d.art or arts[i] or icons.choice,{passive=true}))
 end
 for _,id in ipairs(C.hero_order) do local d=C.heroes[id];bind_skill_display(define('小偷_进化_'..id,d.name..'·'..d.ability,d.text,d.art,{passive=true})) end
 for _,id in ipairs(C.sorted(C.artifacts)) do
  local d=C.artifacts[id];local name='小偷_神器_'..id;I.items[id]=name
  local item=define(name,d.name,d.text,icons.exchange)
  game.data.item[name]={name=name,can_drop=true,pawnable=false,auto_use=false,max_stack=1,item_type={'小偷神器'},model=[[Objects\InventoryItems\TreasureChest\treasurechest.mdl]]}
  function item:on_local_mouse_click() if self.item then return local_send(self,'use_item',self.item.thief_uid) end;return true end
  function item:on_cast_start() local it=self.item;if it and it.thief_state then game.thief.action(it.thief_state.player,'use_item',it.thief_uid) end end
 end
end

local function product(s,shop,slot,id,title,tip,action)
 local name='小偷_商品_'..id
 local tech=C.tech[R.tech_aliases[id] or id]
 local proto=define(name,title,tip,tech and tech.raw['图标'] or icons[id] or icons.book)
 function proto:on_local_mouse_click() return local_send(self,'shop_buy',self.uuid) end
 function proto:async_on_prepare_buy()
  local_send(self,'shop_buy',self.uuid)
  return false
 end
 local skill=assert(shop:add_sell(name,slot),'添加初版商品失败：'..id)
 skill.thief_product=true;skill.owner_player=s.player
 if action=='research' then skill.tooltip_technology_id=R.tech_aliases[id] or id;skill.thief_state=s end
 s.products[skill.uuid]={skill=skill,store=shop,id=id,action=action,name=name}
 return skill
end

local Technology=require('game.map.thief.technology')
I.tech_info=Technology.info

function I.swallow_info(s)
 local f=C.challenge;local count=s.swallowed;local cost=f.swallow_cost*(count+1)^2
 local cost_text=Description.number(cost)
 local status='需要持有贪婪宝石Max'
 local gem=false;for _,entry in ipairs(s.inventory)do if entry.id=='gem'and entry.level==C.equipment.gem.cap and entry.carried~=false then gem=true;break end end
 if count>=f.swallow_limit then status='已达吞噬上限'
 elseif s.special and s.special.kind=='swallow'then status='吞噬挑战进行中'
 elseif s.special or s.challenge=='running'then status='已有挑战进行中'
 elseif s.support_mode then status='辅助形态不能发起挑战'
 elseif not s.hero:is_alive()then status='英雄死亡时不能挑战'
 elseif gem then status=s.diamonds+math.floor(s.gold/R.exchange_rate(s))>=cost and '可以发起吞噬挑战'or '钻石不足'end
 local title='宝石吞噬 '..count..'/'..f.swallow_limit
 local tip=status..'|n持有贪婪宝石Max后，点击发起限时'..f.seconds..'秒的吞噬挑战。'
 if count<f.swallow_limit then title=title..' - '..cost_text..'钻石';tip=tip..'|n本次消耗：'..cost_text..'钻石。'end
 tip=tip..'|n成功后主装不占格，保留满级属性，额外偷钱+'..f.swallow_reward..'。失败退还挑战费用。'
 return {title=title,tip=tip}
end

function I.refresh_tech_products(s)
 if not s.tech_shop then return false,'缺少科技商店' end
 local order=Technology.order(s)
 local signature=table.concat(order,',')
 assert(#order<=9,'科技商店当前研究超过两排容量')
 for _,uuid in ipairs(s.tech_products or {}) do
  local entry=s.products[uuid]
  if entry then s.tech_shop:remove_skill(entry.name);s.products[uuid]=nil end
 end
 s.tech_products={};s.tech_order_signature=signature;s.investment_product=nil
 local function add(slot,id,title,tip,action)
  local skill=product(s,s.tech_shop,slot,id,title,tip,action)
  s.tech_products[#s.tech_products+1]=skill.uuid
  if id=='investment' then s.investment_product=skill end
 end
 -- 技能槽自下向上编号：顶排9–12，中排5–8。第9项仅在紧凑布局中使用槽1。
 local slots={9,10,11,12,5,6,7,8,1}
 for index,id in ipairs(order) do
   local info=I.tech_info(s,id)
   local alias=({KA01='investment',KA02='multishot',KA10='book'})[id] or id
   add(slots[index],alias,info.title,info.tip,'research')
   if #order==9 then
    -- 顶排五项，中排四项；64像素图标仍位于原四列区域内。
    local column=index==9 and 4 or index-1
    local x,y=1400,810
    if index<=4 or index==9 then x=1400+column*66.75
    else x,y=1400+(index-5)*89,900 end
    s.products[s.tech_products[#s.tech_products]].skill.thief_command_position={x,y}
   end
 end
 return true
end

function I.refresh_kill_products(s)
 if not s.kill_shop_unit then return end
 local rows={}
 for i,id in ipairs(Technology.kill_order) do
  local info=Technology.info(s,id)
  rows[#rows+1]={key=id,slot=8+i,title=info.title,tip=info.tip,action='research',a=id,level=info.status.level}
 end
 local slots={5,6,7,8,1,2}
 for i=1,C.flow.shops.kill_options do
  local id=s.kill_options and s.kill_options[i]
  if id then
   local d=C.kill_shop[id]
   rows[#rows+1]={key='kill_option_'..i,slot=slots[i],title=d.name..' - '..Description.number(R.kill_price(s,id))..'杀敌',
    tip=d.text..'|n本轮限选一件。'..(id=='KD07' and '立即获得。' or '持续'..plan.kill_buff_seconds..'秒。'),action='kill_buy',a=s.kill_token,b=i,art=d.raw['图标']}
  end
 end
 local free=s.kill_refreshes>0
 rows[#rows+1]={key='kill_refresh_auto',slot=3,
  title=free and ('免费刷新（'..s.kill_refreshes..'次）') or ('刷新 - '..C.flow.shops.kill_refresh_cost..'杀敌'),
  tip='刷新随机兑换商品。有免费次数时优先免费，否则消耗'..C.flow.shops.kill_refresh_cost..'杀敌。免费恢复时间见商店头顶。',
  action='kill_refresh_auto',a='auto',art=[[ReplaceableTextures\CommandButtons\BTNPatrol.blp]]}
 local parts={}
 for _,row in ipairs(rows) do parts[#parts+1]=row.key..row.title..row.tip..tostring(row.a) end
 local signature=table.concat(parts,'|')
 if signature==s.kill_product_signature then return end
 -- 余额/缺口和免费次数只改变文字；仅商品身份、位置、购买凭据变化才重建。
 local structure={}
 for _,row in ipairs(rows) do structure[#structure+1]=table.concat({row.key,row.slot,row.action,tostring(row.a),tostring(row.b),row.art or ''},':') end
 local layout=table.concat(structure,'|')
 if layout==s.kill_product_layout then
  for i,row in ipairs(rows) do
   local entry=s.products[s.kill_products[i]];local skill=entry.skill
   entry.level=row.level
   if skill.title~=row.title or skill.tip~=row.tip then
    skill.title=row.title;skill.tip=row.tip;skill.describe=row.tip;skill:fresh()
   end
  end
  s.kill_product_signature=signature
  return
 end
 for _,uuid in ipairs(s.kill_products or {}) do
  local old=s.products[uuid];if old then s.kill_shop_unit:remove_skill(old.name);s.products[uuid]=nil end
 end
 s.kill_products={};s.kill_product_signature=signature;s.kill_product_layout=layout
 for _,row in ipairs(rows) do
  local skill=product(s,s.kill_shop_unit,row.slot,row.key,row.title,row.tip,row.action)
  s.products[skill.uuid].id=row.a;s.products[skill.uuid].argument=row.b
  s.products[skill.uuid].kill_shop_product=true
  s.products[skill.uuid].level=row.level
  if row.art then skill.art=row.art;skill:fresh() end
  s.kill_products[#s.kill_products+1]=skill.uuid
 end
end

-- 固定槽位只更新文案；不会随资源/倒计时变化重建商品技能。
function I.refresh_progression_products(s)
 if not s.main_shop then return end
 local rows={}
 local status=({locked='先击杀诅咒金矿解锁',ready='可以挑战',running='挑战进行中',cooldown='等待重试',success='全部完成'})[s.challenge] or s.challenge
 if s.challenge=='running' then status=status..' · 剩余'..s.challenge_left..'秒'
 elseif s.challenge=='cooldown' then status=status..' · '..s.retry_left..'秒' end
 rows[#rows+1]={shop=s.main_shop,slot=9,key='main_challenge',action='challenge',title='主线 '..s.main_completed..'/'..C.main_count,
  tip=status..'|n点击发起下一次主线挑战。限时'..C.challenge.seconds..'秒；死亡或超时失败。|n当前阶段 '..s.main_stage..'/'..C.main_stages,art=[[ReplaceableTextures\CommandButtons\BTNAttack.blp]]}
 rows[#rows+1]={shop=s.main_shop,slot=10,key='main_auto',action='auto',title='自动主线：'..(s.auto and '开启' or '关闭'),
  tip='点击切换自动主线。开启后满足条件时自动发起下一关；关闭时会取消正在进行的主线。',art=[[ReplaceableTextures\CommandButtons\BTNPatrol.blp]]}
 local slots={9,10,11,12,5,6,7,8,1,2,3}
 local index=0
 for _,id in ipairs(C.artifact_order) do if s.artifact_stock and s.artifact_stock[id] then
  index=index+1;assert(slots[index],'神器商店商品超出容量')
  local d=C.artifacts[id]
  rows[#rows+1]={shop=s.artifact_shop,slot=slots[index],key='artifact_'..id,action='artifact',id=id,
   title=d.name..' - '..Description.number(d.price)..'钻石',tip=d.text..'|n本局持有：'..(s.artifacts[id] or 0)..'。购买后给予英雄；满栏不扣款。',art=d.raw['图标']}
 end end
 rows[#rows+1]={shop=s.artifact_shop,slot=4,key='artifact_blind',action='blind_box',title='神器盲盒 '..s.blind_bought..'/'..C.flow.shops.blind_limit..' - '..Description.number(R.blind_price(s))..'钻石',
  tip='随机获得未上架、未抽过且未持有的一件神器；满栏不收费。',art=[[ReplaceableTextures\CommandButtons\BTNChestOfGold.blp]]}
 s.progression_products=s.progression_products or {}
 for _,row in ipairs(rows) do
  local entry=s.products[s.progression_products[row.key]]
  if not entry then
   local skill=product(s,row.shop,row.slot,row.key,row.title,row.tip,row.action)
   s.progression_products[row.key]=skill.uuid;entry=s.products[skill.uuid];entry.id=row.id
   if row.action=='artifact' then
    skill.tooltip_artifact=true;skill.tooltip_artifact_id=row.id;skill.thief_state=s
   end
  end
  local skill=entry.skill
  if not entry.initialized or skill.title~=row.title or skill.tip~=row.tip then
   entry.initialized=true;skill.title=row.title;skill.tip=row.tip;skill.describe=row.tip
   if row.art then skill.art=row.art end
   skill:fresh()
  end
 end
end

function I.attach(s)
 I.register()
 s.products={}
 -- 技能栏上排第三格；保留 F 快捷键与同步点击入口。
 s.choice_skill=assert(s.hero:add_skill(I.selection,'英雄',11))
 local scene=assert(s.player.lumber_hauling,'缺少玩家商店场景')
 s.general_shop,s.tech_shop=scene.general_shop,scene.shop
 local regions=require('data.region_config')
 local r=assert(regions['杀敌商店'..s.id],'缺少杀敌商店区域')
 local x,y=(r[1]+r[3])/2,(r[2]+r[4])/2
 s.kill_shop_unit=assert(s.player:create_unit('杀敌商店',game.point(x,y),270),'杀敌商店创建失败')
 s.kill_shop_unit.XLS_data={name='杀敌商店',art=''}
 s.kill_shop_unit:set_pathing(false)
 local main=assert(regions['主线任务'..s.id],'缺少主线商店区域')
 local mx,my=(main[1]+main[3])/2,(main[2]+main[4])/2
 local function create_shop(name,px,py)
  local shop=assert(s.player:create_unit(name,game.point(px,py),270),name..'创建失败')
  shop.XLS_data={name=name,art=''};shop:set_pathing(false)
  return shop
 end
 s.main_shop=create_shop('主线商店',mx,my)
 s.artifact_shop=create_shop('神器商店',x+(mx-x)*0.36,y+(my-y)*0.36)
 for _,shop in ipairs({s.general_shop,s.tech_shop,s.kill_shop_unit,s.main_shop,s.artifact_shop}) do
  shop.thief_custom_shop=true
  -- nxts 从创建时就没有中立购买者和原生库存，避免引擎再查找已移除的 Aneu。
  shop.sell={}
  store_class.conver(shop)
  shop:set_owner_player(s.player)
  -- 商品归属建筑；允许远程选中建筑采购，实际买家固定为该玩家英雄。
  shop.data.dont_need_change_target=true
 end
 local equipment_slots={gem=9,gloves=11}
 for _,id in ipairs({'gem','gloves'}) do
  local d=C.equipment[id]
  product(s,s.general_shop,equipment_slots[id],id,d.name..' - '..d.price..'黄金',(id=='gem' and '主装共10阶。满阶可挑战吞噬，保留收益并释放格子。' or '副装可选攻速、极速、恢复或偷钱。装备管理中随时换形。')..'|n每种限带一件，点击升级。','buy')
 end
 product(s,s.general_shop,12,'summon','召唤装备宝箱 - '..plan.chest.cost..'黄金','战区随机召唤1至5级宝箱。击破后装备落在商店外的草地，可在装备管理中取回或合成。','summon')
 local swallow=I.swallow_info(s)
 product(s,s.general_shop,10,'swallow',swallow.title,swallow.tip,'swallow')
 I.refresh_tech_products(s)
 I.refresh_kill_products(s)
 I.refresh_progression_products(s)
end

function I.owns(s,entry)
 local object=entry and entry.physical
 return object and not object.removed and object.owner==s.hero
  and (object.thief_extra or jass.UnitHasItem(s.hero.handle,object.handle))
end

function I.sync(s)
 if not s.products or s.artifact_fusing then return end
 Slots.reconcile(s)
 for i=#s.inventory,1,-1 do
  local entry=s.inventory[i]
  if entry.physical and (entry.physical.removed or entry.physical.is_removed and entry.physical:is_removed()) then table.remove(s.inventory,i)
  elseif entry.physical then
   local carried=not not I.owns(s,entry)
   if entry.artifact and carried~=(entry.carried~=false) then
    R.apply(s,C.artifacts[entry.id].raw['提示扩展'],{lv=1},(carried and 1 or -1)*entry.level)
   end
   if carried and entry.field_slot then
    entry.field_slot=nil;entry.physical.thief_field_point=nil
    I.update_item(s,entry)
   end
   entry.carried=carried
  end
 end
 if s.extra_item and (s.extra_item.removed or s.extra_item.owner~=s.hero) then s.extra_item=nil end
 return require('game.map.thief.artifact_fusion').try(s,I)
end

function I.buy(s,id,free_artifact,cost_override,drop_level)
 local is_artifact=C.artifacts[id]~=nil
 local d=C.equipment[id] or C.artifacts[id]
 if not R.active(s) or not d then return false,'无效商品' end
 I.sync(s)
 if R.has_equipment(s,id) then return false,'背包已有'..d.name..'，每种只能携带一个，未扣款' end
 if R.inventory_count(s)>=s.slots and not (is_artifact and s.artifacts[id] and d.name=='国王之冠') then return false,'物品栏已满，未扣款' end
 if not is_artifact and not d.loot and s.gold+s.diamonds*R.exchange_rate(s)<d.price then return false,'黄金不足，未扣款' end
 if is_artifact and s.artifacts[id] and d.name=='国王之冠' then
  for _,entry in ipairs(s.inventory) do if entry.id==id and not I.owns(s,entry) then return false,'请先拾回国王之冠' end end
  local ok,msg=R.buy_artifact(s,id,free_artifact,cost_override)
  if ok then for _,entry in ipairs(s.inventory) do if entry.id==id then entry.level=s.artifacts[id];I.update_item(s,entry) end end end
  return ok,msg
 end
 if not s.hero:is_alive() then return false,'英雄死亡时不能购买装备' end
 local free=false
 for slot=0,5 do
  if not Slots.handle(s.hero,slot+1) then free=true;break end
 end
 local extra=not free and s.slots>6 and not s.extra_item
 if not free and not extra then return false,'实际物品栏已满（'..Slots.occupied(s.hero)..'/6），未扣款' end
 local before,first=Slots.snapshot(s.hero)
 local object
 local ok,err=pcall(function()
  object=assert(game.item.new(I.items[id]),'物品构造失败')
  object.thief_state=s
  object.thief_equipment_id=id
  if extra then
   -- Warcraft原生只有6格；塑料袋第7格保留真实物品句柄，用扩展格展示/使用。
   assert(object:spawn(s.hero:get_point()),'物品生成失败')
   object.thief_extra=true;object.owner=s.hero;object:on_add_state()
   jass.SetItemVisible(object.handle,false)
  else assert(object:spawn(s.hero),'物品生成失败') end
  Slots.finish_purchase(s,before,object,first)
  assert(object.owner==s.hero and (extra or jass.UnitHasItem(s.hero.handle,object.handle)),'物品未能给予英雄')
  jass.SetItemDroppable(object.handle,true)
 end)
 if not ok then
  Slots.finish_purchase(s,before,nil,first)
  if object then object:remove() end
  log.warn('初版装备发放失败',tostring(err))
  return false,'装备发放失败，未扣款'
 end
 -- 成功发放后才扣款和推进任务；无法发放不会收费或计任务。
 local paid,msg
 if is_artifact then
  paid,msg=R.buy_artifact(s,id,free_artifact,cost_override)
  if paid then s.next_item=s.next_item+1;s.inventory[#s.inventory+1]={id=id,uid=s.next_item,level=d.name=='国王之冠' and s.artifacts[id] or 1,artifact=true} end
 else paid,msg=R.buy(s,id,drop_level) end
 if not paid then object:remove();return false,msg end
 local entry=s.inventory[#s.inventory]
 entry.physical,entry.carried=object,true;object.thief_uid=entry.uid
 if extra then s.extra_item=object end
 I.update_item(s,entry)
 if is_artifact then game.instance:event_notify('UI飘字',{type='获得神器',text=d.name,point=s.hero:get_point(),target=s.hero,player=s.player}) end
 if is_artifact and I.sync(s) then return true,'已购买'..d.name..'，三境已自动合成全能之境' end
 return true,'已购买'..d.name..'，点击物品可升级'
end

function I.give_loot(s,id,level)
 local d=C.equipment[id]
 if not d or not d.loot or not d.levels[level] then return false,'无效掉落' end
 return I.buy(s,id,false,nil,level)
end
-- 这里只接收付费召箱的死亡奖励。背包是否有空格不影响放置。
function I.place_loot(s)
 local drop=s.pending_loot
 if not drop or not drop.ready or not R.active(s) or s.cleared then return end
 if drop.retry_at and game.clock()<drop.retry_at then return end
 local slot=Field.free(s)
 if not slot then return end
 drop.ready=false
 local object
 local ok,err=pcall(function()
  object=assert(game.item.new(I.items[drop.id]),'无法创建装备')
  object.thief_state=s;object.thief_equipment_id=drop.id
  object.thief_field_point=Field.point(s,slot)
  assert(object:spawn(object.thief_field_point) and object.handle and object.handle~=0,'无法放置装备')
  jass.SetItemDroppable(object.handle,true)
 end)
 if not ok then
  if object and object.handle and object.handle~=0 then object:remove() end
  if not drop.retry_at then log.warn('召箱装备放置失败',tostring(err)) end
  drop.ready=true;drop.retry_at=game.clock()+1000
  s.notice='装备暂未放下，正在重试';s.notice_time=s.elapsed
  return
 end
 s.next_item=s.next_item+1
 local entry={id=drop.id,level=drop.level,uid=s.next_item,physical=object,field_slot=slot,carried=false}
 object.thief_uid=entry.uid
 s.inventory[#s.inventory+1]=entry
 s.pending_loot=nil
 I.update_item(s,entry);I.collect(s,entry)
 s.notice=I.gear_name(entry)..' 已放到草地，点「装备管理」→「召箱装备区」取回'
 s.notice_time=s.elapsed
end

function I.take_loot(s,uid)
 if not R.active(s) or s.cleared or not s.hero:is_alive() then return false,'英雄存活时才能取回装备' end
 I.sync(s)
 local entry=R.item(s,uid)
 if not entry or not entry.field_slot then return false,'装备已取回或合成' end
 local object=entry.physical
 if object.owner or object.thief_state~=s then return false,'装备归属已变化' end
 if R.inventory_count(s)>=s.slots then return false,'背包已满，装备仍留在草地，可先合成' end
 -- 直接拾取原来的物品，不重新购买或复制，不改变英雄位置和战斗指令。
 local before,first=Slots.snapshot(s.hero)
 if first then
  jass.UnitAddItem(s.hero.handle,object.handle)
  Slots.finish_purchase(s,before,object,first)
 elseif s.slots>6 and not s.extra_item then
  object.thief_extra=true;object.owner=s.hero;s.extra_item=object
  object:on_add_state();jass.SetItemVisible(object.handle,false)
 end
 I.sync(s)
 if not I.owns(s,entry) then return false,'暂时无法取回，装备仍留在草地' end
 return true,'已取回 '..I.gear_name(entry)
end
function I.collect(s,it)
 local i=tonumber(it.id:match('^loot(%d+)$'))
 if i then require('game.map.thief.progression').discover(s,'gear',(it.level-1)*#C.loot_order+i) end
end
function I.gear_name(entry)
 local d=C.equipment[entry.id]
 return d.loot and (plan.chest.quality[entry.level]..'·'..d.name) or d.name
end
function I.shape(s,uid,index)
 local item=R.item(s,uid)
 if not item or item.id~='gloves' or not plan.shapes[index] or not I.owns(s,item) then return false,'请先携带塑形手套' end
 item.shape=index;I.update_item(s,item)
 return true,'副装已塑形 · '..plan.shapes[index].name
end
function I.merge(s,uid,field)
 if not R.active(s) or s.cleared or not s.hero:is_alive() then return false,'当前不能合成' end
 I.sync(s)
 local a=R.item(s,uid)
 local d=a and C.equipment[a.id]
 if not d or not d.loot then return false,'装备已变更' end
 if field and not a.field_slot or not field and not I.owns(s,a) then return false,'装备已变更' end
 if a.level>=d.cap then return false,'已达最高阶' end
 local other,slot
 for i,b in ipairs(s.inventory) do
  if b~=a and b.id==a.id and b.level==a.level then
   if not field and I.owns(s,b) then other,slot=b,i;break end
   if b.field_slot and not other then other,slot=b,i end
  end
 end
 if not other then return false,'需两件同名同阶的装备' end
 -- 复用第一件的原生物品，满背包时也可合成。更新凭据拦截连点。
 local id=C.loot_order[T.random(s,#C.loot_order)]
 s.next_item=s.next_item+1
 a.uid=s.next_item;a.level=a.level+1;a.id=id
 a.physical.thief_uid=a.uid;a.physical.thief_equipment_id=id
 a.physical.art=icons[id];a.physical.skill.art=icons[id]
 table.remove(s.inventory,slot)
 if s.extra_item==other.physical then s.extra_item=nil end
 other.physical:remove()
 I.update_item(s,a);I.collect(s,a);R.progress(s,'merge')
 return true,'合成成功 · '..I.gear_name(a)
end
function I.can_pickup(s,object)
 local entry=object.thief_uid and R.item(s,object.thief_uid)
 local id=object.thief_equipment_id or entry and entry.id
 if id=='gem' and s.swallowed>0 then return false,'主装已吞噬' end
 if not R.unique_equipment[id] then return true end
 for _,other in ipairs(s.inventory) do
  if other.id==id and other.physical~=object and I.owns(s,other) then
   return false,'背包已有'..C.equipment[id].name..'，每种只能携带一个'
  end
 end
 return true
end
function I.update_item(s,entry)
 local object=entry.physical
 if not object or object.removed then return end
 local d=C.equipment[entry.id]
 if entry.artifact then
  local artifact=C.artifacts[entry.id];object.title=artifact.name..(entry.level>1 and ' ×'..entry.level or '')
  object.describe=artifact.text..'|n神器可丢下并由本英雄拾回；国王之冠可重复购买叠加至10层。|n右键选中，左键目标格移动或交换，左键地面丢下；右键或Esc取消。'
  object.skill.title=object.title;object.skill.tip=object.describe;object.skill.describe=object.describe;object:update();object._thief_level=entry.level;return
 end
 local cost=R.upgrade_cost(s,entry)
 local effect=d.steal and ('偷钱+'..d.steal[entry.level])
  or d.speed and ('攻击速度+'..d.speed[entry.level]..'%')
  or d.haste and ('技能极速+'..d.haste[entry.level]..'%')
  or ('每秒恢复最大生命'..(d.regen[entry.level]*100)..'%')
 if entry.id=='gloves' then
  local shape=plan.shapes[entry.shape or 1];local n=d.speed[entry.level]*shape.factor
  effect=shape.name..' · '..shape.label..'+'..Description.number(shape.stat=='regen' and n*100 or n)..(shape.stat=='steal' and '' or '%')..'|n在装备管理中免费换形'
 end
 object.title=I.gear_name(entry)..' Lv'..entry.level
 object.describe=effect..'|n'..(cost and ('左键升级：黄金变化'..cost.gold..'，钻石变化'..cost.diamonds) or '已达最高等级')..(R.unique_equipment[entry.id] and '|n每种只能携带一个；可丢下，背包无同类时可拾回。' or '|n同类效果叠加；装备可丢下并由本英雄拾回。')..'|n右键选中，左键目标格移动或交换，左键地面丢下；右键或Esc取消。'
 if d.loot then
  if entry.field_slot then
   object.describe=effect..'|n召箱装备区 · 在「装备管理」中取回或合成。'
  else
   object.describe=effect..'|n'..(entry.level==d.cap and '最高阶' or '左键合成，优先消耗背包、再用草地的同名同阶装备')..'|n右键整理，装备管理中可出售。'
  end
 end
 object.skill.title=object.title;object.skill.tip=object.describe;object.skill.describe=object.describe
 object:update()
 object._thief_level=entry.level
end

function I.move_item(s,uid,request)
 if not R.active(s) or type(request)~='table' then return false,'无效整理请求' end
 local slot=request.slot
 if type(slot)~='number' or slot%1~=0 or slot<1 or slot>6 then return false,'无效背包格子' end
 local entry
 for _,it in ipairs(s.inventory) do if it.uid==uid then entry=it;break end end
 if not entry or not I.owns(s,entry) or entry.physical.thief_extra then return false,'物品已不在背包中' end
 local object=entry.physical;local from
 for i=1,6 do if Slots.handle(s.hero,i)==object.handle then from=i;break end end
 if not from or from~=request.from then return false,'物品位置已变化，请重新选择' end
 local target_handle=Slots.handle(s.hero,slot)
 local target
 for _,it in ipairs(s.inventory) do if I.owns(s,it) and it.physical.handle==target_handle then target=it;break end end
 if (target_handle and target_handle~=0 and not target) or request.target~=(target and target.uid or 0) then return false,'目标格子已变化，请重新选择' end
 if slot==from then return true,'物品位置未变' end
 -- 格内移动与地面丢弃均允许；同步入口校验归属及源格。
 jass.SetItemDroppable(object.handle,true)
 if target then jass.SetItemDroppable(target.physical.handle,true) end
 local ok,result=pcall(jass.UnitDropItemSlot,s.hero.handle,object.handle,slot-1)
 jass.SetItemDroppable(object.handle,true)
 if target then jass.SetItemDroppable(target.physical.handle,true) end
 s.hero:update_item_bar()
 if not ok or not result or jass.UnitItemInSlot(s.hero.handle,slot-1)~=object.handle then return false,'物品移动失败，请重试' end
 s.hero:event_notify('单位-移动物品',s.hero,object)
 if target then s.hero:event_notify('单位-移动物品',s.hero,target.physical) end
 return true,target and '已交换背包格子' or '已移动物品'
end

function I.drop_item(s,uid,request)
 if not R.active(s) or type(request)~='table' or not s.hero:is_alive() then return false,'无法丢弃物品' end
 local x,y=request.x,request.y
 if type(x)~='number' or type(y)~='number' or x~=x or y~=y or math.abs(x)>1e7 or math.abs(y)>1e7 then return false,'无效地面位置' end
 local entry=R.item(s,uid)
 if not I.owns(s,entry) or entry.physical.thief_extra then return false,'物品已不在背包中' end
 local object=entry.physical
 if type(request.from)~='number' or request.from%1~=0 or request.from<1 or request.from>6 or Slots.handle(s.hero,request.from)~=object.handle then return false,'物品位置已变化，请重新选择' end
 local hx,hy=s.hero:get_point():get()
 local dx,dy=x-hx,y-hy;local distance=math.sqrt(dx*dx+dy*dy)
 if distance>200 then x,y=hx+dx*200/distance,hy+dy*200/distance end
 jass.UnitRemoveItem(s.hero.handle,object.handle)
 if jass.UnitHasItem(s.hero.handle,object.handle) then return false,'物品丢弃失败' end
 jass.SetItemPosition(object.handle,x,y);jass.SetItemVisible(object.handle,true)
 s.hero:update_item_bar();I.sync(s)
 return true,'已丢下物品，可右键地面物品拾回'
end

function I.use_item(s,uid)
 for _,entry in ipairs(s.inventory) do
  if entry.uid==uid then
   if not I.owns(s,entry) then return false,'物品已不在本英雄身上' end
   if entry.artifact then if C.artifacts[entry.id].name=='国王之冠' then return I.buy(s,entry.id) end;return false,'该神器为被动装备，无需使用' end
   if C.equipment[entry.id].loot then return I.merge(s,uid) end
   local ok,msg=R.upgrade(s,uid)
   if ok then I.update_item(s,entry) end
   return ok,msg
  end
 end
 return false,'物品不存在'
end

function I.refresh(s)
 if not s.products then return end
 I.refresh_kill_products(s)
 I.refresh_progression_products(s)
 if table.concat(Technology.order(s),',')~=s.tech_order_signature then I.refresh_tech_products(s) end
 local free=s.skill_free or 0;local price=R.skill_price(s);local pending=R.skill_offer(s)
 local signature=free..':'..price..':'..(pending and pending.id or 0)..':'..R.skill_options(s)
 if s.choice_signature~=signature then
  s.choice_signature=signature
  local cost=string.format('%.2f',price):gsub('%.?0+$','')
  s.choice_skill.title='技能选择'..(pending and '（选择中）' or free>0 and ('（免费'..free..'次）') or ('（'..cost..'木材）'))
  local tip='免费次数：'..free..'|n'..(pending and '本次已消耗，点击继续选择。' or free>0 and '本次消耗：1次免费次数（优先使用）。' or ('本次消耗：'..cost..'木材。'))
  tip=tip..'|n本次'..R.skill_options(s)..'选1，候选包含新技能、辅助技能与可用的专属强化。|n普通技能最多'..C.flow.growth.skill_limit..'个；辅助最多'..s.auxiliary_limit..'个，需先有普通技能。'
  s.choice_skill.tip=tip;s.choice_skill.describe=tip;s.choice_skill:fresh()
 end
 s.learned_icons=s.learned_icons or {}
 s.auxiliary_icons=s.auxiliary_icons or {}
 for _,id in ipairs(C.auxiliary_order) do
  if s.auxiliary[id] and not s.auxiliary_icons[id] then
   s.auxiliary_icon_count=(s.auxiliary_icon_count or 0)+1
   s.auxiliary_icons[id]=s.hero:add_skill('小偷_辅助_'..id,'英雄',4+s.auxiliary_icon_count)
  end
 end
 if s.talent and not s.talent_icon then
  s.talent_icon=s.hero:add_skill('小偷_天赋展示','英雄',8)
  local names,tips={},{};s.talent_icon.tooltip_sections={}
  for _,id in ipairs(s.talent_results) do
   local d=C.talents[id];names[#names+1]=d.name;tips[#tips+1]=d.text
   s.talent_icon.tooltip_sections[#s.talent_icon.tooltip_sections+1]={title='[天赋]'..d.name,tip=d.text,art=d.art,numeric_color=true}
  end
  s.talent_icon.title='[天赋]'..table.concat(names,'、')
  s.talent_icon.art=C.talents[s.talent_results[1]].art
  s.talent_icon.tip=table.concat(tips,'|n|n');s.talent_icon.describe=s.talent_icon.tip;s.talent_icon:fresh()
 end
 local learned={};for _,id in ipairs(C.skill_order) do if s.skills[id] then learned[#learned+1]=id end end
 local signature=table.concat(learned,',')
 if signature~=s.learned_signature then
  for id in pairs(s.learned_icons) do s.hero:remove_skill('小偷_已学_'..id) end
  s.learned_icons={};s.learned_icon_count=#learned;s.learned_signature=signature
  -- 已学技能从技能栏左下角开始，依次使用底排第一至第三格。
  for i,id in ipairs(learned) do local icon=s.hero:add_skill('小偷_已学_'..id,'英雄',i);icon.thief_state=s;icon.thief_skill_id=id;s.learned_icons[id]=icon end
 end
 s.evolution_icons=s.evolution_icons or {}
 -- 上排第二、第四格展示两次进化，第三格固定留给技能选择。
 local evolution_slots={10,12}
 for i,id in ipairs(s.evolutions) do if not s.evolution_icons[id] then local icon=s.hero:add_skill('小偷_进化_'..id,'英雄',evolution_slots[i]);icon.thief_state=s;icon.thief_skill_id=id;s.evolution_icons[id]=icon end end
 for id,icon in pairs(s.evolution_icons)do
  local remaining=require('game.map.thief.evolution').progress(s,id)
  if remaining and icon.spell_stack~=remaining then icon.show_stack=1;icon.spell_stack=remaining;icon:fresh()end
 end
 for _,entry in ipairs(s.inventory) do
  if entry.physical and entry.physical._thief_level~=entry.level then I.update_item(s,entry) end
 end
 for _,p in pairs(s.products) do
  if p.action=='research' and not p.kill_shop_product then
   local info=I.tech_info(s,p.id);local signature=info.title..info.tip
   if p.tech_signature~=signature then
    p.tech_signature=signature;p.level=info.status.level
    p.skill.title=info.title;p.skill.tip=info.tip;p.skill.describe=info.tip
    p.skill:fresh()
   end
  elseif p.action=='swallow'then
   local info=I.swallow_info(s);local signature=info.title..info.tip
   if p.swallow_signature~=signature then
    p.swallow_signature=signature;p.skill.title=info.title;p.skill.tip=info.tip;p.skill.describe=info.tip;p.skill:fresh()
   end
  end
 end
end

return I
