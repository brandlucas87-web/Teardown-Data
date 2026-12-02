#include "ui_defs.lua"
#include "ui/helpers/platform.lua"

function Ui.resolveMVVM(name, namespace, vmArgs)
    local viewName
    local vmName 
    -- consider name as namespace if it's a table
    if type(name) == "table" then
        viewName = "View"
        vmName = "ViewModel"
        namespace = name
    else
        viewName = name .. "View"
        vmName = name .. "ViewModel"
    end

    local view = platformResolve(viewName, namespace)
    local vm, baseVm = platformResolve(vmName, namespace)

    local viewObj = Ui.createPlatformObject(view)
    local vmObj = Ui.createPlatformObject(vm)
    local baseVmObj = Ui.createPlatformObject(baseVm)

    if vmObj then
        -- merge vms adding non existent fields from base
        if baseVmObj then
            for k,v in pairs(baseVmObj) do
                if not vmObj[k] then
                    vmObj[k] = v
                end
            end
            
            vmObj._base = baseVmObj
        end

        viewObj:setViewModel(vmObj)
    end

    if vmArgs ~= nil then
        if vmObj then
            for k,v in pairs(vmArgs) do
                vmObj[k] = v
            end
        else
            viewObj:apply(vmArgs)
        end
    end

    return viewObj
end

function Ui.createPlatformObject(src)
    local vmObj = nil
    if type(src) == "function" then
        vmObj = src{}
    elseif type(src) == "table" then
        vmObj = src
    end

    return vmObj
end
