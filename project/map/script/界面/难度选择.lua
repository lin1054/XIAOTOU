local C=require('game.map.thief.config')
local R=require('game.map.thief.rules')
local V={}
local BLACK=[[core\黑.blp]]
local GOLD=[[ReplaceableTextures\TeamColor\TeamColor04.blp]]
local HEADER=[[UI\thief\tooltip-gold-header.tga]]
local BODY=[[UI\thief\tooltip-gold-body.tga]]
local MAP=[[UI\thief\difficulty-village.tga]]
local NODE=[[UI\thief\difficulty-node.tga]]
local HOVER=[[UI\thief\difficulty-node-hover.tga]]
local SELECTED=[[UI\thief\difficulty-node-selected.tga]]
local FONT=[[resource\fonts.ttf]]
local CARD=[[UI\thief\attributes-body.tga]]
local ROW=[[UI\thief\attributes-row.tga]]
local RULE=[[UI\thief\attributes-rule.tga]]
local CTA=[[UI\thief\attributes-header.tga]]
-- 与村庄底图道路对应；编号表示难度，不表示需要逐关解锁。
local ROUTE={{.085,.285},{.185,.405},{.125,.615},{.235,.775},{.425,.77},{.485,.585},
 {.365,.405},{.49,.23},{.635,.325},{.69,.535},{.835,.42},{.835,.24}}
local function panel(parent,x,y,w,h,art)
 return class.panel:builder({parent=parent,x=x,y=y,w=w,h=h,normal_image=art or BLACK,is_show=true})
end
local function text(parent,x,y,w,h,value,size,align)
 return class.text:builder({parent=parent,x=x,y=y,w=w,h=h,text=value or '',font_size=size or 15,
  font_path=FONT,align=align or 'topleft',shadow=true,is_show=true})
end
local function border(parent,w,h,art)
 art=art or GOLD
 panel(parent,0,0,w,1,art);panel(parent,0,h-1,w,1,art)
 panel(parent,0,0,1,h,art);panel(parent,w-1,0,1,h,art)
end
local function button(parent,x,y,w,h,fn)
 return class.button:builder({parent=parent,x=x,y=y,w=w,h=h,normal_image=BODY,
  is_show=true,message_stop=true,on_button_clicked=fn})
end
local function host(m)
 for _,s in ipairs(m.states or {}) do if R.active(s) and s.player and not s.player.leaved then return s.player end end
end
local function tier(n)
 if n<=3 then return '入门', '|cff8bd9b0' elseif n<=6 then return '进阶','|cffffd878'
 elseif n<=9 then return '高压','|cffffb16b' else return '极限','|cffff7979' end
end
local function times(value) return string.format('%.2f',1+(value or 0)/100):gsub('0+$',''):gsub('%.$','')..'倍' end
function V.new(parent,send)
 local v={difficulty=C.flow.match.default_difficulty,mode='normal',pending_until=0,cards={}}
 v.root=class.button:builder({parent=parent,x=0,y=0,w=1920,h=1080,
  normal_image=BLACK,is_show=false,message_stop=true,on_button_clicked=function()end})
 local body=panel(v.root,180,50,1560,980,'');v.body=body;body.role='difficulty-selection'
 text(body,26,6,780,25,'|cffffd878小偷大作战|r  /  潜入档案',15)
 text(body,24,39,750,48,'今夜，从哪里开始？',32)
 v.timer=text(body,1180,12,350,34,'',23,'right')
 v.timer_hint=text(body,1160,54,370,24,'超时自动进入挂机',13,'right')
 v.permission=text(body,1174,111,360,60,'',13)
 local function tab(key,x,title,description)
  local b=button(body,x,108,226,52,function()
   if os.clock()>=v.pending_until then v.mode=key;v:render() end
  end)
  b.title=text(b,12,1,202,29,title,18);text(b,12,31,202,19,description,11)
  b.selected=panel(b,0,50,226,2,GOLD)
  return b
 end
 v.normal=tab('normal',24,'村庄潜入','普通防守 · '..C.difficulty_count..'档难度')
 v.idle=tab('idle',262,'挂机营地','不推进波次 · 自由经营')
 v.grid_title=text(body,530,120,604,28,'点击道路上的编号，选择本局难度',14,'right')
 v.map=panel(body,12,177,1134,756,MAP)
 v.map.role='difficulty-route-map'
 for i=1,C.difficulty_count do
  local n=i;local point=ROUTE[i]
  local b=button(v.map,point[1]*1134-34,point[2]*756-34,68,68,function()
   if v.mode=='normal' and os.clock()>=v.pending_until then v.difficulty=n;v:render() end
  end)
  b:set_normal_image(NODE);b.role='difficulty-route-node';b.difficulty=i
  b.number=text(b,6,6,56,56,tostring(i),24,'center')
  b.on_button_mouse_enter=function(self) self.hovered=true;self:set_normal_image(self.chosen and SELECTED or HOVER) end
  b.on_button_mouse_leave=function(self) self.hovered=false;self:set_normal_image(self.chosen and SELECTED or NODE) end
  v.cards[i]=b
 end
 v.grid_hint=text(body,24,944,1110,26,'',13,'center')
 local detail=panel(body,1174,199,360,554,CARD);v.detail=detail;border(detail,360,554,RULE)
 text(detail,22,18,316,24,'|cffb9a67d潜入档案|r',13)
 v.detail_title=text(detail,22,60,220,42,'',28)
 local badge=panel(detail,254,66,84,30,ROW)
 v.tier=text(badge,4,0,76,30,'',14,'center')
 panel(detail,22,116,151,60,ROW);panel(detail,185,116,153,60,ROW)
 text(detail,32,121,131,22,'|cff929ba5防守波次|r',12)
 text(detail,195,121,133,22,'|cff929ba5主线关卡|r',12)
 v.wave_summary=text(detail,32,144,131,26,'',18)
 v.main_summary=text(detail,195,144,133,26,'',18)
 v.parameter_heading=text(detail,22,194,316,24,'|cffb9a67d难度参数|r',12)
 v.metric_labels={};v.metric_values={}
 for i,name in ipairs({'生命基础修正','攻击基础修正','开局准备时间'}) do
  local y=224+(i-1)*44
  if i~=2 then panel(detail,22,y,316,40,ROW) end
  v.metric_labels[i]=text(detail,32,y+5,194,30,'|cffc6cbd0'..name..'|r',14)
  v.metric_values[i]=text(detail,228,y+5,100,30,'',18,'right')
 end
 v.metric_hint=text(detail,24,364,312,36,'|cff929ba5基础倍率不含怪物原值|n及逐波附加成长|r',12)
 panel(detail,22,410,316,1,RULE)
 v.mechanic_heading=text(detail,22,426,316,24,'|cffb9a67d本难度机制|r',12)
 v.mechanic_names={};v.mechanic_status={}
 for i,name in ipairs({'BOSS技能','特殊怪事件','夜晚强化'}) do
  local y=460+(i-1)*28
  v.mechanic_names[i]=text(detail,24,y,208,24,'|cffc6cbd0'..name..'|r',14)
  v.mechanic_status[i]=text(detail,234,y,102,24,'',13,'right')
 end
 v.footer=text(body,1174,850,360,76,'',13)
 v.confirm=button(body,1174,777,360,54,function()
  local m=game.thief;local s=game.player.self.thief
  if not m or m.phase~='mode' or not s or not R.active(s)
   or host(m)~=game.player.self or os.clock()<v.pending_until then return end
  v.pending_until=os.clock()+1
  send('mode',v.mode=='idle' and C.flow.match.default_difficulty or v.difficulty,v.mode)
  v:render()
 end)
 border(v.confirm,360,54,RULE)
 v.confirm.caption=text(v.confirm,8,0,344,54,'',18,'center')
 v.confirm.on_button_mouse_enter=function(self)self.hovered=true;v:render()end
 v.confirm.on_button_mouse_leave=function(self)self.hovered=false;v:render()end
 function v:hide() self.root:hide();for _,b in ipairs(self.cards) do b.hovered=false end end
 function v:render()
  local idle=self.mode=='idle';local d=C.difficulties['难度'..self.difficulty]
  self.normal.selected[idle and 'hide' or 'show'](self.normal.selected)
  self.idle.selected[idle and 'show' or 'hide'](self.idle.selected)
  self.normal:set_normal_image(idle and BODY or HEADER);self.idle:set_normal_image(idle and HEADER or BODY)
  for i,b in ipairs(self.cards) do
   b.chosen=not idle and i==self.difficulty
   if idle then b.hovered=false end
   b:set_normal_image(b.chosen and SELECTED or b.hovered and HOVER or NODE)
   b.number:set_text((b.chosen and '|cffffe8a0' or '|cffebe3ce')..tostring(i)..'|r')
   b[idle and 'hide' or 'show'](b)
  end
  self.grid_title:set_text(idle and '暂歇营地，准备下一次出发' or '点击道路上的编号，选择本局难度')
  self.grid_hint:set_text(idle and '挂机使用默认难度 '..C.flow.match.default_difficulty..'，无需选择路线。' or '村口探路  01—03     /     河湾潜行  04—06     /     密林追击  07—09     /     庄园攻坚  10—12')
  if idle then
   self.parameter_heading:set_text('|cffb9a67d模式参数|r');self.mechanic_heading:set_text('|cffb9a67d营地活动|r')
   self.metric_hint:hide()
   self.idle_copy:show()
   self.detail_title:set_text('|cfff1dfad挂机模式|r');self.tier:set_text('|cff8bd9b0休整|r')
   self.wave_summary:set_text('暂停推进');self.main_summary:set_text(C.main_count..' 关')
   self.metric_labels[1]:set_text('|cffc6cbd0普通波次|r');self.metric_values[1]:set_text('不推进')
   self.metric_labels[2]:set_text('|cffc6cbd0默认难度|r');self.metric_values[2]:set_text(tostring(C.flow.match.default_difficulty))
   self.metric_labels[3]:set_text('|cffc6cbd0挂机时长|r');self.metric_values[3]:set_text(string.format('%g分钟',C.flow.match.idle_seconds/60))
   for i,name in ipairs({'经营成长','主线挑战','资源挑战'}) do
    self.mechanic_names[i]:set_text('|cffc6cbd0'..name..'|r');self.mechanic_status[i]:set_text('|cff8bd9b0可参与|r')
   end
  else
   self.parameter_heading:set_text('|cffb9a67d难度参数|r');self.mechanic_heading:set_text('|cffb9a67d本难度机制|r')
   self.metric_hint:show()
   self.idle_copy:hide()
   local name,color=tier(self.difficulty)
   self.detail_title:set_text('|cfff1dfad难度 '..string.format('%02d',self.difficulty)..'|r');self.tier:set_text(color..name..'|r')
   self.wave_summary:set_text(C.wave_count..' 波');self.main_summary:set_text(C.main_count..' 关')
   self.metric_labels[1]:set_text('|cffc6cbd0生命基础修正|r');self.metric_values[1]:set_text(times(d['最大生命值加成']))
   self.metric_labels[2]:set_text('|cffc6cbd0攻击基础修正|r');self.metric_values[2]:set_text(times(d['攻击力加成']))
   self.metric_labels[3]:set_text('|cffc6cbd0开局准备时间|r');self.metric_values[3]:set_text(math.max(C.flow.match.preparation_base-self.difficulty,C.flow.match.preparation_min)..'秒')
   local f=C.flow;local n=self.difficulty
   for i,row in ipairs({{'BOSS技能',f.boss_skill_difficulty},{'奇遇与夜袭',f.events.special_difficulty},{'二阶段远征',f.coop.expedition.difficulty}}) do
    self.mechanic_names[i]:set_text('|cffc6cbd0'..row[1]..'|r')
    self.mechanic_status[i]:set_text(n>=row[2] and '|cffffcd85已开启|r' or ('|cff818b96难度'..row[2]..'起|r'))
   end
  end
  local waiting=os.clock()<self.pending_until
  self.confirm:set_normal_image(self.can_choose and not waiting and (self.confirm.hovered and ROW or CTA) or CARD)
  self.confirm.caption:set_text(not self.can_choose and '等待房主确认' or waiting and '正在确认…' or idle and '确认挂机 · 选择天赋' or ('确认难度 '..self.difficulty..' · 选择天赋'))
 end
 v.idle_copy=panel(v.map,262,240,610,244,BODY);border(v.idle_copy,610,244)
 text(v.idle_copy,28,24,554,44,'|cffffdf96今天，先留在营地。|r',26,'center')
 text(v.idle_copy,28,91,554,126,'普通波次暂停推进。|n经营资源、研究科技，|n在主线与挑战中试出自己的构筑。',18,'center')
 v.idle_copy:hide()
 function v:update(s,m)
  if not s or not R.active(s) or m.phase~='mode' then self:hide();return end
  if self.observed~=s then self.observed=s;self.difficulty=C.flow.match.default_difficulty;self.mode='normal';self.pending_until=0 end
  self.can_choose=host(m)==game.player.self
  local remaining=math.max(0,m.mode_left or C.flow.match.mode_seconds)
  self.timer:set_text(remaining..' 秒后进入挂机')
  self.timer_hint:set_text('先确认难度，再选择开局天赋')
  self.permission:set_text(self.can_choose and '|cfff1dfad由你确认本局路线|r|n|cff929ba5模式与难度将对全队生效|r' or '|cfff1dfad等待房主确认路线|r|n|cff929ba5你可以点击节点预览难度|r')
  self.footer:set_text('|cff929ba5防守'..C.wave_count..'波；'..C.flow.match.mode_seconds..'秒未选择则进入挂机。|n确认后选择天赋，再创建你的英雄。|r')
  self.root:show();self:render()
 end
 return v
end
return V
