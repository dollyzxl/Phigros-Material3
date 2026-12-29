-- Mock 环境加载 material3/init.lua，验证主要运行路径（不依赖 Unity 真机）
-- 用法：lua tests/mock_test.lua [init.lua 路径]
local scriptSource = debug.getinfo(1, "S").source:match("^@(.*)$") or ""
local scriptDir = scriptSource:match("^(.*)/") or "."
local path = arg[1] or (scriptDir .. "/../material3/init.lua")

local handlers = {}
local timers = {}
local afterQueue = {}
local settingsMap = {}
local buttons = {}
local rows = {}
local destroyed = {}

local function mockComponent(kind, go)
    local c = {
        __kind = kind, gameObject = go, transform = nil,
        color = { 1, 1, 1, 1 }, enabled = true, raycastTarget = false,
        type = 0, sprite = nil, text = "", fontSize = 28, alignment = 0,
        font = nil, targetGraphic = nil, interactable = true,
        anchoredPosition = { 0, 0 }, sizeDelta = { 0, 0 },
    }
    c.transform = {
        gameObject = go, parent = nil, childCount = 0,
        anchoredPosition = { 0, 0 }, sizeDelta = { 0, 0 },
        rect = { m_Width = 1000, m_Height = 100, width = 1000, height = 100 },
        SetParent = function() end,
        GetChild = function() return nil end,
        Find = function() return nil end,
    }
    go.transform = c.transform
    return c
end

local nextId = 1
local function mockGO(name)
    local go = { name = name or "go", __id = nextId }
    nextId = nextId + 1
    local comps = {}
    -- 真实 Unity 中 transform 唯一且不随 AddComponent 替换，这里保持稳定，
    -- 以便测试构造的父子树、rect 与组件始终在同一个 transform 上。
    local tr = {
        gameObject = go, parent = nil, childCount = 0, children = {},
        anchoredPosition = { 0, 0 }, sizeDelta = { 0, 0 },
        localScale = { x = 1, y = 1, z = 1 },
        rect = { m_Width = 100, m_Height = 60, width = 100, height = 60 },
        SetParent = function() end,
        SetAsFirstSibling = function() end,
        GetChild = function(self, i)
            local ch = tr.children[i + 1]
            return ch and ch.transform or nil
        end,
        Find = function() return nil end,
    }
    go.transform = tr
    go.GetInstanceID = function() return go.__id end
    go.GetComponent = function(_, cls)
        local kind = type(cls) == "table" and cls.__kindName or "Unknown"
        return comps[kind]
    end
    go.AddComponent = function(_, cls)
        local kind = type(cls) == "table" and cls.__kindName or ("C" .. tostring(#comps))
        local c = mockComponent(kind, go)
        -- mockComponent 会临时新建 transform；真机 transform 恒定，统一回稳定 tr
        c.transform = tr
        go.transform = tr
        comps[kind] = c
        return c
    end
    go.SetActive = function() end
    return go
end

local function classProxy(name)
    return setmetatable({ __kindName = name }, {
        __index = function(_, k)
            if k == "Object" then return classProxy("Object") end
            return classProxy(name .. "." .. k)
        end,
        __call = function(_, ...)
            if name:match("GameObject$") then return mockGO(...) end
            return mockComponent(name, mockGO(name))
        end,
    })
end

local UE = setmetatable({}, {
    __index = function(_, k)
        if k == "Object" then
            return {
                FindObjectsOfType = function()
                    local arr = {}; arr.Length = 0; return arr
                end,
                FindObjectOfType = function() return nil end,
                Destroy = function(o) destroyed[#destroyed + 1] = o end,
                DestroyImmediate = function() end,
            }
        end
        if k == "Font" then
            return { CreateDynamicFontFromOSFont = function() return { name = "sans" } end }
        end
        if k == "Application" then return { OpenURL = function() end } end
        return classProxy("UnityEngine." .. k)
    end,
})

_G.CS = { UnityEngine = UE }
_G.il2cpp = {
    alive = function(o) return o ~= nil and not o.__dead end,
    is = function() return true end,
    typeof = function() return {} end,
}
_G.phigrospp = {
    root = "/tmp/phigrospp-test",
    dir = function() return "/tmp/phigrospp-test/material3/" end,
    emit = function(ev, ...)
        for _, h in ipairs(handlers[ev] or {}) do h(...) end
    end,
    write = function(p, d)
        _G.__fs = _G.__fs or {}
        _G.__fs[p] = d
        _G.__lastWrite = { p = p, n = #d }
    end,
    read = function(p)
        if _G.__fs and _G.__fs[p] ~= nil then return _G.__fs[p] end
        error("missing file: " .. tostring(p))
    end,
    reload = function() _G.__reloaded = true end,
    sprite = function(n, shape, border) return { tex = n, border = border } end,
    ui = {
        colours = { dark = { 0.02, 0.13, 0.17, 1 }, faint = { 1, 1, 1, 0.08 }, white = { 1, 1, 1, 1 } },
        -- 原始 kit 行为：bar 返回 LeanPolygon 组件；tappable 加 Button
        bar = function(parent, name, pos, size, colour)
            local go = mockGO(name)
            local lean = go:AddComponent({ __kindName = "LeanPolygon" })
            lean.color = colour
            lean.raycastTarget = false
            lean.size = size
            return lean
        end,
        tappable = function(shape, fn)
            local go = shape.gameObject
            local btn = go:AddComponent({ __kindName = "Button" })
            shape.raycastTarget = true
            btn.onClick = {}
            return btn
        end,
        text = function(parent, name, font, pos, size, fs, align, pivot)
            local go = mockGO(name)
            return go:AddComponent({ __kindName = "Text" })
        end,
        rect = function(parent, name, pos, size, colour, pivot)
            local go = mockGO(name)
            local img = go:AddComponent({ __kindName = "Image" })
            img.color = colour
            return img
        end,
        place = function(parent, name, kind, pos, size, pivot)
            local go = mockGO(name)
            local kn = kind and kind.__kindName or "Rect"
            return go:AddComponent({ __kindName = kn })
        end,
    },
}
_G.on = function(ev, fn)
    handlers[ev] = handlers[ev] or {}
    table.insert(handlers[ev], fn)
end
_G.after = function(d, fn) table.insert(afterQueue, fn) end
_G.every = function(d, fn) table.insert(timers, { d = d, fn = fn }); return function() end end
_G.toast = function(msg) print("  [toast]", tostring(msg):sub(1, 80)) end
_G.scene = function() return "SongSelector" end
local clock = 0
_G.now = function() clock = clock + 0.1; return clock end

local function makeGetter(default)
    local v = default
    return function(x)
        if x ~= nil then v = x end
        return v
    end
end
_G.setting = function(label, default, opts)
    local g = makeGetter(default)
    settingsMap[label] = g
    return g
end
_G.category = function() end
_G.button = function(label, fn) buttons[type(label) == "function" and "<dyn>" or label] = fn end
_G.link = function() end
_G.row = function(h, draw) rows[#rows + 1] = draw end
_G.hook = function() return 1 end
_G.unhook = function() end

local function flushAfter(limit)
    limit = limit or 50
    while #afterQueue > 0 and limit > 0 do
        local f = table.remove(afterQueue, 1)
        f()
        limit = limit - 1
    end
end

-- 加载
local ok, err = pcall(dofile, path)
assert(ok, "加载失败: " .. tostring(err))
print("✓ mod 加载无错误")

assert(_G.MD3 and _G.MD3.version, "MD3 API 未发布")
local primary = _G.MD3.color("primary")
assert(type(primary) == "table" and primary[1] > 0.5, "primary 色异常")
print("✓ MD3 API 可用, primary =", table.concat(primary, ","))

-- 模拟创建一个深色斜切行
local ui = _G.phigrospp.ui
local lean = ui.bar(nil, "test-row", { 0, 0 }, { 600, 110 }, { 0.02, 0.13, 0.17, 1 })
ui.tappable(lean, function() end)
flushAfter()
assert(lean.color[4] == 0, "原 LeanPolygon 应被隐藏, alpha=" .. tostring(lean.color[4]))
local img = lean.gameObject:GetComponent(UE.UI.Image)
assert(img and img.sprite and img.type == 1, "应添加圆角 Sliced Image")
print("✓ 深色行被替换为圆角卡片, radius sprite border =", img.sprite.border)

-- 语义色保留
local diff = ui.bar(nil, "IN", { 0, 0 }, { 120, 70 }, { 0.77, 0.23, 0.2, 1 })
flushAfter()
local dimg = diff.gameObject:GetComponent(UE.UI.Image)
assert(dimg and math.abs(dimg.color[1] - 0.77) < 0.02, "语义色应保留, got " .. tostring(dimg and dimg.color[1]))
print("✓ 难度色不被错误映射")

-- 设置变更：圆角档位（默认英文 UI）
local emit = _G.phigrospp.emit
assert(settingsMap["Corner radius"], "英文圆角设置未注册")
settingsMap["Corner radius"]("Rounded 28")
emit("setting", "Corner radius", "Rounded 28")
flushAfter()
print("✓ 切换圆角档位无错误")

-- 语言切换：写入偏好（不自动重载）
settingsMap["Language / 语言"]("简体中文")
emit("setting", "Language / 语言", "简体中文")
local langFile = "/tmp/phigrospp-test/md3-language.txt"
assert(_G.__fs and _G.__fs[langFile] == "zh", "语言偏好未保存")
print("✓ 语言切换保存为 zh（重载后生效）")

-- 回归 v1.1.1：无贴图 Button 热区 / 标签栏 / 控件零件不得被扫描填黑
do
    local function scanNode(name, w, h, withImage, withButton, color)
        local go = mockGO(name)
        go.activeInHierarchy = true
        local img
        if withImage then
            img = go:AddComponent(UE.UI.Image)
            img.color = color or { 0, 0, 0, 1 } -- 模拟真机：透明热区被回读成黑色不透明
            img.type = 1
        end
        if withButton then go:AddComponent(UE.UI.Button) end
        local tr = go.transform
        tr.rect = { m_Width = w, m_Height = h, width = w, height = h }
        tr.childCount, tr.children = 0, {}
        tr.GetChild = function(_, i)
            local ch = tr.children[i + 1]
            return ch and ch.transform or nil
        end
        return { go = go, tr = tr, img = img }
    end
    local function attach(parent, kids)
        parent.tr.children = {}
        for i, k in ipairs(kids) do
            parent.tr.children[i] = k.go
            k.tr.parent = parent.tr
        end
        parent.tr.childCount = #kids
    end

    local tabBtn = scanNode("Button", 144, 80, true, true)
    local tab = scanNode("Tab", 159, 80)
    attach(tab, { tabBtn })
    local tabs = scanNode("Tabs", 0, 80)
    attach(tabs, { tab })
    local scroll = scanNode("phigrospp:Scroll", 1348, 80, true)
    attach(scroll, { tabs })
    local tabBar = scanNode("TabBar", 1348, 80)
    attach(tabBar, { scroll })

    local sw = scanNode("phigrospp-mods-switch", 210, 128, true, true)
    local fill = scanNode("Fill", 195, 20, true)
    local kitRow = scanNode("phigrospp-custom-row", 800, 120, true)
    local card = scanNode("M3CardPanel", 600, 240, true)

    local root = scanNode("Canvas", 1920, 1080)
    attach(root, { tabBar, sw, fill, kitRow, card })

    UE.Object = {
        FindObjectsOfType = function()
            return { Length = 1, [0] = { transform = root.tr, isActiveAndEnabled = true } }
        end,
        FindObjectOfType = function() return nil end,
        Destroy = function(o) destroyed[#destroyed + 1] = o end,
        DestroyImmediate = function() end,
    }

    buttons["Rescan current screen now"]()
    flushAfter()

    assert(tabBtn.img.sprite == nil, "标签 Button 热区不应被替换 sprite")
    assert(tabBtn.img.color[1] == 0 and tabBtn.img.color[4] == 1, "标签热区颜色不应被改")
    assert(sw.img.sprite == nil, "phigrospp 开关热区不应被扫描处理")
    assert(fill.img.sprite == nil, "滑块 Fill 不应被扫描处理")
    assert(kitRow.img.sprite == nil, "phigrospp 子树应由 UI-kit hook 负责，扫描跳过")
    assert(card.img.sprite ~= nil and card.img.type == 1, "大型容器底板应被保守圆角处理")

    -- v1.2.0：底部标签选中胶囊（只新增非射线装饰，不碰原热区）
    local pills = {}
    local realGO = mockGO
    UE.GameObject = function(name)
        local go = realGO(name)
        if name == "md3-tab-pill" then
            local rec = { go = go, parent = nil }
            pills[#pills + 1] = rec
            local origAdd = go.AddComponent
            go.AddComponent = function(self, cls)
                local c = origAdd(self, cls)
                c.transform.SetParent = function(_, p) rec.parent = p end
                return c
            end
        end
        return go
    end

    local function makeTab(label, initSel, withAnimator)
        local btn = scanNode("Button", 180, 80, true, true)
        local root = scanNode("Tab", 150, 80)
        root.go:AddComponent(UE.UI.Text).text = label
        local setSel
        if withAnimator then
            local sel = initSel
            setSel = function(v) sel = v end
            local anim = btn.go:AddComponent(UE.Animator)
            anim.GetBool = function(_, p)
                if p == "Selected" then return sel end
                error("unknown animator param")
            end
        end
        attach(root, { btn })
        return root, btn, setSel
    end

    local tab1, btn1, set1 = makeTab("Play", true, true)
    local tab2, _, set2 = makeTab("Mods", false, true)
    local arrow = makeTab("<", nil, false) -- 滚动箭头：无 Selected 参数，不得被装饰
    attach(tabs, { tab, tab1, tab2, arrow })

    local destroyBeforePill = #destroyed
    assert(_G.MD3.refreshTabs() == true, "应找到选中标签并显示胶囊")
    assert(#pills == 1, "应只创建一个胶囊, got " .. #pills)
    local pillImg = pills[1].go:GetComponent(UE.UI.Image)
    assert(pillImg and pillImg.raycastTarget == false, "胶囊不得拦截射线")
    assert(pillImg.enabled == true and pillImg.type == 1, "胶囊应为启用的 Sliced 图")
    assert(math.abs((pillImg.color[4] or 0) - 0.26) < 0.03, "胶囊应为半透明主题色")
    assert(pills[1].parent == tab1.tr, "胶囊应挂到当前选中标签")
    assert(pills[1].go.transform.sizeDelta[1] > 100, "胶囊宽度应取自热区尺寸")
    assert(btn1.img.sprite == nil, "不得改动原 Button 热区 sprite")

    _G.MD3.refreshTabs()
    assert(#pills == 1, "重复同步应复用同一胶囊")

    set1(false); set2(true)
    assert(_G.MD3.refreshTabs() == true, "切换选中后应移动胶囊")
    assert(#pills == 1 and pills[1].parent == tab2.tr, "胶囊应移动到新选中标签")

    set2(false)
    assert(_G.MD3.refreshTabs() == false, "无选中标签时应隐藏")
    assert(pillImg.enabled == false, "胶囊应被隐藏而非删除")

    settingsMap["Theme bottom tab bar"](false)
    emit("setting", "Theme bottom tab bar", false)
    flushAfter()
    assert(#destroyed > destroyBeforePill, "关闭标签美化应销毁胶囊")
    assert(_G.MD3.refreshTabs() == false, "关闭后不再同步标签")

    set2(true)
    settingsMap["Theme bottom tab bar"](true)
    emit("setting", "Theme bottom tab bar", true)
    flushAfter()
    assert(#pills == 2 and pills[2].parent == tab2.tr, "重新开启后应在选中项重建胶囊")
    UE.GameObject = nil

    UE.Object = nil -- 恢复 metatable 提供的默认 Object 桩
    print("✓ 标签热区/控件/Phigros++ 子树跳过，容器底板仍处理（黑块回归）")
    print("✓ 底部标签 M3 选中胶囊：选中跟随/复用/隐藏/开关销毁重建，且不碰热区")
end

-- 扫描 / dump / 重置按钮
for _, name in ipairs({
    "Rescan current screen now",
    "Export current UI hierarchy (for feedback)",
    "Restore all changes",
}) do
    local fn = buttons[name]
    assert(fn, "缺少按钮: " .. name)
    local ok2, e2 = pcall(fn)
    assert(ok2, "按钮 " .. name .. " 报错: " .. tostring(e2))
    flushAfter()
end
assert(_G.__lastWrite and _G.__lastWrite.p:find("md3-dump", 1, true), "dump 文件未写入")
print("✓ 扫描 / 导出 / 还原 按钮均正常, dump 字节:", _G.__lastWrite.n)

-- 预览 row
assert(#rows > 0, "缺少预览 row")
local area = { transform = {}, rect = { m_Width = 1000 } }
local ok3, e3 = pcall(rows[1], area, {})
assert(ok3, "预览绘制报错: " .. tostring(e3))
print("✓ 设置页预览绘制正常")

-- 关闭开关 -> destroy/还原
settingsMap["Enable Material You theme"](false)
emit("setting", "Enable Material You theme", false)
flushAfter()
assert(#destroyed > 0, "关闭时应销毁运行时添加的 Image")
print("✓ 关闭主题时还原并销毁添加的组件")

-- 重新开启
settingsMap["Enable Material You theme"](true)
emit("setting", "Enable Material You theme", true)
flushAfter()
print("✓ 重新开启正常")

-- 重载按钮
local reloadBtn = buttons["Reload mods"]
assert(reloadBtn, "缺少重载按钮")
pcall(reloadBtn)
flushAfter()
assert(_G.__reloaded, "重载按钮未调用 phigrospp.reload")
print("✓ 重载按钮正常")

-- 场景切换 + 心跳
emit("scene", "SongSelector")
flushAfter()
for _, t in ipairs(timers) do t.fn() end
print("✓ 场景切换与扫描心跳无错误")

-- 按保存的语言偏好重新加载（模拟 mod reload）
local ok4, e4 = pcall(dofile, path)
assert(ok4, "中文重载失败: " .. tostring(e4))
assert(settingsMap["圆角大小"], "中文 UI 标签未生效")
print("✓ 按保存偏好重载为中文 UI")

print("\n全部 mock 测试通过 ✅")
