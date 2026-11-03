function sourcePaths(withMetadata) -- anonymously contributed xSB support patch
    if xsb then
        if withMetadata then
            local assetSources = assets.sources()
            local returnValue = jobject{}
            for _, source in ipairs(assetSources) do
                returnValue[source] = assets.sourceMetadata(source)
            end
            return returnValue
        else
            return assets.sources()
        end
    else -- It's oSB or oSBM.
        return assets.sourcePaths(withMetadata)
    end
end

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
  local meme = rng:randUInt(4000) == 0 and "xOpenBarstound"
  local titleName = meme or terry or ((barst or (xsb and "xStarb" or "OpenStarb")) .. "ound")
  
  data.OSB_Version_Title = titleName
end

function versionFetch(data)
  local saucePaths = sourcePaths(true)
  for sourcePath, metaData in pairs(saucePaths) do
    if (metaData or {}).name then
      if data[metaData.name.."_version"] then
        data[metaData.name.."_version"] = tostring(metaData.version)
      end
      if metaData.name == "xSBassets" then
        if data["opensb_base".."_version"] then
          data["opensb_base".."_version"] = tostring(metaData.version)
        end
      end
    end
  end
end