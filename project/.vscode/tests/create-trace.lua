local messages = {}
game = {clock=function()return 123 end, call_stack={'spawn-test'}}
log = {debug=function(s)messages[#messages+1]=s end}
local t = dofile('map/script/game/map/unit/create_trace.lua')
local outer = t.begin('unit','hfoo',7,10,20,180)
t.observe(42,'region-enter')
local inner = t.begin('dummy','hfoo',7,10,20,0)
t.observe(43,'region-enter')
t.finish(inner,true,43)
t.observe(44,'j_unit')
t.finish(outer,false,'injected native failure')
assert(#messages==1 and messages[1]:find('caller=spawn-test',1,true))
assert(outer.seen[42] and outer.seen[44] and not outer.seen[43], 'Nested creation observations must remain separate')
t.unknown(43);assert(#messages==1)
t.unknown(42);assert(#messages==2 and messages[2]:find('seq=1 handle=42',1,true))
t.unknown(42);assert(#messages==2,'Do not flood correlation diagnostics')
local next_call=t.begin('unit','hfoo',7,0,0,0)
assert(not next_call.parent,'Failure must release active diagnostic context')
for i=1,100 do t.observe(i,'test') end
assert(#next_call.handles==16,'Bound per-call native observations')
t.finish(next_call,true,50)
for i=1,1000 do t.record('bounded',i) end
local lines=0;for _ in t.snapshot():gmatch('[^\n]+')do lines=lines+1 end
assert(lines==96 and not t.snapshot():find('create/begin',1,true))
log.debug=function()error('logger failure')end
local fail=t.begin('unit','hfoo',7,0,0,0)
assert(pcall(t.finish,fail,false,'native error'),'Logging must not replace native failure')
print('PASS: bounded creation trace, nested observations, orphan correlation, logging failure isolation')
