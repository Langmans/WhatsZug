---@meta
-- Other addons' APIs the addon uses when they are installed: only what it calls.

---_DebugLog's API.
---@class DLAPI
---@field DebugLog fun(tab: string, pattern: string, ...: string)

---@type DLAPI?
DLAPI = nil

---What ElvUI's Toolkit puts on every frame.
---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: string)

---@class ElvUIFontString: FontString
---@field FontTemplate fun(self: ElvUIFontString, font: string?, size: number?)

---@class ElvUISkins
---@field HandleCloseButton fun(self: ElvUISkins, button: Button)
---@field HandleEditBox fun(self: ElvUISkins, box: EditBox)

---@class ElvUIEngine
---@field media { rgbvaluecolor: number[] }
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins

---@type ElvUIEngine[]?
ElvUI = nil
