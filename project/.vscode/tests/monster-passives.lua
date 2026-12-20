local H=dofile('.vscode/tests/inmatch-fixture.lua')
local B=require 'game.map.thief.monsters'
local Ref=require 'game.map.thief.monster_reference'
local F=require 'game.map.thief.formula'
local T=require 'game.map.thief.talents'
local p2,p3=H.add_player(2),H.add_player(3)
local function state(p)
 local s={id=p.id,player=p,hero=H.create_hero(p),status='playing',wave=4,seed=1,enemies={},gold=0,lumber=0,kills=0,diamonds=0,totals={},ledger={},elapsed=0}
 p.thief=s;return s
end
local s,s2,s3=state(H.p),state(p2),state(p3)
local base=H.unit(H.p,'base',H.point(10000,10000))
game.thief={states={s,s2,s3},base=base}
local owned={}
local create
create=function(st,raw,p)
 local u=H.unit(H.enemy,raw['名字']or 'monster',p or H.point(0,0));u.raw=raw;u.thief_owner=st.id
 u:set('单位生命',raw['最大生命值']or 1000);u:set('生命',u:get('生命上限'));u:set('单位攻击',raw['攻击力']or 100)
 u:set('单位护甲',raw['护甲']or 100);u:set('移动速度',raw['移动速度']or 220);u:set('攻击距离',raw['攻击范围']or 100)
 owned[#owned+1]=u;B.bind(u,st,raw,create);return u
end
local function monster(names,st,x,y)
 local u=create(st or s,{['技能']=names},H.point(x or 0,y or 0));(st or s).enemies[#(st or s).enemies+1]=u;return u
end
local function healthy(u,x,y)
 u.alive=true;u.removed=nil;u.restrictions={};u:set('单位生命',1e8);u:set('生命',1e8);u:set_point_mover2(H.point(x or 0,y or 0));u.damage_events={};u.last_damage=nil
end
local function reset()
 B.clear_state(s);B.clear_state(s2);B.clear_state(s3)
 for _,u in ipairs(owned)do u:remove()end;owned={};s.enemies={};s2.enemies={};s3.enemies={};s.status='playing';s.seed=1
 healthy(H.p.hero,100,0);healthy(p2.hero,300,0);healthy(p3.hero,10000,0);healthy(base,10000,10000)
end
local function event(u,target)return {source=u,target=target,is_common_attack=function()return true end}end
local function outgoing(u,target,n)
 local data={['伤害']=n or 100};u:emit('单位-造成伤害',event(u,target),data);return data['伤害']
end
local function incoming(u,source,kind,n)
 local data={['伤害']=n or 100,['类型']=kind or '物理'};u:emit('单位-受到伤害',event(source,u),data);return data['伤害']
end
local function preliminary(u,source,n)
 local data={['基础伤害']=n or 100};u:emit('单位-即将受到伤害',event(source,u),data);return data['基础伤害']
end
local function eq(a,b,label)assert(math.abs(a-b)<1e-7,(label or '')..': '..tostring(a)..' ~= '..tostring(b))end
local function attack(u,target)u:emit('造成伤害结束-统计',event(u,target))end

reset()
local t=#H.timers;local plain=monster(nil);assert(next(plain.events)==nil and #H.timers==t,'Ordinary units must not allocate passive events or clocks')
local night=monster('夜晚小僵尸');eq(night:get('攻击'),200);eq(night:get('生命上限'),16000);eq(night:get('攻击速度'),100)
local one=monster('精英怪-一拳超人');eq(one:get('攻击'),1100);eq(one:get('生命上限'),6000);eq(outgoing(one,H.p.hero),100+H.p.hero:get('生命')*.05)
local crit=monster('精英怪-暴击');eq(crit:get('暴击几率'),20);eq(crit:get('暴击伤害'),700,'Elite wave formula')
B.clear(crit);eq(crit:get('暴击伤害'),0,'Clear passive attributes')

reset()
plain=monster(nil);local cross=monster(nil,s2,50,0);local far=monster(nil,s3,10000,0)
local a=monster('怪物-憎恶-光环\\怪物-不死族巫师-光环\\怪物-冰霜巨龙-光环\\怪物-地穴领主-光环\\怪物-恐惧魔王-光环\\怪物-死亡骑士-光环\\怪物-巫妖-光环')
eq(plain:get('额外护甲'),100);eq(plain:get('护甲%'),50);eq(plain:get('移动速度'),720);eq(plain:get('攻击速度'),100)
eq(plain:get('攻击力%'),100);eq(plain:get('暴击几率'),15);eq(plain:get('暴击伤害'),1000);eq(plain:get('攻击距离'),500)
eq(outgoing(plain,H.p.hero),200,'Final-damage aura');eq(cross:get('移动速度'),720,'Nearby cooperating lane shares monster aura')
eq(far:get('移动速度'),220);eq(H.p.hero:get('额外护甲'),0,'Friendly monster aura cannot buff player')
plain:set('生命',500);H.advance(500);eq(plain:get('生命'),510,'Two-percent regen per second');attack(plain,H.p.hero);eq(plain:get('生命'),520,'One-percent attack heal')
local a2=monster('怪物-地穴领主-光环');eq(plain:get('额外护甲'),200,'Stacking friendly auras')
a2:kill();eq(plain:get('额外护甲'),100,'One aura death removes only its own delta')
plain:set_point_mover2(H.point(5000,0));H.advance(500);eq(plain:get('额外护甲'),0);eq(plain:get('移动速度'),220)
a:kill();eq(cross:get('移动速度'),220);eq(cross:get('攻击距离'),100);eq(outgoing(cross,H.p.hero),100,'Death releases final damage immediately')

reset()
local shield=monster('神殿步兵-重装盾击');eq(incoming(shield,H.p.hero,'物理'),80);eq(incoming(shield,H.p.hero,'法术'),80);eq(incoming(shield,nil,'真实'),100)
eq(outgoing(shield,H.p.hero),150);assert(H.p.hero:has_restriction('缴械'));eq(outgoing(shield,H.p.hero),100,'Shield cooldown')
shield:kill();assert(not H.p.hero:has_restriction('缴械'),'Death must release owned stun')
local h=H.p.hero;local old_add,old_remove=h.add_restriction,h.remove_restriction
local counts={['定身']=1,['缴械']=1};local rejected
h.add_restriction=function(self,key)
 if key==rejected then return 0 end;counts[key]=(counts[key]or 0)+1;self.restrictions[key]=true;return counts[key]
end
h.remove_restriction=function(self,key)
 counts[key]=(counts[key]or 0)-1;assert(counts[key]>=0,'Rejected restriction must never be decremented');self.restrictions[key]=counts[key]>0 and true or nil;return counts[key]
end
shield=monster('神殿步兵-重装盾击');outgoing(shield,h);eq(counts['定身'],2);h:remove_restriction('定身');h:remove_restriction('缴械')
H.advance(500);eq(counts['定身'],0,'Own stun survives expiration of earlier external stun');eq(counts['缴械'],0)
rejected='定身';shield=monster('神殿步兵-重装盾击');outgoing(shield,h);H.advance(500);eq(counts['定身'],0,'Tenacity rejection must not remove another reference');eq(counts['缴械'],0)
h.add_restriction,h.remove_restriction=old_add,old_remove;h.restrictions={}
local magic=monster('精英怪-魔免');eq(incoming(magic,H.p.hero,'法术'),5);eq(incoming(magic,H.p.hero,'物理'),100)
local frost=monster('怪物-冰霜巨龙-霜冻');local frost2=monster('怪物-冰霜巨龙-霜冻')
attack(frost,H.p.hero);attack(frost2,H.p.hero);eq(B.debuffs(H.p.hero).move,50);eq(B.debuffs(H.p.hero).speed,50,'Frost does not stack')
frost:kill();eq(B.debuffs(H.p.hero).move,50,'Second frost owner remains');H.advance(2000);eq(B.debuffs(H.p.hero).move,0,'Frost expires without residue')
attack(frost2,p2.hero);frost2:kill();eq(B.debuffs(p2.hero).move,0,'Frost source death releases cooperative hero')
local summon=H.unit(H.p,'summon',H.point(200,0));summon:set('单位生命',1000);summon:set('生命',1000);summon:set('移动速度%',20);summon:set('攻击速度',80)
frost=monster('怪物-冰霜巨龙-霜冻');attack(frost,summon);eq(summon:get('移动速度%'),-30);eq(summon:get('攻击速度'),30);B.clear(frost);eq(summon:get('移动速度%'),20);eq(summon:get('攻击速度'),80)

reset()
local random=monster(nil)
local original_random=T.random;T.random=function(_,n)return n end
B.random(random,s,17);T.random=original_random
local n=0;for _,lv in pairs(random.thief_random_skills)do n=n+1;assert(lv==3)end;assert(n==17)
eq(random:get('护甲'),130);eq(random:get('生命上限'),1300);eq(random:get('攻击速度'),100);eq(random:get('攻击距离'),600)
local d=B.debuffs(p2.hero);eq(d.speed,150);eq(d.attack,30);eq(d.armor,30);eq(d.hp,15,'Random aura reads level alternatives')
eq(B.debuffs(p3.hero).speed,0,'Distant cooperative lane isolated');eq(B.debuffs(random).speed,0,'Random hostile aura excludes allies')
eq(preliminary(random,nil),100,'Source-less damage is safe');random.thief_random_skills.Aj34=nil
eq(preliminary(random,H.p.hero),20,'Close hero immunity uses level three');H.p.hero:set_point_mover2(H.point(2000,0));eq(preliminary(random,H.p.hero),20,'Distant hero immunity')
eq(preliminary(random,plain),100,'Hero immunity does not affect nonhero sources')
eq(incoming(random,H.p.hero,'物理'),85);eq(incoming(random,H.p.hero,'法术'),85,'Damage reductions use selected level')
s2.revive_left=10;random:emit('单位-杀死单位',random,p2.hero);eq(s2.extra_revive,2);eq(s2.revive_left,12)
T.random=function(_,max)return max end;B.random(random,s,17);T.random=original_random
eq(random:get('护甲'),130);eq(random:get('生命上限'),1300,'Reroll does not compound boosts')
eq(preliminary(random,p2.hero),0,'Preimmune includes triggering hit');eq(preliminary(random,nil),0,'Ongoing immunity includes environmental damage')
H.advance(15000);eq(preliminary(random,nil),100,'Preimmune expires')
B.random(random,s,0);eq(random:get('护甲'),100);eq(random:get('生命上限'),1000);eq(random:get('攻击速度'),0);eq(random:get('攻击距离'),100)

reset();random=monster(nil);T.random=function(_,max)return max end;B.random(random,s,17);T.random=original_random
random:set('生命',100);H.advance(15000);eq(random:get('生命'),295,'Periodic heal uses table level three')
H.advance(15000);eq(preliminary(random,nil),0,'Periodic invulnerability begins at thirty seconds')
assert(p2.hero:has_restriction('定身')and not p3.hero:has_restriction('定身'),'Periodic stun respects cooperative physical range')
B.clear(random);assert(not p2.hero:has_restriction('定身'),'Clearing source releases periodic stun')

reset();local raider=monster('精英怪-偷家');healthy(base,500,0);H.advance(1600)
assert(p2.hero.last_damage and p2.hero.last_damage.thief_tag=='monster-passive:偷家','Raider volleys nearby cooperative players')
assert(not p3.hero.last_damage and not base.last_damage,'Raider volley excludes base and distant lane')
local hp=p2.hero:get('生命');B.clear(raider);H.advance(2000);eq(p2.hero:get('生命'),hp,'Raider clear cancels loop and projectiles')
eq(outgoing(raider,base),100,'Cleared raider has no extra base hit')

reset()
local reward=monster('精英怪-奖励怪');T.random=function()return 1 end
eq(incoming(reward,H.p.hero),1);eq(s.gold,50);eq(incoming(reward,nil),0,'Reward source nil-safe')
T.random=original_random
local necro=monster('怪物-不死族巫师-召唤尸群');necro:emit('单位-攻击抬手',{target=H.p.hero});local before=#s.enemies;H.advance(1000)
local row=Ref.skills['怪物-不死族巫师-召唤尸群'];local count=F.eval(row.TriggerSystemData.jn1.Value[1]);eq(#s.enemies-before,count,'Summon count must use reference table')
local child=s.enemies[#s.enemies];assert(child.raw.thief_inherited and not child.raw['技能']);eq(child:get('生命上限'),85);eq(child:get('攻击'),35)

reset()
local spider=monster('精英怪-分裂小蜘蛛');spider:kill();H.advance(2000);eq(#s.enemies,41,'All forty death-split spiders');child=s.enemies[2];eq(child:get('生命上限'),100);eq(child:get('攻击'),30);eq(child:get('护甲'),30)
reset();spider=monster('精英怪-分裂小蜘蛛');spider:kill();B.clear_state(s);H.advance(2000);eq(#s.enemies,1,'State cleanup cancels detached death summons')
reset();local boom=monster('怪物-憎恶-自爆');healthy(base,400,0);local ally=monster(nil);local hp=p2.hero:get('生命');boom:kill();H.advance(1499);eq(p2.hero:get('生命'),hp);H.advance(1)
eq(p2.hero.last_damage.damage,3000,'Death explosion hits nearby other player');assert(base.last_damage and not ally.last_damage and not p3.hero.last_damage,'Explosion affects nearby enemy base, excludes allies and distant lane')
reset();boom=monster('怪物-憎恶-自爆');boom:kill();B.clear_state(s);H.advance(2000);assert(not H.p.hero.last_damage,'State cleanup cancels detached death damage')
for _,e in ipairs(H.effects)do assert(e.removed,'Passive visual must be removed after clear')end
print('PASS: reference night/elite stats, seven stacking friendly auras, cooperative spatial isolation, aura/death cleanup, shield/magic/frost, all seventeen random skills, nil-safe damage, reroll rollback, exact corpse counts, split and explosion lifecycle')
