function patch(data)
  randCreditsInjector(data)
  if xsb then -- xsb env cause the save and quit btn to not work
    data.escapeBtn.exit = nil
  end
  return data
end

function randCreditsInjector(data)
  local maxRandCredits = data.maxRandCredits or 5
  local added = 0
  for n, d in pairs(data.randCredits or {}) do 
    local roll = math.random()
    local chance = (d.chance / (math.max(#(data.randCredits or {}), 1) + 0) )
    --sb.logInfo("roll %s, chance %s:%s, added %s", roll, d.chance, chance, added)
    if roll <= chance then
      if type(d.text) ~= "table" then
        data.gameCredit["randCredits_"..n] = "^green;^set;"..d.text.."^white;^set;"
      else
        for i, t in pairs(d.text or {}) do 
          data.gameCredit["randCredits_"..i.."_"..n] = "^green;^set;"..t.."^white;^set;"
        end
      end
      added = added + 1
    end

    if added >= maxRandCredits then return end
  end
end