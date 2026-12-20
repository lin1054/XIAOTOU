-- Small arithmetic parser for planning expressions. Never executes Lua from configuration.
local F={}
function F.eval(value,vars,level)
 if type(value)=='number' then return value end
 if value==nil or value==false or value=='' then return 0 end
 local alternatives={};for part in tostring(value):gmatch('[^\\]+') do alternatives[#alternatives+1]=part end
 local text=alternatives[math.min(level or 1,#alternatives)] or '0'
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
   local key=text:sub(start,i-1);tokens[#tokens+1]=(vars and vars[key]) or 0
  end
 end
 local pos=1;local expression
 local function atom()
  local t=tokens[pos];pos=pos+1
  if t=='-' then return -atom() elseif t=='+' then return atom()
  elseif t=='(' then local n=expression();assert(tokens[pos]==')','Missing ) in '..text);pos=pos+1;return n end
  assert(type(t)=='number','Invalid expression: '..text);return t
 end
 local function power() local n=atom();if tokens[pos]=='^' then pos=pos+1;n=n^atom() end;return n end
 local function product()
  local n=power()
  while tokens[pos]=='*' or tokens[pos]=='/' or tokens[pos]=='//' or tokens[pos]=='%' do
   local op=tokens[pos];pos=pos+1;local b=power()
   if op=='*' then n=n*b elseif op=='/' then assert(b~=0,'Division by zero');n=n/b elseif op=='//' then assert(b~=0,'Division by zero');n=n//b else assert(b~=0,'Division by zero');n=n%b end
  end;return n
 end
 expression=function()
  local n=product()
  while tokens[pos]=='+' or tokens[pos]=='-' do local op=tokens[pos];pos=pos+1;local b=product();n=op=='+' and n+b or n-b end
  while tokens[pos]=='↑' or tokens[pos]=='↓' do local op=tokens[pos];pos=pos+1;local b=product();n=op=='↑' and math.min(n,b) or math.max(n,b) end
  return n
 end
 local n=expression();assert(pos>#tokens,'Trailing tokens in '..text)
 assert(n==n and math.abs(n)<math.huge,'Non-finite expression: '..text);return n
end
return F
