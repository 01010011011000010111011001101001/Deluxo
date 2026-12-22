-- Generated station metadata; images shared with the walk radio HUD.
local catalog={}
do local s={title="Haitian Mixtape",image="sav_walk_radio_art/hidden_radio_haitian_mixtape.png"};catalog[0x3844B720]=s;end
do local s={title="Afrobank FM",image="sav_walk_radio_art/radio_afrobank_fm.png"};catalog[0xF3992334]=s;end
do local s={title="Back Country",image="sav_walk_radio_art/radio_back_country.png"};catalog[0xF2082835]=s;end
do local s={title="CircoLoco",image="sav_walk_radio_art/radio_circoloco.png"};catalog[0xE3D4F136]=s;end
do local s={title="Cocoteo FM",image="sav_walk_radio_art/radio_cocoteo_fm.png"};catalog[0xA9A65866]=s;end
do local s={title="Dirty South Classics",image="sav_walk_radio_art/radio_dirty_south_classics.png"};catalog[0xCBC02B72]=s;end
do local s={title="Emotion 98.3",image="sav_walk_radio_art/radio_emotion.png"};catalog[0x6C585BEC]=s;end
do local s={title="Flash FM",image="sav_walk_radio_art/radio_flash_fm.png"};catalog[0x89290E4E]=s;end
do local s={title="Gloriana Blues",image="sav_walk_radio_art/radio_gloriana_blues.png"};catalog[0xBD3EE99F]=s;end
do local s={title="Honey FM",image="sav_walk_radio_art/radio_honey_fm.png"};catalog[0xBD4F1E73]=s;end
do local s={title="Kaleidoscope FM",image="sav_walk_radio_art/radio_kaleidoscope_fm.png"};catalog[0xEF31C3E4]=s;catalog[0x4713BFE5]=s;end
do local s={title="La Ola",image="sav_walk_radio_art/radio_la_ola.png"};catalog[0x1E46DD6F]=s;end
do local s={title="Leonida Jazz Radio",image="sav_walk_radio_art/radio_leonida_jazz_radio.png"};catalog[0x0D1D1DEF]=s;catalog[0x1E892F85]=s;end
do local s={title="Mudclub",image="sav_walk_radio_art/radio_mudclub.png"};catalog[0xFD094486]=s;end
do local s={title="On-U",image="sav_walk_radio_art/radio_on_u.png"};catalog[0x2D31AB60]=s;end
do local s={title="Stockyard FM",image="sav_walk_radio_art/radio_stockyard_fm.png"};catalog[0xCBECB4F9]=s;end
do local s={title="Symphony FM",image="sav_walk_radio_art/radio_symphony_fm.png"};catalog[0x52D5C2C4]=s;end
do local s={title="The Chamber",image="sav_walk_radio_art/radio_the_chamber.png"};catalog[0x5869FB39]=s;end
do local s={title="The Vault",image="sav_walk_radio_art/radio_the_vault.png"};catalog[0x914C61B6]=s;catalog[0x5C98C981]=s;end
do local s={title="The Wipe",image="sav_walk_radio_art/radio_the_wipe.png"};catalog[0xCBCA9AA8]=s;end
do local s={title="V-Rock",image="sav_walk_radio_art/radio_v_rock.png"};catalog[0xC93A6878]=s;end
do local s={title="VCRR",image="sav_walk_radio_art/radio_vcrr.png"};catalog[0xA7E557A1]=s;end
do local s={title="Vice City FM",image="sav_walk_radio_art/radio_vice_city_fm.png"};catalog[0xF7AA5DA0]=s;end
do local s={title="WKTT",image="sav_walk_radio_art/radio_wktt.png"};catalog[0x8AA15692]=s;end
do local s={title="Worldwide FM",image="sav_walk_radio_art/radio_wwfm.png"};catalog[0xACBC6409]=s;catalog[0xB46E0D85]=s;end
local ui=vise and vise.ui
local events=vise and vise.events
if not (ui and type(ui.on_hud)=="function" and type(ui.draw_rect)=="function" and type(ui.draw_text)=="function" and events and type(events.on)=="function") then return end
local shown,stations,selected,current=false,{},1,nil
local perPage=7
local function stationId(n)
    if type(n)~="number" or n~=n or n%1~=0 or n< -2147483648 or n>4294967295 then return nil end
    return n<0 and n+4294967296 or n
end
events.on("sav.deluxo.radio.station.list.v1",function(evt)
    if type(evt)~="table" or type(evt.show)~="boolean" then return end
    if not evt.show then shown=false; return end
    local list={}
    if type(evt.stations)=="table" then
        for i=1,math.min(#evt.stations,128) do list[i]=stationId(evt.stations[i]) or false end
    end
    local cursor=evt.selected
    if type(cursor)~="number" or cursor~=cursor or cursor<1 or cursor>#list or cursor%1~=0 then cursor=1 end
    shown,stations,selected,current=true,list,cursor,stationId(evt.current)
end)
local function rect(x,y,w,h,r,g,b,a,round) ui.draw_rect(x,y,w,h,r,g,b,a,round or 0) end
local function txt(x,y,t,r,g,b,a) ui.draw_text(x,y,t,r,g,b,a or 1) end
local function drawArt(art,x,y)
    rect(x,y,29,29,.09,.16,.24,1,4)
    if art and type(ui.draw_image)=="function" then
        local ok,loaded=pcall(ui.draw_image,art.image,x+2,y+2,25,25,1,1,1,1)
        if ok and loaded==true then return end
    end
    for i=1,4 do
        local size=4+(i%3)*4
        rect(x+5+i*3.9,y+14.5-size*.5,2,size,.48,.71,.89,.81,1)
    end
end
ui.on_hud(function()
    if not shown then return end
    local x,y,w,h=26,198,412,400
    rect(x+3,y+4,w,h,0,0,0,.48,12)
    rect(x,y,w,h,.03,.078,.133,.97,12)
    rect(x+2,y+12,3,h-24,.31,.73,1,.92,2)
    txt(x+16,y+14,"SAV  /  RADIO",.55,.77,.92)
    txt(x+16,y+36,"Station picker",.95,.98,1)
    local n=#stations
    local pages=math.max(1,math.ceil(n/perPage))
    local page=math.floor((selected-1)/perPage)+1
    txt(x+w-74,y+36,tostring(page).." / "..tostring(pages),.57,.71,.84)
    rect(x+16,y+60,w-32,1,.24,.39,.53,.72)
    if n==0 then txt(x+16,y+93,"No stations available",.74,.82,.92) end
    for i=(page-1)*perPage+1,math.min(page*perPage,n) do
        local k=stations[i]
        local art=k and catalog[k]
        local currentArt=current and catalog[current]
        local active=not not (k and current and (current==k or (art and art==currentArt)))
        local row=y+70+((i-1)%perPage)*42
        if i==selected then
            rect(x+12,row,w-24,38,.105,.227,.348,1,6)
            rect(x+12,row+5,2,28,.35,.76,1,1,2)
        end
        drawArt(art,x+20,row+4)
        local title=art and art.title or (k and string.format("Station %08X",k) or "Unavailable station")
        txt(x+62,row+11,title,.94,.97,1)
        if active then txt(x+w-81,row+11,"TUNED",.50,.85,1,.96) end
    end
    rect(x+16,y+h-35,w-32,1,.24,.39,.53,.72)
    txt(x+16,y+h-27,"LEFT / RIGHT: SELECT   ENTER: TUNE   I: CLOSE",.68,.80,.92)
end)
