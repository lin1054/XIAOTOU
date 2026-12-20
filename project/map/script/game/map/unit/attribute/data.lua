local attr = game.unit.attribute
-- 局内固定伤害；与百分比物理/法术增幅分别存储。
attr.create("固定物伤", {alias={"固定物理伤害","物理固伤","物理固伤[全]"}})
attr.create("固定法伤", {alias={"固定法术伤害","法术固伤","法术固伤[全]"}})

attr.create("护盾", {
  set = function(self, od)
    od = od or self:get("护盾")
    if od > 0 then
      if not self:get_data("护盾特效") then
        self:set_data("护盾特效", self:add_effect("origin", "LongSkill_openhudun.MDX", nil, {
        }))
      end
    else
      local eff = self:get_data("护盾特效")
      if eff then
        eff:remove()
        self:set_data("护盾特效", nil)
      end
    end
  end,
  mode = "Simple"
}
)

attr.create("护盾上限", { mode = "Simple" })
--cascading_updates:级联更新-指某个属性发生变化后  该表内的其他数据也会自动更新 以保证数据一致性
--alias：其他名-指某个属性大类下的细分名字 如攻击   细分名：物品攻击   单位攻击
--no_cache：控制是否使用缓存值，还是每次都重新计算属性值  true则代表重新计算
--readonly：定义属性是否只读的标志   如果一个属性被标记为 readonly = true，那么该属性的值不能直接通过外部代码进行修改，只能通过内部逻辑或特定的方式计算或更新
--on_set：回调函数

local on_hp_set = function(self)
  local old = self:get("生命")
  local oldmax = self:get("生命上限")
  local rate = old / oldmax
  return function()
    local curmax = self:get("生命上限")
    if not self:is_alive() then
      return
    end
    if curmax < oldmax then
      if curmax < old then
        self:set("生命", curmax)
      end
    else
      self:set("生命", self:get("生命上限") * rate)
    end
  end
end
local on_mana_set = function(self)
  local old = self:get("魔法")
  local oldmax = self:get("魔法上限")
  local rate = old / oldmax
  return function()
    local curmax = self:get("魔法上限")
    if curmax < oldmax then
      if curmax < old then
        self:set("魔法", curmax)
      end
    else
      self:set("魔法", self:get("魔法上限") * rate)
    end
  end
end
attr.create("生命", {
  mode = "Simple",
  set = function(self, life)
    life = life or self:get("生命")
    local max = self:get("生命上限")
    if life > max then
      life = max
    end
    if life < 0 then
      life = 0
    end
    self["属性"]["生命"] = life
    --if self:is_hero() or self.need_war3_hp then
      jass.SetWidgetLife(self.handle, math.range(math.floor(0.5 + life / self:get("生命上限") * 1000), 1, 1000))
    --end
  end,
  min = 0,
  on_get = function(self, life)
    local max_life = self:get("生命上限")
    if life > max_life then
      return max_life
    end
    return life
  end,
  alias = {
    "当前生命"
  },
  cascading_updates = {
    "已损失生命",
    "生命比例"
  }
})

attr.create("魔法", {
  mode = "Simple",
  set = function(self, life)
    life = life or self:get("魔法")
    local max = self:get("魔法上限")
    if life > max then
      life = max
    end
    if life < 0 then
      life = 0
    end

    self["属性"]["魔法"] = life
  end,
  min = 0,
  on_get = function(self, life)
    local max_life = self:get("魔法上限")
    if life > max_life then
      return max_life
    end
    return life
  end,
  alias = {
    "当前魔法"
  },
  cascading_updates = {
    "已损失魔法",
    "魔法比例"
  }
})

attr.create("已损失生命", {
  readonly = true,
  min = 0,
  on_get = function(self)
    return self:get("生命上限") - self:get("生命")
  end
})
attr.create("力量提升生命", {
  init = function ()
    return 25
  end,
})
attr.create("单位生命", {
  cascading_updates = {
    "生命上限"
  },
  on_get = function(self, v)
    if self.ai_master or self.zone_data then
      return v
    end
    return  self:get_level() * self:get("生命成长")+v + self:get("力量") * self:get("力量提升生命")
  end,
  alias = { "白字生命" },
  on_set = on_hp_set
})
attr.create("额外生命", {
  cascading_updates = {
    "生命上限"
  },
   on_get = function (self,v)
    return v + self:get("命法值")
  end,
  alias = { "绿字生命", "生命值增量" ,"生命值"},
  on_set = on_hp_set
})
attr.create("生命值百分比", {
  init = function()
    return 0
  end,
  on_get = function (self,v)
    return v+self:get("关卡生命加成")+self:get("难度生命加成")
  end,
  on_set = on_hp_set,
  usepencent = true,
  cascading_updates = { "生命上限" },
  alias = { "生命值%", "生命值百分比","生命百分比" }
})
attr.create("护盾增幅", {
  init = function()
    return 0
  end,
})
attr.create("难度攻击加成", {
  init = function()
    return 0
  end,
})
attr.create("难度生命加成", {
  init = function()
    return 0
  end,
})
attr.create("难度护甲加成", {
  init = function()
    return 0
  end,
})
attr.create("关卡攻击加成", {
  init = function()
    return 0
  end,
})
attr.create("关卡生命加成", {
  init = function()
    return 0
  end,
})
attr.create("已损失魔法", {
  readonly = true,
  min = 0,
  on_get = function(self)
    return self:get("魔法上限") - self:get("魔法")
  end
})
attr.create("智力提升魔法", {
  init = function ()
    return 40
  end,
})
attr.create("单位魔法", {
  cascading_updates = {
    "魔法上限"
  },
  on_get = function (self,v)
    return v + self:get_level() * self:get("魔法成长") + self:get("智力") * self:get("智力提升魔法")
  end,
  alias = { "白字蓝量" },
  on_set = on_mana_set
})
attr.create("额外魔法", {
  cascading_updates = {
    "魔法上限"
  },
   on_get = function (self,v)
    return v + self:get("命法值")
  end,
  alias = { "绿字蓝量", "绿字魔法", "能量值增量" ,"魔法值"},
  on_set = on_mana_set
})
attr.create("魔法值百分比", {
  init = function()
    return 0
  end,
  on_set = on_mana_set,
  usepencent = true,
  cascading_updates = { "魔法上限" },
  alias = {"魔法值%"}
})

attr.create("生命上限", {
  on_get = function(self)
    if self.ai_master or self.zone_data or self:is_type("NPC") then
      return (self:get("单位生命") + self:get("额外生命")) * (1 + (self:get("生命值%")) / 100) * self:get("生命降低") / 100
    end
    return self:get("单位生命") + (self:get("额外生命") * (1 + (self:get("生命值%")) / 100)) * self:get("生命降低") / 100
    --if self:is_hero() then
    --  return self:get("体质") * 50
    --else
    --
    --end
  end,
  readonly = true,
  min = 1,
  cascading_updates = {
    "已损失生命",
    "生命比例"
  }
})
attr.create("魔法上限", {
  on_get = function(self)
    if self.not_mana then
      return 0
    end
    return self:get("单位魔法") + (self:get("额外魔法") * (1 + (self:get("魔法值%")) / 100)) * self:get("魔法降低") / 100
  end,
  readonly = true,
  min = 1,
  cascading_updates = {
    "已损失魔法",
    "魔法比例"
  }
})
attr.create("体质", {
  readonly = true,
  on_get = function(self)
    return ((self:get("局内体质") + self:get("局外体质") + self:get("局外体质每秒和杀敌") + self:get("局内全属性") + self:get("局外全属性") + self:get("局外全属性每秒和杀敌")) * (1 + (self:get("局内体质加成") + self:get("局内全属性加成")) / 100) * (1 + (self:get("局外体质加成") + self:get("局外全属性加成")) / 100) * (1 + self:get("体质提升") / 100) + self:get("局内式外体质") + self:get("局外式外体质")) *
        self:get("体质降低") / 100
  end,
  cascading_updates = {
    "生命上限",
    "总属性",
  }
})
attr.create("生命恢复速度", {
  readonly = true,
  on_get = function(self)
    if self:has_buff("雷劫") then
      return 0
    end
    return (self:get("生命回复增量") + self:get("智力") * 0.02)
  end,
})
attr.create("生命回复增量", {
  alias = { "生命恢复效率" ,'生命回复'},
})

attr.create("魔法恢复速度", {
  readonly = true,
  on_get = function(self)
    return (self:get("局内魔法恢复")) / 100
  end,
})
attr.create("局内魔法恢复", {
  alias = { "魔法恢复效率", "蓝量恢复效率","魔法回复" },
})
attr.create("结算经验", {
  on_get = function(self, v)
    local now = 0
    for i = 1, 6, 1 do
      local wp, pos = self:find_item(i)
      if wp then
        if wp:get("唯一结算经验") or 0 > now then
          now = wp:get("唯一结算经验")
        end
      end
    end
    return v + now
  end,
})
attr.create("唯一结算经验", {
  init = function()
    return 0
  end,

})
attr.create("唯一结算金币", {
  init = function()
    return 0
  end,

})
attr.create("唯一结算魂石", {
  init = function()
    return 0
  end,

})
attr.create("毁灭系伤害", {

})
attr.create("存护系伤害", {

})
attr.create("欢愉系伤害", {

})
attr.create("局内体质", {
  init = function()
    return 0
  end,
  on_set = on_hp_set,
  usepencent = true,
  cascading_updates = { "体质" },
  alias = {
    "局内生命值"
  }
})
attr.create("局外体质", {
  on_set = on_hp_set,
  cascading_updates = { "体质" },
  alias = {
    "局外生命值"
  }
})
attr.create("局外体质每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = { "体质" }
})
attr.create("局内体质加成", {
  on_set = on_hp_set,
  cascading_updates = { "体质" },
  alias = {
    "局内生命值加成"
  }
})
attr.create("局外体质加成", {
  on_set = on_hp_set,
  cascading_updates = { "体质" },
  alias = {
    "局外生命值加成"
  }
})
attr.create("体质提升", {
  on_set = on_hp_set,
  cascading_updates = { "体质" },
  alias = {
    "生命值提升"
  }
})
attr.create("体质降低", {
  mode = "Mul",
  cascading_updates = { "体质" },
  alias = {
    "生命值降低"
  },
  opposite = true,
  on_set = on_hp_set
})
attr.create("局内式外体质", {
  usepencent = true,
  cascading_updates = { "体质" },
  alias = {
    "绿字体质"
  }
})
attr.create("局外式外体质", {
  cascading_updates = { "体质" }
})
attr.create("单位护甲", {
  cascading_updates = { "总护甲" },
  alias = { "白字护甲" },
})
attr.create("总护甲", {
  readonly = true,
  read_alias = { "护甲" },
  on_get = function(self)
    return self:get("单位护甲") + self:get("额外护甲") + self:get("护甲计算")

    -- if self:is_hero() then
    -- else
    -- return (self:get("单位护甲") * (1 + (self:get("局内护甲加成") + self:get("局内全属性加成")) / 100) * (1 + (self:get("局外护甲加成") + self:get("局外全属性加成")) / 100) * (1 + self:get("护甲提升") / 100) + self:get("局内式外护甲") + self:get("局外式外护甲")) * self:get("护甲降低") / 100
    -- end
  end,
  cascading_updates = { "总属性"}
})
attr.create("局内护甲", {
  usepencent = true,
  cascading_updates = { "总护甲" }
})
attr.create("额外护甲", {
  cascading_updates = { "总护甲" },
  alias = { "绿字护甲", "护甲增量","护甲" },
})
attr.create("局外护甲每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = { "总护甲" }
})
attr.create("护甲百分比", {
  cascading_updates = { "总护甲" },
  on_get = function (self,v)
    return v +self:get("难度护甲加成")
  end,
  alias = { "护甲%" }
})
attr.create("局外护甲加成", {
  cascading_updates = { "总护甲" }
})
attr.create("护甲提升", {
  cascading_updates = { "总护甲" }
})
attr.create("护甲降低", {
  mode = "Mul",
  cascading_updates = { "总护甲" },
  opposite = true
})
attr.create("局内式外护甲", {
  usepencent = true,
  cascading_updates = { "总护甲" },
  alias = {
    "绿字护甲"
  }
})
attr.create("局外式外护甲", {
  cascading_updates = { "总护甲" }
})
attr.create("全属性击破效率", {

})
attr.create("力量", {
  readonly = true,
  on_get = function(self)
    return self:get("单位力量") + self:get("额外力量") + self:get("力量计算")
  end,

  cascading_updates = {
    "总属性",
    "总三围",
  }
})
attr.create("法强", {
  readonly = true,
  on_get = function(self)
    return self:get("单位法强") + self:get("额外法强") + self:get("法强计算")
  end,
})
attr.create("额外力量", {
  on_get = function(self, v)
    return v + self:get("全属性")
  end,
  on_set = on_hp_set,
  usepencent = true,
  cascading_updates = { "力量" },
  alias = { "力量增量" },
})
attr.create("额外法强", {
  cascading_updates = { "法强" },
  on_get = function(self, v)
    return v + self:get("双攻力")
  end,
  alias = {"法术强度"}
})
attr.create("额外法抗", {
  cascading_updates = { "法抗" },
  alias = {"法术抗性"}
})
attr.create("单位力量", {
  on_get = function(self, v)
    return v + self:get_level() * self:get("力量成长")
  end,
  on_set = on_hp_set,
  usepencent = true,
  cascading_updates = { "力量" }
})
attr.create("单位敏捷", {
  on_get = function(self, v)
    return v + self:get_level() * self:get("敏捷成长")
  end,
  usepencent = true,
  cascading_updates = { "力量" }
})
attr.create("单位智力", {
  on_get = function(self, v)
    return v + self:get_level() * self:get("智力成长")
  end,
  usepencent = true,
  cascading_updates = { "力量" }
})
attr.create("智力提升法强", {
  init = function ()
    return 4
  end,
})
attr.create("单位法强", {
  on_get = function(self, v)
    return v + self:get_level() * self:get("法强成长") + self:get("智力") * self:get("智力提升法强")
  end,
  usepencent = true,
  cascading_updates = { "法强" }
})
attr.create("单位法抗", {
  on_get = function(self, v)
    return v + self:get_level() * self:get("法抗成长")
  end,
  usepencent = true,
  cascading_updates = { "法抗" }
})
attr.create("白字力量", {
  usepencent = true,
  cascading_updates = { "力量" }
})
attr.create("局外力量", {
  cascading_updates = { "力量" }
})
attr.create("局外力量每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = { "力量" }
})
attr.create("力量%", {
  on_get = function(self, v)
    return v + self:get("全属性增幅")
  end,
  cascading_updates = { "力量" },
  alias = { "力量百分比" }
})
attr.create("法强百分比", {
  on_get = function(self, v)
    return v
  end,
  cascading_updates = { "法术强度" },
  alias = "法师强度百分比",
})
attr.create("局外力量加成", {
  cascading_updates = { "力量" }
})
attr.create("力量提升", {
  cascading_updates = { "力量" }
})
attr.create("力量降低", {
  mode = "Mul",
  cascading_updates = { "力量" },
  opposite = true
})
attr.create("法强降低", {
  mode = "Mul",
  cascading_updates = { "法强" },
  opposite = true
})
attr.create("法抗降低", {
  mode = "Mul",
  cascading_updates = { "法抗" },
  opposite = true
})
attr.create("魔法降低", {
  mode = "Mul",
  cascading_updates = { "魔法上限" },
  opposite = true
})
attr.create("生命降低", {
  mode = "Mul",
  cascading_updates = { "生命上限" },
  opposite = true
})
attr.create("局内式外力量", {
  usepencent = true,
  cascading_updates = { "力量" },
  alias = {
    "绿字力量",
  }
})
attr.create("局外式外力量", {
  cascading_updates = { "力量" },
  alias = {
    "绿字力量"
  }
})
attr.create("敏捷", {
  readonly = true,
  on_get = function(self)
    return self:get("单位敏捷") + self:get("额外敏捷") + self:get("敏捷计算")
  end,
  cascading_updates = {
    "总属性",
    "总三围"
  }
})
attr.create("额外敏捷", {
  usepencent = true,
  cascading_updates = { "敏捷" },
  alias = { "敏捷增量" },
  on_get = function(self, v)
    return v + self:get("全属性")
  end,
})
attr.create("白字敏捷", {
  usepencent = true,
  cascading_updates = { "敏捷" }
})
attr.create("局外敏捷", {
  cascading_updates = { "敏捷" }
})
attr.create("局外敏捷每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = { "敏捷" }
})
attr.create("敏捷%", {
  on_get = function(self, v)
    return v + self:get("全属性增幅")
  end,
  cascading_updates = { "敏捷" },
  alias = { "敏捷百分比" }
})
attr.create("局外敏捷加成", {
  cascading_updates = { "敏捷" }
})
attr.create("敏捷提升", {
  cascading_updates = { "敏捷" }
})
attr.create("敏捷降低", {
  mode = "Mul",
  cascading_updates = { "敏捷" },
  opposite = true
})
attr.create("局内式外敏捷", {
  usepencent = true,
  cascading_updates = { "敏捷" },
  alias = {
    "绿字敏捷"
  }
})
attr.create("局外式外敏捷", {
  cascading_updates = { "敏捷" },
  alias = {
    "绿字敏捷"
  }
})
attr.create("智力", {
  readonly = true,
  on_get = function(self)
    return self:get("单位智力") + self:get("额外智力") + self:get("智力计算")
  end,
  cascading_updates = {
    "总属性",
    "总三围"
  }
})
attr.create("额外智力", {
  usepencent = true,
  cascading_updates = { "智力" },
  alias = { "智力增量" },
  on_get = function(self, v)
    return v + self:get("全属性")
  end,
})
attr.create("白字智力", {
  usepencent = true,
  cascading_updates = { "智力" }
})
attr.create("局外智力", {
  cascading_updates = { "智力" }
})
attr.create("局外智力每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = { "智力" }
})
attr.create("智力%", {
  on_get = function(self, v)
    return v + self:get("全属性增幅")
  end,
  cascading_updates = { "智力" },
  alias = { "智力百分比" }

})
attr.create("全属性增幅", {
  cascading_updates = { "力量", "敏捷", "智力" },
  alias = { "全属性百分比" }
})
attr.create("结算金币", {
  on_get = function(self, v)
    local now = 0
    for i = 1, 6, 1 do
      local wp, pos = self:find_item(i)
      if wp then
        if wp:get("唯一结算金币") or 0 > now then
          now = wp:get("唯一结算金币")
        end
      end
    end
    return v + now
  end,
  alias = { "金币结算" }
})
attr.create("固定伤害", {
  init = function()
    return 0
  end,
})
attr.create("金币收益", {
  init = function()
    return 100
  end,
  usepencent = true,
})
attr.create("魂石收益", {
  init = function()
    return 100
  end,
  usepencent = true,
})
attr.create("结算魂石", {
  on_get = function(self, v)
    local now = 0
    for i = 1, 6, 1 do
      local wp, pos = self:find_item(i)
      if wp then
        if wp:get("唯一结算魂石") or 0 > now then
          now = wp:get("唯一结算魂石")
        end
      end
    end
    return v + now
  end,
})
attr.create("局外智力加成", {
  cascading_updates = { "智力" }
})
attr.create("智力提升", {
  cascading_updates = { "智力" }
})
attr.create("智力降低", {
  mode = "Mul",
  cascading_updates = { "智力" },
  opposite = true,
  alias = { "降智" }
})
attr.create("局内式外智力", {
  usepencent = true,
  cascading_updates = { "智力" },
  alias = {
    "绿字智力"
  }
})
attr.create("局外式外智力", {
  cascading_updates = { "智力" },
  alias = {
    "绿字智力"
  }
})
attr.create("全属性增量", {
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
  },
  alias = { "局内全属性","全属性" },
})
attr.create("白字全属性", {
  usepencent = true,
  alias = { "单位全属性" },
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
  },
})
attr.create("局外全属性每秒和杀敌", {
  mode = "Simple",
  no_cache = true,
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
    "体质",
    "总护甲"
  }
})
attr.create("局外全属性", {
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
    "体质",
    "总护甲"
  },
  on_set = on_hp_set
})
attr.create("破盾特攻", {

})

attr.create("局内全属性加成", {
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
    "体质",
    "总护甲"
  },
  alias = { "三维增幅", "属性增幅" },
  on_set = on_hp_set
})
attr.create("局外全属性加成", {
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
    "体质",
    "总护甲"
  },
  on_set = on_hp_set
})
attr.create("三围降低", {
  on_add = function(self, v1)
    self:add("力量降低", v1)
    self:add("敏捷降低", v1)
    self:add("智力降低", v1)
    return { 0, 0 }
  end,
  cascading_updates = {
    "力量",
    "敏捷",
    "智力"
  },
  on_set = on_hp_set
})
attr.create("全属性降低", {
  on_add = function(self, v1)
    self:add("力量降低", v1)
    self:add("敏捷降低", v1)
    self:add("智力降低", v1)
    self:add("体质降低", v1)
    self:add("护甲降低", v1)
    return { 0, 0 }
  end,
  cascading_updates = {
    "力量",
    "敏捷",
    "智力",
    "体质",
    "总护甲"
  },
  on_set = on_hp_set
})
attr.create("魔抗", {
  readonly = true,
  on_get = function(self)
    return self:get("局内魔抗") + self:get("局外魔抗")
  end
})
attr.create("局内魔抗", {
  cascading_updates = { "魔抗" }
})
attr.create("局外魔抗", {
  cascading_updates = { "魔抗" }
})
attr.create("魔抗降低", {
  mode = "Mul",
  cascading_updates = { "魔抗" }
})
attr.create("无视护甲", {
  readonly = true,
  on_get = function(self)
    return self:get("局内无视护甲") + self:get("局外无视护甲")
  end
})
attr.create("局内无视护甲", {
  cascading_updates = {
    "无视护甲"
  }
})
attr.create("局外无视护甲", {
  cascading_updates = {
    "无视护甲"
  }
})
attr.create("敏捷提升攻击", {
  init = function ()
    return 4
  end,
})
attr.create("单位攻击", {
  cascading_updates = { "攻击" },
  on_get = function(self, v)
    if self.zone_data then
      return v
    end
    return  self:get_level() * self:get("攻击成长") + v + self:get("敏捷") * self:get("敏捷提升攻击")
  end,
  alias = { "白字攻击" },
})
attr.create("攻击百分比", {
  cascading_updates = { "攻击" },
  on_get = function (self,v)
    return v+self:get("关卡攻击加成")+self:get("难度攻击加成")
  end,
  alias = {
    "攻击力加成","攻击力%","攻击力百分比",
  }
})
attr.create("药水增益", {
  alias = { "药剂效果" }
})
attr.create("攻击", {
  readonly = true,
  on_get = function(self)
    return self:get("单位攻击") + self:get("额外攻击") + self:get("攻击计算")
    -- if self:is_hero() then
    -- else
    -- return (self:get("单位攻击") * (1 + self:get("局内攻击加成") / 100) * (1 + self:get("局外攻击加成") / 100) * (1 + self:get("攻击提升") / 100) + self:get("局内式外攻击") + self:get("局外式外攻击")) * self:get("攻击降低") / 100
    -- end
  end,
})
attr.create("攻击计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外攻击") + self:get("单位攻击")) * (((self:get("攻击力%") + self:get("双攻百分比")) - (100 - self:get("攻击降低"))) / 100)
  end

})
attr.create("护甲计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外护甲") + self:get("单位护甲")) * ((self:get("护甲%") - (100 - self:get("护甲降低"))) / 100)
  end
})
attr.create("力量计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外力量") + self:get("单位力量")) * ((self:get("力量%") - (100 - self:get("力量降低"))) / 100)
  end
})
attr.create("法强计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外法强") + self:get("单位法强")) * ((self:get("法强%") + self:get("双攻百分比") - (100 - self:get("法强降低"))) / 100)
  end
})
attr.create("法抗计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外法抗") + self:get("单位法抗")) * ((self:get("法抗%") - (100 - self:get("法抗降低"))) / 100)
  end
})
attr.create("敏捷计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外敏捷") + self:get("单位敏捷")) * ((self:get("敏捷%") - (100 - self:get("敏捷降低"))) / 100)
  end
})
attr.create("智力计算", {
  init = function(self)
    return 0
  end,
  on_get = function(self)
    return (self:get("额外智力") + self:get("单位智力")) * ((self:get("智力%") - (100 - self:get("智力降低"))) / 100)
  end
})
attr.create("普攻增幅", {
  init = function(self)
    return 0
  end,
  on_get = function(self, v)
    return v --+ self:get("力量")*0.01
  end,
  alias = {"攻击增幅"},
})
attr.create("局内攻击加成", {
  cascading_updates = { "攻击" },
  alias = {
    "局内攻击力加成"
  }
})
attr.create("局外攻击加成", {
  cascading_updates = { "攻击" },
  alias = {
    "局外攻击力加成"
  }
})
attr.create("攻击提升", {
  cascading_updates = { "攻击" },
  alias = {
    "攻击力提升"
  }
})
attr.create("攻击降低", {
  mode = "Mul",
  cascading_updates = { "攻击" },
  opposite = true
})
attr.create("额外攻击", {
  --show_name = '绿字攻击',
  cascading_updates = { "攻击" },
  on_get = function (self,v)
    return v + self:get("双攻力")
  end,
  alias = {
    "额外攻击力",
    "装备攻击",
    "装备攻击力",
    "绿字攻击",
    "攻击增量",
    "攻击力",
  }
})
attr.create("局内式外攻击", {
  usepencent = true,
  cascading_updates = { "攻击" },
  alias = {
    "绿字攻击"
  }
})
attr.create("局外式外攻击", {
  cascading_updates = { "攻击" },
  alias = {
    "绿字攻击"
  }
})
attr.create("总全属性", {
  readonly = true,
  on_get = function(self)
    return self:get("全属性增量")
  end,
  cascading_updates = { "力量", "敏捷", "智力" }
})
attr.create("总属性", {
  readonly = true,
  on_get = function(self)
    return self:get("力量") + self:get("敏捷") + self:get("智力") + self:get("体质") + self:get("总护甲")
  end,
  cascading_updates = { "破甲" }
})
attr.create("总三围", {
  readonly = true,
  on_get = function(self)
    return self:get("力量") + self:get("敏捷") + self:get("智力")
  end,
})
attr.create("单位破甲", {
  cascading_updates = { "破甲" }
})
attr.create("破甲", {
  readonly = true,
  on_get = function(self)
    if self:is_hero() then
      return self:get("总属性") / 5 + self:get("局内额外破甲") + self:get("局外额外破甲")
    else
      return self:get("单位破甲")
    end
  end
})
attr.create("局内额外破甲", {
  cascading_updates = { "破甲" }
})
attr.create("局外额外破甲", {
  cascading_updates = { "破甲" }
})
local s0x25 = jass.ConvertUnitState(37)
local s0x51 = jass.ConvertUnitState(81)
local s0x16 = jass.ConvertUnitState(22)
attr.create("攻击频率", {
  readonly = true,
  on_get = function(self)
    return 1 / self:get("攻击间隔") * (100 + self:get("攻速")) / (100 + self:get("攻击速度降低"))
  end,
  alias = { "攻频" }
})
local max_attack_speed = 5
attr.create("攻速", {
  readonly = true,
  on_get = function(self)
    return self:get("攻击速度%")--(((((1 - (self:get("攻速增量") / ((self:get("攻速增量") * 1.2) + 1000)))) / ((100 + self:get("攻击速度降低")) / 100))))
  end,
  max = (max_attack_speed - 1) * 100,
  cascading_updates = {
    "攻击频率"
  }
})
local set_atk_spd = function(self)
  local attack_speed = (100 + self:get("攻速")) / (100 + self:get("攻击速度降低"))
  if attack_speed >= max_attack_speed then
    attack_speed = max_attack_speed
  end
  japi.SetUnitState(self.handle, s0x51, attack_speed)
  self["属性"]["真实攻速"] = attack_speed
end
attr.create("局内攻击速度", {
  set = set_atk_spd,
  cascading_updates = {
    "攻速"
  },
  alias = { '额外攻击速度' },
  usepencent = true
})
attr.create("攻击速度%", {
  set = set_atk_spd,
  min = 0,
  cascading_updates = {
    "攻速"
  },
  alias = {"攻击速度",},
  usepencent = true
})
attr.create("攻击速度降低", {
  set = set_atk_spd,
  alias = {
    "攻击速度降低",
    "攻速降低"
  },
  cascading_updates = {
    "攻击频率"
  }
})
local min_attack_cool = 0.4
attr.create("攻击间隔", {
  init = function(self)
    return 1.5
  end,
  on_get = function(self, v)
    return v - self:get("局内攻击间隔") - self:get("局外攻击间隔")
  end,
  min = 0.5,
  set = function(self, attack_cool)
    local attack_cool = self:get("攻击间隔")
    self["属性"]["真实攻击间隔"] = math.max(attack_cool, min_attack_cool)
    japi.SetUnitState(self.handle, s0x25, math.max(attack_cool, min_attack_cool))
  end,
  cascading_updates = {
    "攻击频率"
  }
})
attr.create("局内攻击间隔", {
  set = function(self, attack_cool)
    local attack_cool = self:get("攻击间隔")
    self["属性"]["真实攻击间隔"] = math.max(attack_cool, min_attack_cool)
    japi.SetUnitState(self.handle, s0x25, math.max(attack_cool, min_attack_cool))
  end,
  cascading_updates = {
    "攻击间隔"
  }
})
attr.create("局外攻击间隔", {
  set = function(self)
    local attack_cool = self:get("攻击间隔")
    self["属性"]["真实攻击间隔"] = math.max(attack_cool, min_attack_cool)
    japi.SetUnitState(self.handle, s0x25, math.max(attack_cool, min_attack_cool))
  end,
  cascading_updates = {
    "攻击间隔"
  }
})
attr.create("回防范围", { mode = "Simple" })
attr.create("索敌范围", {
  mode = "Simple",
  set = function(self)
    local range = self:get("索敌范围")
    jass.SetUnitAcquireRange(self.handle, range)
  end
})
attr.create("攻击距离", {
  init = function(self)
    return 020
  end,
  on_get = function(self, v)
    return v + self:get("攻击距离增量") + self:get("局外攻击距离")
  end,
  set = function(self)
    local attack_range = self:get("攻击距离")
    japi.SetUnitState(self.handle, s0x16, attack_range)
    self["属性"]["真实攻击距离"] = attack_range
    if attack_range > self:get("索敌范围") then
      self:set("索敌范围", attack_range)
    end
  end,
  alias = { "攻击范围","射程" },
})
attr.create("攻击距离增量", {
  set = function(self)
    local attack_range = self:get("攻击距离")
    japi.SetUnitState(self.handle, s0x16, attack_range)
    self["属性"]["真实攻击距离"] = attack_range
    if attack_range > self:get("索敌范围") then
      self:set("索敌范围", attack_range)
    end
  end,
  cascading_updates = {
    "攻击距离"
  }
})
attr.create("局外攻击距离", {
  set = function(self)
    local attack_range = self:get("攻击距离")
    japi.SetUnitState(self.handle, s0x16, attack_range)
    self["属性"]["真实攻击距离"] = attack_range
    if attack_range > self:get("索敌范围") then
      self:set("索敌范围", attack_range)
    end
  end,
  cascading_updates = {
    "攻击距离"
  }
})
local move = require("game.core.move")
attr.create("移速", {
  init = function()
    return 360
  end,
  min = 0,
  max = 1000,
  set = function(self)
    local move_speed = self:get("移速")
    move_speed = math.max(0, move_speed)
    if not self:has_restriction("定身") then
      jass.SetUnitMoveSpeed(self.handle, move_speed)
    end
    move.update_speed(self, move_speed)
  end,
  on_get = function(self, v)
    local ms = v * (1 + self:get("移动速度%") / 100 + self:get("局外移速加成") / 100) * (1 - self:get("减速") / 100)
    -- if not self:get_data("移速突破") and ms>522  then
    --   ms=522
    -- end
    return ms
  end,
  alias = {
    "移动速度",
    "移速增量"
  }
})
attr.create("移速百分比", {
  cascading_updates = { "移速" },
  alias = {
    "局内移动速度加成",
    "额外移速加成",
    "移动速度%",
    '移动速度百分比',
  }
})
attr.create("局外移速加成", {
  set = function(self)
    local move_speed = self:get("移速")
    move_speed = math.max(0, move_speed)
    if not self:has_restriction("定身") then
      jass.SetUnitMoveSpeed(self.handle, move_speed)
    end
    move.update_speed(self, move_speed)
  end,
  cascading_updates = { "移速" },
  alias = {
    "局外移动速度加成"
  }
})
attr.create("移动速度降低", {
  set = function(self)
    local move_speed = self:get("移速")
    move_speed = math.max(0, move_speed)
    if not self:has_restriction("定身") then
      jass.SetUnitMoveSpeed(self.handle, move_speed)
    end
    move.update_speed(self, move_speed)
  end,
  mode = "Max",
  cascading_updates = { "移速" },
  alias = {
    "减速",
    "移速降低"
  }
})

attr.create("命中率", {
  readonly = true,
  on_get = function(self)
    return self:get("局内命中率") + self:get("局外命中率")
  end
})
attr.create("局内命中率", {
  cascading_updates = { "命中率" }
})
attr.create("局外命中率", {
  cascading_updates = { "命中率" }
})
attr.create("伤害闪避", {
  init = function()
    return 0
  end,
  usepencent = true,
})
attr.create("普攻闪避", {
  init = function()
    return 0
  end,
  usepencent = true,
})
attr.create("格挡率", {
  readonly = true,
  on_get = function(self)
    return self:get("局内格挡率") + self:get("局外格挡率")
  end
})
attr.create("局内格挡率", {
  cascading_updates = { "格挡率" }
})
attr.create("局外格挡率", {
  cascading_updates = { "格挡率" }
})
attr.create("破格率", {
  readonly = true,
  on_get = function(self)
    return self:get("局内破格率") + self:get("局外破格率")
  end
})
attr.create("局内破格率", {
  cascading_updates = { "破格率" }
})
attr.create("局外破格率", {
  cascading_updates = { "破格率" }
})

attr.create("暴击伤害%", {
  init = function(self)
  end,
  on_get = function(self, v)
    return v --+self:get("敏捷")*0.01
  end,
  alias = {"暴击伤害"}
})


attr.create("异常增幅", {
  init = function(self)
    return 0
  end
})
attr.create("溅射伤害", {
  init = function(self)
    return 0
  end
})
attr.create("技能冷却时间", {
  readonly = true,
  on_get = function(self)
    return (100 - self:get("冷却缩减")) / (100 + self:get("冷却时间增加"))
  end
})
attr.create("冷却时间增加", {
  cascading_updates = {
    "冷却缩减"
  },
  on_set = function(self)
    return self:fresh_cool()
  end
})
attr.create("物理抗性", {
  init = function(self)
    return 0
  end
})
attr.create("神识强度", {
  init = function(self)
    return 0
  end
})
attr.create("命法值", {
  init = function(self)
    return 0
  end
})
attr.create("飞剑感知范围", {
  init = function(self)
    return 0
  end
})
attr.create("飞剑移速", {
  init = function(self)
    return 0
  end
})
attr.create("飞剑伤害", {
  init = function(self)
    return 0
  end
})
attr.create("飞剑伤害间隔", {
  init = function(self)
    return 0
  end
})
attr.create("法抗", {
  readonly = true,
  init = function(self)
    return 0
  end,
  on_get = function (self)
    return self:get("单位法抗") + self:get("额外法抗") + self:get("法抗计算")
  end,
})
attr.create("法抗百分比", {
  init = function(self)
    return 0
  end,
  alias = {"法抗%","法术抗性%"},
})
attr.create("物理暴击%", {
  init = function(self)
    return 0
  end,
  alias = {"物理暴击"}
})
attr.create("法术暴击%", {
  init = function(self)
    return 0
  end,
  alias = {"法术暴击"}
})
attr.create("生命偷取%", {
  init = function(self)
    return 0
  end,
  alias = {"生命偷取"}
})
attr.create("法术吸血%", {
  init = function(self)
    return 0
  end,
  alias = {"法术吸血"}
})
attr.create("暴击几率", {
  init = function(self)
    return 0
  end
})
attr.create("伤害减免%", {
max = 70,
  init = function(self)
    return 0
  end,
  alias = {"伤害减免"}
})
attr.create("冷却缩减", {
  max = 70,
  init = function(self)
    return 0
  end
})
attr.create("闪避几率", {
max = 70,
  init = function(self)
    return 0
  end
})
attr.create("护甲穿透", {
  init = function(self)
    return 0
  end
})
attr.create("法术穿透", {
  init = function(self)
    return 0
  end
})
attr.create("物理溅射", {
  init = function(self)
    return 0
  end
})
attr.create("法术溅射", {
  init = function(self)
    return 0
  end
})
attr.create("物理增幅", {
  init = function(self)
    return 0
  end
})
attr.create("法术增幅", {
  init = function(self)
    return 0
  end
})
attr.create("护甲穿透百分比", {
max = 70,
  init = function(self)
    return 0
  end,
  alias = {"护甲穿透%"}
})
attr.create("法术穿透百分比", {
max = 70,
  init = function(self)
    return 0
  end,
  alias = {"法术穿透%"}
})
attr.create("生命回复百分比", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    return v + self:get("命法回复%")
  end,
  alias = {"生命回复%"}
})
attr.create("魔法回复百分比", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    return v + self:get("命法回复%")
  end,
  alias = {"魔法回复%"}
})
attr.create("命法回复百分比", {
  init = function(self)
    return 0
  end,
  alias = {"命法回复%"}
})
attr.create("普攻吸血", {
max = 70,
  init = function(self)
    return 0
  end
})
attr.create("负面抗性", {
max = 70,
  init = function(self)
    return 0
  end
})
attr.create("秘法重随次数", {
  init = function(self)
    return 2
  end
})

attr.create("伤害增加", {
  init = function(self)
    return 0
  end,
   alias = {'伤害增加%',"伤害增幅"},
})
attr.create("伤害易伤", {
  init = function(self)
    return 0
  end,
})
attr.create("双攻百分比", {
  init = function(self)
    return 0
  end,
})
attr.create("双攻力", {
  init = function(self)
    return 0
  end,
})
attr.create("能量恢复效率", {
})
attr.create("三维结算", {
  on_get = function(self, v)
    return v * (self:get("结算收益") / 100)
  end,
})
attr.create("结算增幅", {
  init = function(self)
    return 0
  end,
})

attr.create("治疗增幅", {
  init = function(self)
    return 0
  end,
})
attr.create("召唤攻击", {
  init = function(self)
    return 0
  end,
})
attr.create("召唤攻速", {
  init = function(self)
    return 0
  end,
})
attr.create("召唤生命", {
  init = function(self)
    return 0
  end,
})
attr.create("金币获取率", {
  init = function(self)
    return 0
  end,
  alias = {"额外金币","击杀金币率"}
})
attr.create("杀敌获取率", {
  init = function(self)
    return 0
  end,
  alias = {"额外杀敌","击杀杀敌率"}
})
attr.create("最终增幅", {
  init = function(self)
    return 0
  end,
})
attr.create("伤害倍率", {
  init = function(self)
    return 0
  end,
})
attr.create("法强%", {
  init = function(self)
    return 0
  end,
  alias = {"法术强度%"}
})
attr.create("固定加伤", {})
attr.create("护甲固穿", {
  init = function(self)
    return 0
  end,
})
attr.create("技能增幅", {
  init = function(self)
    return 0
  end,
  on_get = function(self, v)
    return v --+self:get("智力")*0.02
  end,
})
attr.create("分裂数量", {
  max = 8,
  init = function(self)
    return 0
  end,
})
attr.create("刷技能数量", {
  init = function(self)
    return 4
  end,
})
attr.create("灵气吸收速度", {
  init = function(self)
    return 0
  end,
})
attr.create("天赋上限", {
  init = function(self)
    return 20
  end,
})
attr.create("折射次数", {
  max = 4,
  init = function(self)
    return 0
  end,
})
attr.create("采集效率%", {
  init = function(self)
    return 0
  end,
  alias = {'采集效率'}
})
attr.create("力量成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("敏捷成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("智力成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("法强成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("法抗成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})

attr.create("攻击成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("暴击伤害减免", {
  init = function(self)
    return 0
  end,
})
attr.create("受到治疗效果", {
  init = function(self)
    return 0
  end,
})
attr.create("暴击伤害抗性", {
  init = function(self)
    return 0
  end,
})
attr.create("受到暴击伤害", {
  init = function(self)
    return 100
  end,
})
attr.create("环境灵气", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    -- v = self:get("灵气") + self:get_point_reiki()
    -- local lg = self:get_data("灵根")
    -- if not lg then
    --   return 0
    -- end
    -- v = v * (6 - #lg)
    -- v=v*(1+self:get("灵气吸收速度")/100)
    -- v=v * (1+self:get_golden_elixir_level())
    return 1 * 1000000
  end
})
attr.create("灵气", {
  init = function(self)
    return 0
  end,
})
attr.create("灵魂值", {
  min = 1,
  init = function(self)
    return 100
  end,
  on_get = function(self, v)
    return v * (1 + (self:get("灵魂值百分比")) / 100)
  end,
})
attr.create("灵魂防御", {
  init = function(self)
    return 0
  end,
})
attr.create("灵魂护盾", {
min = 0,
  init = function(self)
    return 0
  end,
})
attr.create("灵魂值百分比", {
  init = function(self)
    return 0
  end,
})
attr.create("灵魂异常抗性", {
  init = function(self)
    return 0
  end,
})
attr.create("灵魂伤害", {
  init = function(self)
    return 0
  end,
})
attr.create("自适应攻击成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    if self:get("攻击")>self:get("法强") then
      return self:get("攻击成长")
    else
      return self:get("法强成长")
    end
    return 0
  end
})
attr.create("自适应攻击", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get("攻击")>self:get("法强") then
      return self:get("攻击")
    else
      return self:get("法强")
    end
  end
})
attr.create("生命成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("魔法成长", {
  init = function(self)
    return 0
  end,
  on_get = function (self,v)
    if self:get_level() == 1 then
        return 0
    end
    return v
  end
})
attr.create("伤害抵挡", {
  init = function(self)
    return 0
  end,
})
attr.create("伤害增益", {
  init = function(self)
    return 0
  end,
 
})

attr.create("复活次数", {
  init = function(self)
    return 0
  end,
})
attr.create("装备上限", {
  init = function(self)
    return 4
  end,
})
attr.create("存储天赋点", {
  init = function(self)
    return 0
  end,
})
attr.create("买技消耗降低", {
  init = function(self)
    return 0
  end,
  max = 100,
  min = 0,
})
attr.create("存档重随次数", {
  init = function(self)
    return 2
  end,
})
attr.create("存档天赋点", {
  init = function(self)
    return 0
  end,
})
attr.create("存档洗练石", {
  init = function(self)
    return 0
  end,
})
attr.create("天赋重随次数", {
  init = function(self)
    return 2
  end,
})
attr.create("进房金币", {
  init = function(self)
    return 0
  end,
})
attr.create("进房杀敌", {
  init = function(self)
    return 0
  end,
})
attr.create("初始金币", {
  init = function(self)
    return 200
  end,
})
attr.create("初始杀敌", {
  init = function(self)
    return 0
  end,
})
attr.create("伤害降低", {
  init = function(self)
    return 0
  end,
})
attr.create("抗性降低", {
  init = function(self)
    return 0
  end,
})

attr.create("结算收益", {
  init = function(self)
    return 100
  end,
  usepencent = true,
})
attr.create("普攻附伤", {
  init = function(self)
    return 0
  end,
})
attr.create("亡灵特攻", {
  init = function(self)
    return 0
  end,
})

attr.create("经验值", {
  init = function(self)
    return 0
  end,
})
local ele_list = { "火焰", "物理", "法术", "冰霜", "闪电", "神圣", "邪恶" }
for key, value in pairs(ele_list) do
  attr.create(value .. "属性暴击", {
    init = function(self)
      return 0
    end,
    usepencent = true,
    alias = { value .. "属性伤害暴击" }
  })
  attr.create(value .. "属性暴击效果", {
    init = function(self)
      return 0
    end,
    usepencent = true,
    alias = { value .. "属性伤害暴击效果" }
  })
  attr.create(value .. "属性破盾效率", {
    init = function(self)
      return 0
    end,
    usepencent = true,
  })
  attr.create(value .. "属性穿透", {
    init = function(self)
      return 0
    end,
    usepencent = true,
  })
  if value ~= "物理" and value ~= "法术" then
    attr.create(value .. "抗性值", {
      min = 0,
      init = function(self)
        return 0
      end
    })
    attr.create(value .. "抗性", {
      init = function(self)
        return 0
      end,
      on_get = function(self, v)
        return self:get(value .. "抗性值") / (self:get(value .. "抗性值") + 100)
      end
    })
  end

  attr.create(value .. "属性韧性", {
    init = function(self)
      return 0
    end,
    alias = { value .. "属性伤害韧性" },
    usepencent = true,
  })
  attr.create(value .. "强化", {
    init = function(self)
      return 0
    end,
    usepencent = true,
  })
end



attr.create("伤害暴击", {
  usepencent = true,
  init = function(self)
    return 0
  end,
})


attr.create("伤害暴击效果", {
  usepencent = true,
  init = function(self)
    return 0
  end,
})


attr.create("纯粹增幅", {
  init = function(self)
    return 0
  end,
})

attr.create("最高攻击", {
  readonly = true,

  on_get = function(self)
    return math.max(self:get("攻击"), self:get("法强"))
  end
})

local e_list = { "金", "木", "水", "火", "土" }
for key, value in pairs(e_list) do
  attr.create(value .. "属性增伤", {
    init = function(self)
      return 0
    end,
  })
  attr.create(value .. "属性抗性", {
    init = function(self)
      return 0
    end,
  })
end


attr.create("韧性", {
  usepencent = true,
  init = function(self)
    return 0
  end,
})



attr.create("效果抵抗", {})
attr.create("控制抗性", {})
attr.create("击破特攻", {
  init = function(self)
    return 0
  end,
})
attr.create("额外移速", {})
attr.create("幸运指数", {
  init = function(self)
    return 0
  end,
  alias = {
    "幸运",
  }
})
attr.create("经验增长", {
  player_attr = true,
  init = function(self)
    return 0
  end,
  alias = { '经验获取率' },
})
attr.create("装备掉率", {
  player_attr = true,
  init = function(self)
    return 0
  end,
})
attr.create("击杀经验率", {
  player_attr = true,
  init = function(self)
    return 0
  end,
})
attr.create("强化成功率", {
  player_attr = true,
  init = function(self)
    return 0
  end,
})
attr.create("G药基础回复量", {
  player_attr = true,
  init = function(self)
    return 0
  end,
})

attr.create("副本奖励时长", {
  player_attr = true,
  init = function(self)
    return 0
  end,
})

attr.create("售出金币率", {
  player_attr = true,
  init = function(self)
    return 50
  end,
})
attr.create("拆解杀敌率", {
  player_attr = true,
  init = function(self)
    return 100
  end,
})
attr.create("副本杀敌耗损率", {
  player_attr = true,
  init = function(self)
    return 100
  end,
})
attr.create("拆解暴击率", {
  player_attr = true,
  alias = { "打磨暴击率" },
  init = function(self)
    return 10
  end,
})
attr.create("打磨最大值", {
  player_attr = true,
  init = function(self)
    return 3
  end,
})
attr.create("打磨最小值", {
  player_attr = true,
  init = function(self)
    return 1
  end,
})
attr.create("强化金币耗损率", {
  player_attr = true,
  init = function(self)
    return 100
  end,
})
attr.create("经济收益系数", {})
attr.create("额外升级属性点", {})
attr.create("装备属性增幅", {})
attr.create("斩杀濒死", {
  init = function(self)
    return 0
  end,
})
attr.create("对小怪斩杀濒死", {
  init = function(self)
    return 0
  end,
})
attr.create("绝对免伤", {
  init = function(self)
    return 100
  end,
})
attr.create("最终增伤", {
  init = function(self)
    return 0
  end,
})
attr.create("被动概率", {
  init = function(self)
    return 0
  end,
})
attr.create("最终免伤", {
  init = function(self)
    return 0
  end,
})

attr.create("普攻伤害加成", {
  readonly = true,
  on_get = function(self)
    return self:get("局内普攻伤害加成") + self:get("局外普攻伤害加成")
  end
})
attr.create("局内普攻伤害加成", {
  cascading_updates = {
    "普攻伤害加成"
  }
})
attr.create("局外普攻伤害加成", {
  cascading_updates = {
    "普攻伤害加成"
  }
})
attr.create("技能伤害加成", {
  readonly = true,
  on_get = function(self)
    return self:get("局内技能伤害加成") + self:get("局外技能伤害加成")
  end
})
attr.create("局内技能伤害加成", {
  cascading_updates = {
    "技能伤害加成"
  }
})
attr.create("局外技能伤害加成", {
  cascading_updates = {
    "技能伤害加成"
  }
})
attr.create("局内伤害减免", {
  cascading_updates = {
    "伤害减免"
  }
})
attr.create("局外伤害减免", {
  cascading_updates = {
    "伤害减免"
  }
})
attr.create("普攻伤害减免", {
  readonly = true,
  on_get = function(self)
    return self:get("局内普攻伤害减免") + self:get("局外普攻伤害减免")
  end
})
attr.create("局内普攻伤害减免", {
  cascading_updates = {
    "普攻伤害减免"
  }
})
attr.create("局外普攻伤害减免", {
  cascading_updates = {
    "普攻伤害减免"
  }
})
attr.create("技能伤害减免", {
  readonly = true,
  on_get = function(self)
    return self:get("局内技能伤害减免") + self:get("局外技能伤害减免")
  end
})
attr.create("局内技能伤害减免", {
  cascading_updates = {
    "技能伤害减免"
  }
})
attr.create("局外技能伤害减免", {
  cascading_updates = {
    "技能伤害减免"
  }
})
attr.create("BOSS伤害加成", {
  readonly = true,
  on_get = function(self)
    return self:get("局内BOSS伤害加成") + self:get("局外BOSS伤害加成")
  end
})
attr.create("局内BOSS伤害加成", {
  cascading_updates = {
    "BOSS伤害加成"
  }
})
attr.create("局外BOSS伤害加成", {
  cascading_updates = {
    "BOSS伤害加成"
  }
})
attr.create("受到BOSS伤害减免", {
  readonly = true,
  on_get = function(self)
    return self:get("局内受到BOSS伤害减免") + self:get("局外受到BOSS伤害减免")
  end
})
attr.create("局内受到BOSS伤害减免", {
  cascading_updates = {
    "受到BOSS伤害减免"
  }
})
attr.create("局外受到BOSS伤害减免", {
  cascading_updates = {
    "受到BOSS伤害减免"
  }
})
attr.create("受到技能伤害减少", {
  readonly = true,
  on_get = function(self)
    return self:get("局内受到技能伤害减少") + self:get("局外受到技能伤害减少")
  end
})
attr.create("局内受到技能伤害减少", {
  cascading_updates = {
    "受到技能伤害减少"
  }
})
attr.create("局外受到技能伤害减少", {
  cascading_updates = {
    "受到技能伤害减少"
  }
})
attr.create("普攻伤害增加")
attr.create("技能伤害增加")
attr.create("法术伤害增加")
attr.create("受到伤害增加")
attr.create("普攻伤害减少", { mode = "Mul", opposite = true })
attr.create("技能伤害减少", { mode = "Mul", opposite = true })
attr.create("法术伤害减少", { mode = "Mul", opposite = true })
attr.create("耐力上限", {
  init = function(self)
    return self:is_hero() and 60 or 0
  end
})
attr.create("耐力消耗降低", { mode = "Simple", max = 60 })
attr.create("耐力", {
  mode = "Simple",
  min = 0,
  set = function(self)
    local mana = self:get("耐力")
    local max = self:get("耐力上限")
    if mana > max then
      mana = max
    end
    self["属性"]["耐力"] = mana
  end
})
--attr.create("魔法", {mode = "Simple"})
--attr.create("魔法上限")
attr.create("金币", { mode = "Simple" })
attr.create("杀敌", { mode = "Simple" })
attr.create("属性点", {
  mode = "Simple",
  init = function(self)
    return 0
  end,
})
attr.create("符能", { mode = "Simple" })
attr.create("击杀经验", { mode = "Simple" })
attr.create("对主城伤害", { mode = "Simple" })
attr.create("生命比例", {
  on_get = function(self)
    return self:get("生命") / self:get("生命上限") * 100
  end,
  readonly = true
})
attr.create("魔法比例", {
  on_get = function(self)
    return self:get("魔法") / self:get("魔法上限") * 100
  end,
  readonly = true
})
attr.create("命中几率", {
  init = function(self)
    return 100
  end,
  alias = {"命中率"}
})
attr.create("装备属性加成", {
  player_attr = true,
  on_set = function(self)
    return function()
      local hero = self:get_hero()
      if not hero then
        return
      end
      for skl in hero:each_skill("物品") do
        if skl:is_enable() then
          skl:enable_attribute()
        end
      end
    end
  end
})
