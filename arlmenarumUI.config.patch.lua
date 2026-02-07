function patch(data)
  jokeInjector(data)
  return data
end


function jokeInjector(data)
  local maxJoke = 5
  for i = 1, maxJoke do
    for n, d in pairs(data.jokes or {}) do 
      if not data.gameCredit["joke_"..n] then
        local roll = math.random(0, 100)
        if roll <= (d.chance / math.max(#(data.jokes or {}), 1)) then
          if type(d.text) ~= "table" then
            data.gameCredit["joke_"..n] = "^green;^set;"..d.text.."^white;^set;"
          else
            for i, t in pairs(d.text or {}) do 
              data.gameCredit["joke_"..i.."_"..n] = "^green;^set;"..t.."^white;^set;"
            end
          end
          break
        end
      end
    end
  end
end