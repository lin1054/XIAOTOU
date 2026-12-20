
util = {}

function printf(format, ...)
  print(string.format(format, ...))
end
require 'util.class'
util.handle_manager = require("util.handle_manager")
util.mapPath = require("util.mapPath")
util.SafeVar = require("util.SafeVar")
util.sortPairs = require("util.sortpairs")
util.model_info = require("util.model_info")
util.tween = require("util.tween")
util.hex = require("util.hex")
util.json = require("util.JSON")
util.rsa2 = require("util.rsa2")