-- exist just for compact with quickBar buttons...
require "/scripts/util.lua"

function init()
    require(config.getParameter("script"))
    pane.dismiss()
end