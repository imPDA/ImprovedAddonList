local DEBUG = HashString(GetDisplayName()) == 1558608849
local df = DEBUG and df or function(...) end

-- ----------------------------------------------------------------------------

local DefaultAddOnManager = GetAddOnManager()

local ENABLED_INDEX = 5

local addonBuffer = {}
GLOBAL_ADDON_BUFFER = addonBuffer

local DefaultGetAddonInfo = DefaultAddOnManager.GetAddOnInfo
local DefaultSetAddOnEnabled = DefaultAddOnManager.SetAddOnEnabled

DefaultAddOnManager.GetAddOnInfo = function(self, index)
    if not addonBuffer[index] then
        addonBuffer[index] = { DefaultGetAddonInfo(self, index) }
    end

    return unpack(addonBuffer[index])
end

DefaultAddOnManager.SetAddOnEnabled = function(self, index, enabled)
    if addonBuffer[index] then
        addonBuffer[index][ENABLED_INDEX] = enabled
    end

    DefaultSetAddOnEnabled(self, index, enabled)
end

-- ----------------------------------------------------------------------------

local addon = {
    name = 'ImprovedAddonList',
}

local EVENT_NAMESPACE = addon.name
local ADDON_MANAGER = GetAddOnManager()


local NAME = 1
local TITLE = 2
local AUTHOR = 3
local DESCRIPTION = 4
local ENABLED = 5
local STATE = 6
local IS_LIBRARY = 8
local NUM_DEPENDENCIES = 10


local CUSTOM_STATE_ON = 1
local CUSTOM_STATE_OFF = 2
local CUSTOM_STATE_ERROR = 3

local function __getState(enabled, trueState)
    if enabled then
        if trueState == ADDON_STATE_DEPENDENCIES_DISABLED then
            return CUSTOM_STATE_ERROR
        end

        return CUSTOM_STATE_ON
    else
        return CUSTOM_STATE_OFF
    end
end

local CUSTOM_STATE_NAMES = {
    [CUSTOM_STATE_ON]    = 'ON',
    [CUSTOM_STATE_OFF]   = 'OFF',
    [CUSTOM_STATE_ERROR] = 'ERR',
}

local function getStateLabel(state)
-- local function getStateLabel(enabled, state)
    -- if enabled then
    --     if state == ADDON_STATE_DEPENDENCIES_DISABLED then
    --         return 'ERR'
    --     end

    --     return 'ON'
    -- else
    --     return 'OFF'
    -- end

    return CUSTOM_STATE_NAMES[state]
end

local function getStateColor(state)
    if state == CUSTOM_STATE_ON then
        return 0, 1, 0, 1
    elseif state == CUSTOM_STATE_OFF then
        return 0.7, 0.7, 0.7, 1
    elseif state == CUSTOM_STATE_ERROR then
        return 1, 0, 0, 1
    end
end

-- TODO: get rid of color, depName, details
local function _formatAddonNameInTooltip(name, exists, active, version, minVersion)
    local color, details
    if not exists then
        color = 'FF0000'
        details = ' (missing)'
        -- counterMissing = counterMissing + 1
    else
        if active then
            if version < minVersion then
                color = 'FF0000'
                details = (' (version %d or newer required; current: %d)'):format(minVersion, version)
                -- counterOldVersion = counterOldVersion + 1
            else
                color = '00FF00'
                details = ''
            end
        else
            color = 'B3B3B3'
            details = ' (disabled)'
            -- counterDisabled = counterDisabled + 1
        end
    end

    return ('- |c%s%s%s|r'):format(color, name, details)
end

local function contains(needle, haystack)
    for i = 1, #haystack do
        if haystack[i] == needle then
            return true
        end
    end
end

local function remove(element, list)
    for i = 1, #list do
        if list[i] == element then
            table.remove(list, i)
            break
        end
    end
end

local function add(element, list)
    for i = 1, #list do
        if list[i] == element then
            return
        end
    end
    list[#list+1] = element
end

local COLUMN_IDX_CHECKBOX = 1
local COLUMN_IDX_INDEX = 2
local COLUMN_IDX_STATE = 3
local COLUMN_IDX_TITLE = 4
local COLUMN_IDX_AUTHOR = 5
local COLUMN_IDX_TYPE = 5
local COLUMN_IDX_TAGS = 6

function addon:CreateTable()
    local Label = LibScrollList.Label
    local Texture = LibScrollList.Texture
    local Table = LibScrollList.Table
    local Column = LibScrollList.Column
    local Button = LibScrollList.Button
    local combine = LibScrollList.combine

    local defaultCellStyle = {
        SetFont = {'ZoFontWinH4'},
        SetVerticalAlignment = {TEXT_ALIGN_CENTER},
        SetWrapMode = {TEXT_WRAP_MODE_ELLIPSIS},
        SetMaxLineCount = {1},
    }

    local defaultHeaderStyle = {
        -- SetFont = {'ZoFontGameLargeBold'},
        SetColor = {0.811, 0.862, 0.741},
        SetModifyTextType = {MODIFY_TEXT_TYPE_UPPERCASE},
    }

    local alignLeft = {SetHorizontalAlignment = {TEXT_ALIGN_LEFT}}
    local alignCenter = {SetHorizontalAlignment = {TEXT_ALIGN_CENTER}}
    local alignRight = {SetHorizontalAlignment = {TEXT_ALIGN_RIGHT}}

    -- local addQty = function(ctrl, value) ctrl:SetText(('%s pcs'):format(value)) end  -- setFn to modify value

    local Right = Label(combine(defaultCellStyle, alignRight))  -- combine can be used to combine styles
    -- local IndexCell = Label(combine(defaultCellStyle, alignRight))  -- combine can be used to combine styles
    local Left = Label(combine(defaultCellStyle, alignLeft))
    local Center = Label(combine(defaultCellStyle, alignCenter))

    local Tags = Label(combine(defaultCellStyle, alignRight))
    -- local Tags = Label(combine(defaultCellStyle, alignRight), function(ctrl, value)
    --     local tmp = {}
    --     local addonIndex = ctrl:GetParent().dataEntry.data[COLUMN_IDX_INDEX]
    --     local addonName = self.addonList[addonIndex][NAME]
    --     for tagIndex, added in pairs(self.addonTags[addonName]) do
    --         if added then tmp[#tmp+1] = self.tags[tagIndex] end
    --     end

    --     ctrl:SetText(#tmp > 0 and table.concat(tmp, ', ') or '-')
    -- end)

    local CenterHeader = Label(combine(combine(defaultCellStyle, alignCenter), defaultHeaderStyle))
    local RightHeader = Label(combine(combine(defaultCellStyle, alignRight), defaultHeaderStyle))
    -- local QtyCell = Label(combine(defaultCellStyle, alignRight))

    local function useFullTitle(ctrl, value)
        local addonIndex = ctrl:GetParent().dataEntry.data[COLUMN_IDX_INDEX]
        local fullTitle = self.addonList[addonIndex][TITLE]

        ctrl:SetText(fullTitle)
    end

    local Title = Label(combine(defaultCellStyle, alignLeft), useFullTitle)
    local TitleHeader = Label(combine(combine(defaultCellStyle, alignLeft), defaultHeaderStyle))
    local LeftHeader = Label(combine(combine(defaultCellStyle, alignLeft), defaultHeaderStyle))

    -- local IdHeader = Label(combine(defaultHeaderStyle, alignRight))
    -- local NameHeader = Label(combine(defaultHeaderStyle, alignLeft))


    local stateTooltipText = [[
- |c00FF00ON|r - Addon is |c00FF00ON|r and works normally
- |cB3B3B3OFF|r - Addon is set to |cB3B3B3OFF|r
- |cFF0000ERR|r - Addon is set to |c00FF00ON|r, but doesn't work because of some error

Check if all dependencies exist, have compatible version and turned |c00FF00ON|r.

Tip: If dependencies are turned |cB3B3B3OFF|r, click on the button to turn them automatically |c00FF00ON|r.]]

    local stateTooltip = {
        {'SetHandler', 'OnMouseEnter', function(ctrl) ZO_Tooltips_ShowTextTooltip(ctrl, TOP, stateTooltipText) end},
        {'SetHandler', 'OnMouseExit', ZO_Tooltips_HideTextTooltip}
    }

    local StateHeader = Label(combine(combine(combine(defaultCellStyle, defaultHeaderStyle), alignCenter), stateTooltip))

    --[[
    local STATE_NAMES = {
        [ADDON_STATE_DEPENDENCIES_DISABLED]      = 'DEPENDENCIES_DISABLED',
        [ADDON_STATE_DISABLED]                   = 'DISABLED',
        [ADDON_STATE_ENABLED]                    = 'ENABLED',
        [ADDON_STATE_ERROR_STATE_UNABLE_TO_LOAD] = 'ERROR_STATE_UNABLE_TO_LOAD',
        [ADDON_STATE_NO_STATE]                   = 'NO_STATE',
        [ADDON_STATE_TOC_LOADED]                 = 'TOC_LOADED',
        [ADDON_STATE_VERSION_MISMATCH]           = 'VERSION_MISMATCH',
    }
    --]]

    local function lighter(r, g, b, a)
        return r + 0.1, g + 0.1, b + 0.1, a
    end

    -- local function getStateLabel(enabled, state)
    --     if enabled then
    --         if state == ADDON_STATE_DEPENDENCIES_DISABLED then
    --             return 'ERR'
    --         end

    --         return 'ON'
    --     else
    --         return 'OFF'
    --     end
    -- end

    -- local function getStateColor(enabled, state)
    --     if enabled then
    --         if state == ADDON_STATE_DEPENDENCIES_DISABLED then
    --             return 1, 0, 0, 1
    --         end

    --         return 0, 1, 0, 1
    --     else
    --         return 0.7, 0.7, 0.7, 1
    --     end
    -- end

    local function _setState(lbl)
        -- local index = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_INDEX]
        -- local enabled, state = select(5, ADDON_MANAGER:GetAddOnInfo(index))

        -- local customState = __getState(enabled, state)

        local customState = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_STATE]

        lbl:SetText(getStateLabel(customState))
        lbl:SetColor(getStateColor(customState))
    end

    local function _getAddonEnabled(lbl)
        local index = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_INDEX]  -- TODO: simplify a bit...
        return select(5, ADDON_MANAGER:GetAddOnInfo(index))
    end

    local function onMouseOverButtonLabel(lbl)
        -- local enabled, state = _getAddonEnabled(lbl)
        -- local customState = __getState(enabled, state)

        local customState = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_STATE]

        lbl:SetColor(lighter(getStateColor(customState)))
        -- lbl:SetColor(unpack(COLORS[enabled][true]))

        local row = lbl:GetParent():GetParent():GetParent()
        local handler = row:GetHandler('OnMouseEnter')
        if handler then
            handler(row)
        end
    end

    local function onMouseExitButtonLabel(lbl)
        -- local enabled, state = _getAddonEnabled(lbl)
        -- local customState = __getState(enabled, state)

        local customState = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_STATE]

        lbl:SetColor(getStateColor(customState))

        local row = lbl:GetParent():GetParent():GetParent()
        local handler = row:GetHandler('OnMouseExit')
        if handler then
            handler(row)
        end
    end

    local function onMouseUpButtonLabel(lbl)
        local addonIndex = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_INDEX]  -- TODO: simplify a bit...
        -- local enabled, state = select(5, ADDON_MANAGER:GetAddOnInfo(addonIndex))
        -- local customState = __getState(enabled, state)

        local customState = lbl:GetParent():GetParent():GetParent().dataEntry.data[COLUMN_IDX_STATE]

        local nextEnabled
        -- if customState == CUSTOM_STATE_ERROR then
        --     if self.addonList[addonIndex].missing == 0 and self.addonList[addonIndex].old == 0 then
        --         nextEnabled = true
        --     else
        --         nextEnabled = false
        --     end
        -- else
        --     if customState == CUSTOM_STATE_ON then
        --         nextEnabled = false
        --     elseif customState == CUSTOM_STATE_OFF then
        --         nextEnabled = true
        --     end
        -- end
        if customState == CUSTOM_STATE_ON then
            nextEnabled = false
        elseif customState == CUSTOM_STATE_OFF then
            nextEnabled = true
        end

        ADDON_MANAGER:SetAddOnEnabled(addonIndex, nextEnabled)
        df('Setting addon %d %s', addonIndex, tostring(nextEnabled))

        _setState(lbl)

        if nextEnabled then  -- TODO: event system to avoid direct dependency
            self:CheckIfLibrariesShouldBeTurnedOn(addonIndex)
        else
            self:CheckIfLibrariesCanBeTurnedOff(addonIndex)
        end

        self:Update()
        self:RefreshKeybinds()
        self:RefreshTagFilterChoices()
    end

    local function onToggleButtonCreated(bttn)  -- TODO: on init callback?
        local label = bttn:GetNamedChild('Label')
        if not label then
            label = CreateControl('$(parent)Label', bttn, CT_LABEL)
            ---@diagnostic disable
            label:SetAnchor(CENTER, nil, CENTER)
            label:SetFont('ZoFontWinH4')

            label:SetHandler('OnMouseEnter', onMouseOverButtonLabel)
            label:SetHandler('OnMouseExit', onMouseExitButtonLabel)
            label:SetHandler('OnMouseUp', onMouseUpButtonLabel)

            label:SetMouseEnabled(true)
            ---@diagnostic enable
        end

        _setState(label)
    end

    local function toggleButtonCallback(bttn)
        -- local index = bttn:GetParent():GetParent().dataEntry.data[COLUMN_IDX_INDEX]
        local label = bttn:GetNamedChild('Label')

        -- local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(index)

        _setState(label)

        -- if enabled then
        --     label:SetText('ON')
        -- else
        --     label:SetText('OFF')
        -- end

        -- df('Button pressed, addonIndex: %d', index)
        -- TODO: get row -> addon index -> toggle addon state
    end

    local buttonStyle = {
        SetDimensions = {32, 32},
        SetTextureCoords = {0.10, 0.90, 0.10, 0.90},
        SetDrawTier = {DT_MEDIUM},
        SetMouseOverBlendMode = {TEX_BLEND_MODE_ADD},
    }

    local ToggleButton = Button(buttonStyle, onToggleButtonCreated, toggleButtonCallback)

    local function selectButtonSetFn(bttn, selected)
        if selected then
            bttn:SetState(BSTATE_PRESSED, true)
        else
            bttn:SetState(BSTATE_NORMAL, false)
        end
    end

    local function selectButtonCallback(bttn, button, ctrl, alt, shift, command)
        if button ~= MOUSE_BUTTON_INDEX_LEFT then return end

        local row = bttn:GetParent():GetParent()
        local rowData = row.dataEntry.data
        local addonIndex = rowData[COLUMN_IDX_INDEX]

        local newSelected = not self.selectedAddons[addonIndex]
        self.selectedAddons[addonIndex] = newSelected

        if shift and newSelected and self.lastSelectedRowIndex then
            local scrollData = ZO_ScrollList_GetDataList(self.scroll.scroll)

            local direction = 1
            if self.lastSelectedRowIndex > addonIndex then
                direction = -1
            end

            for i = self.lastSelectedRowIndex + direction, row.index - direction, direction do
                local entry = scrollData[i]
                if entry.typeId < self.SECTION_HEADER_TYPE then
                    self.selectedAddons[entry.data[COLUMN_IDX_INDEX]] = true
                end
            end

            self:Update()
        else
            -- simplified route to select/deselect only one row
            if newSelected then
                bttn:SetState(BSTATE_PRESSED, true)
            else
                bttn:SetState(BSTATE_NORMAL, false)
            end

            rowData[COLUMN_IDX_CHECKBOX] = newSelected
            bttn:GetParent():GetParent().hightlight:SetHidden(not newSelected)  -- TODO: extract, make function to update based on `data[COLUMN_IDX_CHECKBOX]`
        end

        if newSelected then
            self.lastSelectedRowIndex = row.index
        else
            -- TODO: there must be more places where I have to do it, on every `Update` for example
            self.lastSelectedRowIndex = nil
        end
    end

    local function selectAllButtonCallback(bttn)
        local selectAll = bttn:GetState() == BSTATE_NORMAL

        self:ClearAddonSelection()

        if selectAll then
            bttn:SetState(BSTATE_PRESSED, true)

            local data = ZO_ScrollList_GetDataList(self.scroll.scroll)
            for i = 1, #data do
                local index = data[i].data[COLUMN_IDX_INDEX]
                if index then  -- TODO: maybe there is a better way to do so? It is a side effect of multi type table
                    self.selectedAddons[index] = true
                end
            end
        end

        self:Update()
    end

    local selectButtonStyle = {
        SetDimensions = {32, 32},
        -- SetTextureCoords = {0.10, 0.90, 0.10, 0.90},
        SetDrawTier = {DT_MEDIUM},
        -- SetMouseOverBlendMode = {TEX_BLEND_MODE_ADD},
        SetNormalTexture = {'EsoUI/Art/Buttons/Gamepad/gp_checkBox_upOver.dds'},
        SetPressedTexture = {'EsoUI/Art/Buttons/Gamepad/gp_checkBox_downOver.dds'},
        -- * SetDisabledPressedTexture(*string* _textureFilename_)
        -- * SetDisabledTexture(*string* _textureFilename_)
    }

    local SelectButton = Button(selectButtonStyle, selectButtonSetFn, selectButtonCallback)
    local SelectAllButton = Button(selectButtonStyle, selectButtonSetFn, selectAllButtonCallback)

    local LIBRARY_TEXTURE = '/esoui/art/menubar/gamepad/gp_playermenu_icon_lorelibrary.dds'
    local Library = Texture(nil, function(ctrl, value)
        if value == 1 then
            ctrl:SetTexture(LIBRARY_TEXTURE)
            ctrl:SetHidden(false)
        else
            ctrl:SetHidden(true)
        end
    end)

    local SORTABLE = true
    local columns = {
        [COLUMN_IDX_CHECKBOX]   = Column('Selection', 30,  0, SelectButton,         false, SelectAllButton, not SORTABLE),
        [COLUMN_IDX_INDEX]      = Column('Index',     30, 16, Right,                   '',             nil, not SORTABLE),
        [COLUMN_IDX_STATE]      = Column('State',     55, 16, ToggleButton,       'State',     StateHeader,     SORTABLE),
        [COLUMN_IDX_TITLE]      = Column('Name',     260,  8, Title,        'Addon Title',     TitleHeader,     SORTABLE),
     -- [COLUMN_IDX_AUTHOR]     = Column('Author',   304, 16, Left,              'Author',             nil,     SORTABLE),
        [COLUMN_IDX_TYPE]       = Column('Type',      60,  0, Library,                  1,             nil,     SORTABLE),
        [COLUMN_IDX_TAGS]       = Column('Tags',     175,  0, Tags,                'Tags',     RightHeader,     SORTABLE),
    }

    local tooltip = {}
    local dependencyNames = {}

    local function addLine(line)
        tooltip[#tooltip+1] = line or ''
    end

    local function showTooltip(ctrl)
        ZO_ClearNumericallyIndexedTable(tooltip)
        ZO_ClearNumericallyIndexedTable(dependencyNames)

        local addonIndex = ctrl.dataEntry.data[COLUMN_IDX_INDEX]
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(addonIndex)

        local numDeps = ADDON_MANAGER:GetAddOnNumDependencies(addonIndex)

        local counterMissing, counterDisabled, counterOldVersion = 0, 0, 0
        for depIndex = 1, numDeps do
            local depName, exists, active, minVersion, version, depIsLibrary = ADDON_MANAGER:GetAddOnDependencyInfo(addonIndex, depIndex)

            if not exists then
                counterMissing = counterMissing + 1
            else
                if active then
                    if version < minVersion then
                        counterOldVersion = counterOldVersion + 1
                    end
                else
                    counterDisabled = counterDisabled + 1
                end
            end

            dependencyNames[#dependencyNames+1] = _formatAddonNameInTooltip(depName, exists, active, version, minVersion)
        end

        addLine(title)

        if author and author ~= '' then
            addLine('by '..author)
        end

        local addonVersion = DefaultAddOnManager:GetAddOnVersion(addonIndex)
        if addonVersion and addonVersion ~= 0 then
            addLine(('(Version: |cFFFFFF%d|r)'):format(addonVersion))
        else
            addLine('(Version: |cFFFFFFUnknown|r)')
        end

        -- addLine(name..'|'..title)
        -- addLine(STATE_NAMES[state])
        addLine()

        self.addonList[addonIndex].missing = counterMissing
        self.addonList[addonIndex].old = counterOldVersion

        if numDeps == 0 then
            addLine('No dependencies')
        else
            if #dependencyNames > 0 then
                addLine(('Dependencies (|cFFFFFF%d|r):'):format(NonContiguousCount(dependencyNames)))
                addLine(table.concat(dependencyNames, '\n'))
            end
        end

        if counterDisabled > 0 then
            addLine()
            -- TODO: correct way to make plural form?
            -- addLine(zo_strformat('Press to turn |c00FF00ON|r <<1>> |cFFFFFF<<2>>|r disabled <<m:3>>.', nil, counterDisabled, 'dependency'))
            addLine(('If you press the button, |cFFFFFF%d|r disabled dependencies will be turned |c00FF00ON|r.'):format(counterDisabled))
        end

        local dependentAddons = self.dependencies[name]
        if dependentAddons and next(dependentAddons) then
            addLine()
            addLine(('Dependent addons (|cFFFFFF%d|r):'):format(NonContiguousCount(dependentAddons)))
            for dependentAddonName in pairs(dependentAddons) do
                local dependentAddonIndex = self.nameToIndex[dependentAddonName]
                local _, _, _, _, dep_enabled = ADDON_MANAGER:GetAddOnInfo(dependentAddonIndex)

                addLine(_formatAddonNameInTooltip(dependentAddonName, true, dep_enabled, 1, 0))
                -- addLine(('- %s'):format(addonName))
            end
        end

        if counterMissing > 0 then
            addLine()
            addLine(('Install |cFFFFFF%d|r missing dependencies.'):format(counterMissing))
        end

        if counterOldVersion > 0 then
            addLine()
            addLine(('Update |cFFFFFF%d|r old dependencies.'):format(counterOldVersion))
        end

        ZO_Tooltips_ShowTextTooltip(ctrl, LEFT, table.concat(tooltip, '\n'))
    end

    local function showCustomMenu(row)
        ClearMenu()

        local data = row.dataEntry.data
        local addonIndex = data[COLUMN_IDX_INDEX]
        local addonName = self.addonList[addonIndex][NAME]

        local selected = data[COLUMN_IDX_CHECKBOX]

        local addTags = {}
        local removeTags = {}

        for tagName in pairs(self.tags) do
            local addonTags = self.addonTags[addonName]
            local alreadyTagged = contains(tagName, addonTags)

            -- local text
            -- if alreadyTagged then
            --     text = ('Remove tag \'%s\'%s'):format(tagName, selected and ' (|c00FF00from all selected|r)' or '')
            -- else
            --     text = ('Add tag \'%s\'%s'):format(tagName, selected and ' (|c00FF00to all selected|r)' or '')
            -- end

            local function updateThisAddonTags()
                if alreadyTagged then
                    remove(tagName, addonTags)
                else
                    addonTags[#addonTags+1] = tagName
                end

                self:Update()
                self:RefreshTagFilterChoices()
            end

            local function updateSelectedAddonsTags()
                for index, isSelected in pairs(self.selectedAddons) do
                    if not isSelected then return end

                    local selectedAddonName = self.addonList[index][NAME]
                    local selectedAddonTags = self.addonTags[selectedAddonName]
                    if alreadyTagged then
                        remove(tagName, selectedAddonTags)
                    else
                        add(tagName, selectedAddonTags)
                    end
                end

                self:Update()
                self:RefreshTagFilterChoices()
            end

            if alreadyTagged then
                removeTags[#removeTags+1] = {
                    label = tagName,
                    callback = selected and updateSelectedAddonsTags or updateThisAddonTags
                }
            else
                addTags[#addTags+1] = {
                    label = tagName,
                    callback = selected and updateSelectedAddonsTags or updateThisAddonTags
                }
            end

            -- AddCustomMenuItem(text, selected and updateSelectedAddonsTags or updateThisAddonTags)
        end

        if #addTags > 0 then
            AddCustomSubMenuItem(('Add tag%s'):format(selected and ' (|c00FF00to all selected|r)' or ''), addTags)
        end

        if #removeTags > 0 then
            AddCustomSubMenuItem(('Remove tag%s'):format(selected and ' (|c00FF00from all selected|r)' or ''), removeTags)
        end

        AddCustomMenuItem('Create a new tag', function()
            self:ShowCreateTagDialog()
        end)

        if select(5, ADDON_MANAGER:GetAddOnInfo(addonIndex)) then
            AddCustomMenuItem(LibCustomMenu.DIVIDER)
            AddCustomMenuItem('Select all active addons', function()
                self:SelectActive()
            end)
        end

        local dependentAddons = self.dependencies[addonName]
        if dependentAddons and next(dependentAddons) then
            AddCustomMenuItem('Turn off with dependants', function()
                ADDON_MANAGER:SetAddOnEnabled(addonIndex, false)
                for dependantAddonName in pairs(dependentAddons) do
                    local dependantAddonIndex = self.nameToIndex[dependantAddonName]
                    ADDON_MANAGER:SetAddOnEnabled(dependantAddonIndex, false)
                end
                self:Update()
            end)
        end

        if self.selectedAddons[addonIndex] then
            AddCustomMenuItem('Add selected to current preset', function()
                self:AddSelectedToCurrentPreset()
                self:Update()
            end)

            AddCustomMenuItem('Remove selected from current preset', function()
                self:RemoveSelectedFromCurrentPreset()
                self:Update()
            end)
        end

        ShowMenu(row)
    end

    local function onMouseDown(ctlr, button)
        if button == MOUSE_BUTTON_INDEX_RIGHT then
            showCustomMenu(ctlr)
        end
    end

    local postCreateCallback = function(rowControl)
		rowControl:SetHandler('OnMouseEnter', showTooltip)
        rowControl:SetHandler('OnMouseExit', ZO_Tooltips_HideTextTooltip)

        rowControl:SetHandler('OnMouseDown', onMouseDown)

        rowControl.hightlight = WINDOW_MANAGER:CreateControlFromVirtual('$(parent)Highlight', rowControl, 'ZO_ThinListHighlight')
        rowControl.hightlight:SetAlpha(0.3)
	end
    local postSetupCallback = function(rowControl, dataEntryData, scrollList)
		-- rowControl:GetNamedChild('Index'):SetText(rowControl.index)
		rowControl:GetNamedChild('Index'):SetText(rowControl.index - self.sectionsBefore[rowControl.dataEntry.typeId])
        -- TODO: brittle, redo with proper indicies

        -- TODO: extract, make funtion to update based on `data[COLUMN_IDX_CHECKBOX]`
        local selected = rowControl.dataEntry.data[COLUMN_IDX_CHECKBOX]
        rowControl.hightlight:SetHidden(not selected)
	end

    local WITH_HEADERS = true
    local myTable = Table(WITH_HEADERS)

    myTable:AddDataType(1, columns, 32, postCreateCallback, postSetupCallback)  -- dataType, list of columns, heigth
    myTable:SetMulticolumnSortingEnabled(true)
    myTable:SetDefaultSortingCriteria(
        COLUMN_IDX_TYPE,  ZO_SORT_ORDER_UP,
        COLUMN_IDX_STATE, ZO_SORT_ORDER_UP,
        COLUMN_IDX_TITLE, ZO_SORT_ORDER_UP
    )
    myTable:SetTiebreakers(
        COLUMN_IDX_TITLE, ZO_SORT_ORDER_UP,
        COLUMN_IDX_INDEX, ZO_SORT_ORDER_UP
    )

    myTable:AddDataType(2, columns, 32, postCreateCallback, postSetupCallback)
    myTable:AddDataType(3, columns, 32, postCreateCallback, postSetupCallback)

    local SECTION_HEADER_TYPE = 4
    local SECTION_MORE_INFO_TYPE = 5
    self.SECTION_HEADER_TYPE = SECTION_HEADER_TYPE
    self.SECTION_MORE_INFO_TYPE = SECTION_MORE_INFO_TYPE

    local function postCreateHeaderCallback(ctrl)
        ctrl:SetHandler('OnMouseDown', function()
            local data = ctrl.dataEntry.data
            self.rolledUpSections[data.typeId] = not self.rolledUpSections[data.typeId]
            self:Update()
        end)

        local label = ctrl:GetChild(1)
        label:SetMouseEnabled(true)
        -- ZO_SelectableLabel_OnInitialized(label)
        -- label:SetHandler('OnMouseEnter', ZO_SelectableLabel_OnMouseEnter)
        -- label:SetHandler('OnMouseExit', ZO_SelectableLabel_OnMouseExit)

        label:SetHandler('OnMouseEnter', function()
            label:SetColor(GetInterfaceColor(INTERFACE_COLOR_TYPE_TEXT_COLORS, INTERFACE_TEXT_COLOR_HIGHLIGHT))
        end)

        label:SetHandler('OnMouseExit', function()
            label:SetColor(GetInterfaceColor(INTERFACE_COLOR_TYPE_TEXT_COLORS, INTERFACE_TEXT_COLOR_NORMAL))
        end)

        ZO_PostHookHandler(ctrl, 'OnMouseEnter', function(...) ZO_PropagateHandlerFromControl(label, 'OnMouseEnter', ...) end)
        ZO_PostHookHandler(ctrl, 'OnMouseExit', function(...) ZO_PropagateHandlerFromControl(label, 'OnMouseExit', ...) end)
    end

    -- local function postSetupHeaderCallback(ctrl)
    --     local data = ctrl.dataEntry.data
    --     -- ctrl:SetText('Header '..data.typeId)
    --     ctrl:SetText(data.text)
    -- end

    local SectionHeaderLabel = Label({
        SetFont = {'ZoFontWinH3'},  -- ZoFontWinH2
        SetVerticalAlignment = {TEXT_ALIGN_CENTER},
        SetWrapMode = {TEXT_WRAP_MODE_ELLIPSIS},
        SetMaxLineCount = {1},
        SetColor = {GetInterfaceColor(INTERFACE_COLOR_TYPE_TEXT_COLORS, INTERFACE_TEXT_COLOR_NORMAL)},
    })

    myTable:AddDataType(
        SECTION_HEADER_TYPE,
        {
            Column('Text', 500, 42, SectionHeaderLabel),
        },
        36,
        postCreateHeaderCallback
        -- postSetupHeaderCallback
    )

    local SectionMoreInfoLabel = Label({
        SetFont = {'ZoFontChat'},
        SetVerticalAlignment = {TEXT_ALIGN_CENTER},
        SetWrapMode = {TEXT_WRAP_MODE_ELLIPSIS},
        SetMaxLineCount = {1},
        SetColor = {.6, .6, .6},
    })

    myTable:AddDataType(
        SECTION_MORE_INFO_TYPE,
        {
            Column('Text', 500, 64, SectionMoreInfoLabel),
        },
        28
    )

    myTable:SetSortComparator(function(left, right)
        local lGroup = left.data.typeId or left.typeId
        local rGroup = right.data.typeId or right.typeId

        if lGroup ~= rGroup then
            return lGroup < rGroup
        end

        local lIsHeader = left.typeId == SECTION_HEADER_TYPE
        local rIsHeader = right.typeId == SECTION_HEADER_TYPE
        if lIsHeader ~= rIsHeader then
            return lIsHeader
        end

        if lIsHeader then
            return false
        end

        local lIsMoreInfo = left.typeId == SECTION_MORE_INFO_TYPE
        local rIsMoreInfo = right.typeId == SECTION_MORE_INFO_TYPE
        if lIsMoreInfo ~= rIsMoreInfo then
            return not lIsMoreInfo
        end

        if lIsMoreInfo then
            return true
        end

        return myTable:DefaultSortCompare(left, right)
    end)

    local REPLACE = true
    local scrollControl = myTable:Create(self.listName, self.tlc, REPLACE)
    -- scrollControl:SetDimensions(600, 600)  -- now you can modify it as you want
    -- scrollControl:SetAnchor(CENTER)  -- and position

    self.scroll = myTable
end

function addon:ClearAddonSelection()
    local bttn = self.scroll.headerControls[1]:GetNamedChild('Button')
    bttn:SetState(BSTATE_NORMAL, false)

    for i in pairs(self.selectedAddons) do
        self.selectedAddons[i] = nil
    end
end

function addon:SelectActive()
    local data = ZO_ScrollList_GetDataList(self.scroll.scroll)

    for i = 1, #data do
        local addonIndex = data[i].data[COLUMN_IDX_INDEX]
        if addonIndex then
            if select(5, ADDON_MANAGER:GetAddOnInfo(addonIndex)) then
                self.selectedAddons[addonIndex] = true
            end
        end
    end

    self:Update()
end

function addon:AddSelectedToCurrentPreset()
    local data = ZO_ScrollList_GetDataList(self.scroll.scroll)
    local currentPreset = self:GetCurrentPreset()

    if not currentPreset then return end  -- TODO: create new preset or choose from existing

    for i = 1, #data do
        local data_ = data[i].data
        if not data_.typeId then
            -- local isChecked = data_[COLUMN_IDX_CHECKBOX]  -- TODO: check if data updated
            local addonIndex = data_[COLUMN_IDX_INDEX]
            local isChecked = self.selectedAddons[addonIndex]

            if isChecked then
                local addonName = ADDON_MANAGER:GetAddOnInfo(addonIndex)
                currentPreset[addonName] = true
                self.selectedAddons[addonIndex] = false  -- TODO: API to remove all selections?
            end
        end
    end
end

function addon:RemoveSelectedFromCurrentPreset()
    local data = ZO_ScrollList_GetDataList(self.scroll.scroll)
    local currentPreset = self:GetCurrentPreset()

    if not currentPreset then return end  -- TODO: create new preset or choose from existing

    for i = 1, #data do
        local data_ = data[i].data
        if not data_.typeId then
            -- local isChecked = data_[COLUMN_IDX_CHECKBOX]  -- TODO: check if data updated
            local addonIndex = data_[COLUMN_IDX_INDEX]
            local isChecked = self.selectedAddons[addonIndex]

            if isChecked then
                local addonName = ADDON_MANAGER:GetAddOnInfo(addonIndex)
                currentPreset[addonName] = nil
                self.selectedAddons[addonIndex] = false  -- TODO: API to remove all selections?
            end
        end
    end
end

function addon:InitializeTagFilter()
    local filterControl = self.tlc:GetNamedChild('HeadGroupFilter')

    local comboBox = ZO_ComboBox_ObjectFromContainer(filterControl)
    -- comboBox:SetSortsItems(false)
    comboBox:SetFont('ZoFontWinT1')
    comboBox:SetSpacing(4)
    comboBox:SetNoSelectionText('|cFF0000No Tags Selected|r')
    -- comboBox:SetMultiSelectionTextFormatter('<<1[$d Tag/$d Tags]>> Selected')

    function comboBox:RefreshSelectedItemText()
        if #self.m_selectedItemData > 0 then
            local tmp = {}

            for i = 1, #self.m_selectedItemData do
                local entry = self.m_selectedItemData[i]
                tmp[i] = entry.tag
            end

            self:SetSelectedItemText(table.concat(tmp, ', '))
        else
            self:SetSelectedItemText(self.noSelectionText)
        end
    end

    self.tagFilter = comboBox

    local function callback(newSelection)
        local temp = {}
        for i = 1, #newSelection do
            temp[newSelection[i]] = true
        end

        for tagName in pairs(self.tags) do
            self.selectedTags[tagName] = temp[tagName] or false
        end

        self:ClearAddonSelection()

        self:Update()
    end

    self.tagFilterCallback = callback

    self:RefreshTagFilterChoices()
end

function addon:InitializePresetControls()
    local IGNORE_CALLBACK = true

    local presets = self.tlc:GetNamedChild('HeadPresets')

    local createPreset = presets:GetNamedChild('CreateButton')
    local deletePreset = presets:GetNamedChild('DeleteButton')

    local deselectPreset = presets:GetNamedChild('DeselectButton')
    local editPreset = presets:GetNamedChild('EditButton')
    -- local editPreset = presets:GetNamedChild('EditButton')

    local function _setPresetButtonsHidden(hidden)
        deselectPreset:SetHidden(hidden)
        editPreset:SetHidden(hidden)
        deletePreset:SetHidden(hidden)
    end

    local comboBox = ZO_ComboBox_ObjectFromContainer(presets:GetNamedChild('Dropdown'))

    -- comboBox:SetSortsItems(false)
    comboBox:SetFont('ZoFontWinT1')
    comboBox:SetSpacing(4)

    local function _onPresetSelected(ctrl, entryName)
        self.chsv.presetName = entryName

        _setPresetButtonsHidden(false)

        self:Update()
    end

    local function _fillDropdown()
        for presetName in pairs(self.presets) do
            local ie = comboBox:CreateItemEntry(presetName, _onPresetSelected)
            comboBox:AddItem(ie)
        end
    end

    _fillDropdown()
    if self.chsv.presetName then
        comboBox:SetSelectedItemByEval(
            function(entry) return entry.name == self.chsv.presetName end,
            IGNORE_CALLBACK
        )

        _setPresetButtonsHidden(false)
    end


    local function _createPreset(presetName)
        if self.presets[presetName] then return end
        self.presets[presetName] = {}
        local ie = comboBox:CreateItemEntry(presetName, _onPresetSelected)
        comboBox:AddItem(ie)
        comboBox:SelectItem(ie)
    end

    local function _deselectPreset()
        self.chsv.presetName = nil

        comboBox:ClearItems()
        _fillDropdown()

        _setPresetButtonsHidden(true)

        self:Update()
    end

    local function _deletePreset(presetName)
        self.presets[presetName] = nil
        _deselectPreset()
    end

    deselectPreset:SetHandler('OnClicked', _deselectPreset)
    createPreset:SetHandler('OnClicked', function() ZO_Dialogs_ShowDialog(self.createPresetDialog) end)
    deletePreset:SetHandler('OnClicked', function()
        ZO_Dialogs_ShowDialog(self.deletePresetConfirmationDialog, { presetName = self.chsv.presetName })
    end)

    self.createPresetDialog = 'IMP_ImprovedAddonList_CREATE_PRESET_DIALOG'

    ZO_Dialogs_RegisterCustomDialog(self.createPresetDialog, {
        title = { text = 'Create Preset' },
        mainText = { text = 'Enter a new preset name:' },
        editBox = {
            maxInputCharacters = 64,
        },
        buttons = {
            [1] = {
                text = SI_DIALOG_ACCEPT,
                callback = function(dialog)
                    local newPreset = ZO_Dialogs_GetEditBoxText(dialog)
                    if not newPreset or newPreset == '' then return end

                    _createPreset(newPreset)
                end,
            },
            [2] = { text = SI_DIALOG_CANCEL },
        },
    })

    self.deletePresetConfirmationDialog = 'IMP_ImprovedAddonList_DELETE_PRESET_CONFIRMATION_DIALOG'

    ZO_Dialogs_RegisterCustomDialog(self.deletePresetConfirmationDialog, {
        title = { text = 'Preset Deletion Confirmation' },
        mainText = {
            text = function(dialog)
                local data = dialog.data
                return ('Do you want to delete "%s" preset?'):format(data.presetName)
            end
        },
        -- editBox = {
        --     maxInputCharacters = 64,
        -- },
        buttons = {
            [1] = {
                text = SI_DIALOG_CONFIRM,
                callback = function(dialog)
                    local data = dialog.data
                    _deletePreset(data.presetName)
                end,
            },
            [2] = { text = SI_DIALOG_CANCEL },
        },
    })

    -- function()
    --     local presetName = self.chsv.presetName

    --     if comboBox:GetSelectedItemData().name ~= presetName then
    --         error(('Mismatch while deleting preset: UI - %s, internal - %s')
    --         :format(comboBox:GetSelectedItemData().name, presetName))
    --     end

    --     _deletePreset(presetName)
    -- end
end

local ERROR_STATE = {
    [ADDON_STATE_DEPENDENCIES_DISABLED] = true,
    [ADDON_STATE_ERROR_STATE_UNABLE_TO_LOAD] = true,
    [ADDON_STATE_VERSION_MISMATCH] = true,

    -- * ADDON_STATE_DISABLED
    -- * ADDON_STATE_ENABLED
    -- * ADDON_STATE_NO_STATE
    -- * ADDON_STATE_TOC_LOADED
}

local IGNORE_CALLBACK = true
function addon:RefreshTagFilterChoices()
    local comboBox = self.tagFilter

    comboBox:ClearItems()

    local function onFilterChanged(comboBox_, entryText, entry)
        local newFilters = {}

        for _, itemData in ipairs(comboBox_.m_selectedItemData) do
            table.insert(newFilters, itemData.tag)
        end

        self.tagFilterCallback(newFilters)
    end

    -- TODO: clear instead
    local tmp = {}
    self.tagStats = tmp
    for tag in pairs(self.tags) do
        tmp[tag] = {0, 0, 0}
    end

    for addonName, addonIndex in pairs(self.nameToIndex) do
        local tags = self.addonTags[addonName]

        local enabled, state = select(5, ADDON_MANAGER:GetAddOnInfo(addonIndex))
        for i = 1, #tags do
            local tag = tags[i]
            if tmp[tag] then
                tmp[tag][1] = tmp[tag][1] + 1

                if enabled then  -- TODO: extract addon status resolution
                    if state == ADDON_STATE_ENABLED then  -- TODO: is it enough to see if addon works?
                        tmp[tag][2] = tmp[tag][2] + 1
                    else
                        tmp[tag][3] = tmp[tag][3] + 1
                    end
                end
            end
        end
    end

    local function ShowItemTooltip(ctrl)
        local offsetX = ctrl:GetParent():GetLeft() - ctrl:GetLeft() - 5
        InitializeTooltip(InformationTooltip, ctrl, RIGHT, offsetX, 0, LEFT)

        local menuIndex = ctrl.menuIndex
        local tagName = self.tagFilter.m_sortedItems[menuIndex].tag

        local stats = self.tagStats[tagName]
        local text
        if stats[3] > 0 then
            text = ('|cFFFFFF%d|r enabled out of |cFFFFFF%d|r total, |cFFFFFF%d|r error(s)'):format(stats[2], stats[1], stats[3])
        else
            text = ('|cFFFFFF%d|r enabled out of |cFFFFFF%d|r total'):format(stats[2], stats[1])
        end

        -- InformationTooltip:AddLine(text)
        InformationTooltip:AddLine(text, '', ZO_TOOLTIP_DEFAULT_COLOR:UnpackRGB())

        -- ZO_Tooltips_ShowTextTooltip(ctrl, LEFT, text)
    end

    local function HideItemTooltip()
        -- ZO_Tooltips_HideTextTooltip()
        ClearTooltip(InformationTooltip)
    end

    for tagName in pairs(self.tags) do
        local itemName
        if tmp[tagName][3] > 0 then
            itemName = ('%s (%d/%d, |cFFA500%d%s|r)'):format(tagName, tmp[tagName][2], tmp[tagName][1], tmp[tagName][3], zo_iconFormatInheritColor('/esoui/art/miscellaneous/eso_icon_warning.dds', 24, 24))
        else
            itemName = ('%s (%d/%d)'):format(tagName, tmp[tagName][2], tmp[tagName][1])
        end

        local item = comboBox:CreateItemEntry(itemName, onFilterChanged)
        item.tag = tagName

        comboBox:SetItemOnEnter(item, ShowItemTooltip)
        comboBox:SetItemOnExit(item, HideItemTooltip)

        comboBox:AddItem(item)

        if self.selectedTags[tagName] then
            comboBox:SelectItem(item, IGNORE_CALLBACK)
        end
    end

    -- for tagName, tagSelected in pairs(self.selectedTags) do
    --     if tagSelected then
    --         comboBox:SetSelectedItemByEval(function(item)
    --             return item.name == tagName
    --         end, true)
    --     end
    -- end
end

function addon:InitializeShowLibraryCheckbox()
    local checkbox = self.tlc:GetNamedChild('HeadShowLibrariesButton')

    ZO_CheckButton_SetLabelText(checkbox, zo_iconFormat('/esoui/art/menubar/gamepad/gp_playermenu_icon_lorelibrary.dds', 24, 24)..' Show Libraries')
    ZO_CheckButton_SetCheckState(checkbox, self.chsv.showLibraries)
    ZO_CheckButton_SetToggleFunction(checkbox, function(ctrl, checked)
        self.chsv.showLibraries = checked
        self:Update()
    end)
end

function addon:InitializeSearch()
    local function OnSearchTextChanged(editBox)
        local newText = string.lower(editBox:GetText())

        if newText == self.filters.searchText then return end

        self.filters.searchText = newText
        -- self.dirty = true

        self:ClearAddonSelection()

        self:Update()  -- TODO: throttling?
    end

    self.searchBox:SetDefaultText('Enter Addon or Author name')  -- TODO: i18n
    self.searchBox:SetHandler('OnTextChanged',  OnSearchTextChanged)

    self.searchBox:SetHandler('OnEffectivelyShown', function(self_) self_:TakeFocus() end)
end

local function containsAny(iterable, hashMap)
    for i = 1, #iterable do
        if hashMap[iterable[i]] ~= nil then return true end
    end
end

local SECTION_STATS_TEMPLATE_STRING = ' (%d/%d)'
function addon:Update()
    -- local data = {}
    local data = self.scroll:GetDataList()

    local tmp = {}
    self.sectionStats = tmp

    local searchText = self.filters.searchText

    local atLeastOneTagSelected = false
    for _, selected in pairs(self.selectedTags) do
        if selected then
            atLeastOneTagSelected = true
            break
        end
    end

    local currentPreset = self:GetCurrentPreset()
    local presetName = self.chsv.presetName
    -- local presetName = 'TEST'

    local includedStats = {0, 0, 0}

    local visibleTags = {}
    local showLibraries = self.chsv.showLibraries
    local section1, section2, section3
    local function addAddon(index)
        local addonData = self.addonList[index]
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(index)

        local typeId
        if isLibrary then
            typeId = 3
            section3 = true
        elseif currentPreset and currentPreset[name] then
            typeId = 1
            section1 = true
        else
            typeId = 2
            section2 = true
        end

        if not tmp[typeId] then
            tmp[typeId] = {0, 0}
        end

        tmp[typeId][1] = tmp[typeId][1] + 1
        if enabled then
            tmp[typeId][2] = tmp[typeId][2] + 1
        end

        if self.rolledUpSections[typeId] then return end

        -- local ltitle = string.lower(title)

        -- df('Title: %s, serachText: %s, found: %s', title, searchText, tostring(string.find(ltitle, searchText)))

        local thisAddonTags = self.addonTags[name]

        ZO_ClearTable(visibleTags)
        for i = 1, #thisAddonTags do
            local tag = thisAddonTags[i]
            if self.tags[tag] ~= nil then
                visibleTags[#visibleTags+1] = tag
            end
        end
        table.sort(visibleTags)
        local addonTagsText = #visibleTags == 0 and '-' or table.concat(visibleTags, ', ')

        local shouldShow = false
        if atLeastOneTagSelected then
            for i = 1, #visibleTags do
                local tag = visibleTags[i]
                if self.tags[tag] ~= nil and self.selectedTags[tag] then
                    shouldShow = true
                    break
                end
            end
        else
            shouldShow = #visibleTags == 0
        end

        -- TODO: remove early exit if I ever decide to return to `grayedOut` rework
        if not shouldShow then return end

        -- if isLibrary and not showLibraries then
        --     return
        -- end

        local grayedOut = false
        if searchText then
            if not string.find(addonData.searchText, searchText) then
                return
            else
                -- TODO: show other results at the bottom; create second table type?
                -- grayedOut = not shouldShow
                if not shouldShow then return end
            end
        else
            if not shouldShow then return end
        end

        local finalTitle, finalAuthor, finalTags
        if grayedOut then
            finalTitle = ('|cBBBBBB%s|r'):format(addonData.clearTitle)
            finalAuthor = ('|cBBBBBB%s|r'):format(author)
            finalTags = ('|cBBBBBB%s|r'):format(addonTagsText)
        else
            finalTitle = addonData.clearTitle
            finalAuthor = author
            finalTags = addonTagsText
        end

        local selected = self.selectedAddons[index]

        data[#data+1] = ZO_ScrollList_CreateDataEntry(
            typeId,
            {
                selected,
                index,
                __getState(enabled, state),
                finalTitle,
             -- finalAuthor,  -- TODO: can save to addonData data which will never change to avoid calls
                isLibrary and 1 or 0,
                finalTags,
            }
        )

        includedStats[typeId] = includedStats[typeId] + 1

        --[[
        data[#data+1] = {
            index,
            __getState(addonData[ENABLED], addonData[STATE]),
            addonData[TITLE],  -- TODO: pass title without colors, but replace afterwards
            addonData[AUTHOR],
            addonData[IS_LIBRARY] and 1 or 0,
            addonData[NUM_DEPENDENCIES],
        }
        --]]
    end

    self.scroll:Clear()

    for a = 1, #self.addonList do
        addAddon(a)
    end

    local function _f(...)
        local counter = 0
        local output = {...}
        for i = 1, #output do
            if output[i] then
                counter = counter + 1
            end
            output[i] = counter
        end

        return output
    end

    self.sectionsBefore = _f(section1, section2, section3)  -- TODO: rework

    local function _addRollUpDownIcon(section, text)
        local icon
        if self.rolledUpSections[section] then
            icon = zo_iconFormatInheritColor('/esoui/art/buttons/gamepad/gp_plus.dds', 16, 16)
        else
            icon = zo_iconFormatInheritColor('/esoui/art/buttons/gamepad/gp_minus.dds', 16, 16)
        end

        return icon..' '..text
    end

    local function _addFilteredOutInfo(section)
        if self.rolledUpSections[section] then return end

        local hidden = self.sectionStats[section][1] - includedStats[section]
        if hidden > 0 then
            data[#data+1] = ZO_ScrollList_CreateDataEntry(self.SECTION_MORE_INFO_TYPE, {hidden..' addon(s) filtered out', typeId = section})

            if self.sectionsBefore[section+1] then
                self.sectionsBefore[section+1] = self.sectionsBefore[section+1] + 1
            end
        end
    end

    local text
    if section1 then
        if currentPreset then
            -- text = ('%s Preset Add-ons'):format(presetName)
            -- text = 'Current Preset Add-ons'
            text = ('Current Preset [%s] Add-ons'):format(presetName)
        end

        text = _addRollUpDownIcon(1, text)
        text = text..SECTION_STATS_TEMPLATE_STRING:format(self.sectionStats[1][2], self.sectionStats[1][1])

        data[#data+1] = ZO_ScrollList_CreateDataEntry(self.SECTION_HEADER_TYPE, {text, isHeader = true, typeId = 1})  -- TODO: isHeader not used atm

        _addFilteredOutInfo(1)
    end

    if section2 then
        if currentPreset then
            text = ('Not in Current Preset'):format(presetName)
        else
            text = 'Add-ons'
        end

        text = _addRollUpDownIcon(2, text)
        text = text..SECTION_STATS_TEMPLATE_STRING:format(self.sectionStats[2][2], self.sectionStats[2][1])

        data[#data+1] = ZO_ScrollList_CreateDataEntry(self.SECTION_HEADER_TYPE, {text, isHeader = true, typeId = 2})

        _addFilteredOutInfo(2)
    end

    if section3 then
        -- TODO: isHeader not used atm
        -- TODO: create header once
        -- TODO: make special Table API to create headers like this

        text = 'Libraries'
        text = _addRollUpDownIcon(3, text)
        text = text..SECTION_STATS_TEMPLATE_STRING:format(self.sectionStats[3][2], self.sectionStats[3][1])

        data[#data+1] = ZO_ScrollList_CreateDataEntry(self.SECTION_HEADER_TYPE, {text, isHeader = true, typeId = 3})

        _addFilteredOutInfo(3)
    end

    -- self.scroll:Update(1, data)

    self.scroll:Commit()
end

function addon:CheckIfDependencyInUse(dependencyName)
    local usedBy = {}
    local addonsUsingIt = self.dependencies[dependencyName]

    for addonName in pairs(addonsUsingIt) do
        local addonIndex = self.nameToIndex[addonName]
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(addonIndex)
        if enabled then
            usedBy[#usedBy+1] = name
            -- df('%d dependency of %s (%s) is used by %s. Can`t turn off.', depIndex, name_, depName, name)
        end
    end

    df('%s used by %d addons (%s)', dependencyName, #usedBy, table.concat(usedBy, ', '))

    return #usedBy > 0
end

function addon:CheckIfLibrariesCanBeTurnedOff(addonIndex)
    local name_ = ADDON_MANAGER:GetAddOnInfo(addonIndex)
    df('Addon: %s', name_)

    local numDeps = ADDON_MANAGER:GetAddOnNumDependencies(addonIndex)
    for depIndex = 1, numDeps do
        local depName, exists, active, minVersion, version, depIsLibrary = ADDON_MANAGER:GetAddOnDependencyInfo(addonIndex, depIndex)
        local inUse = self:CheckIfDependencyInUse(depName)

        if depIsLibrary and not inUse then
            local dependencyAddonIndex = self.nameToIndex[depName]
            ADDON_MANAGER:SetAddOnEnabled(dependencyAddonIndex, false)
            df('%s is not in use, can turn off.', depName)
        else
            df('%s is in use, can\'t turn off.', depName)
        end
    end

    -- self:Update()
end

function addon:CheckIfLibrariesShouldBeTurnedOn(addonIndex)
    local addonName = ADDON_MANAGER:GetAddOnInfo(addonIndex)
    df('Addon: %s', addonName)

    local numDeps = ADDON_MANAGER:GetAddOnNumDependencies(addonIndex)
    for depIndex = 1, numDeps do
        local depName, exists, active, minVersion, version, depIsLibrary = ADDON_MANAGER:GetAddOnDependencyInfo(addonIndex, depIndex)
        -- if addonName ~= depName then
        local dependencyAddonIndex = self.nameToIndex[depName]
        if not active then
            ADDON_MANAGER:SetAddOnEnabled(dependencyAddonIndex, true)
            df('%s turned on', depName)
        else
            df('%s is already active', depName)
        end

        if not self.changes[dependencyAddonIndex] then
            self.changes[dependencyAddonIndex] = {
                initial = self.addonList[dependencyAddonIndex].initial
            }
        end
        self.changes[dependencyAddonIndex].new = active
        -- end
    end

    -- self:Update()
end

-- esoui\pregameandingame\addons\gamepad\zo_addonmanager_gamepad.lua, line 781
-- reimplemented, should remove `|r` too now
local function StripText(text)
    return text:gsub('|c%x%x%x%x%x%x(.-)|r', '%1')
end

function addon:GetNumChanges()
    local counter = 0

    for addonIndex, state in pairs(self.changes) do
        if state.initial ~= state.new then
            counter = counter + 1
        end
    end

    return counter
end

local DEFAULTS_ACCOUNT_WIDE = {
    tags = {
        ['new'] = true,
    },
    addonTags = {},
    presets = {},
}

local DEFAULTS_CHARACTER_SPECIFIC = {
    selectedTags = {
        ['new'] = true,
    },
    showLibraries = false,
}

function addon:Initialize()
    self.awsv = ZO_SavedVars:NewAccountWide('ImprovedAddonsListSV', 1, nil, DEFAULTS_ACCOUNT_WIDE)
    self.chsv = ZO_SavedVars:New('ImprovedAddonsListSV', 3, nil, DEFAULTS_CHARACTER_SPECIFIC)

    self.groups = self.awsv.groups

    self.tags = self.awsv.tags
    self.addonTags = self.awsv.addonTags

    self.selectedTags = self.chsv.selectedTags

    local addonList = {}
    local dependencies = {}
    local nameToIndex = {}

    local numAddons = ADDON_MANAGER:GetNumAddOns()
    for addonIndex = 1, numAddons do
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(addonIndex)

        if not self.addonTags[name] then
            self.addonTags[name] = {'new'}
        end

        -- local addonGroupId = self.addonGroup[name] or 1
        local addonData = {
            [NAME] = name,
            [TITLE] = title,
            searchText = string.lower(('%s|%s|%s'):format(name, title, author)),  -- TODO: description?,
            clearTitle = StripText(title),
            initial = enabled,
            version = ADDON_MANAGER:GetAddOnVersion(addonIndex),
            -- groupId = addonGroupId,
        }

        addonList[addonIndex] = addonData

        local numDeps = ADDON_MANAGER:GetAddOnNumDependencies(addonIndex)
        for depIndex = 1, numDeps do
            local depName, exists, active, minVersion, version, depIsLibrary = ADDON_MANAGER:GetAddOnDependencyInfo(addonIndex, depIndex)
            if not dependencies[depName] then
                dependencies[depName] = {}
            end
            dependencies[depName][name] = true
        end

        nameToIndex[name] = addonIndex
    end
    self.addonList = addonList
    self.dependencies = dependencies
    self.nameToIndex = nameToIndex

    self.changes = {}
    ZO_PostHook(ADDON_MANAGER, 'SetAddOnEnabled', function(am, addonIndex, enabled)
        if not self.changes[addonIndex] then
            self.changes[addonIndex] = {
                initial = self.addonList[addonIndex].initial,
            }
        end
        self.changes[addonIndex].new = enabled

        df('Num total changes: %d', self:GetNumChanges())
    end)

    self.tlc = IMP_ImprovedAddonList
    self.listName = 'ScrollList'
    self:CreateTable()

    self.selectedAddons = {}

    self.searchBox = self.tlc:GetNamedChild('HeadSearchContainerSearchBox')
    self.filters = {}
    self:InitializeSearch()

    self.switchButton = self.tlc:GetNamedChild('TurnAllOff')
    self:SetButtonState(not self:GetNotWhitelistAddonsActive())

    self:InitializeTagFilter()

    -- self:InitializeShowLibraryCheckbox()

    self.presets = self.awsv.presets
    self:InitializePresetControls()

    self:ReplaceMainMenuEntry()

    self.rolledUpSections = {
        [3] = true,
    }

    self:Update()

    self:RefreshKeybinds()

    self:CreateSettings()
    self:RegisterCreateTagDialog()
end

local DUMMY_PRESET = {['ImprovedPvPUI'] = true}
function addon:GetCurrentPreset()
    return self.awsv.presets[self.chsv.presetName]
    -- return DUMMY_PRESET
end

function addon:SetCurrentPreset(presetName)
    if not self.awsv.presets[presetName] then return end
    self.chsv.presetName = presetName
end

function addon:ReplaceMainMenuEntry()
    IMPROVED_ADDONS_FRAGMENT = ZO_FadeSceneFragment:New(self.tlc)
    IMPROVED_ADDONS_FRAGMENT:RegisterCallback('StateChange', function(oldState, newState)
        if newState == SCENE_FRAGMENT_SHOWING then
            PushActionLayerByName('Addons')
        elseif newState == SCENE_FRAGMENT_HIDING then
            RemoveActionLayerByName('Addons')
        end
    end)

    ZO_PreHook(SCENE_MANAGER, 'AddFragment', function(sceneManager, fragment)
        if fragment == ADDONS_FRAGMENT then
            SCENE_MANAGER:AddFragment(IMPROVED_ADDONS_FRAGMENT)
            return true
        end
    end)

    ZO_PreHook(SCENE_MANAGER, 'RemoveFragment', function(sceneManager, fragment)
        if fragment == ADDONS_FRAGMENT then
            SCENE_MANAGER:RemoveFragment(IMPROVED_ADDONS_FRAGMENT)
            return true
        end
    end)
end

-- adopted from esoui\pregameandingame\addons\zo_addonmanager.lua
function addon:RefreshKeybinds()
    local primaryKeybindDescriptor =
    {
        keybind = 'ADDONS_PANEL_PRIMARY',
        name = function()
            if HasAgreedToEULA(EULA_TYPE_ADDON_EULA) then
                return ('%s (%d changes total)'):format(GetString(SI_ADDON_MANAGER_RELOAD), self:GetNumChanges())
            else
                return GetString(SI_ADDON_MANAGER_VIEW_EULA)
            end
        end,
        enabled = function()
            if HasAgreedToEULA(EULA_TYPE_ADDON_EULA) then
                return self:GetNumChanges() > 0
            end

            return true
        end,
        callback = function()
            if HasAgreedToEULA(EULA_TYPE_ADDON_EULA) then
                ReloadUI('ingame')
            else
                CALLBACK_MANAGER:FireCallbacks('ShowAddOnEULAIfNecessary')
            end
        end,
    }

    local primaryButton = self.tlc:GetNamedChild('PrimaryButton')
    primaryButton:SetKeybindButtonDescriptor(primaryKeybindDescriptor)

    self:UpdateKeybindButton(primaryButton, primaryKeybindDescriptor)

    -- self:RefreshSavedKeybindsLabel()
end

-- adopted from esoui\pregameandingame\addons\zo_addonmanager.lua
function addon:UpdateKeybindButton(keybindButton, descriptor)
    local visible = descriptor.visible or true
    if type(visible) == 'function' then
        visible = visible()
    end

    keybindButton:SetHidden(not visible)

    local enabled = descriptor.enabled or true
    if type(enabled) == 'function' then
        enabled = enabled()
    end

    keybindButton:SetEnabled(enabled)
end

local WHITESLIST = {
    ['ImprovedAddonList'] = true,
    ['LibScrollList'] = true,
    ['LibCustomMenu'] = true,
}
function addon:SwitchAddonsState()
    local addonsNotFromWhiteListEnabled = false

    local numAddons = ADDON_MANAGER:GetNumAddOns()
    for addonIndex = 1, numAddons do
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(addonIndex)
        if enabled then
            if not WHITESLIST[name] then
                ADDON_MANAGER:SetAddOnEnabled(addonIndex, false)
                addonsNotFromWhiteListEnabled = true
            end
        end
    end

    if not addonsNotFromWhiteListEnabled then
        for addonIndex = 1, numAddons do
            ADDON_MANAGER:SetAddOnEnabled(addonIndex, true)
        end
    end

    self:SetButtonState(addonsNotFromWhiteListEnabled)

    self:Update()
end

function addon:SetButtonState(allOff)
    if allOff then
        self.switchButton:SetText('Global ON')
    else
        self.switchButton:SetText('Global OFF')
    end
end

-- TODO: optimize, check on load instead
function addon:GetNotWhitelistAddonsActive()
    local numAddons = ADDON_MANAGER:GetNumAddOns()
    for addonIndex = 1, numAddons do
        local name, title, author, description, enabled, state, isOutOfDate, isLibrary = ADDON_MANAGER:GetAddOnInfo(addonIndex)
        if enabled then
            if not WHITESLIST[name] then
                return true
            end
        end
    end

    return false
end

function addon:RegisterCreateTagDialog()
    self.createTagDialog = 'IMP_ImprovedAddonList_CREATE_TAG_DIALOG'

    ZO_Dialogs_RegisterCustomDialog(self.createTagDialog, {
        title = { text = 'Create Tag' },
        mainText = { text = 'Enter a new tag name:' },
        editBox = {
            maxInputCharacters = 64,
        },
        buttons = {
            [1] = {
                text = SI_DIALOG_ACCEPT,
                callback = function(dialog)
                    local newTag = ZO_Dialogs_GetEditBoxText(dialog)
                    if not newTag or newTag == '' then return end

                    if self.tags[newTag] then return end
                    self.tags[newTag] = true

                    self:RefreshTagFilterChoices()
                    self:RefreshDeleteTagChoices()

                    self:Update()
                end,
            },
            [2] = { text = SI_DIALOG_CANCEL },
        },
    })
end

function addon:ShowCreateTagDialog()
    ZO_Dialogs_ShowDialog(self.createTagDialog)
end

function addon:CreateSettings()
    local LAM = LibAddonMenu2

    local panelData = {
        type    = 'panel',
        name    = 'Improved Addon List',
        author  = '@imPDA',
        version = '1.0',
    }

    local tagToDelete

    local optionsData = {
        {
            type    = 'dropdown',
            name    = 'Tag to delete:',
            -- width   = 'half',
            choices = self:GetEditableChoices(),
            getFunc = function() return tagToDelete end,
            setFunc = function(value) tagToDelete = value end,
            reference = 'IMP_ImprovedAddonList_DeleteTagDropdown',
        },
        {
            type    = 'button',
            name    = 'Delete tag',  -- TODO: confirmation dialog
            -- width   = 'half',
            func    = function()
                if not tagToDelete then return end

                self.tags[tagToDelete] = nil
                self.selectedTags[tagToDelete] = nil
                tagToDelete = nil

                self:RefreshDeleteTagChoices()
                self:RefreshTagFilterChoices()

                self:Update()
            end,
        },
        {
            type    = 'button',
            name    = '+ Create a new tag',
            -- width   = 'half',
            func    = function()
                self:ShowCreateTagDialog()
            end,
        },
    }

    local panelName = 'IMP_ImprovedAddonList_SettingsPanel'
    local myPanel = LAM:RegisterAddonPanel(panelName, panelData)
    LAM:RegisterOptionControls(panelName, optionsData)

    CALLBACK_MANAGER:RegisterCallback('LAM-PanelOpened', function(panel)
        if panel ~= myPanel then return end
        self:RefreshDeleteTagChoices()
    end)
end

function addon:GetEditableChoices()
    local choices = {}

    for tagName in pairs(self.tags) do
        if tagName ~= 'new' then
            choices[#choices+1] = tagName
        end
    end

    return choices
end

function addon:RefreshDeleteTagChoices()
    if not IMP_ImprovedAddonList_DeleteTagDropdown then return end
    IMP_ImprovedAddonList_DeleteTagDropdown:UpdateChoices(self:GetEditableChoices())
end


local function OnAddonLoaded(_, addonName)
    if addonName ~= addon.name then return end
    EVENT_MANAGER:UnregisterForEvent(EVENT_NAMESPACE, EVENT_ADD_ON_LOADED)

    addon:Initialize()

    IMP_GLOBAL_TEST = addon
end

EVENT_MANAGER:RegisterForEvent(EVENT_NAMESPACE, EVENT_ADD_ON_LOADED, OnAddonLoaded)

function IMP_ImprovedAddonList_SwitchAddonsState()
    addon:SwitchAddonsState()
end
-- TODO: dirty