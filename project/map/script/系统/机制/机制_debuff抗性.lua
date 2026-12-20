game.instance:event_path("script\\系统\\机制\\机制_debuff抗性.lua:58")("单位-即将获得状态")(function(trg, u, buff)
    if not buff.debuff then
      return
    end
    local source = buff.source
    buff.time = buff.time * (1 - source:get("负面抗性"))
end)