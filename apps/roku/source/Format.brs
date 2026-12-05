' Display formatting helpers. All functions tolerate invalid/nil input.

Function ToNumber(value as Dynamic) as Double
    if value = invalid then return 0
    kind = Type(value)
    if kind = "Integer" or kind = "LongInteger" or kind = "Float" or kind = "Double" then
        return value
    end if
    if kind = "Boolean" then
        if value then return 1
        return 0
    end if
    if kind = "String" then
        trimmed = value.Trim()
        if trimmed = "" then return 0
        return trimmed.ToFloat()
    end if
    return 0
End Function

Function Pad2(value as Integer) as String
    if value < 10 then return "0" + value.ToStr()
    return value.ToStr()
End Function

' "1:05:09" for an hour or more, otherwise "5:09".
Function FormatDuration(seconds as Dynamic) as String
    total = Int(ToNumber(seconds))
    if total < 0 then total = 0
    hours = Int(total / 3600)
    minutes = Int((total Mod 3600) / 60)
    secs = total Mod 60
    if hours > 0 then
        return hours.ToStr() + ":" + Pad2(minutes) + ":" + Pad2(secs)
    end if
    return minutes.ToStr() + ":" + Pad2(secs)
End Function

' "12h 34m" for an hour or more, otherwise "34m 12s" (or "12s").
Function FormatDurationShort(seconds as Dynamic) as String
    total = Int(ToNumber(seconds))
    if total < 0 then total = 0
    hours = Int(total / 3600)
    minutes = Int((total Mod 3600) / 60)
    secs = total Mod 60
    if hours > 0 then
        return hours.ToStr() + "h " + minutes.ToStr() + "m"
    end if
    if minutes > 0 then
        return minutes.ToStr() + "m " + secs.ToStr() + "s"
    end if
    return secs.ToStr() + "s"
End Function

Function SafeStr(value as Dynamic, fallback as String) as String
    if value = invalid then return fallback
    kind = Type(value)
    if kind = "String" then return value
    if kind = "Integer" or kind = "LongInteger" or kind = "Float" or kind = "Double" or kind = "Boolean" then
        return value.ToStr()
    end if
    return fallback
End Function

' Safe associative-array lookup with a fallback for missing/invalid values.
Function GetProp(obj as Object, key as String, fallback as Dynamic) as Dynamic
    if obj = invalid or key = invalid then return fallback
    if Type(obj) = "roAssociativeArray" then
        if obj.DoesExist(key) then
            value = obj[key]
            if value <> invalid then return value
        end if
    end if
    return fallback
End Function

Function TruncateText(text as String, maxChars as Integer) as String
    if text = invalid then return ""
    if maxChars <= 0 then return ""
    if text.Len() <= maxChars then return text
    if maxChars <= 3 then return text.Left(maxChars)
    return text.Left(maxChars - 3) + "..."
End Function
