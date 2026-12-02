GraphicsSettings = {}

upscalingText = ""
stepperUpscalingParams = {}
upscalingTooltip = {}

renderScaleText = ""
stepperRenderScaleParams = {}
renderScaleTooltip = {}

upscalerQualityText = ""
stepperUpscalerQualityParams = {}
upscalerQualityTooltip = {}

renderQuallityText = ""
stepperRenderQuallityParams = {}
renderQuallityTooltip = {}

particlesText = ""
sliderParticleParams = {}

gammaText = ""
sliderGammaParams = {}

foVText = ""
sliderFoVParams = {}

doFText = ""
stepperDoFParams = {}

barrelDistortText = ""
stepperBarrelDistortParams = {}

motionBlurText = ""
stepperMotionBlurParams = {}

ultraPotatoText = "Ultra Potato"
stepperUltraPotatoParams = {}

vSyncText = ""
stepperVSyncParams = {}
VSyncTooltip = {}

gfxModeTex = ""
stepperGfxModeParams = {}

displayMode120HzText = ""
stepperDisplayMode120HzParams = {}

graphicsApiText = ""
stepperGraphicsApiParams = {}
graphicsApiTooltip = {}

function graphic_options_logic_init()

    GraphicsSettings.optionsItems = {}

    upscalingText = "loc@UI_TEXT_UPSCALING"
    local upscalingValues = { "loc@UI_UPSCALER_DEFAULT", "AMD FSR" }
    if GetInt("options.gfx.dlsssupport") == 1 then
        table.insert(upscalingValues, "NVIDIA DLSS")
    end
    stepperUpscalingParams =
    {
        currentIdx = GetInt("options.gfx.upscaling") + 1,
        allValues = upscalingValues,
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        applyMode = function(self)
            if GetInt("options.gfx.upscaling") == 0 and self.currentIdx ~= 1 then
                SetInt("options.gfx.upscalerquality", 3) -- EUpscalerQuality::Performance
                stepperUpscalerQualityParams:forceUpdate()
            end
            SetInt("options.gfx.upscaling", self.currentIdx - 1)
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            self:applyMode()
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            self:applyMode()
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.upscaling") + 1
        end
    }
    table.insert(GraphicsSettings.optionsItems, stepperUpscalingParams)

    upscalingTooltip =
    {
        header = "loc@UI_TEXT_UPSCALING",
        description = "loc@UI_TOOLTIP_UPSCALING"
    }

    renderScaleText = 'loc@UI_TEXT_RENDER_SCALE'
    stepperRenderScaleParams = 
    {
        currentIdx = GetInt("options.gfx.renderscale") / 25 - 1,
        allValues = { '50', '75', '100' },
        isCyclic = false,

        getCurrentValue = function(self)
            return tostring(self.allValues[self.currentIdx]) .. "%"
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.renderscale", self.allValues[self.currentIdx])
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.renderscale", self.allValues[self.currentIdx])
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.renderscale") / 25 - 1
        end
    }
    table.insert(GraphicsSettings.optionsItems, stepperRenderScaleParams)

    renderScaleTooltip = 
    {
        header = 'loc@UI_TEXT_RENDER_SCALE',
        description = "loc@UI_TOOLTIP_SCALE_THE_RESOLUTION"
    }

    upscalerQualityText = "loc@UI_TEXT_UPSCALING_QUALITY"
    stepperUpscalerQualityParams =
    {
        currentIdx = 5 - GetInt("options.gfx.upscalerquality"),
        allValues = { "loc@UI_UPSCALER_QUALITY_ULTRA_PERFORMANCE", "loc@UI_UPSCALER_QUALITY_PERFORMANCE", "loc@UI_UPSCALER_QUALITY_BALANCED", "loc@UI_UPSCALER_QUALITY_QUALITY", "loc@UI_UPSCALER_QUALITY_NATIVE_AA" },
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.upscalerquality", #self.allValues - self.currentIdx)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.upscalerquality", #self.allValues - self.currentIdx)
        end,

        forceUpdate = function(self)
            self.currentIdx = #self.allValues - GetInt("options.gfx.upscalerquality")
        end
    }
    table.insert(GraphicsSettings.optionsItems, stepperUpscalerQualityParams)

    upscalerQualityTooltip =
    {
        header = "loc@UI_TEXT_UPSCALING_QUALITY",
        description = "loc@UI_TOOLTIP_UPSCALING_QUALITY"
    }


    renderQuallityText = "loc@UI_TEXT_RENDER_QUALITY"
    stepperRenderQuallityParams = 
    {
        currentIdx = GetInt("options.gfx.quality"),
        allValues = { "loc@UI_BUTTON_LOW", "loc@UI_BUTTON_MEDIUM", "loc@UI_BUTTON_HIGH" },
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.quality", self.currentIdx)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.quality", self.currentIdx)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.quality")
        end
    }
    table.insert(GraphicsSettings.optionsItems, stepperRenderQuallityParams)

    renderQuallityTooltip =
    {
        header = "loc@UI_TEXT_RENDER_QUALITY",
        description = "loc@UI_TOOLTIP_THIS_SETTING"
    }

    stepperUltraPotatoParams =
    {
        currentIdx = GetInt("options.gfx.ultrapotato") + 1,
        allValues = { "OFF", "ON" },
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = (self.currentIdx == 1) and 2 or 1
            SetInt("options.gfx.ultrapotato", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = (self.currentIdx == 1) and 2 or 1
            SetInt("options.gfx.ultrapotato", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.ultrapotato") + 1
        end
    }
    particlesText = "loc@UI_TEXT_PARTICLES"
    sliderParticleParams = 
    {
        currentIdx = GetInt("options.gfx.particledensity") + 1,
        allValues = { "loc@UI_BUTTON_MEDIUM", "loc@UI_BUTTON_HIGH" },
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.particledensity", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.particledensity", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.particledensity") + 1
        end
    }
    table.insert(GraphicsSettings.optionsItems, sliderParticleParams)


    gammaText = "loc@UI_TEXT_GAMMA_CORRECTION"
    sliderGammaParams = 
    {
        currentVal = GetInt("options.gfx.gamma"),
        minVal = 50,
        maxVal = 150,
        step = 10,
        rawVal = 0,
        span = 0,

        onValueChanged = function(self)
            SetInt("options.gfx.gamma", self.currentVal)
        end,

        indicatorGetter = function(self)
            return tostring(self.currentVal)
        end,

        forceUpdate = function(self)
            self.currentVal = GetInt("options.gfx.gamma")
            self.span = self.maxVal - self.minVal
            self.rawVal = (self.currentVal - self.minVal) / self.span
        end
    }
    sliderGammaParams.span = sliderGammaParams.maxVal - sliderGammaParams.minVal
    sliderGammaParams.rawVal = (sliderGammaParams.currentVal - sliderGammaParams.minVal) / sliderGammaParams.span

    table.insert(GraphicsSettings.optionsItems, sliderGammaParams)


    foVText = "loc@UI_TEXT_FIELD_OF"
    sliderFoVParams = 
    {
        currentVal = GetInt("options.gfx.fov"),
        minVal = 60,
        maxVal = 120,
        step = 1,
        rawVal = 0,
        span = 0,

        onValueChanged = function(self)
            SetInt("options.gfx.fov", self.currentVal)
        end,

        indicatorGetter = function(self)
            return tostring(self.currentVal)
        end,

        forceUpdate = function(self)
            self.currentVal = GetInt("options.gfx.fov")
            self.span = self.maxVal - self.minVal
            self.rawVal = (self.currentVal - self.minVal) / self.span
        end
    }
    sliderFoVParams.span = sliderFoVParams.maxVal - sliderFoVParams.minVal
    sliderFoVParams.rawVal = (sliderFoVParams.currentVal - sliderFoVParams.minVal) / sliderFoVParams.span

    table.insert(GraphicsSettings.optionsItems, sliderFoVParams)


    doFText = "loc@UI_TEXT_DEPTH_OF"
    stepperDoFParams = 
    {
        currentIdx = GetInt("options.gfx.dof") + 1,
        allValues = {"loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.dof", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.dof", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.dof") + 1
        end
    }

    table.insert(GraphicsSettings.optionsItems, stepperDoFParams)


    barrelDistortText = "loc@UI_TEXT_BARREL_DISTORTION"
    stepperBarrelDistortParams = 
    {
        currentIdx = GetInt("options.gfx.barrel") + 1,
        allValues = {"loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.barrel", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.barrel", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.barrel") + 1
        end
    }

    table.insert(GraphicsSettings.optionsItems, stepperBarrelDistortParams)


    motionBlurText = "loc@UI_TEXT_MOTION_BLUR"
    stepperMotionBlurParams = 
    {
        currentIdx = GetInt("options.gfx.motionblur") + 1,
        allValues = {"loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.motionblur", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.motionblur", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.motionblur") + 1
        end
    }

    table.insert(GraphicsSettings.optionsItems, stepperMotionBlurParams)


vSyncText = "loc@UI_TEXT_VERTICAL_SYNC"
stepperVSyncParams = 
{
    currentIdx = 1,
    allValues = {},
    isCyclic = false,

    getCurrentValue = function(self)
        return self.allValues[self.currentIdx].label
    end,

    getOptionsForApi = function(self, gfxApiIdx)
        if gfxApiIdx == 1 then
            return {
                { value = -1, label = "loc@UI_BUTTON_ADAPTIVE" },
                { value = 0, label = "loc@UI_BUTTON_DISABLED" },
                { value = 1, label = "loc@UI_BUTTON_EVERY_FRAME" },
                { value = 2, label = "loc@UI_BUTTON_EVERY_OTHER" }
            }
        end

        return {
            { value = 0, label = "loc@UI_BUTTON_DISABLED" },
            { value = 1, label = "loc@UI_BUTTON_EVERY_FRAME" },
            { value = 2, label = "loc@UI_BUTTON_EVERY_OTHER" }
        }
    end,

    getCurrentVsyncValue = function(self)
        return self.allValues[self.currentIdx].value
    end,

    getIdxForValue = function(self, value)
        for i = 1, #self.allValues do
            if self.allValues[i].value == value then
                return i
            end
        end

        for i = 1, #self.allValues do
            if self.allValues[i].value == 1 then
                return i
            end
        end

        return 1
    end,

    fetchAvailableValues = function (self)
        local selectedGfxApi = stepperGraphicsApiParams.currentIdx
        local currentVsyncValue = GetInt("options.gfx.vsync")

        self.allValues = self:getOptionsForApi(selectedGfxApi)
        self.currentIdx = self:getIdxForValue(currentVsyncValue)
    end,

    onNext = function(self)
        self.currentIdx = self.currentIdx + 1
        if self.currentIdx > #self.allValues then
            self.currentIdx = 1
        end

        SetInt("options.gfx.vsync", self:getCurrentVsyncValue())
    end,

    onPrev = function(self)
        self.currentIdx = self.currentIdx - 1
        if self.currentIdx < 1 then
           self.currentIdx = #self.allValues
        end

        SetInt("options.gfx.vsync", self:getCurrentVsyncValue())
    end,

    forceUpdate = function(self)
        self:fetchAvailableValues()
    end
}

    table.insert(GraphicsSettings.optionsItems, stepperVSyncParams)

    -- currently this tooltip not used due to outdated information
    VSyncTooltip = 
    {
        header = "loc@UI_TEXT_VERTICAL_SYNC",
        description = "loc@UI_TOOLTIP_TEARDOWN_IS"
    }

    gfxModeTex = "loc@UI_TEXT_GFX_MODE"
    stepperGfxModeParams = 
    {
        currentIdx = GetInt("options.gfx.mode") + 1,
        allValues = {"loc@UI_BUTTON_PERF_MODE", "loc@UI_BUTTON_FIDELITY_MODE"},
        isCyclic = false,

        hide120Hz = function()
            GraphicsSettings.listItems[#GraphicsSettings.listItems] = GraphicsSettings.empty
        end,

        show120Hz = function()
            GraphicsSettings.listItems[#GraphicsSettings.listItems] = GraphicsSettings.item11
        end,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        update120 = function(self)
            if self.currentIdx == 1 then
                self:show120Hz()
                SetInt("options.gfx.enable120hz", stepperDisplayMode120HzParams.currentIdx - 1)
            else
                self:hide120Hz()
                SetInt("options.gfx.enable120hz", 0)
            end
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.mode", self.currentIdx - 1)
            self:update120()
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.mode", self.currentIdx - 1)
            self:update120()
        end,

        forceUpdate = function(self)
            if IsRunningOnXboxX() or IsRunningOnPlaystation5() then
                local optionGfx = GetInt("options.gfx.mode")
                self.currentIdx = optionGfx + 1
                if self.currentIdx == 1 then
                    self:show120Hz()
                else
                    self:hide120Hz()
                end
            end
        end
    }

    table.insert(GraphicsSettings.optionsItems, stepperGfxModeParams)


    displayMode120HzText = "loc@UI_TEXT_120HZ"
    stepperDisplayMode120HzParams = 
    {
        currentIdx = GetInt("options.gfx.enable120hz") + 1,
        allValues = {"loc@UI_BUTTON_DISABLED", "loc@UI_BUTTON_ENABLED"},
        isCyclic = false,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

        onNext = function(self)
            self.currentIdx = self.currentIdx + 1
            if self.currentIdx > #self.allValues then
                self.currentIdx = 1
            end
            SetInt("options.gfx.enable120hz", self.currentIdx - 1)
        end,

        onPrev = function(self)
            self.currentIdx = self.currentIdx - 1
            if self.currentIdx < 1 then
                self.currentIdx = #self.allValues
            end
            SetInt("options.gfx.enable120hz", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            local option120 = GetInt("options.gfx.enable120hz")
            self.currentIdx = option120 + 1
        end
    }

    table.insert(GraphicsSettings.optionsItems, stepperDisplayMode120HzParams)


    graphicsApiText = "loc@UI_TEXT_GRAPHICS_API"
    stepperGraphicsApiParams =
    {
        initialIdx = GetInt("options.gfx.gfxapi") + 1,
        currentIdx = GetInt("options.gfx.gfxapi") + 1,
        dx12Support = GetInt("options.gfx.d3d12support"),
        allValues = {"OpenGL", "Direct3D 12"},
        isCyclic = false,
        canChange = true,

        getCurrentValue = function(self)
            return self.allValues[self.currentIdx]
        end,

    onNext = function(self)
        if not self.canChange then return end
        self.currentIdx = self.currentIdx + 1
        if self.currentIdx > #self.allValues then
            self.currentIdx = 1
        end

        stepperVSyncParams:fetchAvailableValues()
    end,

    onPrev = function(self)
        if not self.canChange then return end
        self.currentIdx = self.currentIdx - 1
        if self.currentIdx < 1 then
            self.currentIdx = #self.allValues
        end

        stepperVSyncParams:fetchAvailableValues()
    end,

        hasChanges = function(self)
            return self.initialIdx ~= self.currentIdx
        end,

        applyChanges = function(self)
            if self.initialIdx ~= self.currentIdx then
                SetInt("options.gfx.upscaling", 0)
                stepperUpscalingParams.currentIdx = 1
            end
            SetInt("options.gfx.gfxapi", self.currentIdx - 1)
        end,

        forceUpdate = function(self)
            self.currentIdx = GetInt("options.gfx.gfxapi") + 1
        end
    }

    graphicsApiTooltip =
    {
        header = "loc@UI_TEXT_OLD_WINDOWS_VERSION",
        description = stepperGraphicsApiParams.canChange and "loc@UI_TOOLTIP_D3D12_WARNING" or "loc@UI_TEXT_DISPLAY_SETTINGS"
    }

    GraphicsSettings.onResetRequested = function()
        Command("options.gfx.resettodefault")
        -- VSync's available values depend on the API, including an unapplied selection.
        stepperGraphicsApiParams:forceUpdate()
        for i=1,#GraphicsSettings.optionsItems do
            GraphicsSettings.optionsItems[i]:forceUpdate()
        end
    end
end

graphic_options_logic_init()
