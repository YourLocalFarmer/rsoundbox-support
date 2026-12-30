local addonName = "RSB: Example Voice"
resource.AddWorkshop(0000000000)
hook.Add("Initialize", "rsbContntCheckBase", function()
    if RSoundBox then return end
    for _, addon in ipairs(engine.GetAddons()) do
        if addon.wsid == workshopId then
            addonName = addon.title
            break
        end
    end
    ErrorNoHalt(addonName .. " needs RSoundBox mounted\n")
end)