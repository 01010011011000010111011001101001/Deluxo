-- SAV Radio: station metadata, generated from the existing radio assets.
local catalog={}
do local art={title="Haitian Mixtape",image="sav_walk_radio_art/hidden_radio_haitian_mixtape.png",rgb={0.988235,0.474510,0.478431}};catalog[0x3844B720]=art;end
do local art={title="Afrobank FM",image="sav_walk_radio_art/radio_afrobank_fm.png",rgb={0.356863,0.988235,0.450980}};catalog[0xF3992334]=art;end
do local art={title="Back Country",image="sav_walk_radio_art/radio_back_country.png",rgb={0.552941,0.580392,0.988235}};catalog[0xF2082835]=art;end
do local art={title="CircoLoco",image="sav_walk_radio_art/radio_circoloco.png",rgb={0.988235,0.474510,0.478431}};catalog[0xE3D4F136]=art;end
do local art={title="Cocoteo FM",image="sav_walk_radio_art/radio_cocoteo_fm.png",rgb={0.988235,0.474510,0.803922}};catalog[0xA9A65866]=art;end
do local art={title="Dirty South Classics",image="sav_walk_radio_art/radio_dirty_south_classics.png",rgb={0.988235,0.780392,0.356863}};catalog[0xCBC02B72]=art;end
do local art={title="Emotion 98.3",image="sav_walk_radio_art/radio_emotion.png",rgb={0.988235,0.509804,0.474510}};catalog[0x6C585BEC]=art;end
do local art={title="Flash FM",image="sav_walk_radio_art/radio_flash_fm.png",rgb={0.988235,0.580392,0.356863}};catalog[0x89290E4E]=art;end
do local art={title="Gloriana Blues",image="sav_walk_radio_art/radio_gloriana_blues.png",rgb={0.988235,0.780392,0.356863}};catalog[0xBD3EE99F]=art;end
do local art={title="Honey FM",image="sav_walk_radio_art/radio_honey_fm.png",rgb={0.988235,0.733333,0.356863}};catalog[0xBD4F1E73]=art;end
do local art={title="Kaleidoscope FM",image="sav_walk_radio_art/radio_kaleidoscope_fm.png",rgb={0.756863,0.513725,0.988235}};catalog[0xEF31C3E4]=art;catalog[0x4713BFE5]=art;end
do local art={title="La Ola",image="sav_walk_radio_art/radio_la_ola.png",rgb={0.772549,0.513725,0.988235}};catalog[0x1E46DD6F]=art;end
do local art={title="Leonida Jazz Radio",image="sav_walk_radio_art/radio_leonida_jazz_radio.png",rgb={0.356863,0.737255,0.988235}};catalog[0x0D1D1DEF]=art;catalog[0x1E892F85]=art;end
do local art={title="Mudclub",image="sav_walk_radio_art/radio_mudclub.png",rgb={0.988235,0.596078,0.356863}};catalog[0xFD094486]=art;end
do local art={title="On-U",image="sav_walk_radio_art/radio_on_u.png",rgb={0.988235,0.474510,0.521569}};catalog[0x2D31AB60]=art;end
do local art={title="Stockyard FM",image="sav_walk_radio_art/radio_stockyard_fm.png",rgb={0.356863,0.835294,0.988235}};catalog[0xCBECB4F9]=art;end
do local art={title="Symphony FM",image="sav_walk_radio_art/radio_symphony_fm.png",rgb={0.988235,0.474510,0.619608}};catalog[0x52D5C2C4]=art;end
do local art={title="The Chamber",image="sav_walk_radio_art/radio_the_chamber.png",rgb={0.988235,0.474510,0.490196}};catalog[0x5869FB39]=art;end
do local art={title="The Vault",image="sav_walk_radio_art/radio_the_vault.png",rgb={0.988235,0.474510,0.627451}};catalog[0x914C61B6]=art;catalog[0x5C98C981]=art;end
do local art={title="The Wipe",image="sav_walk_radio_art/radio_the_wipe.png",rgb={0.356863,0.854902,0.988235}};catalog[0xCBCA9AA8]=art;end
do local art={title="V-Rock",image="sav_walk_radio_art/radio_v_rock.png",rgb={0.988235,0.474510,0.513725}};catalog[0xC93A6878]=art;end
do local art={title="VCRR",image="sav_walk_radio_art/radio_vcrr.png",rgb={0.988235,0.850980,0.356863}};catalog[0xA7E557A1]=art;end
do local art={title="Vice City FM",image="sav_walk_radio_art/radio_vice_city_fm.png",rgb={0.988235,0.474510,0.698039}};catalog[0xF7AA5DA0]=art;end
do local art={title="WKTT",image="sav_walk_radio_art/radio_wktt.png",rgb={0.988235,0.486275,0.396078}};catalog[0x8AA15692]=art;end
do local art={title="Worldwide FM",image="sav_walk_radio_art/radio_wwfm.png",rgb={0.988235,0.552941,0.356863}};catalog[0xACBC6409]=art;catalog[0xB46E0D85]=art;end
local gameui=vise and vise.gameui
local phone=gameui and gameui.phone
local ui=vise and vise.ui
local events=vise and vise.events
local input=vise and vise.input
local function api(object,methods)
    if type(object)~="table" then return false end
    for _,name in ipairs(methods) do if type(object[name])~="function" then return false end end
    return true
end
if not (api(vise,{"on_tick","on_unload"}) and api(gameui,{"available","picture_load"}) and
    api(phone,{"app_add","app_poll","app_remove","is_open","screen_rect","screen_state","overlay_set"}) and
    api(ui,{"on_hud","viewport_size","draw_text","draw_rect","push_clip_rect","pop_clip_rect"}) and
    api(events,{"on","emit"}) and api(input,{"just_pressed"})) then
    if vise and type(vise.log)=="function" then vise.log("SAV Radio phone: required phone or overlay API not available") end
    return
end
local APP,ICON="sav_deluxo_radio","sav_deluxo_phone_radio_icon.png"
local COMMAND,STATE="sav.deluxo.radio.phone.command.v1","sav.deluxo.radio.phone.state.v1"
local tile,icon,visible,claim,listPage=nil,nil,false,false,false
local retry,query,phase,age=0,0,0,0
local launchLeft,claimGrace,checkedRect,reportedFocus=0,0,false,false
local rows,available,playing,station,needsClef,received,cursor={},false,false,nil,false,false,1
local function norm(n)
    if type(n)~="number" or n~=n or n%1~=0 or n< -2147483648 or n>4294967295 then return nil end
    return n<0 and n+4294967296 or n
end
local function send(a,id)
    local p={action=a}; if a=="select" then p.station=id end
    pcall(events.emit,COMMAND,p)
end
local function exit()
    visible,listPage,received=false,false,false
    claimGrace,checkedRect=0,false
    if tile and claim then pcall(phone.overlay_set,tile,false) end
    claim=false
end
events.on(STATE,function(s)
    if type(s)~="table" then return end
    local selected=rows[cursor]
    station=norm(s.station);available=s.available==true;needsClef=s.needsClef==true
    playing=available and s.playing==true;received=true;age=0
    if type(s.stations)=="table" then
        rows={};local seen={}
        for i=1,math.min(#s.stations,128) do
            local id=norm(s.stations[i]);local art=id and catalog[id]
            if id and id~=0 and not seen[art or id] then rows[#rows+1]=id;seen[art or id]=true end
        end
        cursor=1
        for i,id in ipairs(rows) do
            if id==(selected or station) or (catalog[id] and catalog[id]==catalog[selected or station]) then cursor=i;break end
        end
    end
end)
local function press(k,pad)
    return input.just_pressed(k) or (pad and type(input.pad_just_pressed)=="function" and input.pad_just_pressed(pad))
end
local function snapshot()
    local ok,state=pcall(phone.screen_state)
    return ok and type(state)=="table" and state or nil
end
local function owns(s)
    s=s or snapshot()
    return s and s.home_active==true and tonumber(s.overlay_token)==tile
end
local function ourFocus(s)
    if s and s.focused_app_kind=="vise_app" and tonumber(s.focused_app_id)==tile then return true end
    if type(phone.selected_app)~="function" then return false end
    local ok,p=pcall(phone.selected_app)
    return ok and type(p)=="table" and (tonumber(p.id)==tile or (p.custom==true and tonumber(p.tile_id)==tile))
end
local function log(msg)
    if type(vise.log)=="function" then vise.log("SAV Radio phone: "..msg) end
end
vise.on_tick(function(dt)
    if type(dt)~="number" or not (dt>0 and dt<1) then dt=.016 end
    if not tile then
        retry=retry-dt
        if retry<=0 and gameui.available() and (type(ui.available)~="function" or ui.available()) then
            retry=2
            if not icon then
                local key=gameui.picture_load(ICON)
                if type(key)=="string" or (type(key)=="number" and key~=0) then icon=key end
            end
            if icon then
                local id=phone.app_add(APP,"SAV Radio",icon)
                if type(id)=="number" and id>0 then tile=id;log(string.format("registered native tile 0x%08x",id)) end
            end
        end
    end
    if not tile or not phone.is_open() then
        launchLeft=0;reportedFocus=false
        if visible then exit() end
        return
    end
    if not visible then
        local s=snapshot()
        local okay,launch=pcall(phone.app_poll,tile)
        if okay and ((tonumber(launch) or 0)>0 or launch==true) then
            launchLeft=.7
            log("native tile launch received")
        elseif s and s.home_active==true and ourFocus(s) then
            if not reportedFocus then log("native tile focused");reportedFocus=true end
            if press("ENTER","A") or press("SHIFT") then
                launchLeft=.7
                log("focused tile confirm received")
            end
        else reportedFocus=false end
        if launchLeft>0 then
            launchLeft=launchLeft-dt
            local token=s and tonumber(s.overlay_token) or 0
            if s and s.home_active==true and s.native_overlay_busy~=true and token==0 then
                local ok,active=pcall(phone.overlay_set,tile,true,"SAV Radio")
                if ok and (active==true or active==1) then
                    visible,claim,listPage,received=true,true,false,false
                    query,age,claimGrace,launchLeft=.25,0,.22,0
                    log("phone surface claimed");send("status")
                end
            end
            if launchLeft<=0 and not visible then
                launchLeft=0
                log("phone launch expired before the home surface was available")
                if s and (tonumber(s.overlay_token) or 0)==0 and s.native_overlay_busy~=true then pcall(phone.overlay_set,tile,false) end
            end
        end
        return -- Opening Accept cannot also perform a player action.
    end
    local s=snapshot()
    if not owns(s) then
        claimGrace=claimGrace-dt
        if claimGrace<=0 or (s and (tonumber(s.overlay_token) or 0)~=0) then log("phone surface released");exit() end
        return
    end
    claimGrace=0
    if playing then phase=(phase+dt*6)%6.283185307 end
    age=age+dt;query=query-dt
    if query<=0 then query=.25;send("status") end
    if press("BACKSPACE","B") or press("ESCAPE") then
        if listPage then listPage=false else exit() end
        return
    end
    if listPage then
        local n=#rows
        if n>0 then
            if press("UP","DPAD_UP") or press("LEFT","DPAD_LEFT") then cursor=(cursor-2)%n+1
            elseif press("DOWN","DPAD_DOWN") or press("RIGHT","DPAD_RIGHT") then cursor=cursor%n+1
            elseif press("ENTER","A") and received and available and not needsClef and age<3 then send("select",rows[cursor]);listPage=false end
        end
    elseif press("UP","DPAD_UP") or press("ENTER","A") then
        listPage=true;cursor=1
        for i,id in ipairs(rows) do if id==station or (catalog[id] and catalog[id]==catalog[station]) then cursor=i;break end end
    elseif received and available and not needsClef and age<3 then
        if press("LEFT","DPAD_LEFT") then send("prev")
        elseif press("RIGHT","DPAD_RIGHT") then send("next")
        elseif press("DOWN","DPAD_DOWN") or press("SPACE") then send("play_toggle") end
    end
end)
local white,muted,cyan={.94,.98,1,1},{.62,.75,.85,1},{.44,.82,1,1}
local bg,card,selected={.032,.075,.122,1},{.071,.153,.241,1},{.117,.287,.412,1}
local function box(x,y,w,h,c,round)
    ui.draw_rect(x,y,w,h,c[1],c[2],c[3],c[4] or 1,round or 0)
end
local function txt(x,y,s,size,c,align,weight)
    if type(ui.draw_text_px)=="function" and ui.draw_text_px(x,y,s,size,c[1],c[2],c[3],c[4] or 1,weight or 0,align or 0)==true then return end
    if align and align~=0 then
        local width=type(ui.measure_text)=="function" and ui.measure_text(s) or #s*7
        x=x-width*(align==1 and .5 or 1)
    end
    ui.draw_text(x,y,s,c[1],c[2],c[3],c[4] or 1)
end
local function art(x,y,d,id)
    box(x,y,d,d,card,d*.09)
    local m=catalog[id]
    if m and type(ui.draw_image)=="function" then
        local ok,value=pcall(ui.draw_image,m.image,x+d*.03,y+d*.03,d*.94,d*.94,1,1,1,1)
        if ok and value==true then return end
    end
    for i=0,4 do
        local ht=d*(.26+.36*math.sin(math.pi*i/4))
        box(x+d*(.25+i*.105),y+(d-ht)*.5,d*.06,ht,cyan,d*.02)
    end
end
local function title(id)
    local a=catalog[id]
    return a and a.title or (id and id~=0 and string.format("Station %08X",id) or "Choose a station")
end
vise.ui.on_hud(function()
    if not visible or not phone.is_open() or not owns() then return end
    local nx,ny,nw,nh=phone.screen_rect()
    if not checkedRect and type(nx)=="number" and type(ny)=="number" and type(nw)=="number" and type(nh)=="number" then
        checkedRect=true;log(string.format("rendering inside phone rect %.3f %.3f %.3f %.3f",nx,ny,nw,nh))
    end
    local vw,vh=ui.viewport_size()
    if type(nx)~="number" or type(ny)~="number" or type(nw)~="number" or type(nh)~="number" or type(vw)~="number" or type(vh)~="number" or
        not (nx>=0 and ny>=0 and nw>0 and nh>0 and nx+nw<=1.001 and ny+nh<=1.001 and vw>0 and vh>0) then return end
    local x,y,w,h=nx*vw,ny*vh,nw*vw,nh*vh
    if w<100 or h<180 then return end
    local size=math.max(11,math.min(24,math.floor(w*.058)))
    local pad=w*.064
    ui.push_clip_rect(x,y,w,h)
    box(x,y,w,h,bg)
    box(x,y,w,h*.116,card)
    box(x+pad,y+h*.026,w*.011,h*.057,cyan,2)
    txt(x+pad*1.4,y+h*.032,"SAV RADIO",size+3,white,0,2)
    if listPage then
        local pageSize=6
        local first=math.floor((cursor-1)/pageSize)*pageSize+1
        local total=math.max(1,math.ceil(#rows/pageSize))
        txt(x+pad,y+h*.146,"STATIONS",size,cyan,0,2)
        txt(x+w-pad,y+h*.146,tostring(math.floor((first-1)/pageSize)+1).." / "..tostring(total),size-2,muted,2)
        if #rows==0 then txt(x+w*.5,y+h*.32,"No stations available",size,muted,1) end
        for i=first,math.min(first+pageSize-1,#rows) do
            local iy=y+h*(.22+(i-first)*.10)
            local rowH=h*.085
            box(x+pad,iy,w-pad*2,rowH,i==cursor and selected or card,5)
            local d=math.min(rowH*.83,w*.15)
            art(x+pad+w*.023,iy+(rowH-d)*.5,d,rows[i])
            local id=rows[i];local active=id==station or (catalog[id] and catalog[id]==catalog[station])
            txt(x+pad+w*.047+d,iy+rowH*.23,title(id),size-1,white,0,1)
            if active then box(x+w-pad-w*.022,iy+rowH*.38,w*.009,rowH*.26,cyan,3) end
        end
        txt(x+w*.5,y+h*.875,"Arrows: Select    Enter / A: Tune",size-2,white,1)
        txt(x+w*.5,y+h*.925,"Backspace / B: Player",size-2,muted,1)
    else
        local d=math.min(w*.64,h*.38)
        art(x+(w-d)*.5,y+h*.16,d,station)
        txt(x+w*.5,y+h*.576,title(station),size+2,white,1,2)
        local live=received and age<3
        local status=not live and "Connecting..." or (needsClef and "Open Clef to enable radio" or
            (not available and "Radio unavailable" or (playing and "PLAYING" or (station and station~=0 and "PAUSED" or "RADIO OFF"))))
        local m=catalog[station];local accent=m and m.rgb or cyan
        txt(x+w*.5,y+h*.646,status,size-1,accent,1,1)
        for i=0,10 do
            local a=live and playing and (.25+.75*math.abs(math.sin(phase+i*.81)*math.cos(phase*.57+i*.31))) or .12
            local bh=h*(.006+a*.049)
            box(x+w*(.355+i*.027),y+h*.736-bh*.5,w*.013,bh,accent,2)
        end
        txt(x+w*.5,y+h*.81,"Left / Right: Station",size-2,white,1)
        txt(x+w*.5,y+h*.857,"Down: Play / Pause",size-2,white,1)
        txt(x+w*.5,y+h*.904,"Enter / A: Stations",size-2,cyan,1)
        txt(x+w*.5,y+h*.95,"Backspace / B: Close",size-2,muted,1)
    end
    ui.pop_clip_rect()
end)
vise.on_unload(function()
    exit()
    if tile then pcall(phone.app_remove,tile);tile=nil end
end)

