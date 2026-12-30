--!strict
-- Свойства предмета строками для карточки: подпись, значение, хорошо это или плохо.
local T=require(script.Parent.Parent.Shared.Types)
local Upgrades=require(script.Parent.Parent.Shared.Upgrades)
local Items=require(script.Parent.Parent.Shared.Items)
export type Fact={label:string,value:string,good:boolean?}
local shields:{[string]:string}={Bullet="Пули",Melee="Удары",Claw="Когти",Fire="Жар",Electric="Ток",Chemical="Химия",Radiation="Радиация",Gravity="Гравитация",Emission="Выброс",Explosion="Взрыв",Psi="Пси"}
local order={"Bullet","Claw","Melee","Explosion","Fire","Electric","Chemical","Radiation","Gravity","Psi","Emission"}
local function signed(n:number,unit:string):string
	return (if n>0 then "+" else "−")..string.format("%g",math.abs(math.round(n*100)/100))..unit
end
-- levels: улучшения этого экземпляра, числа показываются уже с ними.
local function facts(def:T.ItemDef,levels:Upgrades.Levels?):{Fact}
	local out:{Fact}={}
	local function add(label:string,value:string,good:boolean?) table.insert(out,{label=label,value=value,good=good}) end
	local function change(label:string,n:number?,unit:string,bad:boolean?)
		if n and n~=0 then add(label,signed(n,unit),(n>0)~=(bad==true)) end
	end
	local function guard(list:{[any]:number}?)
		if not list then return end
		for _,kind in order do
			local n=list[kind]
			if n then add(shields[kind],signed(math.round(n*100),"%"),n>0) end
		end
	end
	local w=if def.weapon then Upgrades.weapon(def.weapon,levels) else nil
	if w then
		local feeds:{string}={}
		local types:{string}=w.ammoTypes or {}
		for _,id in types do
			local ammo=Items.get(id)
			local round=if ammo then ammo.ammo else nil
			if ammo and round then
				table.insert(feeds,if round.slug then "пули" elseif round.hide then "бронебойные" else (ammo.name:gsub("^Патроны ","")))
			end
		end
		if #feeds>0 then add("Патроны",table.concat(feeds,", ")) end
		add("Урон",if w.pellets and w.pellets>1 then w.damage.." × "..w.pellets else tostring(w.damage))
		add("Темп",w.rpm.." в/мин")
		if w.magazine then add("Магазин",tostring(w.magazine)) end
		if w.reloadTime then add("Перезарядка",string.format("%.2g с",w.reloadTime)) end
		if w.kind=="Firearm" then
			add("Дальность",w.range.." м")
			add("Разброс",string.format("%.3g°",w.spread))
			if w.noise then change("Шум",(w.noise-1)*100,"%",true) end
			if w.recoil then change("Отдача",(w.recoil-1)*100,"%",true) end
			if w.tough then add("Клинит","никогда",true) end
			if w.pierce then add("Пробивает","любую броню",true) end
			if w.refund then add("В голову","патрон цел",true) end
		end
	end
	local a=if def.armor then Upgrades.armor(def.armor,levels) else nil
	if a then
		guard(a.protection :: any)
		if a.beltShield then change("Излучение артефактов",-a.beltShield*100,"%",true) end
		change("Переноска",a.carryBonus," кг")
		if a.noSprint then add("Бег","нет",false) end
		if a.hearing then change("Слышно бег",(a.hearing-1)*100,"%",true) end
		if a.speedMultiplier and a.speedMultiplier~=1 then change("Скорость",(a.speedMultiplier-1)*100,"%") end
	end
	local c=def.consumable
	if c then
		change("Здоровье",c.health,"")
		change("Сытость",c.food,"")
		change("Вода",c.water,"")
		change("Силы",c.stamina,"")
		change("Радиация",c.radiation,"",true)
		change("Кровотечение",c.bleeding,"",true)
	end
	local r=def.artifact
	if r then
		change("Радиация",r.radiationPerSecond," /с",true)
		change("Здоровье",r.healthPerSecond," /с")
		if r.staminaRegen then change("Силы",r.staminaRegen*100,"%") end
		change("Переноска",r.carryWeight," кг")
		if r.bleedingResist then change("Свёртываемость",r.bleedingResist*100,"%") end
		guard(r.protection :: any)
	end
	local m=def.ammo
	if m then
		add("Калибр",m.caliber)
		add("Пробитие",math.round(m.penetration*100).."%")
		if m.hide then
			add("Урон без брони",math.round((m.damageMultiplier-1)*100).."%",false)
			add("Против мутантов","слабее",false)
		end
		if m.slug then
			add("Дальность",m.slug.range.." м",true)
			add("Разброс",string.format("%.3g°",m.slug.spread),true)
		end
	end
	local k=def.mod
	if k then
		if k.noise then change("Шум",(k.noise-1)*100,"%",true) end
		if k.range then change("Дальность",(k.range-1)*100,"%") end
		if k.spread then change("Разброс",(k.spread-1)*100,"%",true) end
		if k.recoil then change("Отдача",(k.recoil-1)*100,"%",true) end
		if k.scoped then add("Оптика","есть",true) end
		if k.magazine then change("Магазин",k.magazine,"") end
		if k.reload then change("Перезарядка",(k.reload-1)*100,"%",true) end
		if k.underbarrel then
			local ammo=Items.get(k.underbarrel.ammo)
			add("Выстрел",if ammo then ammo.name else k.underbarrel.ammo,true)
			add("Урон взрыва",tostring(k.underbarrel.damage),true)
		end
	end
	local g=def.throwable
	if g and g.damage then
		add("Урон",tostring(g.damage))
		add("Радиус",tostring(g.radius).." м")
		add("Запал",tostring(g.fuse).." с")
	end
	for _,u in Upgrades.forItem(def) do
		local level=if levels then levels[u.id] else nil
		if level then add(u.name,if u.max>1 then level.." из "..u.max else "есть",true) end
	end
	return out
end
return {facts=facts}
