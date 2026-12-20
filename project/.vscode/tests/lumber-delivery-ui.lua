package.preload['jass.common']=function() return {} end
package.preload['game.map.player.lumber_resource']=function()
    return dofile('map/script/game/map/player/lumber_resource.lua')
end
local handler,labels,animations,expiries=nil,{},{},{}
local owner={}
game={player={self=owner},float_font_parent={},instance={}}
function game.instance:event_path()
    return function(name)
        assert(name=='科技商店-木材交付UI')
        return function(fn) handler=fn end
    end
end
game.texttag=function() error('Native text tags must not be used') end
class={text={}}
function class.text:builder(config)
    local label={_id=#labels+1,config=config,updates=0}
    function label:bind_unit_overhead(unit,anchor) self.unit,self.anchor=unit,anchor end
    function label:update_world_position() self.updates=self.updates+1 end
    function label:set_alpha(alpha) self.alpha=alpha end
    function label:unbind_world() self.unbound=true;self.unit=nil end
    function label:destroy() assert(self._id,'Double destroy');self.destroyed=true;self._id=nil end
    labels[#labels+1]=label
    return label
end
local function fake_timer(fn)
    return {fn=fn,interval=16,remove=function(self) self.removed=true end}
end
ui={}
function ui.loop(timeout,fn)
    assert(timeout==16);local timer=fake_timer(fn);animations[#animations+1]=timer;return timer
end
function ui.wait(timeout,fn)
    local timer=fake_timer(fn);timer.delay=timeout;expiries[#expiries+1]=timer;return timer
end
dofile('map/script/界面/预置/木材交付.lua')
local shop={is_alive=function() return true end}
handler(nil,{player={},shop=shop,amount=1})
assert(#labels==0,'Other players must not allocate local delivery UI')
handler(nil,{player=owner,shop=shop,amount=1.25})
local label,timer,expiry=labels[1],animations[1],expiries[1]
assert(label.config.text=='|cff00ff00+1.25 木材|r','UI must show green real-valued cargo')
assert(label.config.parent==game.float_font_parent and label.unit==shop and label.anchor=='top')
assert(label.offect_y==-8 and expiry.delay==1500,'UI must start at the shop head and expire at 1500ms')
timer.interval=750;timer.fn(timer)
assert(label.offect_y==-44 and label.alpha==1 and not label.destroyed,'UI must move up during the first half')
timer.interval=749;timer.fn(timer)
assert(label.offect_y<-79 and label.alpha>0 and label.alpha<0.01 and not label.destroyed,'UI should still exist immediately before 1.5s')
expiry.fn(expiry)
assert(label.destroyed and label.unbound and timer.removed and expiry.removed,'UI and timers must be released at 1.5s')
expiry.fn(expiry)
handler(nil,{player=owner,shop=shop,amount=0.5})
handler(nil,{player=owner,shop=shop,amount=2})
assert(#labels==3 and labels[2]~=labels[3],'Overlapping delivery UI must use independent controls')
expiries[2].fn(expiries[2])
assert(labels[2].destroyed and not labels[3].destroyed,'One delivery cleanup must not remove another')
shop.removed=true;animations[3].fn(animations[3])
assert(labels[3].destroyed and animations[3].removed and expiries[3].removed,'Removed shops must release delivery UI early')
print('PASS: green decimal UI, technology-shop overhead binding, upward motion, fade, exact 1500ms cleanup, independent controls, no native text tags')
