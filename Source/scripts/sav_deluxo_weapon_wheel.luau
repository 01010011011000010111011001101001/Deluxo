-- SAV Deluxo V59 weapon wheel, GTA Story Mode only.
-- The Deluxo owns this worker. It spawns no objects and never modifies the donor.
local function call(name,sig,...)
    local ok,a,b,c=pcall(vise.native.call,name,sig,...)
    if ok then return a,b,c end
end
local function xyz(...)
    for i=1,3 do
        local v=select(i,...)
        if type(v)~="number" or v~=v or math.abs(v)>=1e7 then return false end
    end
    return true
end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local function exists(h)
    return type(h)=="string" and vise.native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
end
local function now()
    if vise.perf and vise.perf.now_ms then return vise.perf.now_ms()*.001 end
    return os.clock()
end
-- Offline Story Mode only. Uses the stock GTA VI Lazer missile.
-- No lock-on, targeting, inventory changes, or custom projectile simulation.
local ROCKET_WEAPON=0x45EAE10D
local INPUT_VEH_ATTACK=0xF4330038
local INPUT_ATTACK=0x07CE1E61

-- Aim through the gameplay camera's centre using GTA's own screen and LOS natives.
-- One sample per shot; the stock projectile is not steered after launch.
local function rocketCameraPoint(a)
    local cx,cy,cz=call("CAMERA::GET_GAMEPLAY_CAM_COORD","->v3")
    local pitch,roll,yaw=call("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
    if not xyz(cx,cy,cz) or not xyz(pitch,roll,yaw) then return end
    local sx,sy=buffer.create(4),buffer.create(4)
    local best,dx,dy,dz=0.01,nil,nil,nil
    for _,k in ipairs({1,math.pi/180}) do
        local p,h=pitch*k,yaw*k
        local vx,vy,vz=-math.sin(h)*math.cos(p),math.cos(h)*math.cos(p),math.sin(p)
        if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",
            cx+vx*30,cy+vy*30,cz+vz*30,sx,sy)==true then
            local err=(buffer.readf32(sx,0)-.5)^2+(buffer.readf32(sy,0)-.5)^2
            if err<best then best,dx,dy,dz=err,vx,vy,vz end
        end
    end
    if not dx then return end
    local reach=500.0
    local tx,ty,tz=cx+dx*reach,cy+dy*reach,cz+dz*reach
    local ray=call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE",
        "v3,v3,i32,h,i32->i32",cx,cy,cz,tx,ty,tz,-1,a.veh,7)
    if type(ray)=="number" and ray>0 then
        local hit,pt,normal,entity=buffer.create(4),buffer.create(24),buffer.create(24),buffer.create(16)
        local result=call("SHAPETEST::GET_SHAPE_TEST_RESULT","i32,buf,buf,buf,buf,b->i32",ray,hit,pt,normal,entity,false)
        if result==2 and buffer.readu32(hit,0)~=0 then
            local bestError=.16
            for _,stride in ipairs({4,8}) do
                local hx,hy,hz=buffer.readf32(pt,0),buffer.readf32(pt,stride),buffer.readf32(pt,stride*2)
                local vx,vy,vz=hx-cx,hy-cy,hz-cz
                local dist=vx*dx+vy*dy+vz*dz
                local err=(vx-dist*dx)^2+(vy-dist*dy)^2+(vz-dist*dz)^2
                if dist>1 and dist<=reach+1 and err<bestError then
                    tx,ty,tz,bestError=hx,hy,hz,err
                end
            end
        end
    end
    return tx,ty,tz
end



local SCRIPT_GUN=0x3DB03763 -- stock GTA scripts use this SM-69 with the scripted shot native
local INPUT_OPEN_WHEEL_MENU=0xAC4BD4F1
local INPUT_LOOK_LR=0xA987235F
local wheelHUD=nil
local function wheelDisplayReady()
    local u=vise.ui
    return u and u.available and u.available() and u.draw_rect and u.draw_text and u.draw_line and u.viewport_size
end
local function gunForWheel(a)
    if a.wheelGunChecked then return a.wheelGun end
    a.wheelGunChecked=true
    for _,id in ipairs({SCRIPT_GUN}) do
        if id~=ROCKET_WEAPON and call("WEAPON::IS_WEAPON_VALID","u32->b",id)==true then
            a.wheelGun=id
            break
        end
    end
    return a.wheelGun
end
local function setDeluxoWeapon(a,slot)
    local side=a.rockets and a.rockets.side or -1
    a.rockets=nil
    local id
    if slot=="gun" then id=gunForWheel(a)
    elseif slot=="missile" then id=ROCKET_WEAPON
    else return end
    if not id or call("WEAPON::IS_WEAPON_VALID","u32->b",id)~=true then
        vise.log("Deluxo wheel: "..slot.." unavailable; selected None")
        return
    end
    a.rockets={side=side,wait=.16,gun=slot=="gun",weapon=id}
    vise.log("Deluxo wheel: selected "..slot.." ("..tostring(id)..")")
end
local function currentWheelSlot(a)
    if not a.rockets then return "none" end
    return a.rockets.gun and "gun" or "missile"
end
local function updateDeluxoWheel(a,dt)
    wheelHUD=nil
    if not a or not a.wheelRider then
        if a then a.rockets=nil; a.bikeWheel=nil end
        return false
    end
    if not wheelDisplayReady() then a.bikeWheel=nil; return false end
    local input=vise.input
    local key=input.is_key_down
    local pad=input.pad_is_down
    local rawQ=key(0x51)
    local rawPad=pad and pad("LB")
    local held=rawQ or rawPad
    call("PAD::DISABLE_CONTROL_ACTION","i32,u32,b->",0,INPUT_OPEN_WHEEL_MENU,false)
    if not held then
        if a.bikeWheel then
            local slot=a.bikeWheel.slot
            a.bikeWheel=nil
            if currentWheelSlot(a)~=slot then setDeluxoWeapon(a,slot) end
            a.wheelFireRelease=true
            return true
        end
        return false
    end
    local w=a.bikeWheel or {slot=currentWheelSlot(a),x=0,y=0,quiet=0}
    a.bikeWheel=w
    if rawQ and key(0x31) then
        w.slot="gun"
    elseif rawQ and key(0x32) then
        w.slot="missile"
    elseif rawQ and key(0x33) then
        w.slot="none"
    elseif rawPad and not rawQ then
        local x=input.pad_axis and tonumber(input.pad_axis("RX")) or 0
        local y=input.pad_axis and tonumber(input.pad_axis("RY")) or 0
        if pad("DPAD_DOWN") or (y<-.35 and -y>=math.abs(x)) then w.slot="none"
        elseif pad("DPAD_LEFT") or x<-.35 then w.slot="gun"
        elseif pad("DPAD_RIGHT") or x>.35 then w.slot="missile" end
        w.x,w.y,w.quiet=0,0,0
        w.pitch,w.yaw=nil,nil
    else
        local lookUD=0xD2047988
        local function axis(id)
            local bound=tonumber(call("PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,id)) or 0
            local unbound=tonumber(call("PAD::GET_CONTROL_UNBOUND_NORMAL","i32,u32->f32",0,id)) or 0
            return math.abs(unbound)>math.abs(bound) and unbound or bound
        end
        local mx,my=axis(INPUT_LOOK_LR),axis(lookUD)
        local pitch,roll,yaw=call("CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
        if xyz(pitch,roll,yaw) then
            if w.pitch and w.yaw and math.abs(mx)+math.abs(my)<.002 then
                local turn=(yaw-w.yaw+math.pi)%(2*math.pi)-math.pi
                local tilt=pitch-w.pitch
                if math.abs(turn)<.26 and math.abs(tilt)<.26 then mx,my=-turn*3,-tilt*3 end
            end
            w.pitch,w.yaw=pitch,yaw
        else
            w.pitch,w.yaw=nil,nil
        end
        if math.abs(mx)+math.abs(my)<.002 then
            w.quiet=w.quiet+dt
            if w.quiet>.12 then w.x,w.y=0,0 end
        else
            w.quiet=0
            w.x=clamp(w.x+mx,-.32,.32)
            w.y=clamp(w.y+my,-.32,.32)
            if w.y>.12 and w.y>=math.abs(w.x)*.9 then
                w.slot="none"; w.x,w.y=0,0
            elseif math.abs(w.x)>.12 and math.abs(w.x)>math.abs(w.y)*.9 then
                w.slot=w.x<0 and "gun" or "missile"; w.x,w.y=0,0
            elseif w.y<-.18 then
                w.x,w.y=0,0
            end
        end
    end
    wheelHUD={slot=w.slot,pad=rawPad==true and not rawQ,gunAvailable=gunForWheel(a)~=nil,stamp=now()}
    return true
end
-- HUD only: three translucent cards around an unobstructed center.
local deluxoWheelArt=(function()
    local steel={.51,.54,.59}; local edge={.035,.030,.047}; local chrome={.87,.87,.83}
    local shade={.27,.24,.32}; local olive={.42,.43,.35}; local pink={.58,.42,.55}
    local function poly(out,color,p)
        local lo,hi=1000,-1000
        for i=2,#p,2 do lo=math.min(lo,p[i]);hi=math.max(hi,p[i]) end
        for y=math.floor(lo),math.ceil(hi)-1 do
            local row={}; local sy=y+.5
            local j=#p-1
            for i=1,#p,2 do
                local ax,ay,bx,by=p[j],p[j+1],p[i],p[i+1]
                if (ay<=sy and by>sy) or (by<=sy and ay>sy) then
                    row[#row+1]=ax+(bx-ax)*(sy-ay)/(by-ay)
                end
                j=i
            end
            table.sort(row)
            for i=1,#row-1,2 do out[#out+1]={row[i],y,row[i+1]-row[i],color} end
        end
    end
    local gun={}
    poly(gun,edge,{-68,2,-66,-8,-58,-8,-54,-12,-28,-12,-23,-10,-20,-12,-15,-12,-14,-6,3,-6,7,-8,32,-8,35,-6,65,-6,68,-4,68,5,63,6,57,6,55,10,14,10,11,12,-67,12})
    poly(gun,olive,{-66,3,-64,-6,-57,-6,-52,-10,-29,-10,-23,-8,-19,-10,-17,-10,-16,-4,-11,-4,-11,6,-65,6})
    poly(gun,steel,{-26,-3,65,-3,65,3,53,4,51,8,14,8,10,10,-28,10,-28,5})
    poly(gun,chrome,{-65,-3,-57,-4,-50,-9,-30,-9,-27,-7,-51,-7,-56,-3,-65,-1})
    poly(gun,chrome,{-11,-4,4,-4,8,-6,31,-6,35,-4,65,-4,65,-2,-11,-2})
    poly(gun,pink,{-65,8,-29,8,-25,7,54,6,54,8,13,9,9,10,-65,10})
    poly(gun,shade,{-61,3,-25,3,-25,7,-61,7})
    for n=10,28,6 do poly(gun,edge,{n,-4,n+3,-4,n+3,0,n,0}) end
    local missile={}
    poly(missile,edge,{-63,-4,-62,-16,-40,-16,-29,-6,21,-6,25,-4,21,-13,26,-13,41,-7,54,-7,64,-4,67,0,67,4,62,8,48,10,34,10,24,15,18,15,21,9,-29,9,-39,18,-63,18,-63,8,-66,7,-66,-4})
    poly(missile,olive,{-61,-14,-41,-14,-30,-5,-59,-5})
    poly(missile,pink,{-61,8,-31,8,-40,16,-61,16})
    poly(missile,steel,{-64,-3,36,-3,43,-5,54,-5,62,-2,65,1,64,5,60,6,47,8,34,7,-64,7})
    poly(missile,shade,{-64,2,35,2,45,0,65,0,64,4,60,6,47,8,34,7,-64,7})
    poly(missile,chrome,{-63,-3,37,-3,43,-5,54,-5,61,-3,48,-3,40,0,-63,0})
    poly(missile,chrome,{24,7,34,7,48,7,34,10,21,13})
    poly(missile,steel,{24,-11,38,-6,49,-5,36,-4})
    for _,n in ipairs({-57,-45,-20,1,20}) do poly(missile,steel,{n,-3,n+1,-3,n+1,6,n,6}) end
    return {gun=gun,missile=missile}
end)()
local deluxoWheelLetters={
    A={{0,7,2,0,4,7},{.85,4.3,3.15,4.3}}, D={{0,7,0,0,2.7,0,4,1.4,4,5.6,2.7,7,0,7}},
    E={{4,0,0,0,0,7,4,7},{0,3.5,3.2,3.5}}, G={{4,1,3.1,0,1,0,0,1,0,6,1,7,3,7,4,6,4,3.8,2.3,3.8}},
    I={{2,0,2,7}}, L={{0,0,0,7,4,7}}, M={{0,7,0,0,2,3.7,4,0,4,7}}, N={{0,7,0,0,4,7,4,0}},
    R={{0,7,0,0,3,0,4,1,4,2.5,3,3.5,0,3.5},{2.15,3.5,4,7}},
    S={{4,1,3,0,1,0,0,1,0,2.5,1,3.5,3,3.5,4,4.5,4,6,3,7,1,7,0,6}},
    U={{0,0,0,6,1,7,3,7,4,6,4,0}}
}
local function drawDeluxoWheel()
    local h=wheelHUD
    if not h or now()-h.stamp>.20 then return end
    local ui=vise.ui
    local w,b=ui.viewport_size()
    if type(w)~="number" or type(b)~="number" or w<300 or b<300 then return end
    local cx,cy=w*.5,b*.48
    local r=(math.min(w,b)*.166-4)/1.325
    local tw,th=r*.65,r*.414
    local line,rect=ui.draw_line,ui.draw_rect
    -- No filled center, full-screen tint or opaque disc: the game stays visible between the cards.
    local function ring(x,y,radius,count,rr,g,bl,a,width)
        for i=0,count-1 do
            local p,q=i*math.pi*2/count,(i+1)*math.pi*2/count
            line(x+math.cos(p)*radius,y+math.sin(p)*radius,x+math.cos(q)*radius,y+math.sin(q)*radius,rr,g,bl,a,width)
        end
    end
    ring(cx,cy,r,84,.12,.16,.22,.40,math.max(1,r*.004))
    local function card(slot,x,y)
        local l,t=x-tw/2,y-th/2
        local selected=h.slot==slot
        rect(l+2,t+4,tw,th,.04,.04,.065,.13,0)
        rect(l,t,tw,th,.70,.73,.78,selected and .23 or .15,0)
        local sw=math.max(1,r*(selected and .011 or .004))
        if selected then
            for j=0,10 do
                local inset=sw+(j*j)*tw*.0018
                rect(l+inset,t+sw+j*th*.023,tw-2*inset,th*.025,.98,.35,.62,.31*(1-j/11)^2,0)
            end
        end
        local rr,g,bl,a=.16,.19,.24,.44
        if selected then rr,g,bl,a=1,.98,.99,.96 end
        rect(l,t,tw,sw,rr,g,bl,a,0);rect(l,t+th-sw,tw,sw,rr,g,bl,a,0)
        rect(l,t,sw,th,rr,g,bl,a,0);rect(l+tw-sw,t,sw,th,rr,g,bl,a,0)
        local alpha=(slot=="gun" and not h.gunAvailable) and .42 or .98
        local s=tw/223
        if slot=="none" then
            local rad=s*20
            ring(x,y+1.7*s,rad,28,.035,.029,.04,.85,s*7.2)
            ring(x,y,rad,28,.025,.026,.032,.99,s*8.3)
            ring(x,y,rad,28,.56,.55,.58,.98,s*5.3)
            ring(x,y-.45*s,rad,28,.83,.81,.82,.60,s*1.05)
            local q=rad*.70
            line(x-q,y-q,x+q,y+q,.027,.025,.037,1,s*8)
            line(x-q,y-q,x+q,y+q,.56,.54,.57,1,s*5)
            line(x-q,y-q-s,x+q,y+q-s,.80,.78,.80,.66,s*1.2)
        else
            for _,v in ipairs(deluxoWheelArt[slot]) do
                local c=v[4]
                rect(x+v[1]*s,y+v[2]*s,v[3]*s,s+.20,c[1],c[2],c[3],alpha,0)
            end
        end
    end
    card("gun",cx-r,cy)
    card("missile",cx+r,cy)
    card("none",cx,cy+r)
    local title=h.slot=="gun" and "GUNS" or h.slot=="missile" and "MISSILES" or "UNARMED"
    local scale=math.max(.85,r*.0115)
    local x0=cx-(#title*5.55-1.55)*scale/2
    local y0=cy-3.5*scale
    for pass=1,2 do
        for i=1,#title do
            local gx=x0+(i-1)*5.55*scale
            for _,stroke in ipairs(deluxoWheelLetters[title:sub(i,i)]) do
                for j=1,#stroke-2,2 do
                    local c=pass==1 and .035 or .99
                    line(gx+stroke[j]*scale,y0+stroke[j+1]*scale,gx+stroke[j+2]*scale,y0+stroke[j+3]*scale,
                        c,c,c,pass==1 and .96 or 1,scale*(pass==1 and 1.58 or .83))
                end
            end
        end
    end
end

local function deluxoAttackInput(a)
    local mouse=vise.input.is_key_down(0x01)==true
    local mouseEdge=mouse and not a.mouseAttackDown
    a.mouseAttackDown=mouse
    local controller=call("PAD::IS_USING_KEYBOARD_AND_MOUSE","i32->b",0)==false
    local held=mouse or (controller and (call("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,INPUT_VEH_ATTACK)==true
        or call("PAD::IS_CONTROL_PRESSED","i32,u32->b",0,INPUT_ATTACK)==true))
    local edge=mouseEdge or (controller and (call("PAD::IS_CONTROL_JUST_PRESSED","i32,u32->b",0,INPUT_VEH_ATTACK)==true
        or call("PAD::IS_CONTROL_JUST_PRESSED","i32,u32->b",0,INPUT_ATTACK)==true))
    return held,edge
end
local function updateRockets(a,dt,menu,commandChord)
    local held,edge=deluxoAttackInput(a)
    local r=a.rockets
    if not r or not a.rocketRider then return end
    r.wait=math.max(0,r.wait-dt)
    if menu or commandChord then return end
    if a.wheelFireRelease then
        if held then return end
        a.wheelFireRelease=false
    end
    if r.wait>0 then return end
    local fire=edge or held
    if not fire then return end
    -- Measured low-headlamp centers in Coquette local space. Both modes use
    -- the same left/right line; Y is 57 mm past the foremost Deluxo surface.
    local lx=r.side<0 and -.583516964 or .665516964
    local ly,lz=2.490000,.400741375
    local x,y,z=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",a.veh,lx,ly,lz)
    local tx,ty,tz=rocketCameraPoint(a)
    if not xyz(x,y,z) or not xyz(tx,ty,tz) then return end
    local fx,fy,fz=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",a.veh,lx,ly+1,lz)
    if not xyz(fx,fy,fz) then return end
    local vx,vy,vz=tx-x,ty-y,tz-z
    if vx*(fx-x)+vy*(fy-y)+vz*(fz-z)<1.25 then return end
    local ok,result=pcall(vise.native.call,"MISC::SHOOT_SINGLE_BULLET_BETWEEN_COORDS",
        "v3,v3,i32,b,u32,h,b,f32,b->",x,y,z,tx,ty,tz,r.gun and 25 or 90,true,r.weapon,a.rocketRider,r.gun,-1.0,true)
    if not ok or result==false then
        a.rockets=nil
        vise.log("Deluxo wheel: GTA rejected scripted fire; weapons disabled")
        return
    end
    r.side=-r.side
    if r.gun and not r.fireLogged then
        vise.log("Deluxo Guns: submitted stock SM-69 shot")
        r.fireLogged=true
    end
    r.wait=r.gun and .12 or .32
end


local owner=nil
local function disarm()
    wheelHUD=nil
    if owner then
        owner.rockets=nil;owner.bikeWheel=nil
        owner.wheelFireRelease=true;owner.needRelease=true
    end
end
local function eligible(a)
    if not a or now()-a.seen>.24 or not exists(a.veh) or not exists(a.obj) then return end
    if call("NETWORK::NETWORK_IS_SESSION_ACTIVE","->b")==true
        or call("HUD::IS_PAUSE_MENU_ACTIVE","->b")==true
        or call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")~=true
        or call("CAMERA::IS_SCREEN_FADED_IN","->b")~=true
        or call("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",a.veh)~=true then return end
    local phone=vise.gameui and vise.gameui.phone
    if phone and type(phone.is_open)=="function" then
        local ok,open=pcall(phone.is_open)
        if ok and open==true then return end
    end
    local p=call("PLAYER::PLAYER_PED_ID","->h")
    if not exists(p) or call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)~=a.veh
        or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",a.veh,-1,false)~=p then return end
    return p
end
local function handle(hex)
    if type(hex)~="string" or #hex~=32 or hex:find("[^%x]") then return end
    return (hex:gsub("%x%x",function(s)return string.char(tonumber(s,16))end))
end
vise.events.on("sav.deluxo.console.pose.v1",function(msg)
    if type(msg)~="table" or msg.clear or not msg.ready then disarm();owner=nil;return end
    local donor,body=handle(msg.car),handle(msg.body)
    if not donor or not body then disarm();owner=nil;return end
    if not owner or owner.veh~=donor then
        wheelHUD=nil;owner={veh=donor,needRelease=true}
    end
    owner.obj=body;owner.seen=now()
end)
vise.on_tick(function(dt)
    local a=owner
    local p=eligible(a)
    if not p then disarm();return end
    if type(dt)~="number" or dt<=0 then dt=.016 else dt=math.min(dt,.10) end
    local input=vise.input
    local key,pad=input.is_key_down,input.pad_is_down
    local chord=key(0x11) or key(0x12) or key(0x5B) or key(0x5C)
    if a.needRelease then
        if not (key(0x51) or (pad and pad("LB")) or deluxoAttackInput(a)) then a.needRelease=nil end
        return
    end
    if chord then
        a.bikeWheel=nil;wheelHUD=nil;a.wheelFireRelease=true;return
    end
    a.wheelRider=p;a.rocketRider=p
    local menu=updateDeluxoWheel(a,dt)
    updateRockets(a,dt,menu,false)
end)
if vise.ui and vise.ui.on_hud then vise.ui.on_hud(drawDeluxoWheel) end
vise.on_unload(function() disarm();owner=nil end)
vise.log("Deluxo weapon wheel loaded. Hold Q/LB for Guns, Missiles, or None.")