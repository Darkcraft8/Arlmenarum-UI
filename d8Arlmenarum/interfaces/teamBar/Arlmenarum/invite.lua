local _init = init
local _update = update
local _uninit = uninit

function init()
    --[[for funcTable, funcData in pairs(_ENV or {}) do
        if type(funcData) == "table" then
            for funcName, _ in pairs(funcData) do 
                sb.logInfo("%s.%s", funcTable, funcName)
            end
        else
            sb.logInfo("%s", funcTable)
        end
    end]]
end

function displayed()

end

function update(dt)

end

function dismissed()

end

function uninit() 

end
