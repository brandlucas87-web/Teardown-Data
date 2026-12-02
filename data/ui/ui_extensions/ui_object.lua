#include "ui_defs.lua"
#include "ui_bind.lua"
#include "ui_event_monitor.lua"

local Events =
{
    onCreate = "onCreate",
    onLanguageChanged = "onLanguageChanged",
    onPressed = "onPressed",
    onReleased = "onReleased",
    onHovered = "onHovered",
    onMouseEnter = "onMouseEnter",
    onMouseLeave = "onMouseLeave",
    onPreDraw = "onPreDraw",
    onPostDraw = "onPostDraw",
    onAppear = "onAppear",
    onInputChanged = "onInputChanged"
}

local e = Events

Ui.weakRef = function(data)
    local weak = setmetatable({content=data}, {__mode="v"})
    return function() return weak.content end
end


Ui._ObjectHelpers = 
{
	addInnerChild = function(o, v, key)
		local helpers = Ui._ObjectHelpers
	
		o.children = o.children or {}
		table.insert(o.children, v)
		v.parent = o
		v._childIdx = #o.children
	
		local keyType = type(key)
		local nameToAdd = keyType == 'string' and key or v.id
		if nameToAdd and type(nameToAdd) == "string" and nameToAdd ~= "" then
			o[nameToAdd] = v
		end
		helpers.setRootRecursive(v, o)
		return v
	end,

	wrapDraw = function(obj)
        local helpers = Ui._ObjectHelpers

	    obj.originalDraw = obj.draw

	    obj.draw = function(self)
            local frame = UiGetFrameNo()
            if frame ~= self._frame + 1 then
                helpers.call(self, e.onAppear)
            end
            self._frame = frame

            self:resolveBinds()

            local curDevice = LastInputDevice()
    		if curDevice ~= self.lastInputDevice then
    			self.lastInputDevice = curDevice
                helpers.call(self, e.onInputChanged, curDevice)
    		end

			local curLanguage = UiGetLanguage()
			if curLanguage ~= self.lastLanguage then
				self.lastLanguage = curLanguage
				helpers.call(self, e.onLanguageChanged, curLanguage)
			end

	    	if not self.visible then
	    		return
	    	end

	    	if self.resizeToParent and self.parent then
	    		local hPad = (self.parent.padding and self.parent.padding.left + self.parent.padding.right or 0)
	    		local vPad = (self.parent.padding and self.parent.padding.top + self.parent.padding.bottom or 0)
	    		self.w = self.parent.w - hPad - (self.margin.left + self.margin.right)
	    		self.h = self.parent.h - vPad - (self.margin.top + self.margin.bottom)
	    	end

	    	UiPush()
		    	if self.ignoreNavigation then
		    		UiIgnoreNavigation()
		    	end

                helpers.call(self, e.onPreDraw)

				UiPush()
					UiColorFilter(unpack(self.colorFilter))

					local mouseInRect = curDevice ~= UI_DEVICE_TOUCHSCREEN and UiIsMouseInRect(self.w, self.h) and UiReceivesInput() and not self.muted
                    if curDevice ~= UI_DEVICE_MOUSE and self.drawState.hoverOverride ~= nil then
                        mouseInRect = self.drawState.hoverOverride
                    end
					if mouseInRect then
						if not self.drawState.hovered then
                            helpers.call(self, e.onMouseEnter)
						end
						self.drawState.hovered = true
                        helpers.call(self, e.onHovered)
						if InputPressed("lmb") and not self.onPressedOverride then
							local x, y = UiGetCanvasMousePos()
							if UiIsInClipRegion(x, y) then
								self.drawState.pressed = true;
                                helpers.call(self, e.onPressed)
							end
						elseif InputReleased("lmb") and self.drawState.pressed then
							self.drawState.pressed = false;
                            helpers.call(self, e.onReleased)
						end
					elseif self.drawState.hovered then
						self.dbgmsg("MouseLeave for " .. tostring(self.id))
						self.drawState.hovered = false
                        self.drawState.pressed = false
                        helpers.call(self, e.onMouseLeave)
					end
                    self._x, self._y = UiGetCursorPos()

					if self.debug then
						--[[FIXME:Doesn't work very well because it doesn't take alignment into account, 
							so a more intrusive way to debug within the components themselves or find an 
							even better solution is needed.
						]]
						self:debugdraw(self.w,self.h)
					end
					self:originalDraw()
				UiPop()

                helpers.call(self, e.onPostDraw)
			UiPop()
	    end
	end,	

	tableFieldCopy = function(from, to, key, root)
		if to[key] ~= nil then
			for kk, vv in pairs(from[key]) do
				if type(vv) ~= 'table' then
					to[key][kk] = vv 

                    -- remove bind if we override it with trivial value
                    if to[key]._bindTable then
                        local _, bIdx = tableFirst(to[key]._bindTable, function(b) return b.dstKey == kk end)
                        if bIdx ~= 0 then
                            table.remove(to[key]._bindTable, bIdx)
                        end
                    end
				elseif Ui.isBind(vv) then
                    root._bindTable[#root._bindTable + 1] = { dstKey = kk, dstObj = to[key], bind = vv }
                else
					Ui._ObjectHelpers.tableFieldCopy(from[key], to[key], kk, root)
				end
			end
		else
			to[key] = from[key]
		end

		from[key] = nil
	end,

	setRootRecursive = function(obj, r)
		rawset(obj, "root", r)

		if obj.children then
			for _, child in ipairs(obj.children) do
				Ui._ObjectHelpers.setRootRecursive(child, r)
			end
		end
	end,

	addToCreationWaitList = function(obj)
		local helpers = Ui._ObjectHelpers

		if not helpers.waitCreationList then
			helpers.waitCreationList = {}
		end
		table.insert(helpers.waitCreationList, obj)
	end,

    collectNamedObjects = function(o, objs)
        local tmpObjs = objs or {}
        for _, child in ipairs(o.children) do
            Ui._ObjectHelpers.collectNamedObjects(child, tmpObjs)

            if child.id and child.id ~= "" then
                tmpObjs[#tmpObjs + 1] = { id = child.id, ref = child }
            end
        end

        return tmpObjs
    end,

    resolveObjectRefs = function(o)
        local objs = Ui._ObjectHelpers.collectNamedObjects(o)
        for _, obj in ipairs(objs) do 
            o[obj.id] = obj.ref
        end
    end,

    getVmFnName = function(object, fnName)
        if not object.viewModel then
            return ""
        end

        local fnNameUpper = fnName:sub(1,1):upper()..fnName:sub(2)
        if object._isVmRoot then
            local possibleNames = { object.id .. fnNameUpper, fnName }
            for _, name in ipairs(possibleNames) do
                if object.viewModel[name] then
                    return name
                end
            end
        end

        local name = object.id .. fnNameUpper
        if object.viewModel[name] then
            return name
        end

        return ""
    end,

    call = function(object, fnName, ...)
        if object._cachedFn[fnName] then
            object._cachedFn[fnName](object, ...)
            return
        end

        if object.viewModel then
            local vmFnName = Ui._ObjectHelpers.getVmFnName(object, fnName)
            if vmFnName ~= "" then
                object.viewModel[vmFnName](object.viewModel, object, ...)
                object._cachedFn[fnName] = function(obj, ...)
                    obj.viewModel[vmFnName](obj.viewModel, obj, ...)
                end
                return
            end
        end

        if object[fnName] then
            object[fnName](object, ...)
            object._cachedFn[fnName] = object[fnName]
        end
    end,

    setViewModelInternal = function(view, vm)
        view._isVmRoot = view._isVmRoot or false
        view.viewModel = vm

        for _, child in ipairs(view.children) do
            Ui._ObjectHelpers.setViewModelInternal(child, vm)
        end

        -- temporary workaround for onCreate event routing to viewModel,
        -- because a view is already created at this time
        local vmFnName = Ui._ObjectHelpers.getVmFnName(view, e.onCreate)
        if vmFnName ~= "" then
            if Ui._ObjectHelpers.isUiLoaded then
                vm[vmFnName](vm, view)
            else
                Ui._ObjectHelpers.addToCreationWaitList(view)
            end
        end
    end
}


local helpers = Ui._ObjectHelpers


Ui.Object = 
{
	--base UI object should't be serialized
	nonserializable = true,

	new = function(self, innerObject)
		local helpers = Ui._ObjectHelpers

        local o = innerObject or {}
        o.drawState = o.drawState or { hovered = false; pressed = false; }

		local base = {}
        if self == Ui.Object then
			local fields = {
				id = "",
				_x = 0,
				_y = 0,
				x = 0,
				y = 0,
				w = 0,
				h = 0,
                debug = false,
				visible = true,
                muted = false,
				ignoreNavigation = false,
				margin = { top = 0, left = 0, right = 0, bottom = 0 },
				colorFilter = { 1, 1, 1, 1},
				resizeToParent = false,
				lastInputDevice = 0,
				lastLanguage = 0,
                viewModel = nil,
				signals = {},
				children = {},
                _bindTable = {},
				_isUiObject = true,
				_isDrawWrapped = false,
                _cachedFn = {},
                _frame = 0
			}

            setmetatable(fields, { __index = Ui.Object })

            -- add possibility to intercept field accesses
            local mt = {
                __newindex = function(t, k, v)
                    if fields[k] ~= v and fields._onModifyAttempt then
                        t:_rGet("_onModifyAttempt")(t, k, v)
                    else
                        fields[k] = v
                    end
                end,

                __index = function(t, k)
                    if fields._onReadAttempt then
                        return t:_rGet("_onReadAttempt")(t, k)
                    else
                        return fields[k]
                    end
                end
            }

            base = { 
                -- set value without field access interception
                _rSet = function(self, k, v)
                    fields[k] = v
                end,

                _rGet = function(self, k)
                    return fields[k]
                end,

                _fields = fields
            }

            setmetatable(base, mt)
		else
			base = self
		end
	
		-- Updates the base object using data from the innerObject.
		-- All data from innerObject is copied to the base;
		-- innerObject serves merely as a configuration.
		for k,v in pairs(o) do
			if Ui.isUiObject(v) then
                -- if we already have ui object with such key remove this object
                if Ui.isUiObject(base[k]) then
                    -- added this line to avoid damn luau errors
                    base.children = base.children or {}
                    local _, cidx = tableFirst(base.children, function(c) return c == base[k] end)
                    if cidx ~= 0 then
                        base[k] = nil
                        table.remove(base.children, cidx)
                    end
                end
                
				helpers.addInnerChild(base, v, k)
			elseif Ui.isBind(v) then
                -- added this line to avoid damn luau errors
                base._bindTable = base._bindTable or {}
                base._bindTable[#base._bindTable + 1] = { dstKey = k, dstObj = base, bind = v }
            elseif isTable(v) and isTable(base[k]) and (k ~= 'children') then
                helpers.tableFieldCopy(o, base, k, base)
            else
				base[k] = v

                -- remove bind if we override it with trivial value
                local _, bIdx = tableFirst(base._bindTable, function(b) return b.dstKey == k end)
                if bIdx ~= 0 then
                    table.remove(base._bindTable, bIdx)
                end
			end
		end
	
		if not base._isDrawWrapped and base.draw then
			helpers.wrapDraw(base)
			base._isDrawWrapped = true
		end

        helpers.resolveObjectRefs(base)

		if base.onCreate then
			if helpers.isUiLoaded then
                helpers.call(base, Events.onCreate)
			else
				helpers.addToCreationWaitList(base)
			end
		end
	
		return base
	end,
	
	append = function(self, child)
		local c = helpers.addInnerChild(self, child)

        if self.viewModel and not c.viewModel then
            helpers.setViewModelInternal(c, self.viewModel)
        end
	end,
    
	clear = function(self)
		self.children = {}
	end,

	inject = function(self, fields)
		local fieldsType  = type(fields)
		if  fieldsType == "string" then
			self[fields] = self:findById(fields)
		elseif fieldsType == "table" then
			for k, v in ipairs(fields) do
				self:inject(v)
			end
		end
	end,

	show = function(self, needsShow)
		self.visible = needsShow or true
	end,

	hide = function(self)
		self.visible = false
	end,

	getSize = function(self)
        self:resolveBinds()
		return self.w, self.h
	end,
	
	getScaledSize = function(self)
		local sx, sy = UiGetScale()
		local w, h = self:getSize()
		local sw = (sx ~= 0) and w / sx or 0
		local sh = (sy ~= 0) and h / sy or 0

		return sw, sh
	end,

	size = function(self)
		local sw, sh = self:getScaledSize()
		return { w = sw, h = sh }
	end,

	dbgmsg = function(self, msg)
		--DebugPrint(msg)
	end,
	
	debugdraw = function(o, w, h)
		UiPush()
			local r,g,b = randomColor()
			o.debugColor = o.debugColor or Ui.Colorf(r,g,b,0.2)
			o.debugColor:set()
			UiRect(w,h)
		UiPop()
	end,

	findById = function(self, id)
		if self.id == id then
			return self
		end
	
		if self.children then
			for _, child in ipairs(self.children) do
				local found = child:findById(id)
				if found then
					return found
				end
			end
		end
	
		return nil
	end,

    apply = function(self, data)
        for k,v in pairs(data) do
            Ui._ObjectHelpers.tableFieldCopy(data, self, k)
        end
    end,

    connect = function(self, signal, target, slot)
        if not self.signals[signal] then
            self.signals[signal] = {}
        end

        self.signals[signal][slot] = {target, slot}
    end,

    emit = function(self, signal, ...)
        if self.signals[signal] then
            for _, slot in pairs(self.signals[signal]) do
				local o, m = unpack(slot)
				m(o,...)
            end
        end
    end,

    resolveBinds = function(self)
        local frameNo = UiGetFrameNo()

        -- update binds only once per frame
        if self._resolveTs == frameNo then
            return
        end

        for _, b in ipairs(self._bindTable) do
            b.bind:resolve(self, b.dstObj, b.dstKey)
        end

        self._resolveTs = frameNo
    end,

    setViewModel = function(self, vm)
        -- set ref to root view for viewModel
        vm.view = self
        self._isVmRoot = true

        helpers.setViewModelInternal(self, vm)
    end,

    isVisible = function(self)
        if not self.visible then
            return false
        end
        if self.parent then
            return self.parent:isVisible()
        end
        return true
    end,

    -- EVENTS
	onPressed = function(self)
		self.dbgmsg("Pressed on object with id = "..tostring(self.id))
	end,

	onReleased = function(self)
		self.dbgmsg("Released on object with id = "..tostring(self.id))
	end,

	onHovered = function(self)
		self.dbgmsg("Hovered object with id = "..tostring(self.id))
	end,

	onMouseEnter = function(self)
		self.dbgmsg("Hovered object with id = "..tostring(self.id))
	end,

	onMouseLeave = function(self)
		self.dbgmsg("Hovered object with id = "..tostring(self.id))
	end,

	onPreDraw = function(self)
	end,

	onPostDraw = function(self)
	end,

    onInputChanged = function(self, dev)
    end
}


Ui.isUiObject = function(obj)
    return (type(obj) == 'table') and (obj._isUiObject == true)
end

Ui.Init = function()
    local helpers = Ui._ObjectHelpers
    if helpers.isUiLoaded then
        return
    end
	helpers.isUiLoaded = true

	Ui.EventMonitor:enable()

	if not helpers.waitCreationList then
		return
	end

	for i=1,#helpers.waitCreationList do
        helpers.call(helpers.waitCreationList[i], e.onCreate)
	end

	helpers.waitCreationList = {}

    Ui.EventMonitor:trigger("OnInit")
end
