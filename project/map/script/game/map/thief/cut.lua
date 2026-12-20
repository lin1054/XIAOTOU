-- 守护剑刃：转速调整伤害周期，轨道独立表现。
-- 本工程 game.util.math 的三角函数使用角度制。
local C=require 'game.map.thief.config'
local R=require 'game.map.thief.rules'
local Cut={interval=30,model='947.mdx'}
local config=C.skills.cut.raw.TriggerSystemData.jn1
local function bonus(s,key) return s.vars['守护剑刃'..key] or 0 end
local function active(s)
 return R.active(s) and s.talent and s.skills.cut and not s.support_mode and s.hero and not s.hero.removed and s.hero:is_alive()
end
function Cut.profile(s,level)
 level=math.max(1,level or s.skill_levels.cut or 1)
 local base_range=config.Range[1]+config.Range[2]*level
 local area=(s.stats.area or 0)+(s.skill_area_bonus or 0)+bonus(s,'技能范围')+bonus(s,'范围')
 local range=math.max(1,(base_range+bonus(s,'额外半径'))*(1+area/100))
 if s.hexes['范围卷轴[守护剑刃]'] then range=range*1.3 end
 local speed_factor=1+bonus(s,'转速')/100
 local blades=math.max(1,math.floor(2*level+bonus(s,'刀片数量')))
 local inner_enabled=bonus(s,'内圈双倍')>0
 local outer_enabled=bonus(s,'外圈双倍')>0
 local tracks=math.max(1,math.floor(1+bonus(s,'轨道数量')))+(inner_enabled and 1 or 0)+(outer_enabled and 1 or 0)
 local p={range=range,blades=blades,tracks=tracks,total_blades=blades*tracks,radii={}}
 p.pulse_interval=config.Period[1]/speed_factor
 local band=config.Band[1]*level
 if inner_enabled then p.inner_edge=band end
 if outer_enabled then p.outer_edge=range-band end
 p.speed=(4+(level-1)*.3)*speed_factor
 p.degrees_per_second=p.speed*1000/Cut.interval
 p.size=.7*range/base_range
 p.animation_speed=p.speed*.2
 for track=1,p.tracks do
  local ratio=track==1 and 1 or track==2 and .5 or track/2
  p.radii[track]=range*ratio
 end
 return p
end
local function direction(track) return (track==2 or track>2 and track%2==1) and -1 or 1 end
local function offset(track) return track>2 and (track-2)*45 or 0 end
function Cut.clear(s)
 if s.cut_timer then s.cut_timer:remove();s.cut_timer=nil end
 for _,effect in ipairs(s.cut_effects or {}) do effect:remove() end
 s.cut_effects=nil;s.cut_orbit=nil
end
local function sync(s,orbit,p)
 local old=orbit.profile
 local shape=not old or old.blades~=p.blades or old.tracks~=p.tracks or old.range~=p.range
 local speed=not old or old.speed~=p.speed
 local blood=bonus(s,'血色回血')>0
 local color=orbit.blood~=blood
 if not shape and not speed and not color then
  local intact=true;for _,blade in ipairs(orbit.entries) do if blade.effect.removed then intact=false;break end end
  if intact then return end
 end
 local previous=orbit.rings or {};local rings,entries,effects={},{},{}
 for track=1,p.tracks do
  rings[track]={}
  for index=1,p.blades do
   local blade=previous[track] and previous[track][index] or {}
   local effect=blade.effect
   if not effect or effect.removed then
    effect=game.effect_ex{point=s.hero:get_point(),model=Cut.model,size=p.size,high=80,speed=p.animation_speed,immediate_remove=true}
    effect:set_animation('Stand');blade.effect=effect
    effect:setColor(255,blood and 80 or 255,blood and 80 or 255,255)
   else
    if shape then effect:set_size(p.size) end
    if speed then effect:set_speed(p.animation_speed) end
    if color then effect:setColor(255,blood and 80 or 255,blood and 80 or 255,255) end
   end
   blade.track=track;blade.index=index
   rings[track][index]=blade;entries[#entries+1]=blade;effects[#effects+1]=effect
  end
 end
 for track,ring in ipairs(previous) do
  for index,blade in ipairs(ring) do if track>p.tracks or index>p.blades then blade.effect:remove() end end
 end
 orbit.rings=rings;orbit.entries=entries;orbit.profile=p;orbit.blood=blood;s.cut_effects=effects
end
function Cut.step(s,hooks)
 if not active(s) then Cut.clear(s);return end
 local orbit=s.cut_orbit;if not orbit or orbit.updating then return end
 orbit.updating=true
 local previous=orbit.profile
 local p=Cut.profile(s)
 sync(s,orbit,p)
 local now=game.clock()
 local elapsed=math.max(0,now-orbit.last_at)
 orbit.last_at=now
 orbit.phase=(orbit.phase+p.speed*elapsed/Cut.interval)%360
 local center=s.hero:get_point()
 for _,blade in ipairs(orbit.entries) do
  local track=blade.track
  local radius=p.radii[track]
  local angle=(direction(track)*orbit.phase+offset(track)+360*blade.index/p.blades)%360
  local point=game.point(center[1]+math.cos(angle)*radius,center[2]+math.sin(angle)*radius)
  blade.effect:set_point(point,false,80);blade.effect:set_facing((angle+90)%360)
 end
 -- 保留未满一个周期的进度，避免在每次定时器更新时舍入。
 local progress=orbit.pulse_progress+elapsed/((previous or p).pulse_interval*1000)
 local pulses=math.floor(progress+1e-9)
 orbit.pulse_progress=math.max(0,progress-pulses)
 if pulses>0 then
  local targets=hooks.targets(s,center,p.range,math.huge)
  if #targets>0 then
   local damage=hooks.amount(s)
   for _=1,pulses do
    local cast_token={}
    for _,u in ipairs(targets) do
     if not u.removed and u:is_alive() then
      local amount=damage
      if p.inner_edge or p.outer_edge then
       local distance=center:distance(u:get_point())
       if (p.inner_edge and distance<=p.inner_edge) or (p.outer_edge and distance>=p.outer_edge) then
        amount=damage*2
       end
      end
      hooks.hit(s,u,amount,cast_token)
      if s.cut_orbit~=orbit or not active(s) then
       if s.cut_orbit==orbit then Cut.clear(s) end
       return
      end
     end
    end
   end
  end
 end
 orbit.updating=false
end
function Cut.ensure(s,hooks)
 if not active(s) then Cut.clear(s);return end
 if not s.cut_orbit then
  s.cut_orbit={phase=0,pulse_progress=0,last_at=game.clock()}
  Cut.step(s,hooks)
  if s.cut_orbit and active(s) then s.cut_timer=game.loop(Cut.interval,function() Cut.step(s,hooks) end) end
 end
 return s.cut_orbit
end
function Cut.pulse(s,hooks)
 local existed=s.cut_orbit
 if Cut.ensure(s,hooks) and existed then Cut.step(s,hooks) end
end
return Cut
