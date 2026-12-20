-- 出怪位置沿用当前地图场地，随机数使用同步的玩家种子。
local C=require('game.map.thief.config')
local T=require('game.map.thief.talents')
local regions=require('data.region_config')
local P={}
local names={'gg_rct_Arena_East','gg_rct_Arena_South','gg_rct_Arena_West','gg_rct_Arena_North'}
local function rect(s) return assert(regions[names[s.id]],'缺少玩家出怪场地') end
local function clamp(s,x,y)
 local r=rect(s)
 return game.point(math.max(r[1]+32,math.min(r[3]-32,x)),math.max(r[2]+32,math.min(r[4]-32,y)))
end
function P.valid(s)
 return s and s.status=='playing' and s.hero and not s.hero.removed and s.player and not s.player.leaved and not s.support_mode and not game.thief.ended and game.thief.phase~='treasure'
end
function P.fixed(s,center)
 local r=rect(s);local x1,y1,x2,y2=r[1]+32,r[2]+32,r[3]-32,r[4]-32
 -- 固定出怪带位于各路场地远离基地的一侧，宽768。
 if s.id==1 then x1=x2-768 elseif s.id==2 then y2=y1+768
 elseif s.id==3 then x2=x1+768 else y1=y2-768 end
 if center then return game.point((x1+x2)/2,(y1+y2)/2) end
 return game.point(x1+T.random(s,x2-x1+1)-1,y1+T.random(s,y2-y1+1)-1)
end
function P.near(s,x,y,nearest,radius)
 if x~=nil and y~=nil then return game.point(x,y) end
 local candidates,all={},{};local distance=math.huge
 local base=game.thief.base and game.thief.base:get_point() or game.point(C.flow.base.x,C.flow.base.y)
 for i,u in ipairs(s.buildings or {}) do
  local id=u.thief_building_unit or (C.buildings[i] and C.buildings[i].unit)
  if not u.removed and u:is_alive() and id~='gb00' and id~='gbb6' then
   all[#all+1]=u;local d=u:get_point():distance(base)
   if d<distance then distance=d;candidates={u} elseif d==distance then candidates[#candidates+1]=u end
  end
 end
 local index=#candidates>0 and T.random(s,not nearest and #candidates==1 and 2 or #candidates)
 local anchor=index and candidates[index]
 if not anchor and #all>0 then anchor=all[T.random(s,#all)] end
 if not anchor then return P.fixed(s) end
 local p=anchor:get_point();local dx,dy=base[1]-p[1],base[2]-p[2];local len=math.sqrt(dx*dx+dy*dy)
 if len==0 then dx,dy,len=1,0,1 end
 local angle=T.random(s,181)-91;local distance=149+T.random(s,(radius or 750)-149)
 return clamp(s,p[1]+distance*(dx*math.cos(angle)-dy*math.sin(angle))/len,p[2]+distance*(dx*math.sin(angle)+dy*math.cos(angle))/len)
end
return P
