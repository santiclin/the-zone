-- Приглушённая листва и валуны вместо серых брусков (Edit). Можно запускать повторно:
-- крашеная листва помечается атрибутом FoliageMuted на ServerStorage.ZoneWorldAssets, валуны строятся заново.
local Assets = game:GetService("ServerStorage").ZoneWorldAssets
local out = {}

-- цвет листвы: ближе к серому и темнее, рыжее гасим сильнее зелёного
local AMOUNT = {
	["104657936261355"] = { 0.42, 0.8 }, -- хвоя
	["111279553212008"] = { 0.4, 0.86 }, -- берёза
	["94533264097947"] = { 0.4, 0.86 }, -- куст и осина
	["88967702876510"] = { 0.16, 0.94 }, -- трава
}
local function mute(c: Color3, grey: number, dark: number): Color3
	local l = c.R * 0.3 + c.G * 0.59 + c.B * 0.11
	local m = c:Lerp(Color3.new(l, l * 0.96, l * 0.88), grey)
	return Color3.new(m.R * dark, m.G * dark, m.B * dark)
end
if not Assets:GetAttribute("FoliageMuted") then
	local n = 0
	for _, root in { workspace :: Instance, Assets, game:GetService("ReplicatedStorage").Zone.WorldAssets } do
		for i, d in root:GetDescendants() do
			if i % 20000 == 0 then task.wait() end
			if d:IsA("SurfaceAppearance") then
				local a = AMOUNT[tostring(d.ColorMap):match("%d+") or ""]
				if a then
					d.Color = mute(d.Color, a[1], a[2])
					n += 1
				end
			end
		end
	end
	Assets:SetAttribute("FoliageMuted", true)
	table.insert(out, "foliage " .. n)
end

-- валуны: брусок остаётся невидимым препятствием, поверх него каменная сетка
local Kit = Assets.PropMeshes.Kit
local rocks = { Kit.Boulder1__Rock, Kit.Boulder2__Rock, Kit.Boulder3__Rock }
local made = 0
for _, p in workspace.ZoneWorld.Regions.DriftersCamp.Foliage:GetChildren() do
	local id = tonumber(p.Name:match("^Boulder_(%d+)$"))
	if id and p:IsA("Part") then
		local old = p:FindFirstChild("Rock")
		if old then old:Destroy() end
		local rock = rocks[id % 3 + 1]:Clone()
		rock.Name = "Rock"
		rock.Size = p.Size * 1.16
		rock.CFrame = p.CFrame * CFrame.Angles(0, (id % 2) * math.pi, 0)
		rock.Anchored, rock.CanCollide, rock.CanTouch, rock.CanQuery = true, false, false, false
		rock.Parent = p
		p.Transparency = 1
		p.CastShadow = false
		made += 1
	end
end
table.insert(out, "boulders " .. made)
return table.concat(out, "\n")
