function patch(data)
  osb(data)
  versionFetch(data)
  return data
end

function osb(data) -- based on the title patch, because funny and to try to make it sync
  -- Easter Egg
  local rng = sb.makeRandomSource(os.time())
  local barst = rng:randUInt(3000) == 0 and "Barst"
  local terry = barst and rng:randUInt(5) == 0 and "Starraria"
  local titleName = terry or ((barst or "OpenStarb") .. "ound")
  
  data.OSB_Version_Title = titleName
end

function versionFetch(data)
  local sourcePaths = assets.sourcePaths(true)
  for sourcePath, metaData in pairs(sourcePaths) do
    if (metaData or {}).name then
      if data[metaData.name.."_version"] then
        data[metaData.name.."_version"] = tostring(metaData.version)
      end
    end
  end
end