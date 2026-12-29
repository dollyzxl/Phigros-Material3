--[[
    Material You for Phigros++  ·  Material Design 3 theme
    =====================================================
    把 Phigros++ 的菜单界面套上 Material Design 3（深色）配色、大圆角卡片与
    状态层。只改外观，不碰判定、计分、存档与 replay。

    三层适配：
      1. 包装 phigrospp.ui 的绘制原语（bar / tappable / text），Phigros++ 自建
         界面（多人、好友、编辑器、PhiZone、Mods 目录、设置、弹窗……）以及所有
         使用官方 UI kit 的 mod 自动生效。
      2. 场景扫描器兜底：处理其他 mod / 游戏原生的纯色 uGUI 底板（实验性）。
      3. 暴露 _G.MD3 API 与 "md3:ready" / "md3:changed" 事件，供其他 mod 主动适配。

    所有对 Unity 对象的修改都会记录，关闭开关或重载时还原；任何一步失败都被
    隔离，绝不把异常抛回 Phigros++ 核心界面。

    作者：（你的名字）  许可：MIT
--]]

local MD3_VERSION = "1.2.0"
local TAB = "Material You" -- 品牌名，不翻译

local UE = CS.UnityEngine

-- ============================================================================
-- 国际化（默认 English；可在设置切到简体中文或跟随游戏）
-- ============================================================================

local LANG_FILE = phigrospp.root .. "/md3-language.txt"
local LANG_LABEL = "Language / 语言"
local LANG_CHOICES = { "English", "简体中文", "Auto / Follow game" }

local function readLangPref()
    local ok, data = pcall(phigrospp.read, LANG_FILE)
    if ok and type(data) == "string" then
        local v = data:match("^%s*(%w+)")
        if v == "en" or v == "zh" or v == "auto" then return v end
    end
    return "en" -- 默认英语
end

local function gameLanguage()
    local g = "english"
    pcall(function() g = language() end)
    if type(g) == "string" and g:find("chinese") then return "zh" end
    return "en"
end

local LANG_PREF = readLangPref()
local LANG = LANG_PREF == "auto" and gameLanguage() or LANG_PREF

local SEED_IDS = { "baseline", "phigros", "pink", "green", "orange" }
local RADIUS_IDS = { "off", "compact", "standard", "round" }
local RADIUS_VALUES = { 0, 12, 20, 28 }

local STRINGS = {
    en = {
        catLook = "Appearance",
        catCompat = "Compatibility & scanning",
        catTools = "Tools",
        language = "Language / 语言",
        enabled = "Enable Material You theme",
        enabledHint = "Restores changed UI when off. Changes are fullest after switching screens.",
        seed = "Color scheme",
        seedOptions = { "M3 Purple (default)", "Phigros Cyan", "Pink", "Green", "Orange" },
        radius = "Corner radius",
        radiusOptions = { "Off (keep slanted shape)", "Compact 12", "Standard 20", "Rounded 28" },
        alpha = "Card opacity",
        alphaHint = "Lower shows more cover art; higher looks closer to native M3 cards.",
        outline = "Card outline",
        outlineHint = "Adds a thin M3 outlineVariant border (experimental).",
        tabs = "Theme bottom tab bar",
        tabsHint = "Shows a Material 3 pill behind the selected settings tab. It only adds a non-raycast decoration and never changes the transparent hit areas; turn off to remove it.",
        kit = "Skin Phigros++ screens and UI-kit mods",
        kitHint = "Wraps the official UI components, so rooms, friends, editor, mod catalog and mods using the UI kit follow the theme.",
        scan = "Scan other surfaces (experimental)",
        scanHint = "Off by default. Conservatively rounds large plain container panels of non-UI-kit mods. Transparent button hit areas, tabs, sliders and Phigros++ screens are never recolored. Use “Rescan now” to run once.",
        interval = "Scan interval",
        seconds = "s",
        inSong = "Pause scanning during songs",
        inSongHint = "Skips the Level gameplay scene entirely to protect frame rate and note appearance.",
        font = "Use system sans-serif font (experimental)",
        fontHint = "Replaces menu text with the system sans-serif. Turn off and reopen the UI if glyphs are missing.",
        rescan = "Rescan current screen now",
        dump = "Export current UI hierarchy (for feedback)",
        reset = "Restore all changes",
        reload = "Reload mods",
        docs = "Phigros++ Mod API docs",
        previewSub = "Dynamic color · rounded cards · works alongside other mods",
        scanDone = "Scan complete, nodes handled: ",
        dumpSaved = "UI hierarchy exported: ",
        resetDone = "Restored. Toggle the theme off/on or switch screens to apply again.",
        langSaved = "Language saved. Press “Reload mods” (or restart the game) to apply.",
        reloaded = "Reloading mods…",
        loadError = "[MD3] Theme load error, see log tag [MD3]",
    },
    zh = {
        catLook = "外观",
        catCompat = "兼容与扫描",
        catTools = "工具",
        language = "Language / 语言",
        enabled = "启用 Material You 主题",
        enabledHint = "关闭后还原已修改的界面；切换场景后效果最完整。",
        seed = "配色方案",
        seedOptions = { "M3 紫（默认）", "Phigros 青", "粉", "绿", "橙" },
        radius = "圆角大小",
        radiusOptions = { "关闭（保留斜切）", "紧凑（12）", "标准（20）", "圆润（28）" },
        alpha = "卡片不透明度",
        alphaHint = "越低越能透出背景插画，越高越接近原生 M3 卡片。",
        outline = "卡片描边",
        outlineHint = "在卡片边缘叠加 M3 outlineVariant 细描边（实验）。",
        tabs = "美化底部标签栏",
        tabsHint = "在当前选中的设置标签后显示 M3 胶囊指示；只新增不拦截点击的装饰，不改动透明热区，关闭即移除。",
        kit = "适配 Phigros++ 界面与 UI kit mod",
        kitHint = "包装官方界面组件，多人/好友/编辑器/Mods 目录及使用 UI kit 的 mod 自动生效。",
        scan = "扫描其他底板（实验性）",
        scanHint = "默认关闭。仅保守处理未使用 UI kit 的 mod 的大型纯色容器底板；透明按钮热区、标签栏、滑块与 Phigros++ 界面绝不会被改色。可用“立即重新扫描”手动执行一次。",
        interval = "扫描间隔",
        seconds = "秒",
        inSong = "打歌时停用扫描",
        inSongHint = "在 Level 打歌场景完全跳过，避免影响帧率与 note 观感。",
        font = "使用系统无衬线字体（实验性）",
        fontHint = "把菜单文字换成系统 sans-serif；若出现缺字请关闭并重启界面。",
        rescan = "立即重新扫描当前界面",
        dump = "导出当前界面层级（反馈用）",
        reset = "还原所有改动",
        reload = "重载 mod",
        docs = "Phigros++ Mod 开发文档",
        previewSub = "动态配色 · 大圆角卡片 · 与其他 mod 共存",
        scanDone = "扫描完成，处理节点 ",
        dumpSaved = "层级已导出：",
        resetDone = "已还原修改；重新开关主题或切换场景可再次应用。",
        langSaved = "语言已保存，点击“重载 mod”（或重启游戏）后生效。",
        reloaded = "正在重载 mod…",
        loadError = "[MD3] 主题加载出错，详见日志 [MD3]",
    },
}

local T = STRINGS[LANG] or STRINGS.en

-- 在当前/英语/中文选项表里找到某个 choice 的下标（兼容切换语言前保存的值）
local function optionIndex(value, optionsKey)
    if type(value) ~= "string" then return nil end
    for _, lang in ipairs({ LANG, "en", "zh" }) do
        local list = STRINGS[lang] and STRINGS[lang][optionsKey]
        if list then
            for i, v in ipairs(list) do
                if v == value then return i end
            end
        end
    end
    return nil
end

local function isOurLabel(label)
    if label == LANG_LABEL then return true end
    for _, v in pairs(T) do
        if type(v) == "string" and v == label then return true end
    end
    return false
end

-- ============================================================================
-- 小工具
-- ============================================================================

local function clamp(x, lo, hi)
    x = tonumber(x) or lo
    if x < lo then return lo end
    if x > hi then return hi end
    return x
end

local function mix(a, b, t)
    return {
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
        a[3] + (b[3] - a[3]) * t,
        (a[4] or 1) + ((b[4] or 1) - (a[4] or 1)) * t,
    }
end

local function withAlpha(c, a)
    return { c[1], c[2], c[3], clamp(a, 0, 1) }
end

local function luminance(c)
    return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3]
end

local function saturation(c)
    local mx = math.max(c[1], c[2], c[3])
    local mn = math.min(c[1], c[2], c[3])
    if mx <= 0.0001 then return 0 end
    return (mx - mn) / mx
end

local function hexToRgb(hex)
    hex = tostring(hex):gsub("#", "")
    if #hex == 3 then
        hex = hex:sub(1, 1):rep(2) .. hex:sub(2, 2):rep(2) .. hex:sub(3, 3):rep(2)
    end
    local r = tonumber(hex:sub(1, 2), 16) or 0
    local g = tonumber(hex:sub(3, 4), 16) or 0
    local b = tonumber(hex:sub(5, 6), 16) or 0
    return { r / 255, g / 255, b / 255, 1 }
end

local function rgbToHsl(c)
    local r, g, b = c[1], c[2], c[3]
    local mx, mn = math.max(r, g, b), math.min(r, g, b)
    local l = (mx + mn) / 2
    if mx == mn then return 0, 0, l end
    local d = mx - mn
    local s = l > 0.5 and d / (2 - mx - mn) or d / (mx + mn)
    local h
    if mx == r then
        h = (g - b) / d + (g < b and 6 or 0)
    elseif mx == g then
        h = (b - r) / d + 2
    else
        h = (r - g) / d + 4
    end
    return h / 6, s, l
end

local function hslToRgb(h, s, l)
    h = h % 1
    local function hue(p, q, t)
        if t < 0 then t = t + 1 end
        if t > 1 then t = t - 1 end
        if t < 1 / 6 then return p + (q - p) * 6 * t end
        if t < 1 / 2 then return q end
        if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
        return p
    end
    if s == 0 then return { l, l, l, 1 } end
    local q = l < 0.5 and l * (1 + s) or l + s - l * s
    local p = 2 * l - q
    return { hue(p, q, h + 1 / 3), hue(p, q, h), hue(p, q, h - 1 / 3), 1 }
end

-- 以一个 seed 色近似生成 M3 深色 tonal 方案（HSL 近似，非官方 HCT，但观感一致）
local function schemeFromSeed(hex)
    local h, s = rgbToHsl(hexToRgb(hex))
    local function tone(l, satScale)
        return hslToRgb(h, clamp(s * (satScale or 1), 0, 1), l)
    end
    local function neutral(l, sat)
        return hslToRgb(h, sat or 0.06, l)
    end
    return {
        primary = tone(0.82, 0.85),
        onPrimary = tone(0.20, 0.9),
        primaryContainer = tone(0.34, 0.8),
        onPrimaryContainer = tone(0.92, 0.7),
        secondary = tone(0.78, 0.45),
        onSecondary = tone(0.20, 0.5),
        secondaryContainer = tone(0.30, 0.4),
        onSecondaryContainer = tone(0.90, 0.4),
        tertiary = hslToRgb((h + 0.08) % 1, clamp(s * 0.8, 0, 1), 0.80),
        onTertiary = hslToRgb((h + 0.08) % 1, clamp(s * 0.8, 0, 1), 0.22),
        tertiaryContainer = hslToRgb((h + 0.08) % 1, clamp(s * 0.7, 0, 1), 0.32),
        onTertiaryContainer = hslToRgb((h + 0.08) % 1, clamp(s * 0.6, 0, 1), 0.90),
        error = hexToRgb("#F2B8B5"),
        onError = hexToRgb("#601410"),
        errorContainer = hexToRgb("#8C1D18"),
        onErrorContainer = hexToRgb("#F9DEDC"),
        surface = neutral(0.07, 0.05),
        surfaceDim = neutral(0.06, 0.05),
        surfaceBright = neutral(0.23, 0.05),
        surfaceContainerLowest = neutral(0.045, 0.05),
        surfaceContainerLow = neutral(0.09, 0.055),
        surfaceContainer = neutral(0.12, 0.06),
        surfaceContainerHigh = neutral(0.17, 0.06),
        surfaceContainerHighest = neutral(0.22, 0.06),
        onSurface = neutral(0.92, 0.04),
        onSurfaceVariant = neutral(0.78, 0.05),
        outline = neutral(0.60, 0.06),
        outlineVariant = neutral(0.32, 0.06),
        inverseSurface = neutral(0.92, 0.04),
        inverseOnSurface = neutral(0.20, 0.05),
        inversePrimary = tone(0.42, 0.8),
    }
end

-- 官方 M3 baseline（seed #6750A4）深色方案，色值来自 material-foundation
local BASELINE_DARK = {
    primary = "#D0BCFF", onPrimary = "#381E72", primaryContainer = "#4F378B",
    onPrimaryContainer = "#EADDFF",
    secondary = "#CCC2DC", onSecondary = "#332D41", secondaryContainer = "#4A4458",
    onSecondaryContainer = "#E8DEF8",
    tertiary = "#EFB8C8", onTertiary = "#492532", tertiaryContainer = "#633B48",
    onTertiaryContainer = "#FFD8E4",
    error = "#F2B8B5", onError = "#601410", errorContainer = "#8C1D18",
    onErrorContainer = "#F9DEDC",
    surface = "#141218", surfaceDim = "#141218", surfaceBright = "#3B383E",
    surfaceContainerLowest = "#0F0D13", surfaceContainerLow = "#1D1B20",
    surfaceContainer = "#211F26", surfaceContainerHigh = "#2B2930",
    surfaceContainerHighest = "#36343B",
    onSurface = "#E6E0E9", onSurfaceVariant = "#CAC4D0",
    outline = "#938F99", outlineVariant = "#49454F",
    inverseSurface = "#E6E0E9", inverseOnSurface = "#322F35", inversePrimary = "#6750A4",
}

local SEEDS = {
    { id = "baseline", label = "M3 紫（默认）", hex = "#6750A4" },
    { id = "phigros", label = "Phigros 青", hex = "#35C6E8" },
    { id = "pink", label = "粉", hex = "#E568A8" },
    { id = "green", label = "绿", hex = "#7CC98A" },
    { id = "orange", label = "橙", hex = "#F0915A" },
}

local function buildPalette(seedId)
    if seedId == "baseline" then
        local t = {}
        for k, v in pairs(BASELINE_DARK) do t[k] = hexToRgb(v) end
        return t
    end
    local hex = "#6750A4"
    for _, s in ipairs(SEEDS) do if s.id == seedId then hex = s.hex break end end
    return schemeFromSeed(hex)
end

-- ============================================================================
-- 圆角纹理（运行时 SDF 生成 9-slice Sprite，按半径缓存）
-- ============================================================================

local TEX_N = 128
local spriteCache = {}

local function roundedShape(r)
    local half = TEX_N / 2
    local inner = half - r
    return function(x, y)
        local qx = math.abs(x) - inner
        local qy = math.abs(y) - inner
        local ax, ay = math.max(qx, 0), math.max(qy, 0)
        return math.sqrt(ax * ax + ay * ay) + math.min(math.max(qx, qy), 0) - r
    end
end

-- 半径单位是 Phigros++ UI 的 1080 参考高度单位（PPU=100，纹理 128px ≈ 128 单位）
local function roundedSprite(radius)
    radius = math.floor(clamp(radius, 1, TEX_N / 2 - 1))
    local sp = spriteCache[radius]
    if sp and il2cpp.alive(sp) then return sp end
    local ok, result = pcall(function()
        return phigrospp.sprite(TEX_N, roundedShape(radius), radius)
    end)
    if ok and result then
        spriteCache[radius] = result
        return result
    end
    return nil
end

-- ============================================================================
-- 实例状态
-- ============================================================================

local instance

local function newInstance()
    local M = {
        active = true,
        palette = buildPalette("baseline"),
        radiusScale = 20,
        surfaceAlpha = 0.86,
        outline = false,
        kitAdapt = true,
        nativeScan = false,
        scanInterval = 3,
        inSongOff = true,
        useFont = false,
        tabSkin = true,        -- 底部原生/注入标签栏选中胶囊
        records = {},          -- [instanceID] = 还原信息
        font = nil,
        lastScan = 0,
        scanSerial = 0,
        listeners = {},
        patched = false,
        pill = nil,            -- 标签栏 M3 选中指示胶囊（单例，新增 GO）
        tabBars = nil,
        tabBarsAt = 0,
        lastTabSync = 0,
    }

    function M.role(name, alpha)
        local c = M.palette[name] or M.palette.surfaceContainer
        if alpha ~= nil then return withAlpha(c, alpha) end
        return c
    end

    function M.changed()
        phigrospp.emit("md3:changed", M)
        for _, fn in ipairs(M.listeners) do pcall(fn, M) end
    end

    -- ------------------------------------------------------------------------
    -- 颜色分类：把 Phigros++ kit 传入的颜色映射到 M3 角色
    -- 返回 { color=, keep=, transparent= }
    -- ------------------------------------------------------------------------
    function M.mapKitColor(col)
        if type(col) ~= "table" then return nil end
        local r, g, b = col[1] or 0, col[2] or 0, col[3] or 0
        local a = col[4]
        if a == nil then a = 1 end
        if a <= 0.02 then return { transparent = true } end

        local mx = math.max(r, g, b)
        local sat = saturation({ r, g, b })
        local lum = luminance({ r, g, b })

        -- 高饱和语义色（难度徽章、金/绿/红、mod 配色）：保留色相
        if sat > 0.42 and mx > 0.32 then
            return { keep = { r, g, b, a } }
        end

        -- 很暗的青黑/中性底板（kit.colours.dark = 0.02,0.13,0.17）
        if lum < 0.22 then
            return { color = M.role("surfaceContainer", M.surfaceAlpha) }
        end

        -- 白色系：按透明度区分 状态层 / 实色主按钮
        if r > 0.8 and g > 0.8 and b > 0.8 then
            if a < 0.28 then
                return { color = M.role("onSurface", clamp(a * 1.25, 0.04, 0.22)) }
            end
            if a >= 0.7 then
                return { color = M.role("primary", a) }
            end
            return { color = M.role("onSurfaceVariant", a) }
        end

        -- 其余低彩度中间色（分隔线、禁用底等）
        if sat < 0.25 then
            if a < 0.5 then
                return { color = M.role("outlineVariant", clamp(a + 0.15, 0.2, 0.6)) }
            end
            return { color = M.role("surfaceContainerHigh", M.surfaceAlpha) }
        end

        return { keep = { r, g, b, a } }
    end

    -- 记录一个 Graphic 的原始状态，便于还原
    local function remember(rec, obj)
        if rec.saved then return end
        rec.saved = true
        local ok = pcall(function()
            rec.wasEnabled = obj.enabled
            if il2cpp.is(obj, UE.UI.Image) then
                rec.kind = "image"
                rec.oldSprite = obj.sprite
                rec.oldType = obj.type
                rec.oldColor = obj.color
            else
                rec.kind = "lean"
                rec.oldColor = obj.color
            end
        end)
        if not ok then rec.saved = false end
    end

    local function radiusFor(height, want)
        local r = want or M.radiusScale
        if height and height > 8 then r = math.min(r, height * 0.42) end
        return math.max(4, math.floor(r))
    end

    -- 给一个 Image 套圆角 M3 底色（调用方负责筛选对象）
    function M.styleImage(img, color, radius, key)
        if not (img and il2cpp.alive(img)) then return end
        local id = key
        if id == nil then
            local ok, v = pcall(function() return img.gameObject:GetInstanceID() end)
            if not ok then return end
            id = v
        end
        local rec = M.records[id]
        if not rec then
            rec = { id = id, gameObject = img.gameObject, targets = {} }
            M.records[id] = rec
        end
        remember(rec, img)
        local sp = roundedSprite(radiusFor(nil, radius))
        pcall(function()
            if sp then
                img.sprite = sp
                img.type = 1 -- Image.Type.Sliced
            end
            if color then img.color = color end
        end)
        rec.appliedImage = img
        rec.radius = radius
        rec.color = color
        rec.fill = color
    end

    -- 处理一个 phigrospp.ui.bar 创建出来的 LeanPolygon
    function M.adaptBar(bar, size, colour)
        if not (bar and il2cpp.alive(bar)) then return end
        local go = bar.gameObject
        local id
        pcall(function() id = go:GetInstanceID() end)
        if not id then return end

        local mapped = M.mapKitColor(colour)
        if not mapped or mapped.transparent then return end

        local h = size and size[2] or 80
        local w = size and size[1] or 200

        -- 延迟一帧：cover 等调用方会在 bar 上加 Mask，tappable 会加 Button，
        -- 等它们都加完再决定换形方式。
        after(0, function()
            if not M.active or not il2cpp.alive(bar) or not il2cpp.alive(go) then return end
            local hasMask = false
            pcall(function()
                hasMask = go:GetComponent(UE.UI.Mask) ~= nil
                local m = go:GetComponent(UE.UI.Mask)
                if m and il2cpp.alive(m) then hasMask = true end
            end)

            local rec = M.records[id]
            if not rec then
                rec = { id = id, gameObject = go, targets = {} }
                M.records[id] = rec
            end

            local fill = mapped.keep or mapped.color

            -- 带 Mask 的形状（封面裁剪、轮播卡片）：保留原 LeanPolygon 几何，
            -- 只做颜色映射，绝不替换 Graphic，避免遮罩失效。
            if hasMask or not M.kitAdapt or M.radiusScale <= 0 or h < 18 or w < 24 then
                pcall(function()
                    remember(rec, bar)
                    bar.color = fill
                end)
                rec.lean = bar
                return
            end

            local r = radiusFor(h)
            local sp = roundedSprite(r)
            if not sp then
                pcall(function() bar.color = fill end)
                return
            end

            pcall(function()
                remember(rec, bar)
                bar.color = withAlpha(fill, 0) -- 原斜切隐藏但保持 enabled（几何/射线/Mask 语义）

                local img = go:GetComponent(UE.UI.Image)
                local added = false
                if not (img and il2cpp.alive(img)) then
                    img = go:AddComponent(UE.UI.Image)
                    added = true
                end
                if added then
                    img.raycastTarget = bar.raycastTarget
                end
                if not rec.addedImage and added then
                    rec.addedImage = img
                end
                img.sprite = sp
                img.type = 1
                img.color = fill
                img.enabled = true

                -- 让 Button 的高亮/按压状态作用在新 Image 上
                local btn = go:GetComponent(UE.UI.Button)
                if btn and il2cpp.alive(btn) then
                    if not rec.oldTarget then
                        pcall(function() rec.oldTarget = btn.targetGraphic end)
                    end
                    btn.targetGraphic = img
                end

                rec.lean = bar
                rec.image = img
                rec.fill = fill
                rec.radius = r
            end)
        end)
    end

    -- tappable 包装：Button 可能在我们的圆角 Image 就绪后才加上
    function M.adaptTappable(shape)
        if not M.active then return end
        pcall(function()
            local go = shape.gameObject or shape.transform.gameObject
            after(0, function()
                if not M.active or not il2cpp.alive(go) then return end
                local btn = go:GetComponent(UE.UI.Button)
                local img = go:GetComponent(UE.UI.Image)
                if btn and img and il2cpp.alive(img) then
                    btn.targetGraphic = img
                end
            end)
        end)
    end

    -- 可选：把动态无衬线字体应用到 kit.text
    function M.adaptText(text)
        if not (M.active and M.useFont and text and il2cpp.alive(text)) then return end
        pcall(function()
            if not M.font then
                M.font = UE.Font.CreateDynamicFontFromOSFont("sans-serif", 28)
            end
            if M.font and il2cpp.alive(M.font) then text.font = M.font end
        end)
    end

    -- 按当前调色板刷新已记录的 kit 形状（切换配色/透明度后）
    function M.restyleKnown()
        for id, rec in pairs(M.records) do
            pcall(function()
                if not il2cpp.alive(rec.gameObject) then
                    M.records[id] = nil
                    return
                end
                if rec.image and il2cpp.alive(rec.image) and rec.fill then
                    rec.image.color = rec.fill
                elseif rec.lean and il2cpp.alive(rec.lean) and rec.fill then
                    rec.lean.color = rec.fill
                end
            end)
        end
    end

    function M.restoreRecord(rec)
        pcall(function()
            if rec.image and il2cpp.alive(rec.image) then
                if rec.addedImage == rec.image then
                    UE.Object.Destroy(rec.image)
                elseif rec.saved then
                    -- 原来没有 sprite 时也要把运行时圆角 sprite 清掉（赋回 nil）
                    pcall(function() rec.image.sprite = rec.oldSprite end)
                    if rec.oldType ~= nil then
                        pcall(function() rec.image.type = rec.oldType end)
                    end
                    if rec.oldColor then
                        pcall(function() rec.image.color = rec.oldColor end)
                    end
                end
            end
            if rec.lean and il2cpp.alive(rec.lean) then
                if rec.saved and rec.oldColor then rec.lean.color = rec.oldColor end
                rec.lean.enabled = true
            end
            if rec.oldTarget and rec.image then
                local btn = rec.gameObject and rec.gameObject:GetComponent(UE.UI.Button)
                if btn and il2cpp.alive(btn) then btn.targetGraphic = rec.oldTarget end
            end
        end)
    end

    function M.restoreAll()
        for _, rec in pairs(M.records) do M.restoreRecord(rec) end
        M.records = {}
        M.clearPills()
    end

    -- ------------------------------------------------------------------------
    -- 底部标签栏 M3 选中胶囊（原生 tab 与 Phigros++ 注入 tab 共用）
    --
    -- 真机里每个标签是「Text + 透明 Button 热区」，选中态由原生 Animator 的
    -- Selected 参数驱动；Image.color 回读不可信，文字色也会被动画持续覆盖。
    -- 因此这里不修改任何原有 Graphic，只新增一个不接收射线的圆角底板，在
    -- 选中标签之间移动；关闭/还原/卸载时直接销毁新增节点即可完全复原。
    -- ------------------------------------------------------------------------

    local function tabRect(t)
        local w, h = 120, 80
        pcall(function()
            local r = t.rect
            w = r.m_Width or r.width or w
            h = r.m_Height or r.height or h
        end)
        return w, h
    end

    function M.findTabBars()
        local bars, seen = {}, {}
        local function walk(root, depth, budget)
            if depth > 8 or budget.n <= 0 or not root then return end
            budget.n = budget.n - 1
            pcall(function()
                local go = root.gameObject
                if go and go.activeInHierarchy then
                    local nm = string.lower(tostring(go.name or ""))
                    if nm:find("tabbar", 1, true) then
                        local id = go:GetInstanceID()
                        if not seen[id] then
                            seen[id] = true
                            bars[#bars + 1] = root
                        end
                        return -- 标签栏内部不会再嵌套第二个 TabBar
                    end
                    local n = root.childCount
                    for i = 0, n - 1 do walk(root:GetChild(i), depth + 1, budget) end
                end
            end)
        end
        pcall(function()
            local all = UE.Object.FindObjectsOfType(UE.Canvas)
            if all then
                local n = all.Length or #all
                for i = 0, n - 1 do
                    local c = all[i]
                    if c and il2cpp.alive(c) and c.isActiveAndEnabled then
                        walk(c.transform, 0, { n = 1200 })
                    end
                end
            end
        end)
        return bars
    end

    -- 仅当能从 Animator 读到布尔 Selected 时才认定为可适配标签；
    -- 左右滚动箭头等没有该参数的按钮返回 nil，不会被加装饰。
    local function tabSelected(btnGo, rootGo)
        local anim
        pcall(function() anim = btnGo:GetComponent(UE.Animator) end)
        if not anim then
            pcall(function() anim = rootGo:GetComponent(UE.Animator) end)
        end
        if not anim then return nil end
        local ok, v = pcall(function() return anim:GetBool("Selected") end)
        if ok and type(v) == "boolean" then return v end
        return nil
    end

    function M.findSelectedTab(bar)
        local best
        local budget = { n = 600 }
        local function walk(t, depth)
            if depth > 14 or budget.n <= 0 or not t then return end
            budget.n = budget.n - 1
            pcall(function()
                local go = t.gameObject
                if go and go.activeInHierarchy then
                    local btn = go:GetComponent(UE.UI.Button)
                    if btn and il2cpp.alive(btn) then
                        local root = t.parent
                        local rootGo = root and root.gameObject
                        local txt = rootGo and rootGo:GetComponent(UE.UI.Text)
                        local label = txt and tostring(txt.text or "") or ""
                        if #label > 0 and tabSelected(go, rootGo) == true then
                            local bw, bh = tabRect(t)
                            local rw, rh = tabRect(root)
                            best = {
                                root = root,
                                w = bw > 0 and bw or rw,
                                h = bh > 0 and bh or rh,
                            }
                        end
                    end
                    local n = t.childCount
                    for i = 0, n - 1 do
                        if not best then walk(t:GetChild(i), depth + 1) end
                    end
                end
            end)
        end
        walk(bar, 0)
        return best
    end

    function M.ensurePill()
        if M.pill and M.pill.img and il2cpp.alive(M.pill.img) then return M.pill end
        M.pill = nil
        pcall(function()
            local go = UE.GameObject("md3-tab-pill")
            local img = go:AddComponent(UE.UI.Image)
            img.raycastTarget = false
            img.sprite = roundedSprite(28)
            pcall(function() img.type = 1 end) -- Image.Type.Sliced
            M.pill = { go = go, img = img, t = go.transform }
        end)
        return M.pill
    end

    function M.clearPills()
        if M.pill then
            pcall(function()
                if M.pill.go and il2cpp.alive(M.pill.go) then
                    UE.Object.Destroy(M.pill.go)
                end
            end)
            M.pill = nil
        end
        M.tabBars = nil
        M.tabBarsAt = 0
    end

    -- force=true 时跳过节流与 TabBar 缓存（切场景/手动刷新/改开关后）
    function M.syncTabs(force)
        if not M.active or not M.tabSkin then return false end
        if M.inSongOff and scene() == "Level" then return false end
        local ts = now()
        if not force and ts - M.lastTabSync < 0.5 then return false end
        M.lastTabSync = ts

        if force or not M.tabBars or ts - M.tabBarsAt > 2 then
            M.tabBars = M.findTabBars()
            M.tabBarsAt = ts
        end

        local target
        for _, bar in ipairs(M.tabBars or {}) do
            if bar and il2cpp.alive(bar.gameObject) then
                target = M.findSelectedTab(bar)
                if target then break end
            end
        end

        if not target then
            if M.pill and M.pill.img then pcall(function() M.pill.img.enabled = false end) end
            return false
        end

        local pill = M.ensurePill()
        if not pill then return false end

        local w = math.max(72, target.w - 16)
        local h = math.min(56, target.h - 16)
        if h < 36 then h = math.min(48, target.h) end
        pcall(function()
            local t, img = pill.t, pill.img
            t:SetParent(target.root, false)
            t.anchorMin = { 0.5, 0.5 }
            t.anchorMax = { 0.5, 0.5 }
            t.pivot = { 0.5, 0.5 }
            t.anchoredPosition = { 0, 0 }
            t.sizeDelta = { w, h }
            pcall(function() t:SetAsFirstSibling() end)
            img.enabled = true
            img.raycastTarget = false
            img.sprite = roundedSprite(math.floor(h / 2))
            pcall(function() img.type = 1 end)
            -- 半透明主题色叠加：不依赖原生文字配色，深浅色背景上都较稳妥
            img.color = M.role("primary", 0.26)
        end)
        return true
    end

    -- ------------------------------------------------------------------------
    -- 场景扫描（其他 mod / 原生 uGUI 兜底）
    -- ------------------------------------------------------------------------

    -- 命中即跳过：美术资源、判定与遮罩，以及滑块/开关/滚动条等控件零件
    local NAME_SKIP = {
        "cover", "jacket", "illust", "artwork", "banner", "thumb", "icon", "logo",
        "avatar", "background", "bgimage", "video", "movie", "rawimage", "note",
        "judgeline", "judge", "hit", "particle", "mask", "blur", "vignette",
        "fill", "viewport", "content", "scrollbar", "handle", "knob", "track",
        "slider", "toggle", "switch", "checkbox", "checkmark", "radio", "onicon",
        "officon", "indicator", "progress", "tabbar", "tabscroll", "tab",
    }
    -- 仅对“明确是容器底板”的无贴图节点考虑换圆角
    local NAME_CONTAINER = {
        "panel", "card", "row", "cell", "item", "plate", "frame", "chip", "tile",
        "surface", "sheet", "dialog", "modal", "window", "box", "bar", "option",
    }
    -- Phigros++ 自建 UI 与游戏原生标签栏：由 UI-kit hook 与原生动画负责，
    -- 兜底扫描整棵子树跳过（透明点击热区就在这些节点下）。
    local NAME_PROTECT = { "phigrospp", "tabbar", "settingtab", "tabscroll" }

    local function nameHas(name, list)
        name = string.lower(tostring(name))
        for _, k in ipairs(list) do
            if name:find(k, 1, true) then return true end
        end
        return false
    end

    local function rectSize(t)
        local w, h = 100, 60
        pcall(function()
            local r = t.rect
            w = r.m_Width or r.width or w
            h = r.m_Height or r.height or h
        end)
        return w, h
    end

    -- 注意：真机 IL2CPP 桥接回读 Image.color 可能不可靠（透明热区被读成
    -- 黑色不透明），因此这里不依据颜色/alpha 放行，只看结构、命名与组件。
    function M.scanTransform(root, budget)
        local stack = { { t = root, protected = nameHas(root and root.name, NAME_PROTECT) } }
        local count = 0
        while #stack > 0 and count < budget do
            local node = table.remove(stack)
            local t = node.t
            count = count + 1
            pcall(function()
                local go = t.gameObject
                if go and go.activeInHierarchy then
                    local protected = node.protected or nameHas(go.name, NAME_PROTECT)
                    local img = go:GetComponent(UE.UI.Image)
                    if img and il2cpp.alive(img) and not protected then
                        local id = go:GetInstanceID()
                        if not M.records[id] then
                            local w, h = rectSize(t)
                            local hasSprite = img.sprite ~= nil and il2cpp.alive(img.sprite)
                            local hasButton = false
                            local btn = go:GetComponent(UE.UI.Button)
                            if btn and il2cpp.alive(btn) then hasButton = true end
                            local nm = go.name

                            local isControl = nameHas(nm, NAME_SKIP)
                            local isContainer = nameHas(nm, NAME_CONTAINER)

                            -- 无贴图的 Button 几乎都是透明点击热区 / ColorTint
                            -- targetGraphic；滑块填充、视口遮罩等同理，一律不碰。
                            if not hasSprite and not hasButton and not isControl and isContainer
                                and h >= 44 and h <= 420 and w >= 180 and w < 1900 then
                                local fill = M.role("surfaceContainerHigh", M.surfaceAlpha * 0.92)
                                M.styleImage(img, fill, radiusFor(h), id)
                                local rec = M.records[id]
                                if rec then
                                    rec.gameObject = go
                                    rec.native = true
                                end
                            end
                        end
                    end
                    local n = t.childCount
                    for i = 0, n - 1 do
                        local ch = t:GetChild(i)
                        if ch then
                            stack[#stack + 1] = {
                                t = ch,
                                protected = protected or nameHas(ch.name, NAME_PROTECT),
                            }
                        end
                    end
                end
            end)
        end
        return count
    end

    function M.scanNow(force)
        if not M.active then return end
        if M.inSongOff and scene() == "Level" then return end
        if not M.nativeScan and not force then return end
        local canvases = {}
        pcall(function()
            local all = UE.Object.FindObjectsOfType(UE.Canvas)
            if all then
                local n = all.Length or #all
                for i = 0, n - 1 do
                    local c = all[i]
                    if c and il2cpp.alive(c) and c.isActiveAndEnabled then
                        canvases[#canvases + 1] = c
                    end
                end
            end
        end)
        if #canvases == 0 then
            pcall(function()
                local c = UE.Object.FindObjectOfType(UE.Canvas)
                if c then canvases[1] = c end
            end)
        end
        local total = 0
        for _, c in ipairs(canvases) do
            pcall(function() total = total + M.scanTransform(c.transform, 2500) end)
        end
        M.lastScan = now()
        M.scanSerial = M.scanSerial + 1
        return total
    end

    function M.tick()
        if not M.active then return end
        if M.tabSkin then pcall(function() M.syncTabs(false) end) end
        if not M.nativeScan then return end
        if M.inSongOff and scene() == "Level" then return end
        if now() - M.lastScan >= M.scanInterval then
            M.scanNow()
        end
    end

    function M.onScene(name)
        if not M.active then return end
        M.lastScene = name
        M.tabBars = nil
        after(0.6, function() if M.active then M.scanNow() end end)
        after(0.9, function() if M.active then M.syncTabs(true) end end)
        after(2.0, function() if M.active then M.syncTabs(true) end end)
        after(1.8, function() if M.active then M.scanNow() end end)
    end

    -- 导出当前界面层级，便于按真机数据补规则
    function M.dumpScene()
        local lines = { "Material3 dump  scene=" .. tostring(scene()), "time=" .. tostring(now()) }
        local budget = 6000
        local function pathOf(t)
            local parts = {}
            local cur = t
            local depth = 0
            while cur and depth < 12 do
                parts[#parts + 1] = cur.name
                cur = cur.parent
                depth = depth + 1
            end
            local out = {}
            for i = #parts, 1, -1 do out[#out + 1] = parts[i] end
            return table.concat(out, "/")
        end
        local canvases = {}
        pcall(function()
            local all = UE.Object.FindObjectsOfType(UE.Canvas)
            if all then
                local n = all.Length or #all
                for i = 0, n - 1 do
                    if all[i] and il2cpp.alive(all[i]) then canvases[#canvases + 1] = all[i] end
                end
            end
        end)
        local walked = 0
        local function walk(t, depth)
            if walked >= budget or depth > 18 then return end
            walked = walked + 1
            pcall(function()
                local go = t.gameObject
                if not go.activeInHierarchy then return end
                local img = go:GetComponent(UE.UI.Image)
                local txt = go:GetComponent(UE.UI.Text)
                local btn = go:GetComponent(UE.UI.Button)
                if (img or txt or btn) then
                    local w, h = rectSize(t)
                    local bits = { ("[%s] %.0fx%.0f"):format(pathOf(t), w, h) }
                    if img and il2cpp.alive(img) then
                        local c = img.color
                        local sp = img.sprite
                        bits[#bits + 1] = ("Image a=%.2f rgb=%.2f,%.2f,%.2f sprite=%s type=%s"):format(
                            c[4] or 1, c[1] or 0, c[2] or 0, c[3] or 0,
                            (sp and il2cpp.alive(sp)) and tostring(sp.name) or "none",
                            tostring(img.type))
                    end
                    if txt and il2cpp.alive(txt) then
                        local s = tostring(txt.text or ""):gsub("\n", " ")
                        if #s > 24 then s = s:sub(1, 24) .. "…" end
                        bits[#bits + 1] = ("Text %q size=%s a=%.2f"):format(s, tostring(txt.fontSize),
                            txt.color and txt.color[4] or 1)
                    end
                    if btn and il2cpp.alive(btn) then
                        bits[#bits + 1] = "Button"
                        pcall(function()
                            local anim = go:GetComponent(UE.Animator)
                            if anim then
                                local ok, v = pcall(function() return anim:GetBool("Selected") end)
                                if ok then bits[#bits + 1] = "Selected=" .. tostring(v) end
                            end
                        end)
                        pcall(function()
                            local ls = t.localScale
                            local sx = ls and (ls.x or ls[1]) or 1
                            if math.abs(sx - 1) > 0.03 then
                                bits[#bits + 1] = ("scale=%.2f"):format(sx)
                            end
                        end)
                    end
                    lines[#lines + 1] = table.concat(bits, "  |  ")
                end
                for i = 0, t.childCount - 1 do walk(t:GetChild(i), depth + 1) end
            end)
        end
        for _, c in ipairs(canvases) do pcall(function() walk(c.transform, 0) end) end
        local file = phigrospp.root .. "/md3-dump-" .. tostring(scene() or "unknown") .. ".txt"
        phigrospp.write(file, table.concat(lines, "\n"))
        toast(T.dumpSaved .. file, { seconds = 8 })
        print("[MD3] dump written: " .. file .. " (" .. walked .. " nodes)")
    end

    -- ------------------------------------------------------------------------
    -- kit 包装的安装 / 卸载
    -- ------------------------------------------------------------------------

    function M.installHooks()
        local ui = phigrospp.ui
        if not ui then return false end
        if ui.__md3Originals then return true end -- 已安装

        local orig = {}
        M.originals = orig

        orig.bar = ui.bar
        ui.bar = function(parent, name, pos, size, colour)
            local bar = orig.bar(parent, name, pos, size, colour)
            pcall(function()
                if instance and instance.active then instance.adaptBar(bar, size, colour) end
            end)
            return bar
        end

        orig.tappable = ui.tappable
        ui.tappable = function(shape, fn)
            orig.tappable(shape, fn)
            pcall(function()
                if instance and instance.active then instance.adaptTappable(shape) end
            end)
        end

        orig.text = ui.text
        ui.text = function(parent, name, font, pos, size, fontSize, alignment, pivot)
            local text = orig.text(parent, name, font, pos, size, fontSize, alignment, pivot)
            pcall(function()
                if instance and instance.active then instance.adaptText(text) end
            end)
            return text
        end

        ui.__md3Originals = orig
        M.patched = true
        return true
    end

    function M.uninstallHooks()
        local ui = phigrospp.ui
        if ui and ui.__md3Originals then
            for k, fn in pairs(ui.__md3Originals) do
                pcall(function() ui[k] = fn end)
            end
            ui.__md3Originals = nil
        end
        M.patched = false
    end

    function M.destroy()
        M.active = false
        M.restoreAll()
        M.uninstallHooks()
        M.changed()
    end

    return M
end

-- ============================================================================
-- 对外 API（供其他 mod 主动适配）
-- ============================================================================

local function publishApi(m)
    local api = {
        version = MD3_VERSION,
        active = function() return m and m.active or false end,
        theme = function() return m and m.palette or buildPalette("baseline") end,
        color = function(role, alpha)
            if m then return m.role(role, alpha) end
            local p = buildPalette("baseline")
            local c = p[role] or p.primary
            return alpha ~= nil and withAlpha(c, alpha) or c
        end,
        sprite = function(radius) return roundedSprite(radius or 20) end,
        -- md3.apply(image, { role="primaryContainer", radius=20, alpha=0.9 })
        apply = function(img, opts)
            if not (m and m.active and img) then return false end
            opts = opts or {}
            local col = opts.color or m.role(opts.role or "surfaceContainerHigh", opts.alpha)
            m.styleImage(img, col, opts.radius or m.radiusScale)
            return true
        end,
        -- 新建一个 M3 圆角底板（uGUI Image）
        card = function(parent, name, pos, size, role, radius)
            local ui = phigrospp.ui
            local img = ui.rect(parent, name or "md3-card", pos, size,
                m.role(role or "surfaceContainer", m.surfaceAlpha))
            m.styleImage(img, img.color, radius or m.radiusScale)
            return img
        end,
        onChange = function(fn)
            if m and type(fn) == "function" then
                m.listeners[#m.listeners + 1] = fn
            end
        end,
        -- 立即同步一次底部标签选中胶囊（切页/其他 mod 改标签后可手动调用）
        refreshTabs = function()
            if m and m.active then return m.syncTabs(true) end
            return false
        end,
    }
    _G.MD3 = api
    phigrospp.md3 = api
    phigrospp.emit("md3:ready", api)
    return api
end

-- ============================================================================
-- 设置页
-- ============================================================================

local settings = {}

local function languageChoiceValue()
    if LANG_PREF == "zh" then return LANG_CHOICES[2] end
    if LANG_PREF == "auto" then return LANG_CHOICES[3] end
    return LANG_CHOICES[1]
end

local function buildSettings()
    category(T.catLook, "layers", { tab = TAB })
    category(T.catCompat, "users", { tab = TAB })
    category(T.catTools, "pencil", { tab = TAB })

    settings.lang = setting(LANG_LABEL, languageChoiceValue(), {
        LANG_CHOICES[1], LANG_CHOICES[2], LANG_CHOICES[3],
        tab = TAB, category = T.catLook,
        hint = "English · 简体中文 · Auto",
    })

    settings.enabled = setting(T.enabled, true, {
        tab = TAB, category = T.catLook,
        hint = T.enabledHint,
    })
    settings.seed = setting(T.seed, T.seedOptions[1], {
        T.seedOptions[1], T.seedOptions[2], T.seedOptions[3], T.seedOptions[4], T.seedOptions[5],
        tab = TAB, category = T.catLook,
    })
    settings.radius = setting(T.radius, T.radiusOptions[3], {
        T.radiusOptions[1], T.radiusOptions[2], T.radiusOptions[3], T.radiusOptions[4],
        tab = TAB, category = T.catLook,
    })
    settings.alpha = setting(T.alpha, 86, {
        50, 100, step = 2, unit = "%",
        tab = TAB, category = T.catLook,
        hint = T.alphaHint,
    })
    settings.outline = setting(T.outline, false, {
        tab = TAB, category = T.catLook,
        hint = T.outlineHint,
    })
    settings.tabs = setting(T.tabs, true, {
        tab = TAB, category = T.catLook,
        hint = T.tabsHint,
    })

    settings.kit = setting(T.kit, true, {
        tab = TAB, category = T.catCompat,
        hint = T.kitHint,
    })
    settings.scan = setting(T.scan, false, {
        tab = TAB, category = T.catCompat,
        hint = T.scanHint,
    })
    settings.interval = setting(T.interval, 3, {
        1, 10, step = 1, unit = T.seconds,
        tab = TAB, category = T.catCompat,
    })
    settings.inSong = setting(T.inSong, true, {
        tab = TAB, category = T.catCompat,
        hint = T.inSongHint,
    })
    settings.font = setting(T.font, false, {
        tab = TAB, category = T.catCompat,
        hint = T.fontHint,
    })

    button(T.rescan, function()
        if instance then
            instance.lastScan = 0
            local n = instance.scanNow(true)
            toast(T.scanDone .. tostring(n or 0))
        end
    end, { tab = TAB, category = T.catTools })

    button(T.dump, function()
        if instance then instance.dumpScene() end
    end, { tab = TAB, category = T.catTools })

    button(T.reset, function()
        if instance then
            instance.restoreAll()
            toast(T.resetDone)
            after(0.5, function() if instance then instance.scanNow() end end)
        end
    end, { tab = TAB, category = T.catTools, danger = true })

    button(T.reload, function()
        toast(T.reloaded)
        after(0.4, function()
            if phigrospp.reload then phigrospp.reload() end
        end)
    end, { tab = TAB, category = T.catTools })

    link(T.docs, function()
        CS.UnityEngine.Application.OpenURL("https://github.com/ggmolly/PhigrosPlusPlus/wiki/Mod-API")
    end, { tab = TAB, category = T.catTools })

    -- 设置页顶部的实时预览
    row(168, function(area, font)
        pcall(function()
            if not instance then return end
            local ui = phigrospp.ui
            local w = 900
            pcall(function() w = area.rect.m_Width or w end)
            local card = ui.place(area, "md3-preview", UE.UI.Image,
                { w / 2, 84 }, { w - 24, 140 }, { 0.5, 0.5 })
            card.sprite = roundedSprite(24)
            card.type = 1
            card.color = instance.role("surfaceContainerHigh", 0.96)

            local title = ui.text(card.transform, "Title", font,
                { 36, 92 }, { w - 260, 44 }, 34, 3, { 0, 0.5 })
            title.text = "Material You"
            title.color = instance.role("onSurface")

            local sub = ui.text(card.transform, "Sub", font,
                { 36, 52 }, { w - 260, 34 }, 24, 3, { 0, 0.5 })
            sub.text = T.previewSub
            sub.color = instance.role("onSurfaceVariant")

            local btn = ui.place(card.transform, "Primary", UE.UI.Image,
                { w - 130, 70 }, { 176, 60 }, { 0.5, 0.5 })
            btn.sprite = roundedSprite(20)
            btn.type = 1
            btn.color = instance.role("primary")
            local bt = ui.text(btn.transform, "Label", font,
                { 88, 30 }, { 176, 60 }, 28, 4, { 0.5, 0.5 })
            bt.text = "MD3"
            bt.color = instance.role("onPrimary")
        end)
    end, { tab = TAB, category = T.catLook })
end

-- 把设置值同步到实例
local function syncSettings(m)
    local seedIdx = optionIndex(settings.seed and settings.seed(), "seedOptions") or 1
    m.palette = buildPalette(SEED_IDS[seedIdx] or "baseline")

    local radiusIdx = optionIndex(settings.radius and settings.radius(), "radiusOptions") or 3
    m.radiusScale = RADIUS_VALUES[radiusIdx] or 20

    m.surfaceAlpha = (settings.alpha and settings.alpha() or 86) / 100
    m.outline = settings.outline and settings.outline() or false
    m.kitAdapt = settings.kit and settings.kit()
    if m.kitAdapt == nil then m.kitAdapt = true end
    m.nativeScan = settings.scan and settings.scan()
    if m.nativeScan == nil then m.nativeScan = false end
    m.scanInterval = settings.interval and settings.interval() or 3
    m.inSongOff = settings.inSong and settings.inSong()
    if m.inSongOff == nil then m.inSongOff = true end
    m.useFont = settings.font and settings.font() or false
    m.tabSkin = settings.tabs and settings.tabs()
    if m.tabSkin == nil then m.tabSkin = true end
end

-- ============================================================================
-- 启动 / 重载单例
-- ============================================================================

local hub = _G.__MD3_HUB__
if not hub then
    hub = { instance = nil }
    _G.__MD3_HUB__ = hub

    on("scene", function(name)
        if hub.instance then hub.instance:onScene(name) end
    end)

    on("setting", function(label)
        local m = hub.instance
        if not m then return end
        if not isOurLabel(label) then return end

        -- 语言选择：持久化后提示重载，不改动主题实例
        if label == LANG_LABEL then
            local choice = settings.lang() or LANG_CHOICES[1]
            local pref = "en"
            if choice:find("简体") then pref = "zh"
            elseif choice:find("Auto") then pref = "auto" end
            pcall(phigrospp.write, LANG_FILE, pref)
            toast(T.langSaved, { seconds = 6 })
            return
        end

        local wasEnabled = m.active
        syncSettings(m)

        if label == T.enabled then
            local on = settings.enabled()
            if on and not wasEnabled then
                m.active = true
                m.installHooks()
                after(0.4, function() if m.active then m.scanNow() end end)
            elseif not on and wasEnabled then
                m.destroy()
            end
        elseif label == T.kit then
            if m.kitAdapt then m.installHooks() else m.uninstallHooks() end
        elseif label == T.tabs then
            if m.tabSkin then
                after(0.2, function() if m.active then m.syncTabs(true) end end)
            else
                m.clearPills()
            end
        elseif label == T.scan then
            m.lastScan = 0
        elseif label == T.alpha or label == T.seed or label == T.radius then
            m.restyleKnown()
            after(0.3, function() if m.active then m.scanNow() end end)
        end
        m.changed()
    end)

    -- 低频扫描心跳（间隔由实例控制）
    every(1, function()
        if hub.instance then hub.instance.tick() end
    end)

    on("unload", function()
        if hub.instance then
            hub.instance.destroy()
            hub.instance = nil
        end
    end)
end

-- 每次（重）加载：销毁旧实例，建立新实例
if hub.instance then
    pcall(function() hub.instance.destroy() end)
end

local ok, err = pcall(function()
    instance = newInstance()
    hub.instance = instance
    buildSettings()
    syncSettings(instance)
    if settings.enabled() then
        instance.active = true
        instance.installHooks()
        publishApi(instance)
        after(0.8, function()
            if instance.active then
                instance.scanNow()
                instance.syncTabs(true)
            end
        end)
        after(2.2, function() if instance.active then instance.syncTabs(true) end end)
        print(("[MD3] Material You v%s loaded (seed/radius ready)"):format(MD3_VERSION))
    else
        instance.active = false
        publishApi(instance)
        print("[MD3] loaded but disabled in settings")
    end
end)

if not ok then
    print("[MD3] load error: " .. tostring(err))
    toast((T and T.loadError) or "[MD3] theme load error, see log [MD3]")
end
