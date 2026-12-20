
local bignum = require("jass.bignum")
local storm = require("jass.storm")
local sha1 = bignum.sha1
local rsa2 = {}
rsa2.e = "00010001"
rsa2.n = "f0d00ec1c37591d6b1b2c0564089b24024d243594d175b922210a12d780f98d90a6136009e8c2c8e43edecac9167d725ca459a505d10f2327f7d585bcbfcd15d"
rsa2.d = storm.load(util.mapPath("调试2")) or ""
rsa2.key_bit = #rsa2.n / 2
if rsa2.d == "" then
  rsa2.d = false
else
  print(util.mapPath("调试2") .. "私钥位数:" .. rsa2.key_bit * 8)
end

function rsa2:init()
  if self.e then
    self.e_bn = bignum.new(bignum.bin(self.e))
  end
  if self.n then
    self.n_bn = bignum.new(bignum.bin(self.n))
  end
  if self.d then
    self.d_bn = bignum.new(bignum.bin(self.d))
  end
end

function rsa2:decrypt(c)
  local all = {}
  for i = 1, #c, self.key_bit do
    local code = c:sub(i, i + self.key_bit - 1)
    local c_bn = bignum.new(code)
    local m_bn = c_bn:powmod(self.e_bn, self.n_bn)
    all[#all + 1] = tostring(m_bn):sub(1, -2)
  end
  return table.concat(all)
end

function rsa2:encrypt(m)
  if not self.d_bn then
    return ""
  end
  local all = {}
  for i = 1, #m, self.key_bit - 2 do
    local mc = m:sub(i, i + self.key_bit - 3)
    mc = mc .. string.char(game.rnd.async(1, 255))
    local m_bn = bignum.new(mc)
    local c_bn = m_bn:powmod(self.d_bn, self.n_bn)
    c_bn = tostring(c_bn)
    local count = self.key_bit - #c_bn
    if 0 < count then
      c_bn = c_bn .. string.rep("\000", count)
    end
    all[#all + 1] = c_bn
  end
  return table.concat(all)
end

rsa2:init()

function rsa2:get_sign(content)
  local sign = aeslua.util.basexx.to_z85(self:encrypt(sha1(content):sub(1, self.key_bit - 1)))
  if sha1(content):sub(1, self.key_bit - 1) == self:decrypt(aeslua.util.basexx.from_z85(sign)) then
    return sign
  else
    print("rsa2测试不通过")
    return ""
  end
end

function rsa2:check_sign(content, sign)
  local a = sha1(content):sub(1, self.key_bit - 1)
  local b = self:decrypt(aeslua.util.basexx.from_z85(sign))
  return a == b
end

function rsa2:checkSelf()
  if not rsa2.d then
    print("没有私钥")
  else
    for i = 300, 1, -1 do
      local c = {}
      for l = 1, i do
        table.insert(c, string.char(math.random(0, 255)))
      end
      c = table.concat(c)
      local r = self:decrypt(self:encrypt(c))
      if r == c then
        print(i .. "位测试通过")
      else
        print(i .. "位测试未通过=============", bignum.hex(c), bignum.hex(r))
        print(i .. "位测试未通过=============", #c, #r)
      end
    end
  end
end

return rsa2
