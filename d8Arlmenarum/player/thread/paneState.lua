-- 

function init()
    sb.logInfo("Thread arlm_ui has been initialized")
    message.setHandler("currentState", function(_, isLocal)
        if isLocal then
            return "init"
        end
    end)
end

function update(dt)

end