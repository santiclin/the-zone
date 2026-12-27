--!strict
-- Общий контекст страниц интерфейса: PanelController создаёт его, страницы только рисуют.
local Data=require(script.Parent.MockData)
export type Action={text:string,fn:()->(),primary:boolean?,glyph:string?}
export type Ctx={
	s:Data.State,
	size:Vector2, -- размер рабочей области в единицах разметки
	compact:boolean, -- телефон или маленькое окно
	tall:boolean, -- вертикальный экран
	pick:number?, -- выбранная ячейка
	side:string, -- "bag" | "shop": откуда выбор
	tab:number, -- раздел КПК
	log:{{who:string,text:string,quiet:boolean?}}, -- разговор; who "" — игрок, "*" — сама игра; quiet — ответ уже в ленте
	brief:string, -- задание, о котором сейчас рассказывают
	heard:{[string]:boolean}, -- о чём игрок уже спросил
	say:(string)->(), -- произнести реплику собеседника
	request:(string,number,number?)->(),
	click:()->(),
	draw:()->(),
	show:(string)->(),
	choose:(string,number)->(),
	menu:(number,InputObject)->(), -- действия с предметом рядом с курсором
	asked:(string)->boolean, -- ждём ли подтверждения этого действия
	ask:(string)->(),
	scroll:(Instance,string,UDim2,UDim2)->ScrollingFrame,
	fit:(ScrollingFrame,number,number?)->(), -- высота содержимого; возвращает прежнюю прокрутку
	grab:(GuiButton,number)->(), -- из этой ячейки можно тянуть предмет
	drop:(GuiObject,(number)->())->(), -- сюда можно бросить
}
return {}
