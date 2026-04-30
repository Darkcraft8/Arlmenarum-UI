function patch(data)
  jokeInjector(data)
  return data
end


function jokeInjector(data)
  local maxJoke = data.maxJoke or 5
  local added = 0
  for n, d in pairs(data.jokes or {}) do 
    local roll = math.random()
    local chance = (d.chance / (math.max(#(data.jokes or {}), 1) + 0) )
    --sb.logInfo("roll %s, chance %s:%s, added %s", roll, d.chance, chance, added)
    if roll <= chance then
      if type(d.text) ~= "table" then
        data.gameCredit["joke_"..n] = "^green;^set;"..d.text.."^white;^set;"
      else
        for i, t in pairs(d.text or {}) do 
          data.gameCredit["joke_"..i.."_"..n] = "^green;^set;"..t.."^white;^set;"
        end
      end
      added = added + 1
    end

    if added >= maxJoke then return end
  end
end