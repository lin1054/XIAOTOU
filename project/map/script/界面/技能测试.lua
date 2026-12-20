local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local client=require 'ui.client.util'
local description=require '界面.成长选择'
local Cut=require 'game.map.thief.cut'
local V={}
if not C.skill_test_enabled then return V end
local FONT=[[resource\fonts.ttf]]
local root,title,body,page_label,info,stats,cut_label
local build
local selected='cut';local page=1;local pages={};local rows={};local opened=false;local held=false;local pending={}
local function label(parent,x,y,w,h,value,size)
 return class.text:builder{parent=parent,x=x,y=y,w=w,h=h,text=value or '',font_size=size or 14,font_path=FONT,
  align='topleft',shadow=true,is_show=true}
end
local function button(parent,x,y,w,h,value,fn)
 return class.button:builder{parent=parent,x=x,y=y,w=w,h=h,normal_image=[[uicustom\通用按钮6.tga]],
  message_stop=true,is_show=true,caption={type='text',x=4,y=0,w=w-8,h=h,text=value,font_size=13,font_path=FONT,align='center'},
  on_button_clicked=fn}
end
local function state() return game.player.self and game.player.self.thief end
local function send(op,arg)
 local s=state()
 if not R.active(s) or not s.talent or not s.hero or s.support_mode or s.hero.removed or not s.hero:is_alive() then return end
 local key=op..':'..tostring(arg);local now=os.clock()
 if now<(pending[key] or 0) then return end;pending[key]=now+.12
 client.send_message({type='小偷初版',func_name='action',params={'skill_test',op,arg}},false)
end
local function number(n)
 if n>=1e8 then return string.format('%.2f亿',n/1e8) elseif n>=1e4 then return string.format('%.2f万',n/1e4) end
 return string.format('%.1f',n):gsub('%.0$','')
end
function V.update()
 if not root then return end
 local s=state()
 if not opened or not C.can_test(s) or not R.active(s) or not s.talent or not s.hero then root:hide();return end
 root:show()
 for id,row in pairs(rows) do
  local prefix=id==selected and '|cffffd878> ' or s.skills[id] and '|cff7feb89' or '|cffffffff'
  row.caption:set_text(prefix..C.skills[id].name..(s.skills[id] and ' '..(s.skill_levels[id] or 1)..'级' or '')..'|r')
 end
 local d=C.skills[selected]
 title:set_text('|cffffd878'..d.name..'|r   '..(s.skills[selected] and '已学习 · 等级 '..(s.skill_levels[selected] or 1) or '未学习'))
 local content=description.description(s,d)
 local lines=description.wrap(content,80);pages={}
 for first=1,#lines,6 do
  local group={};for i=first,math.min(first+5,#lines) do group[#group+1]=lines[i] end
  pages[#pages+1]=table.concat(group,'|n')
 end
 page=math.min(page,#pages);body:set_text(pages[page]);page_label:set_text('技能说明 '..page..'/'..#pages)
 local profile=Cut.profile(s);local radii={}
 for i,r in ipairs(profile.radii) do radii[i]=number(r) end
 local gap=string.format('%.3f',profile.pulse_interval):gsub('%.?0+$','')
 cut_label:set_text('守护剑刃：每轨 '..profile.blades..' 片 × '..profile.tracks..' 轨，每 '..gap..' 秒结算范围伤害'..
  '|n伤害半径 '..number(profile.range)..'，轨道半径 '..table.concat(radii,' / ')..'，转速 '..number(profile.degrees_per_second)..'°/秒')
 local test=s.skill_test;local count=0
 if test then for _,u in ipairs(test.targets) do if not u.removed and u:is_alive() then count=count+1 end end end
 local total=test and test.total or 0;local hits=test and test.hits or 0
 local dps=hits>0 and total/math.max(1,(game.clock()-test.started)/1000) or 0
 stats:set_text('木桩 '..count..'    伤害次数 '..hits..'    最近 '..number(test and test.last or 0)..
  '|n累计 '..number(total)..'    DPS '..number(dps)..'（从首次命中计时）')
 local hint=s.support_mode and '辅助形态无法测试' or not s.hero:is_alive() and '英雄死亡，复活后可继续测试' or s.notice or ''
 local wrapped=description.wrap(hint,38);local visible={wrapped[1] or '',wrapped[2] or ''}
 if #wrapped>2 then visible[2]=visible[2]..'…' end
 local text=table.concat(visible,'|n')
 info:set_text('仅测此技能：替换普通技能|n叠加学习：最多保留3个|n'..text)
end
function V.toggle()
 local s=state();if not C.can_test(s) or not R.active(s) or not s.talent or not s.hero then return end
 if not root then build();ui.loop(250,V.update) end
 opened=not opened;V.update()
end
build=function()
 root=class.button:builder{parent=game.ui_base_parent.l10,x=450,y=120,w=1000,h=620,
  role='skill-test',normal_image=[[core\黑.blp]],is_show=false,message_stop=true,on_button_clicked=function() end}
 class.panel:builder{parent=root,x=0,y=0,w=1000,h=3,normal_image=[[ReplaceableTextures\TeamColor\TeamColor04.blp]],is_show=true}
 label(root,20,14,870,36,'技能测试面板 · F6 开关',23)
 label(root,20,54,920,25,'单机调试专用。使用测试强化后，本局停止发放永久奖励。关闭面板不会撤销测试效果。',12)
 button(root,944,16,36,32,'×',function() opened=false;V.update() end)
 for i,id in ipairs(C.skill_order) do
  local key=id
  rows[id]=button(root,20+(i-1)%2*158,90+(i-1)//2*48,150,42,C.skills[id].name,function()
   selected=key;page=1;V.update()
  end)
 end
 button(root,178,378,150,42,'资源拉满',function() send('full_resources') end)
 title=label(root,352,88,628,32,'',20)
 body=label(root,352,128,628,132,'',14)
 button(root,352,266,90,28,'上一页',function() page=math.max(1,page-1);V.update() end)
 page_label=label(root,456,268,410,26,'',13)
 button(root,890,266,90,28,'下一页',function() page=math.min(#pages,page+1);V.update() end)
 local actions={
  {'仅测此技能','solo',true},{'叠加学习','learn',true},{'等级 +1','level_up',true},{'等级 -1','level_down',true},
  {'手动触发','cast',true},{'持续普攻木桩','attack'},{'停止普攻','stop'},{'重置技能冷却','cooldown'},
  {'回满生命魔法','heal'},{'生成单木桩','targets',1},{'生成5个木桩','targets',5},{'清理木桩','clear_targets'},
  {'刀片 -1','cut_blades_down'},{'刀片 +1','cut_blades_up'},{'轨道 -1','cut_tracks_down'},{'轨道 +1','cut_tracks_up'},
 }
 for i,row in ipairs(actions) do
  local data=row
  button(root,352+(i-1)%4*160,310+(i-1)//4*46,148,36,data[1],function()
   send(data[2],data[3]==true and selected or data[3])
  end)
 end
 cut_label=label(root,352,492,628,44,'',11)
 info=label(root,20,438,310,83,'',12)
 stats=label(root,20,548,580,58,'',14)
 button(root,626,552,144,36,'重置伤害统计',function() send('reset_stats') end)
 button(root,786,552,194,36,'恢复原技能并清理',function() send('restore') end)
end
game.instance:event_path('thief-skill-test-ui')('小偷-打开技能测试')(function(_,p) if p==game.player.self then V.toggle() end end)
ui.register_event{
 on_key_down=function(key)
  if key~=KEY.F6 then return end
  if japi.GetChatState() or not japi.IsWindowActive() then return end
  if held then return true end;held=true;V.toggle();return true
 end,
 on_key_up=function(key) if key==KEY.F6 then held=false end end,
}
return V
