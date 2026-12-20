-- 普通属性强化独立展示；奖励数据仍来自XLS，点击只发送同步操作。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local E=require 'game.map.thief.effects'
local wrap=require('界面.成长选择').wrap
local V={}
local WIDTH,BOTTOM=352,820
local function number(n)return string.format('%.2f',n):gsub('%.?0+$','') end
function V.description(s,q,index)
 local d=R.description(s,q.kind,q.options[index]);if not d then return '' end
 local level=(s.reward_counts[d.name] or 0)+1
 local multiplier=(s.blind_box or 0)>0 and index==1 and 4 or 1
 return C.clean(d.text or d.effect or ''):gsub('「(.-)」',function(expr)
  return number(E.eval(s,expr,{lv=level,lv2=level})*multiplier)
 end)
end
function V.new(parent,send)
 local view={rows={},pending_until=0}
 local root=class.panel:builder{parent=parent,x=(1920-WIDTH)/2,y=620,w=WIDTH,h=200,
  normal_image=[[UI\new\black_alpha.tga]],is_show=false}
 root.role='upgrade-choice';view.panel=root
 view.title=class.text:builder{parent=root,x=8,y=6,w=WIDTH-16,h=32,text='强化选择',font_size=14,
  font_path=[[resource\fonts.ttf]],align='center',shadow=true,is_show=true}
 view.count=class.text:builder{parent=root,x=240,y=6,w=100,h=32,text='',font_size=14,
  font_path=[[resource\fonts.ttf]],align='left',shadow=true,is_show=false}
 view.count.role='upgrade-count'
 local function choose(index)
  local s=game.player.self.thief;local q=R.upgrade_offer(s);local row=view.rows[index]
  if not R.active(s) or not s.talent or not q or q.id~=view.token or not row or q.options[index]~=row.option_id or os.clock()<view.pending_until then return end
  view.pending_until=os.clock()+.6;view.pending_index=index
  send('choose_upgrade',view.token,index)
 end
 for i=1,4 do
  local index=i
  local row=class.button:builder{parent=root,x=10,y=44+(i-1)*48,w=WIDTH-20,h=44,
   normal_image=[[core\黑.blp]],message_stop=true,is_show=false,
   caption={type='text',x=6,y=0,w=WIDTH-32,h=44,text='',font_size=13,font_path=[[resource\fonts.ttf]],align='center',shadow=true},
   on_button_clicked=function()choose(index)end}
  row.on_button_mouse_enter=function()row.hovered=true;row.caption:set_text('|cffffd878'..(row.label or '')..'|r')end
  row.on_button_mouse_leave=function()row.hovered=false;row.caption:set_text(row.label or '')end
  view.rows[i]=row
 end
 function view:hide() self.panel:hide();self.token=nil end
 function view:update(s)
  local q=R.upgrade_offer(s)
  if not R.active(s) or not s.talent or not q then self:hide();return end
  if self.offer~=q.id or self.state~=s then self.offer=q.id;self.state=s;self.pending_until=0;self.pending_index=nil end
  self.token=q.id;root:show()
  local count=0;for _,offer in ipairs(s.choices) do if offer.kind=='upgrade' then count=count+1 end end
  self.count:set_text(tostring(count))
  if count>1 then self.count:show() else self.count:hide() end
  local y=44
  for i,row in ipairs(self.rows) do
   local id=q.options[i]
   if id then
    local lines=wrap(V.description(s,q,i),math.floor((WIDTH-32)/13))
    local h=math.max(44,#lines*26+8)
    row.option_id=id;row.label=table.concat(lines,'|n')
    row:set_position(10,y);row:set_control_size(WIDTH-20,h);row.caption:set_control_size(WIDTH-32,h)
    local label=os.clock()<self.pending_until and self.pending_index==i and '正在选择…' or row.label
    row.caption:set_text(row.hovered and ('|cffffd878'..label..'|r') or label);row:show();y=y+h+4
   else row.option_id=nil;row:hide() end
  end
  local height=y+4;root:set_control_size(WIDTH,height);root:set_position((1920-WIDTH)/2,BOTTOM-height)
 end
 root:hide();return view
end
return V
