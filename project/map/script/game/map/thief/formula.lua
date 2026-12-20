-- Arithmetic-only planning expressions. Cache syntax, never changing unit values.
local F={}
local capacity=512
local cache,order={},{}
local cursor,entries,compiled=1,0,0
local function compile(text)
 text=text:gsub('〔','('):gsub('〕',')'):gsub('「',''):gsub('」',''):gsub('%(Int2?%)',''):gsub('(%d+)w','(%1*10000)')
 local tokens,i={},1
 while i<=#text do
  local rest=text:sub(i);local c=rest:sub(1,1)
  if c:match('%s') then i=i+1
  elseif rest:sub(1,3)=='↑' or rest:sub(1,3)=='↓' then tokens[#tokens+1]=rest:sub(1,3);i=i+3
  elseif c:match('[%d%.]') then local n=assert(rest:match('^%d*%.?%d+'),'Invalid number: '..text);tokens[#tokens+1]=tonumber(n);i=i+#n
  elseif c:match('[%+%-%*%/%%%^%(%)]') then
   local op=rest:sub(1,2)=='//' and '//' or c;tokens[#tokens+1]=op;i=i+#op
  else
   local start=i
   while i<=#text do
    local tail=text:sub(i)
    if tail:sub(1,1):match('[%s%+%-%*%/%%%^%(%)]') or tail:sub(1,3)=='↑' or tail:sub(1,3)=='↓' then break end
    i=i+1
   end
   tokens[#tokens+1]={'var',text:sub(start,i-1)}
  end
 end
 local pos=1;local expression
 local function atom()
  local t=tokens[pos];pos=pos+1
  if t=='-' then return {'neg',atom()} elseif t=='+' then return {'pos',atom()}
  elseif t=='(' then local n=expression();assert(tokens[pos]==')','Missing ) in '..text);pos=pos+1;return n end
  assert(type(t)=='number' or type(t)=='table','Invalid expression: '..text);return t
 end
 local function power() local n=atom();if tokens[pos]=='^' then pos=pos+1;n={'^',n,atom()} end;return n end
 local function product()
  local n=power()
  while tokens[pos]=='*' or tokens[pos]=='/' or tokens[pos]=='//' or tokens[pos]=='%' do
   local op=tokens[pos];pos=pos+1;n={op,n,power()}
  end;return n
 end
 expression=function()
  local n=product()
  while tokens[pos]=='+' or tokens[pos]=='-' do local op=tokens[pos];pos=pos+1;n={op,n,product()} end
  while tokens[pos]=='↑' or tokens[pos]=='↓' do local op=tokens[pos];pos=pos+1;n={op,n,product()} end
  return n
 end
 local tree=expression();assert(pos>#tokens,'Trailing tokens in '..text)
 compiled=compiled+1
 return {tree=tree,invalid='Invalid expression: '..text,nonfinite='Non-finite expression: '..text}
end
local function evaluate(node,vars,invalid)
 if type(node)=='number' then return node end
 local op=node[1]
 if op=='var' then
  local n=(vars and vars[node[2]]) or 0
  assert(type(n)=='number',invalid);return n
 end
 local a=evaluate(node[2],vars,invalid)
 if op=='neg' then return -a elseif op=='pos' then return a end
 local b=evaluate(node[3],vars,invalid)
 if op=='+' then return a+b elseif op=='-' then return a-b
 elseif op=='*' then return a*b elseif op=='^' then return a^b
 elseif op=='↑' then return math.min(a,b) elseif op=='↓' then return math.max(a,b) end
 assert(b~=0,'Division by zero')
 if op=='/' then return a/b elseif op=='//' then return a//b else return a%b end
end
local function definition(value)
 local entry=cache[value]
 if entry then return entry end
 local alternatives={};for part in value:gmatch('[^\\]+') do alternatives[#alternatives+1]=part end
 entry={alternatives=alternatives,programs={}}
 local old=order[cursor]
 if old then cache[old]=nil else entries=entries+1 end
 order[cursor]=value;cursor=cursor%capacity+1;cache[value]=entry
 return entry
end
function F.eval(value,vars,level)
 if type(value)=='number' then return value end
 if value==nil or value==false or value=='' then return 0 end
 local entry=definition(tostring(value))
 local index=math.min(level or 1,#entry.alternatives)
 local text=entry.alternatives[index]
 if not text then return 0 end
 local program=entry.programs[index]
 if not program then program=compile(text);entry.programs[index]=program end
 local n=evaluate(program.tree,vars,program.invalid)
 assert(n==n and math.abs(n)<math.huge,program.nonfinite);return n
end
-- Read-only diagnostics; not called on the damage/update path.
function F.cache_stats()return {entries=entries,capacity=capacity,compiled=compiled}end
return F
