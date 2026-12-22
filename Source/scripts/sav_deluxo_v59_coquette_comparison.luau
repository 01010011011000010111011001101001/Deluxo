local DONOR="0xEAAF21F38026627D"
local FIT_X,FIT_Y,FIT_Z=0.041000000,0.167439600,0.141856372 -- whole visual fit: 7.5 mm left, 1 mm back
local ATAN2=math.atan2 or function(y,x) return math.atan(y,x) end
local PARTS={
  {id="0x618966597AF15DBC",role="Direct ZFT body with static cabin and engine",name="sav_v59_fixed_body_and_engine_bay_1",x=0.000000000,y=0.000000000,z=0.000000000},
  {id="0x6EFEAE181D1DB033",role="Gullwing left",name="sav_v59_gullwing_l_finish",x=-0.130768098,y=0.038011494,z=0.843644362},
  {id="0x93DF4BD4ABFCDAEB",role="Gullwing right",name="sav_v59_gullwing_r_finish",x=0.130894955,y=0.038011479,z=0.843644362},
  {id="0xF12256EF4F805149",role="Hood",name="sav_v59_hood_finish",x=0.000063405,y=0.679405069,z=0.494760277},
  {id="0x3ED55015D373CADF",role="Wheel LF",name="sav_v59_wheel_lf_1",x=-0.837581068,y=1.292954573,z=-0.102866407},
  {id="0x0A16B75C56451EB6",role="Wheel LR",name="sav_v59_wheel_lr_1",x=-0.828438264,y=-1.312494085,z=-0.071074273},
  {id="0x47300D23FD950754",role="Wheel RF",name="sav_v59_wheel_rf_1",x=0.837581068,y=1.292954573,z=-0.102866407},
  {id="0xA2976333F015B4D6",role="Wheel RR",name="sav_v59_wheel_rr_1",x=0.828438264,y=-1.312494085,z=-0.071074273},
  {id="0x05A76E0F2EC48A1D",role="Steering yoke",name="sav_v59_steering_yoke_1",x=-0.425400627,y=0.089464967,z=0.341781120},
  {id="0x889C409A6534B77B",role="Night top strip",name="sav_v59_fixed_body_and_engine_bay_2",x=0,y=-0.0815,z=0},
  {id="0x571E5BB99A4AD4AD",role="Full brake outline",name="sav_v59_fixed_body_and_engine_bay_3",x=0,y=-0.0815,z=0},
  {id="0x214F14D6EFA80247",role="Classic rear badge",name="sav_v59_classic_rear_badge",x=0,y=-2.169399223,z=0.460000000},
  {id="0xC797EEC55085EA89",role="Wing sill_l",name="sav_v59_deploy_wing_sill_l",x=-0.840236672,y=-0.551262229,z=-0.143442263,slide=-0.792},
  {id="0x67930CEF811DEE58",role="Wing sill_r",name="sav_v59_deploy_wing_sill_r",x=0.840363511,y=-0.551262229,z=-0.143442263,slide=0.792},
  {id="0xD4257B1D14903EED",role="Wing front_l",name="sav_v59_deploy_wing_front_l",x=-0.829599962,y=1.681383064,z=-0.149824288,slide=-0.415},
  {id="0x11E16DF0D3742297",role="Wing front_r",name="sav_v59_deploy_wing_front_r",x=0.829726801,y=1.681383064,z=-0.149824288,slide=0.415},
  {id="0x8A1626E2ECEFB091",role="Wing tip_l",name="sav_v59_deploy_wing_tip_l",x=-0.632290006,y=-0.387018561,z=-0.123942003,slide=-0.792,hingeDegrees=35},
  {id="0xC1F9B1CBFED1B247",role="Wing tip_r",name="sav_v59_deploy_wing_tip_r",x=0.632290006,y=-0.387018561,z=-0.123942003,slide=0.792,hingeDegrees=-35},
  {id="0xBF7A22768733E5A8",role="SAV-02 rear bumper bar",name="sav_v59_sav02_rear_bar",x=0,y=0,z=0,retract=.120},
  {id="0xF76FFC0E2C715F87",role="FluxDrive rotor",name="sav_v59_fluxdrive_rotor_live",x=0.000063419300,y=1.316622269401,z=0.302664121533,slide=0},
}

-- Story Mode test only; no stock model overrides, handling changes, or archive edits.
local PI=math.pi
local function C(n,s,...)
    local ok,a,b,c=pcall(vise.native.call,n,s,...)
    if ok then return a,b,c end
end
local function note(s) vise.log("Deluxo V59 overlay: "..s) end
local function hint(s) note(s) end
local function supported(name)
    if type(vise.native.resolve)~="function" then return nil end
    local ok,h=pcall(vise.native.resolve,name)
    return ok and type(h)=="string"
end
local function stagingPoint(q,i)
    local j=i-1
    return q.x+(j%3-1)*6,q.y+(math.floor(j/3)-1)*6,q.under
end
local function createProp(k,q,i)
    if supported("VISE::_CREATE_OBJECT")==false then return -2 end
    local x,y,z=stagingPoint(q,i)
    local status=C("VISE::_CREATE_OBJECT","u64,v3,b->i32",k.id,x,y,z,false)
    if type(status)~="number" then return -2 end
    return status
end
local function exists(h)
    return type(h)=="string" and vise.native.handle_valid(h) and C("ENTITY::DOES_ENTITY_EXIST","h->b",h)==true
end
local function model(h,id)
    return exists(h) and tostring(C("ENTITY::GET_ENTITY_MODEL","h->u64",h)):upper()==id:upper()
end
local function at(q,id,i,queued)
    local x,y,z=stagingPoint(q,i)
    for _,m in ipairs({false,true}) do
        local h=C("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",x,y,z,queued and 2.8 or .65,id,0,m)
        if model(h,id) then return h end
    end
end
local function stock(q,z)
    for _,flags in ipairs({70,0}) do
        local h=C("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",q.x,q.y,z,1.1,DONOR,flags)
        if model(h,DONOR) then return h end
    end
end
local function pos(h,x,y,z)
    return C("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",h,x,y,z)
end
local function move(h,x,y,z)
    C("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",h,x,y,z,false,false,false,0)
end
local function rot(h,x,y,z) C("ENTITY::SET_ENTITY_ROTATION","h,v3,i32,b->",h,x,y,z,2,true) end
local function visible(h,on) C("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,on) end
local function alpha(h,a) C("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",h,a,false) end
local function freeze(h,on) C("ENTITY::FREEZE_ENTITY_POSITION","h,b->",h,on) end
local function dispose(h,id)
    if model(h,id) then
        C("ENTITY::DETACH_ENTITY","h,b,b->",h,false,false)
        C("OBJECT::DELETE_OBJECT","buf->",buffer.fromstring(h))
    end
end
local function unrequest(id) C("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",id) end
local job,live,late
-- At most one assembling job; only the current driver owns the console bus.
local garage={cars={},queue={},limit=4,wait=0,showroomDelay=0}
local function clearConsole()
    if vise.events then pcall(vise.events.emit,"sav.deluxo.console.pose.v1",{clear=true}) end
end
local function removeDonor(h)
    if not model(h,DONOR) then return end
    -- Preserve the previously proven cleanup: return the stock donor visibly.
    alpha(h,255);freeze(h,false)
end
local lcdRelease,paintRelease,paintModel,yokeRelease,frontRelease
local serial=0
local function recover(q,failed)
    if not q then return end
    if lcdRelease then lcdRelease(q) end
    if paintRelease then paintRelease(q) end
    if yokeRelease then yokeRelease(q) end
    if frontRelease then frontRelease(q) end
    if q.deployed and (q==live or (not live and q.phase=="mapwarm")) then clearConsole() end
    for i,m in ipairs(PARTS) do
        dispose(q.parts[i],paintModel and paintModel(q,i) or m.id)
        if failed and q.queued and q.queued[i] and not q.parts[i] then
            late={q=q,i=i,left=15}
        end
        if not job or q==job then unrequest(m.id) end
    end
    if model(q.car,DONOR) then
        if not q.deployed then move(q.car,q.x,q.y,q.z+.6) end
        removeDonor(q.car)
    end
    if failed and not q.car and q.carQueued then late={q=q,donor=true,left=15} end
    if not job or q==job then unrequest(DONOR) end
end
local function fail(s)
    recover(job,true);job=nil;hint("Test stopped: "..s)
end

local function start(p,driving)
    if supported("VISE::_CREATE_OBJECT")==false then return false,"VISE object spawning is unavailable" end
    if job or late or exists(C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)) then return nil end
    local h=C("ENTITY::GET_ENTITY_HEADING","h->f32",p)
    if type(h)~="number" then return nil end
    local x,y,g
    -- Closest bay first; sideways/forward bays prevent identical spawns from stacking.
    for _,slot in ipairs({{0,6},{5.6,6},{-5.6,6},{0,12},{5.6,12},{-5.6,12}}) do
        local sx,sy,sz=pos(p,slot[1],slot[2],0)
        if type(sx)=="number" and type(sy)=="number" and type(sz)=="number" then
            local b=buffer.create(4)
            if C("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,u64->b",sx,sy,sz+2,b,0)==true then
                local sg=buffer.readf32(b,0)
                local open=math.abs(sg-sz)<=2
                for _,q in ipairs(garage.cars) do
                    local px,py,pz=q.x,q.y,q.z
                    if q.car then px,py,pz=pos(q.car,0,0,0) end
                    if type(pz)=="number" and math.abs(sg-pz)<3 and (sx-px)^2+(sy-py)^2<25 then open=false;break end
                end
                if open then
                    local occupied=C("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",sx,sy,sg+.6,4,0,70)
                    if not exists(occupied) then x,y,g=sx,sy,sg;break end
                end
            end
        end
    end
    if not g then return nil end
    serial=serial+1
    job={x=x,y=y,z=g+.35,under=g-16-(serial%4)*5,h=h,phase="load",i=1,t=0,wait=0,parts={},queued={},driving=driving}
    for _,m in ipairs(PARTS) do C("STREAMING::REQUEST_MODEL","u64->",m.id) end
    if driving then C("STREAMING::REQUEST_MODEL","u64->",DONOR) end
    hint(driving and "Loading the driveable Deluxo..." or "Loading the stationary Deluxo preview...")
    return true
end
local function queueSpawn()
    if #garage.cars+#garage.queue+(job and 1 or 0)>=garage.limit then
        hint("Deluxo limit reached ("..garage.limit.." total including queued).");return
    end
    table.insert(garage.queue,true)
    if job or late or #garage.queue>1 then hint("Deluxo queued ("..#garage.queue.." waiting for assembly).") end
end
local function advanceQueue(p,dt)
    if job or late or #garage.queue==0 or garage.showroomDelay>0 or not exists(p) then return end
    if exists(C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)) then return end
    garage.wait=math.max(0,garage.wait-dt)
    if garage.wait>0 then return end
    local started,why=start(p,garage.queue[1])
    if started~=nil then
        table.remove(garage.queue,1)
        if not started then hint("Spawn cancelled: "..why) end
    else
        -- Do not discard queued presses if all nearby bays are temporarily blocked.
        garage.wait=1
        if not garage.blocked then hint("Deluxo queued; step onto clear, flat ground.");garage.blocked=true end
    end
    if started~=nil then garage.blocked=false end
end
local function R(x,y,z)
    local a,b,c=math.rad(x),math.rad(y),math.rad(z)
    local sx,cx,sy,cy,sz,cz=math.sin(a),math.cos(a),math.sin(b),math.cos(b),math.sin(c),math.cos(c)
    return {cz*cy,cz*sy*sx-sz*cx,cz*sy*cx+sz*sx,sz*cy,sz*sy*sx+cz*cx,sz*sy*cx-cz*sx,-sy,cy*sx,cy*cx}
end
local function mul(a,b)
    local q={}
    for i=0,2 do for j=1,3 do q[i*3+j]=a[i*3+1]*b[j]+a[i*3+2]*b[3+j]+a[i*3+3]*b[6+j] end end
    return q
end
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<1e6 end
local atan2=ATAN2


local permutations={{1,2,3},{1,3,2},{2,1,3},{2,3,1},{3,1,2},{3,2,1}}
local function axisR(a,t)
    local c,s=math.cos(t),math.sin(t)
    if a==1 then return {1,0,0,0,c,-s,0,s,c} end
    if a==2 then return {c,0,s,0,1,0,-s,0,c} end
    return {c,-s,0,s,c,0,0,0,1}
end
local function poseFrom(cfg,values)
    local v={}
    for i=1,3 do v[cfg.map[i]]=values[i]*cfg.scale*cfg.sign[i] end
    local i,j,k=cfg.order[1],cfg.order[2],cfg.order[3]
    return mul(mul(axisR(k,v[k]),axisR(j,v[j])),axisR(i,v[i]))
end
local function rotError(a,b)
    local e=0; for i=1,9 do e=e+(a[i]-b[i])^2 end;return e
end
local function coordinates(C,handle,x,y,z)
    local p,q,r=C("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",handle,x,y,z)
    if finite(p) and finite(q) and finite(r) then return {p,q,r} end
end
local function unit(v)
    local n=math.sqrt(v[1]^2+v[2]^2+v[3]^2)
    if n<.1 then return end
    return {v[1]/n,v[2]/n,v[3]/n}
end
local function basis(C,handle)
    local o=coordinates(C,handle,0,0,0)
    if not o then return end
    local function along(x,y,z)
        local a=coordinates(C,handle,x,y,z)
        if a then return unit({a[1]-o[1],a[2]-o[2],a[3]-o[3]}) end
    end
    local a,b,c=along(1,0,0),along(0,1,0),along(0,0,1)
    if not (a and b and c) then return end
    return {a[1],b[1],c[1],a[2],b[2],c[2],a[3],b[3],c[3]},o
end
local function framePoint(o,r,x,y,z)
    return {o[1]+r[1]*x+r[2]*y+r[3]*z,
            o[2]+r[4]*x+r[5]*y+r[6]*z,
            o[3]+r[7]*x+r[8]*y+r[9]*z}
end
local function toNative(cfg,b)
    local i,j,k=cfg.order[1],cfg.order[2],cfg.order[3]
    local parity=(j==(i%3)+1) and 1 or -1
    local function m(row,col) return b[(row-1)*3+col] end
    local cy=math.sqrt(m(i,i)^2+m(j,i)^2)
    local v={}
    if cy>1e-6 then
        v[i]=atan2(m(k,j),m(k,k))*parity
        v[k]=atan2(m(j,i),m(i,i))*parity
    else
        v[i]=atan2(-m(j,k),m(j,j))*parity
        v[k]=0
    end
    v[j]=atan2(-m(k,i),cy)*parity
    return v[cfg.map[1]]/cfg.scale*cfg.sign[1],v[cfg.map[2]]/cfg.scale*cfg.sign[2],v[cfg.map[3]]/cfg.scale*cfg.sign[3]
end
local calA,calB={21,-35,47},{-38,51,13}
local function setRaw(C,h,v)
    C("ENTITY::SET_ENTITY_ROTATION","h,v3,i32,b->",h,v[1],v[2],v[3],2,true)
end
local function calibrate(C,state,h)
    if state.calibration then return true end
    if not state.calMeasure then
        state.calMeasure=1;setRaw(C,h,calA);return nil
    end
    local actual=basis(C,h)
    if not actual then return false end
    if state.calMeasure==1 then
        state.calFirst=actual;state.calMeasure=2;setRaw(C,h,calB);return nil
    end
    local best,err=nil,math.huge
    for _,scale in ipairs({PI/180,1}) do
        for _,order in ipairs(permutations) do
            for _,map in ipairs(permutations) do
                for _,x in ipairs({1,-1}) do for _,y in ipairs({1,-1}) do for _,z in ipairs({1,-1}) do
                    local cfg={order=order,map=map,scale=scale,sign={x,y,z}}
                    local e=rotError(poseFrom(cfg,calA),state.calFirst)+rotError(poseFrom(cfg,calB),actual)
                    if e<err then best=cfg;err=e end
                end end end
            end
        end
    end
    if err>.010 then return false end
    local x,y,z=toNative(best,actual)
    if rotError(poseFrom(best,{x,y,z}),actual)>.008 then return false end
    state.calibration=best
    return true
end

local function clamp(x) if type(x)~="number" then return 0 end return math.min(1,math.abs(x)) end
local function nativeRatio(car,i)
    return clamp(C("VEHICLE::GET_VEHICLE_DOOR_ANGLE_RATIO","h,i32->f32",car,i))
end
-- The visible passenger gullwing must respond even if the hidden donor door reports no movement.
local function commandRightGullwing(q,open)
    local p=q.rightGullwing or {shown=nativeRatio(q.car,1)}
    q.rightGullwing=p
    p.open=open;p.wait=0;p.logged=false
    if open then C("VEHICLE::SET_VEHICLE_DOOR_OPEN","h,i32,b,b->",q.car,1,false,false)
    else C("VEHICLE::SET_VEHICLE_DOOR_SHUT","h,i32,b->",q.car,1,false) end
end
local function rightGullwingRatio(q,dt,donor)
    local p=q.rightGullwing
    if not p then return donor end
    p.wait=p.wait+math.min(.08,math.max(0,dt))
    -- Follow the donor briefly, then finish the requested motion if the stock hinge stalls.
    local expected
    if p.wait<.20 then expected=donor else expected=p.open and 1 or 0 end
    local rate=p.open and 3.3 or 4.5
    local step=math.min(.08,math.max(0,dt))*rate
    p.shown=p.shown+math.max(-step,math.min(step,expected-p.shown))
    if p.wait>=.32 and not p.logged then
        p.logged=true
        note(string.format("Right gullwing command: %s, donor=%.3f, visible=%.3f",p.open and "open" or "shut",donor,p.shown))
    end
    if not p.open and p.shown<.001 and donor<.02 and p.wait>=.32 then q.rightGullwing=nil end
    return p.shown*p.shown*(3-2*p.shown)
end
local function rearBar(q,assembly)
    if assembly or not q.driving then return 0 end
    if C("VEHICLE::_GET_LIGHTS_STATE","h,u32->b",q.car,0x6D5BC0DC)==true then return 2 end
    local p=C("PLAYER::PLAYER_PED_ID","->h")
    if exists(p) and C("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",q.car,-1,false)==p then
        local amt=C("PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,0x6E1F639B)
        local _,fwd=C("ENTITY::GET_ENTITY_SPEED_VECTOR","h,b->v3",q.car,true)
        if type(amt)=="number" and amt>.045 and type(fwd)=="number" and fwd>=-.30 then return 2 end
    end
    local hour=C("CLOCK::GET_CLOCK_HOURS","->i32")
    if type(hour)=="number" and hour>=0 and hour<24 and (hour>=20 or hour<6) then return 1 end
    return 0
end

-- High-resolution face and continuous font glyphs. This never gates vehicle assembly.
local LCD_FACE="0x0AFDF1C73CB0B991"
local LCD_SPLASH="0xE7486BE9DCAB33CA"
local LCD_NEEDLE="0x33BB92D58A908247"
local LCD_ACTIVE="0x63D8F5BFADE78B3D"
local LCD_SPEED={["0"]="0xD5DBF651490C35C6",["1"]="0x630718BD2AAA3E7A",["2"]="0x4B1FE58AD653E278",["3"]="0xACBEA3FCE57DB812",["4"]="0xCA6BA53C23DB172F",["5"]="0x627B782CA43D646C",["6"]="0xA35E878658BE7909",["7"]="0x5B5F722DBE9AFB67",["8"]="0x9E194E58E5EAAA7B",["9"]="0x36A67C63BABC42FA"}
local LCD_TIME={["0"]="0x45A3FD545167538B",["1"]="0xA7062A918B8C696A",["2"]="0x8AA99CDA9F4AE320",["3"]="0x7C59086D32E904E4",["4"]="0x3C19A86CF7CA0B5E",["5"]="0x1FC21DA0BE088918",["6"]="0x08786870B73AA5A8",["7"]="0xEF9B4D752A2AE300",["8"]="0x5581A0CE5CB431E3",["9"]="0x9A3142E20EC70400",["am"]="0xDAB891429C859EE8",["pm"]="0xF03B6E3A891EC3F9"}
local pendingOrphans={}
local function lcdReserved(q,h)
    if not q or not h then return false end
    if q.car==h or (q.boneYoke and q.boneYoke.h==h) then return true end
    for _,part in pairs(q.parts or {}) do if part==h then return true end end
    for _,part in pairs(q.paintJob and q.paintJob.parts or {}) do if part==h then return true end end
    for _,part in pairs(q.front and q.front.parts or {}) do if part.h==h then return true end end
    return false
end
local function anyLcdReservation(h)
    if lcdReserved(job,h) or lcdReserved(live,h) then return true end
    for _,q in ipairs(garage.cars) do if lcdReserved(q,h) then return true end end
    return false
end
local function lcdFind(entry,seen)
    for _,flag in ipairs({false,true}) do
        local h=C("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",entry.x,entry.y,entry.z,.48,entry.id,0,flag)
        if model(h,entry.id) and not seen[h] and not anyLcdReservation(h) then return h end
    end
end
local function lcdSweep(dt)
    for i=#pendingOrphans,1,-1 do
        local p=pendingOrphans[i];local h=lcdFind(p,p.seen)
        p.ttl=p.ttl-dt
        if h then dispose(h,p.id);table.remove(pendingOrphans,i)
        elseif p.ttl<=0 then table.remove(pendingOrphans,i) end
    end
end
lcdRelease=function(q)
    local d=q.lcd
    if not d then return end
    for _,p in pairs(d.pending) do
        p.ttl=12;p.seen=d.seen;pendingOrphans[#pendingOrphans+1]=p
    end
    for _,e in pairs(d.pool) do if not lcdReserved(q,e.h) then dispose(e.h,e.id) end end
    for id in pairs(d.requested) do unrequest(id) end
    q.lcd=nil
end
local function lcdValue(speed)
    if not finite(speed) or speed<0 or speed>1600 then return nil end
    return math.min(999,math.floor(speed*2.2369362920544+.5))
end
local function lcdClock(hour,minute)
    if not finite(hour) or not finite(minute) or hour<0 or hour>23 or minute<0 or minute>59
        or hour%1~=0 or minute%1~=0 then return "","" end
    return string.format("%2d%02d",(hour+11)%12+1,minute),hour<12 and "am" or "pm"
end
local function artPoint(x,y) return -.596+.350*x/1536,.512-.103*y/512 end
local function lcdPlane(a,o)
    local base=mul(a,R(-3,0,0))
    local py,pz=.419,.460
    local pivot=framePoint(o,a,0,py,pz+.002)
    return base,framePoint(pivot,base,0,-py,-pz)
end

-- Use the same engine-side body mount as the centre console, at all speeds.
local lcdLocalBasis,lcdLocalOrigin=lcdPlane(R(0,0,0),{0,0,0})
local function lcdMount(q,d,e,x,y,z,angle)
    local parent=q.parts[1]
    if e.parent and (e.parent~=parent or (d.audit and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,e.parent)~=true)) then
        local old=e.parent
        if exists(old) and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,old)==true then
            local safe=pcall(vise.native.call,"ENTITY::DETACH_ENTITY","h,b,b->",e.h,false,false)
            if not safe or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,old)==true then return true end
        end
        e.parent=nil;e.localPose=nil;freeze(e.h,true)
    end
    if not exists(parent) or (not e.parent and e.retry and d.at<e.retry) then return false end
    local ang=angle or 0
    local last=e.localPose
    if e.parent==parent and last and math.abs(x-last[1])+math.abs(y-last[2])+math.abs(z-last[3])<.00015
        and math.abs(ang-last[4])<.10 then return true end
    local pt=framePoint(lcdLocalOrigin,lcdLocalBasis,x,y,z)
    local basis0=angle and mul(lcdLocalBasis,R(0,angle,0)) or lcdLocalBasis
    local a,b,c=toNative(q.calibration,basis0)
    if not e.parent then freeze(e.h,false) end
    local ok=pcall(vise.native.call,"ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
        e.h,parent,-1,pt[1],pt[2],pt[3],a,b,c,false,false,false,false,2)
    if ok and (e.parent==parent or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,parent)==true) then
        e.parent=parent;e.localPose={x,y,z,ang}
        if not d.loggedMount then d.loggedMount=true;note("Instrument LCD locked to visible Deluxo dash") end
        return true
    end
    if e.parent and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,e.parent)==true then
        local safe=pcall(vise.native.call,"ENTITY::DETACH_ENTITY","h,b,b->",e.h,false,false)
        if not safe or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",e.h,e.parent)==true then return true end
    end
    e.parent=nil;e.localPose=nil;e.retry=d.at+.3;freeze(e.h,true)
    return false
end
local clockXs={696,732,797,833}
local function lcdStep(q,dt,a,o,speed,warm)
    if not q.driving then return end
    local d=q.lcd
    if not d then
        if #pendingOrphans>0 then return end
        d={pool={},pending={},requested={},seen={},time="",suffix="",nextClock=0,at=0,serial=0,shown={},touched={}}
        q.lcd=d
    end
    d.at=d.at+dt
    local running=C("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",q.car)
    if type(running)=="boolean" then d.ignition=running;d.lastIgnition=d.at end
    local on=not warm and d.ignition==true and d.at-(d.lastIgnition or 0)<=.20
    if on and not d.wasOn then d.splashUntil=d.pool.logo and d.at+.65 or 0 end
    d.wasOn=on
    local boot=on and d.at<(d.splashUntil or 0) and d.pool.logo~=nil
    local mph=lcdValue(speed)
    if (on or warm) and d.at>=d.nextClock then
        d.time,d.suffix=lcdClock(C("CLOCK::GET_CLOCK_HOURS","->i32"),C("CLOCK::GET_CLOCK_MINUTES","->i32"))
        d.nextClock=d.at+.20
    elseif not on then d.nextClock=0 end
    local need,seen,wantS,wantT={},{},{},{}
    local function wanted(k,id)
        if id and not seen[k] then need[#need+1]={k=k,id=id};seen[k]=true end
        return k
    end
    wanted("logo",LCD_SPLASH)
    wanted("face",LCD_FACE)
    if (on or warm) and mph~=nil then
        local str=tostring(mph)
        for i=1,#str do
            local c=str:sub(i,i)
            wantS[#wantS+1]=wanted("s"..i..":"..c,LCD_SPEED[c])
        end
    end
    if (on or warm) and #d.time==4 then
        for i=1,4 do
            local c=d.time:sub(i,i)
            if LCD_TIME[c] then wantT[i]=wanted("t"..i..":"..c,LCD_TIME[c]) end
        end
        wantT[5]=wanted("suffix:"..d.suffix,LCD_TIME[d.suffix])
    end
    for i=1,3 do wanted("needle"..i,LCD_NEEDLE) end
    if q.flightActive==true then wanted("active",LCD_ACTIVE) end
    -- Warm all speed characters after the currently visible readouts are ready.
    if on then for i=1,3 do for v=0,9 do
        local c=tostring(v);wanted("s"..i..":"..c,LCD_SPEED[c])
    end end end
    local inFlight=0
    for key,p in pairs(d.pending) do
        local found=lcdFind(p,d.seen)
        if found then
            d.seen[found]=true
            visible(found,false);C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",found,false,false)
            freeze(found,true);move(found,p.x,p.y,p.z-32)
            d.pool[key]={h=found,id=p.id};d.pending[key]=nil;d.touched[key]=d.at
        elseif d.at-p.at>5 then
            p.ttl=12;p.seen=d.seen;pendingOrphans[#pendingOrphans+1]=p;d.pending[key]=nil
        else inFlight=inFlight+1 end
    end
    for _,item in ipairs(need) do
        local k,id=item.k,item.id
        if inFlight>=4 then break end
        if not d.pool[k] and not d.pending[k] then
            if not d.requested[id] or d.at-d.requested[id]>.65 then
                C("STREAMING::REQUEST_MODEL","u64->",id);d.requested[id]=d.at
            end
            if C("STREAMING::HAS_MODEL_LOADED","u64->b",id)==true then
                d.serial=d.serial+1
                local i=d.serial%36
                local x,y,z=o[1]+(i%6-2)*1.6,o[2]+(math.floor(i/6)-2)*1.6,o[3]-16
                local clear=true
                for _,p in pairs(d.pending) do
                    if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1.0 then clear=false;break end
                end
                if clear then for _,p in ipairs(pendingOrphans) do
                    if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1.0 then clear=false;break end
                end end
                if clear and C("VISE::_CREATE_OBJECT","u64,v3,b->i32",id,x,y,z,false)==1 then
                    d.pending[k]={id=id,x=x,y=y,z=z,at=d.at};inFlight=inFlight+1
                end
            end
        end
    end
    -- Validate before changing visibility: neither an invalid face nor a half-loaded
    -- digit group may be shown. A re-acquired handle starts hidden, not "already drawn".
    local valid={}
    local function lcdEntry(k)
        if valid[k]~=nil then return valid[k] or nil end
        local e=d.pool[k]
        if not e or not model(e.h,e.id) or lcdReserved(q,e.h) then
            if e then
                d.seen[e.h]=nil;d.pool[k]=nil;d.shown[k]=nil
            end
            valid[k]=false
            return nil
        end
        valid[k]=e
        return e
    end
    local function all(group)
        for _,k in pairs(group) do if not lcdEntry(k) then return false end end
        return true
    end
    if next(wantS) and all(wantS) then d.speed=wantS end
    if next(wantT) and all(wantT) then d.clock=wantT end
    local drawn={}
    d.audit=d.at>=(d.nextLinkAudit or 0)
    if d.audit then d.nextLinkAudit=d.at+.32 end
    a,o=lcdPlane(a,o)
    local rx,ry,rz=toNative(q.calibration,a)
    local function draw(k,x,y,z,angle)
        local e=lcdEntry(k);if not e then return false end
        if not lcdMount(q,d,e,x,y,z,angle) then
            local w=framePoint(o,a,x,y,z)
            move(e.h,w[1],w[2],w[3])
            if angle then local ax,ay,az=toNative(q.calibration,mul(a,R(0,angle,0)));rot(e.h,ax,ay,az)
            else rot(e.h,rx,ry,rz) end
        end
        if not d.shown[k] then visible(e.h,true) end
        drawn[k]=true;d.touched[k]=d.at
        return true
    end
    if not on then
        local logo=lcdEntry("logo");if logo then lcdMount(q,d,logo,0,0,0) end
    end
    if boot and draw("logo",0,0,0) then
        -- A complete splash is intentionally the sole visible layer while booting.
    elseif on and draw("face",0,0,0) then
        if q.flightActive==true then draw("active",0,0,0) end
        local speedGroup=d.speed and all(d.speed) and d.speed or {}
        for i,key in ipairs(speedGroup) do
            local x,z=artPoint(756+(i-(#speedGroup+1)/2)*83,287)
            draw(key,x,.4135,z)
        end
        for i,key in pairs(d.clock and all(d.clock) and d.clock or {}) do
            local x,z=artPoint(i==5 and 899 or clockXs[i],425)
            draw(key,x,.4135,z)
        end
        local hp=C("VEHICLE::GET_VEHICLE_ENGINE_HEALTH","h->f32",q.car)
        local ratio=mph and math.min(mph/140,1)
        local configs={{770,305,272,200,136,ratio},{276,292,135,128,126,ratio},{1263,292,135,128,126,finite(hp) and math.max(0,math.min(hp/1000,1)) or nil}}
        for i,r in ipairs(configs) do
            if r[6]~=nil then
                local deg=r[5]*(2*r[6]-1);local t=math.rad(deg)
                local x,z=artPoint(r[1]+r[3]*math.sin(t),r[2]-r[4]*math.cos(t))
                draw("needle"..i,x,.4132,z,deg-90)
            end
        end
    end
    for k in pairs(d.shown) do
        local e=d.pool[k]
        if not drawn[k] and e and not lcdReserved(q,e.h) then visible(e.h,false) end
    end
    d.shown=drawn
    -- Clock changes once a minute; evict old clock glyphs, not the quick-change speed bank.
    for k,e in pairs(d.pool) do
        if not seen[k] and not drawn[k] and d.at-(d.touched[k] or d.at)>8 and (k:sub(1,1)=="t" or k:sub(1,6)=="suffix") then
            if not lcdReserved(q,e.h) then dispose(e.h,e.id) end
            d.pool[k]=nil;d.seen[e.h]=nil
        end
    end
end



-- The console owns its own sandbox; navigation cannot stop vehicle movement.
local consoleFlightAvailable
local function publishConsole(q,a,o,dt)
    -- A stable mounted display can warm before the driveable-ready notification.
    if not vise.events or q.consoleWait==nil or (q~=live and (q.phase~="mapwarm" or live)) then return end
    q.consoleWait=math.max(0,q.consoleWait-dt)
    if q.consoleWait>0 then return end
    if not q.driving or type(q.car)~="string" or #q.car~=16 then return end
    if not q.navHandleHex then
        q.navHandleHex=q.car:gsub(".",function(b)return string.format("%02x",b:byte()) end)
    end
    local body=q.parts[1]
    if body~=q.navBodyHandle then
        q.navBodyHandle=body
        q.navBodyHex=type(body)=="string" and #body==16 and body:gsub(".",function(b)return string.format("%02x",b:byte()) end) or ""
    end
    local selected=q.paintIndex or 1
    local pending=q.paintWant~=selected and q.paintWant or nil
    pcall(vise.events.emit,"sav.deluxo.console.pose.v1",{
        car=q.navHandleHex,body=q.navBodyHex,cfg=q.calibration,a=a,o=o,fit={FIT_X,FIT_Y,FIT_Z},
        warming=q.phase=="mapwarm",ready=q.phase=="ready",
        paintIndex=selected,paintPending=pending,openAll=q.consoleOpenAll==true,
        flightAvailable=consoleFlightAvailable(),flightActive=q.flightActive==true,
        flightPhase=q.consoleFlight and q.consoleFlight.phase or nil,flightMessage=q.flightMessage
    })
end


-- White plus the ten original solid presets. Replaces visible panels, never the vehicle.
local paintRows={{"0x618966597AF15DBC","0x6EFEAE181D1DB033","0x93DF4BD4ABFCDAEB","0xF12256EF4F805149"},{"0xE2881481BF8D06FB","0x1EB711A0AD0B388E","0x66F7190A71E7C5E6","0x8582FCE78C1B968A"},{"0xB696C69E93BD85CF","0x0561D220F64F6E40","0x5DEC6BA1D583771D","0x435A4B59A21E68A1"},{"0x6C0929FAFE5A8D8C","0xFAC59F8FA89E4A1F","0xF173A975F6927325","0xF5ED1F46EDFD15ED"},{"0x913F364B3D3A1C48","0x4E624F7B6094B721","0x1757EDE279BAAFBB","0x179BAFB0F1973A08"},{"0xB5F957B5F974D1DB","0xF9C24977BFF5E192","0xEBE92AFE419C07B3","0x1E6FE5E5278D2624"},{"0x33E459085D4FC92E","0x73062E6D4212D226","0x4D316C80AF1EEF62","0xDDB4D9E79D8BDC8A"},{"0x852A7F8FCB49AEF2","0xB9006856365AF4A9","0x877B6D6116CD0039","0x46E97510E7D93586"},{"0xD59C7AF8C43DE36D","0xCA12B01A98015C0D","0x9D4B43E722FDFA3F","0x6A12F6D175AD6DE2"},{"0x9DE2C53EF0A448AB","0x7E0BF83BCB4CECF4","0x945B541D4F170C22","0x8F18AD09AFAD9F4E"},{"0x3E5DEDAB4AB10126","0xFD61C3901E04DB4B","0x079C41846DC6552C","0x61F0B5BEE917F5F5"}}
paintRows[12]={"0xDFD32F3ABA7159BE","0x2C87A6DABD80DD0A","0x83604B2F6C43EDD2","0x411C690B5EE658FE"}
local paintNames={"White","Pink","Purple","Black","Midnight Purple","Royal Blue","Silver","Metallic Rose","Bronze","Graphite","Burgundy"}
-- Body, gullwings, hood, blades, and tips share one committed preset.
local paintSlots={1,2,3,4,13,14,15,16,17,18}
local wingPaintRows={
    {PARTS[13].id,PARTS[14].id,PARTS[15].id,PARTS[16].id,PARTS[17].id,PARTS[18].id},
    {"0xB99118468AE7897C","0x3EB5E9FCA8A271D7","0x98FE9C3909232116","0xAE1D4FCE165D1A0D","0x5DA9D2E02105351A","0x8C4A9899973321ED"}, -- Pink
    {"0xE169E01929EC10C6","0xB21488DC84D04177","0x6D91FBC2F8320730","0xCCFEBB2523769864","0xCF36721BE5064DA7","0xA3558C411E88F12D"}, -- Purple
    {"0x1149A6FEB9270678","0xAB8328FE6ECA87DE","0x2D4BAF77F0893C90","0x416F257C292D5437","0xFD6C34D919B81F76","0x40943443E814B8FF"}, -- Black
    {"0x100BFA9658F62852","0x6C7AFB5D548E4A79","0xD1D2BC679F891C1D","0x623C4B66067B4743","0xB0ADDC65F3A2BC5D","0xC3BE2F5216BEECF2"}, -- Midnight Purple
    {"0xDD4B386019D77089","0x0FFB2A06F612E57B","0x7477A0A70B79E231","0x6EEA50D3EC02206D","0x48F6DCD6C2596316","0xF6150EC1168A13AA"}, -- Royal Blue
    {"0x230B377D890A4A7F","0xA51A26E365D99F06","0x0D70582964DA8870","0x2ABF79343613A568","0xE295F421CAE189C8","0xC9E6963CEECAAAB2"}, -- Silver
    {"0x9A56195589505CC9","0xB2E97D11580B13D3","0x5A2BBEEE23F65682","0x5ED7C3F8D3F647C7","0xB604C81CBD20A805","0x15F4231E605E9BAD"}, -- Metallic Rose
    {"0xE84B7326D4E075BC","0xF9CCC3A3E96B895D","0x65858461404428DB","0x8971939451CE1D1A","0xDB4DB0D53547C42E","0xFDCB298D6C0F180E"}, -- Bronze
    {"0x6FC125DE3285A083","0xC4EFD436B968C88E","0x2B354F90F97D4C43","0xB4BD268B5490EEFA","0x7D63100CF0828EE3","0x0A16416A399D52BA"}, -- Graphite
    {"0xA51DFC3C271E003B","0x15750E61758D9DF6","0x09D8630EF1AF6C93","0x83A6955F253A8FA5","0xECEFAE6CCEFB93CB","0x57B9AAE82F1FE566"}, -- Burgundy
 }
wingPaintRows[12]={"0x0583A4446B983770","0xD3715E28395E9CDC","0x721D1355A44C90AA","0x67BA84DA074DD02C","0x92AD3CC9EDE84DFA","0x59D875172F428331"}
paintNames[12]="Purple to Pink"
local paintOrphans={}
local nativeRoadPart
local function paintId(preset,i)
    if i<=4 then return paintRows[preset][i] end
    if i>=13 and i<=18 then return wingPaintRows[preset][i-12] end
    return PARTS[i].id
end
paintModel=function(q,i) return paintId(q.paintIndex or 1,i) end
local function paintFind(p)
    for _,flag in ipairs({false,true}) do
        local h=C("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",p.x,p.y,p.z,.60,p.id,0,flag)
        if model(h,p.id) then return h end
    end
end
local function paintSweep(dt)
    for i=#paintOrphans,1,-1 do
        local p=paintOrphans[i];local h=paintFind(p)
        p.ttl=p.ttl-dt
        if h then dispose(h,p.id);table.remove(paintOrphans,i)
        elseif p.ttl<=0 then table.remove(paintOrphans,i) end
    end
end
paintRelease=function(q)
    local p=q.paintJob
    if not p then return end
    for _,j in pairs(p.waiting) do j.ttl=15;paintOrphans[#paintOrphans+1]=j end
    for j=#paintSlots,1,-1 do local i=paintSlots[j];dispose(p.parts[i],paintId(p.target,i)) end
    for _,i in ipairs(paintSlots) do unrequest(paintId(p.target,i)) end
    q.paintJob=nil
end
local function paintCycle(q,dir)
    local pick=q.paintWant or q.paintIndex or 1
    q.paintWant=(pick-1+dir)%#paintNames+1
end
local function paintVisibility(h,on)
    return pcall(vise.native.call,"ENTITY::SET_ENTITY_VISIBLE","h,b->",h,on)
end
local function paintAttach(calibration,parent,entry)
    local a,o=basis(C,parent)
    if not (a and o) then return false end
    local bind={car=parent,calibration=calibration,roadCheck=true}
    return nativeRoadPart(bind,entry.h,a,o,entry.o,entry.a,true)
end

local function paintStep(q,dt)
    if not q.driving then return end
    local p=q.paintJob
    if p and p.restoreMounts then
        -- A failed native detach must not let cleanup delete a still-parented LCD child.
        if p.restoreMounts() then
            paintRelease(q);q.paintWant=q.paintIndex or 1
            note("Paint switch stopped; kept existing color ("..p.restoreReason..")")
        end
        return
    end
    if p and p.target~=q.paintWant then paintRelease(q);p=nil end
    if not p then
        local target=q.paintWant
        if not target or target==(q.paintIndex or 1) then return end
        for _,orphan in ipairs(paintOrphans) do
            for _,i in ipairs(paintSlots) do if orphan.id==paintId(target,i) then return end end
        end
        local x,y,z=pos(q.car,0,0,-38)
        if not (finite(x) and finite(y) and finite(z)) then return end
        p={target=target,parts={},waiting={},age=0,nextRequest=0,anchors={}}
        -- Space staging points apart; limit object requests to avoid a one-tick burst.
        for j,i in ipairs(paintSlots) do
            p.anchors[i]={x=x+((j-1)%5-2)*2.25,y=y+3+math.floor((j-1)/5)*2.25,z=z,id=paintId(target,i)}
        end
        q.paintJob=p
    end
    local function stop(reason)
        paintRelease(q);q.paintWant=q.paintIndex or 1
        note("Paint switch stopped; kept existing color ("..reason..")")
    end
    p.age=p.age+dt
    if p.age>26 then stop("streaming or placement timed out");return end
    if p.age>=p.nextRequest then
        p.nextRequest=p.age+.4
        for _,i in ipairs(paintSlots) do
            if not p.parts[i] then C("STREAMING::REQUEST_MODEL","u64->",p.anchors[i].id) end
        end
    end
    local ready,queued=0,0
    for _,i in ipairs(paintSlots) do
        local loc=p.anchors[i]
        if p.parts[i] then ready=ready+1
        elseif p.waiting[i] then
            local h=paintFind(loc)
            if h then
                if not paintVisibility(h,false) then dispose(h,loc.id);p.waiting[i]=nil;stop("staged visibility failed");return end
                C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
                freeze(h,true)
                p.parts[i]=h;p.waiting[i]=nil;ready=ready+1
            end
        elseif queued<2 and C("STREAMING::HAS_MODEL_LOADED","u64->b",loc.id)==true then
            local result=C("VISE::_CREATE_OBJECT","u64,v3,b->i32",loc.id,loc.x,loc.y,loc.z,false)
            if result==1 then p.waiting[i]=loc;queued=queued+1 end
        end
    end
    if ready~=#paintSlots then return end
    local old,new={},{}
    for _,i in ipairs(paintSlots) do
        local h,id=q.parts[i],paintModel(q,i)
        if not model(h,id) or not model(p.parts[i],p.anchors[i].id) then stop("missing a panel");return end
        local a,o=basis(C,h)
        if not (a and o) then return end
        local rx,ry,rz=toNative(q.calibration,a)
        move(p.parts[i],o[1],o[2],o[3]);rot(p.parts[i],rx,ry,rz)
        local placed,actual=basis(C,p.parts[i])
        if not (placed and actual) or rotError(placed,a)>.006
            or (actual[1]-o[1])^2+(actual[2]-o[2])^2+(actual[3]-o[3])^2>.0004 then
            return
        end
        old[i]={h=h,id=id,a=a,o=o}
        new[i]={h=p.parts[i],a=a,o=o}
    end
    local oldBody,newBody=old[1].h,new[1].h
    local stable,moved,already={},{},{}
    for _,i in ipairs({5,6,7,8,9,10,11,12,19,20}) do
        local h=q.parts[i]
        if not model(h,PARTS[i].id) then stop("missing a fixed part");return end
        if C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,oldBody)==true then
            local a,o=basis(C,h);if not (a and o) then return end
            stable[#stable+1]={h=h,a=a,o=o}
            already[h]=true
        end
    end
    -- Each completed LCD resource can remain mounted even when its layer is hidden.
    -- Move the entire old-shell-owned pool, not just the currently visible glyphs.
    if q.lcd then for _,e in pairs(q.lcd.pool) do
        local h=e.h
        if not already[h] and not lcdReserved(q,h) and model(h,e.id)
            and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,oldBody)==true then
            local a,o=basis(C,h);if not (a and o) then return end
            stable[#stable+1]={h=h,a=a,o=o,lcd=e,lcdPose=e.parent==oldBody and e.localPose or nil}
            already[h]=true
        end
    end end
    local function rollback()
        local restored=true
        for _,entry in ipairs(moved) do
            if exists(entry.h) then
                local bound=C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",entry.h,oldBody)==true
                if not bound then bound=paintAttach(q.calibration,oldBody,entry) end
                if bound then
                    if entry.lcd then
                        entry.lcd.parent=oldBody;entry.lcd.localPose=entry.lcdPose;entry.lcd.retry=nil
                    end
                else
                    C("ENTITY::DETACH_ENTITY","h,b,b->",entry.h,false,false)
                    local stillOnNew=C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",entry.h,newBody)
                    if stillOnNew~=false then
                        -- Even a transient native failure must not cascade-delete a live layer.
                        restored=false
                    else
                        local rx,ry,rz=toNative(q.calibration,entry.a)
                        move(entry.h,entry.o[1],entry.o[2],entry.o[3]);rot(entry.h,rx,ry,rz)
                        freeze(entry.h,true)
                        if entry.lcd then
                            entry.lcd.parent=nil;entry.lcd.localPose=nil;entry.lcd.retry=nil
                        end
                        if q.visibleWheelLink and q.visibleWheelLink.roadLinks then q.visibleWheelLink.roadLinks[entry.h]=nil end
                        if q.visibleWingLink and q.visibleWingLink.roadLinks then q.visibleWingLink.roadLinks[entry.h]=nil end
                    end
                end
            end
        end
        return restored
    end
    local function undo(reason)
        if rollback() then stop(reason);return end
        -- Keep the staged shell hidden while retrying the mount rollback. Clear/unload
        -- still uses lcdRelease before paintRelease if the vehicle is retired.
        q.paintWant=q.paintIndex or 1
        p.restoreMounts=rollback;p.restoreReason=reason
    end
    -- Replacement hinged panels and wings take their exact captured pose so paint never interrupts the native mount.
    if C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",oldBody,q.car)==true and not paintAttach(q.calibration,q.car,new[1]) then stop("shell mount failed");return end
    for _,i in ipairs({2,3,4,13,14,15,16,17,18}) do
        if C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",old[i].h,oldBody)==true and not paintAttach(q.calibration,newBody,new[i]) then
            stop("moving panel mount failed");return
        end
    end
    for _,entry in ipairs(stable) do
        moved[#moved+1]=entry
        if not paintAttach(q.calibration,newBody,entry) or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",entry.h,oldBody)==true then
            undo(entry.lcd and "LCD mount failed" or "fixed part mount failed");return
        end
    end
    local touched={}
    for _,i in ipairs(paintSlots) do
        touched[#touched+1]=i
        if not paintVisibility(old[i].h,false) or not paintVisibility(new[i].h,true) then
            for _,j in ipairs(touched) do paintVisibility(old[j].h,true);paintVisibility(new[j].h,false) end
            undo("visibility call failed");return
        end
    end
    for _,i in ipairs(paintSlots) do q.parts[i]=new[i].h end
    for _,entry in ipairs(stable) do
        if entry.lcd then
            entry.lcd.parent=newBody;entry.lcd.localPose=entry.lcdPose;entry.lcd.retry=nil
        end
    end
    q.paintIndex=p.target;q.paintJob=nil
    -- Delete the outgoing children first and the outgoing shell last.
    for j=#paintSlots,1,-1 do
        local i=paintSlots[j];local e=old[i]
        dispose(e.h,e.id)
        if q.roadLinks then q.roadLinks[e.h]=nil end
        unrequest(p.anchors[i].id)
    end
    note("Paint ready: "..paintNames[q.paintIndex].." (same Deluxo; wings matched)")
end




-- Same hysteresis as the old Whole-Car-Follow build. Use native parent space, not world teleports at speed.
local function nativeRoadMode(q,speed,dt)
    local threshold=q.nativeRoad and 5.5 or 8
    local enabled=finite(speed) and speed>=threshold or (not finite(speed) and q.nativeRoad==true)
    local switched=enabled~=not not q.nativeRoad
    q.nativeRoad=enabled
    q.roadAudit=(q.roadAudit or 0)+dt
    q.roadCheck=switched or q.roadAudit>=.24
    if q.roadCheck then q.roadAudit=0 end
    if switched then note(enabled and "High-speed native follow on" or "High-speed native follow off") end
end
nativeRoadPart=function(q,h,base,origin,xyz,pose,wanted)
    if not q.roadLinks then
        if not wanted then return false end
        q.roadLinks={}
    end
    local r=q.roadLinks[h]
    local function detach()
        if not r or not r.bound then return true end
        local ok=pcall(vise.native.call,"ENTITY::DETACH_ENTITY","h,b,b->",h,false,false)
        if not ok or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,q.car)==true then return false end
        freeze(h,true)
        return true
    end
    if not wanted then
        if not detach() then return true end
        q.roadLinks[h]=nil
        return false
    end
    if r and r.bound and q.roadCheck and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,q.car)~=true then
        q.roadLinks[h]=nil;r=nil
    end
    if r and not r.bound and not q.roadCheck then return false end
    local dx,dy,dz=xyz[1]-origin[1],xyz[2]-origin[2],xyz[3]-origin[3]
    local x=dx*base[1]+dy*base[4]+dz*base[7]
    local y=dx*base[2]+dy*base[5]+dz*base[8]
    local z=dx*base[3]+dy*base[6]+dz*base[9]
    local inv={base[1],base[4],base[7],base[2],base[5],base[8],base[3],base[6],base[9]}
    local rel=mul(inv,pose)
    if r and r.bound and math.abs(x-r.x)+math.abs(y-r.y)+math.abs(z-r.z)<.0008
        and rotError(rel,r.rel)<.00008 then return true end
    if not (r and r.bound) then freeze(h,false) end
    local rx,ry,rz=toNative(q.calibration,rel)
    local ok=pcall(vise.native.call,"ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
        h,q.car,-1,x,y,z,rx,ry,rz,false,false,false,false,2)
    local bound=ok and (r and r.bound and not q.roadCheck or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,q.car)==true)
    if bound then
        q.roadLinks[h]={bound=true,x=x,y=y,z=z,rel=rel}
        return true
    end
    if r and r.bound and not detach() then return true end
    freeze(h,true)
    q.roadLinks[h]={bound=false}
    return false
end




-- Read live steeringwheel bone through an invisible native attachment. The
-- visible yoke still rotates around its own fitted pivot, not the donor's.
local yokeModel=PARTS[9]
local yokeLate
local function transpose(m)
    return {m[1],m[4],m[7],m[2],m[5],m[8],m[3],m[6],m[9]}
end
local function yokeRoll(neutral,frame)
    local delta=mul(frame,transpose(neutral))
    local x,y,z=delta[8]-delta[6],delta[3]-delta[7],delta[4]-delta[2]
    local sine=math.sqrt(x*x+y*y+z*z)
    local cosine=delta[1]+delta[5]+delta[9]-1
    if sine>.02 and math.abs(y)<sine*.65 then return nil end
    local angle=math.deg(atan2(sine,cosine))
    return y<0 and -angle or angle
end
yokeRelease=function(q)
    local y=q.boneYoke;if not y then return end
    if y.h then dispose(y.h,yokeModel.id) end
    if y.stage then yokeLate={stage=y.stage,ttl=15} end
    q.boneYoke=nil
end
local function yokeSweep(dt)
    if not yokeLate then return end
    local y=yokeLate
    local h=at(y.stage,yokeModel.id,5,false)
    if h then dispose(h,yokeModel.id);yokeLate=nil;return end
    y.ttl=y.ttl-dt;if y.ttl<=0 then yokeLate=nil end
end
local function sampleYoke(q,a,o,steer,dt)
    local y=q.boneYoke
    if not y then y={age=0,nextTry=0};q.boneYoke=y end
    y.age=y.age+dt
    if y.h then
        if not exists(y.h) or (q.roadCheck and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",y.h,q.car)~=true) then
            dispose(y.h,yokeModel.id);y.h=nil;y.rest=nil;y.confirmed=nil;y.nextTry=y.age+1
            return
        end
        local b=basis(C,y.h)
        if not b then return y.confirmed and y.last or nil end
        if not y.confirmed and y.age>3 and math.abs(steer)>6 and not y.staticLogged then
            y.staticLogged=true;note("Yoke: bone animation not yet verified; visual fallback remains in use")
        end
        local rel=mul(transpose(a),b)
        if not y.rest and math.abs(steer)<.45 then y.rest=rel end
        if y.rest then
            local angle=yokeRoll(y.rest,rel)
            if angle then
                if not y.confirmed and math.abs(angle)>2 then
                    y.confirmed=true
                    note("Steering yoke now follows animated Coquette steeringwheel bone")
                end
                y.last=angle
            end
            if y.confirmed then return y.last end
        end
        return
    end
    if y.stage then
        local h=at(y.stage,yokeModel.id,5,false)
        if h and h~=q.parts[9] then
            y.stage=nil;visible(h,false);alpha(h,0)
            C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
            freeze(h,false)
            local ok=pcall(vise.native.call,"ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
                h,q.car,y.index,0,0,0,0,0,0,false,false,false,false,2)
            if ok and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",h,q.car)==true then y.h=h;note("Yoke: bone listener attached, checking for animated rotation")
            else dispose(h,yokeModel.id);y.nextTry=y.age+5;if not y.rejectLogged then y.rejectLogged=true;note("Yoke: donor bone rejected listener attachment") end end
        elseif y.age>=y.deadline then
            yokeLate={stage=y.stage,ttl=15};y.stage=nil;y.nextTry=y.age+5
            if not y.timeoutLogged then y.timeoutLogged=true;note("Yoke: listener object did not resolve after spawn") end
        end
        return
    end
    if yokeLate or y.age<y.nextTry then return end
    y.nextTry=y.age+1
    local i=C("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,str->i32",q.car,"steeringwheel")
    if not finite(i) or i<0 or i%1~=0 then
        if not y.missingLogged then y.missingLogged=true;note("Yoke: steeringwheel bone not reported on donor") end
        return
    end
    if C("STREAMING::HAS_MODEL_LOADED","u64->b",yokeModel.id)~=true then
        C("STREAMING::REQUEST_MODEL","u64->",yokeModel.id);return
    end
    -- Slot 5 is the unchanged centre of this staging coordinate.
    local slot={x=o[1]+7.7,y=o[2]+7.7,under=o[3]-18}
    if createProp(yokeModel,slot,5)==1 then y.stage=slot;y.deadline=y.age+5;y.index=i end
end

local function visualYoke(q,steer,exact,dt)
 local function limit(n) return math.max(-115,math.min(115,n)) end
 if exact~=nil then q.drawnYoke=limit(exact);return q.drawnYoke end
 local target=limit(-steer*(115/55))
 local prev=q.drawnYoke or 0
 dt=math.max(0,math.min(.10,dt))
 local towardCenter=prev~=0 and (prev*target<0 or math.abs(target)<math.abs(prev))
 if towardCenter then
  local sign=prev<0 and -1 or 1
  local d=math.abs(prev)
  local stop=prev*target>0 and math.abs(target) or 0
  local time=math.min(dt,math.max(0,(d-math.max(15,stop))/(100/.62)))
  d=d-time*(100/.62)
  if time<dt and d>stop and d<=15.0001 then
   d=15*math.max(0,math.sqrt(d/15)-(dt-time)/.20)^2
  end
  q.drawnYoke=sign*math.max(stop,d)
 else
  local d=target-prev
  local step=(115/.70)*dt
  q.drawnYoke=prev+math.max(-step,math.min(step,d))
 end
 return q.drawnYoke
end

-- The Coquette supplies physical contact. Copy only live per-hub strut travel
-- into the custom wheel's local Z; retain its fitted axle and tire dimensions.
local suspensionSpec={
 [5]={"wheel_lf",.0443028,-1, 1},
 [6]={"wheel_lr",.0599321,-1,-1},
 [7]={"wheel_rf",.0443028, 1, 1},
 [8]={"wheel_rr",.0599321, 1,-1},
}
local function suspensionHeight(q,i,a,o,dt)
 local spec=suspensionSpec[i]
 if not spec then return 0 end
 q.suspension=q.suspension or {}
 local h=q.suspension[i]
 if not h then h={travel=0,clock=0,retry=0,last=-1};q.suspension[i]=h end
 h.clock=h.clock+dt
 if not h.index and h.clock>=h.retry then
  local ix=C("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME","h,str->i32",q.car,spec[1])
  if finite(ix) and ix>=0 and ix%1==0 then h.index=ix else h.retry=h.clock+2 end
 end
 if h.index then
  local x,y,z=C("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE","h,i32->v3",q.car,h.index)
  if finite(x) and finite(y) and finite(z) then
   local dx,dy,dz=x-o[1],y-o[2],z-o[3]
   local lateral=(dx*a[1]+dy*a[4]+dz*a[7])*spec[3]
   local longitudinal=(dx*a[2]+dy*a[5]+dz*a[8])*spec[4]
   local height=dx*a[3]+dy*a[6]+dz*a[9]
   if lateral>.32 and lateral<1.8 and longitudinal>.35 and longitudinal<2.7 and math.abs(height-spec[2])<.38 then
    h.travel=math.max(-.19,math.min(.19,height-spec[2]))
    h.last=h.clock
    if not q.suspensionLogged and math.abs(h.travel)>.012 then
     q.suspensionLogged=true
     note("Per-wheel live suspension travel sampled from Coquette hub bones")
    end
    return h.travel
   end
  end
 end
 if h.clock-h.last>.15 then
  h.travel=h.travel*math.exp(-dt*9)
  if math.abs(h.travel)<.0003 then h.travel=0 end
 end
 return h.travel
end
local FRONT_LIGHTS={
 {id="0xBE959337622B1E70",mode=1,throw=false,x=0,y=0,z=0},
 {id="0xF50FB8D5EE64450A",mode=2,throw=false,x=0,y=0,z=0},
 {id="0x65326DD6F1DE16DE",mode=1,throw=true,x=0,y=2.085,z=0.251},
 {id="0x4489B21316B84D38",mode=1,throw=true,x=0,y=2.145,z=0.251},
 {id="0xE8FEEB0D70DBEDDA",mode=2,throw=true,x=0,y=2.085,z=0.251},
 {id="0xF23CF609A939B877",mode=2,throw=true,x=0,y=2.145,z=0.251},
 {id="0x51E82A259461C10D",mode=3,throw=false,x=0,y=-0.0815,z=0},
}

local function frontMode(car)
 if C("VEHICLE::_GET_LIGHTS_STATE","h,u32->b",car,0xE3A0BAC9)==true then return 2 end
 if C("VEHICLE::_GET_LIGHTS_STATE","h,u32->b",car,0xC6A2C4F2)==true then return 1 end
 return 0
end
frontRelease=function(q)
 local f=q.front;if not f then return end
 for i,part in pairs(f.parts) do dispose(part.h,FRONT_LIGHTS[i].id) end
 for _,pending in pairs(f.pending) do pending.ttl=15;paintOrphans[#paintOrphans+1]=pending end
 for i in pairs(f.requested) do unrequest(FRONT_LIGHTS[i].id) end
 q.front=nil
end
local function hazardPulse(q,dt)
 local left=C("VEHICLE::_GET_LIGHTS_STATE","h,u32->b",q.car,0xE91D4563)==true
 local right=C("VEHICLE::_GET_LIGHTS_STATE","h,u32->b",q.car,0xF9C8D7FC)==true
 local active=left and right
 local flags=C("VEHICLE::_GET_LIGHTS_FLAG","h,u32->b",q.car,0xE91D4563)==true
         and C("VEHICLE::_GET_LIGHTS_FLAG","h,u32->b",q.car,0xF9C8D7FC)==true
 if not (active or flags) then q.hazardAge=nil;q.hazardNativePhase=nil;return false end
 q.hazardAge=(q.hazardAge or 0)+dt
 if flags and not active then q.hazardNativePhase=true end
 if q.hazardNativePhase then return active end
 return q.hazardAge%0.80<.44
end
local function frontStep(q,dt,a,o,bodyA,bodyO,rear)
 if not q.driving or not bodyA or not bodyO then return end
 local f=q.front
 local mode=frontMode(q.car)
 local hazards=hazardPulse(q,dt) and rear~=2
 if not f and mode==0 and not hazards then return end
 if not f then f={age=0,parts={},requested={},pending={},retry={}};q.front=f end
 f.age=f.age+dt
 if mode~=f.mode then
  f.mode=mode;note(mode==2 and "High beam: white optics and native road projection" or mode==1 and "Low beam: bright outlines and native road projection" or "Front lights off")
 end
 local queued=false
 for i,k in ipairs(FRONT_LIGHTS) do
  local on=(k.mode==mode) or (k.mode==3 and hazards)
  local pending=f.pending[i]
  local part=f.parts[i]
  if pending then
   local h=at({x=pending.x,y=pending.y,under=pending.z},k.id,5,true)
   if h then
    visible(h,false);freeze(h,true)
    C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
    -- For native emitters, hiding geometry alone does not reliably switch the beam off.
    move(h,pending.x,pending.y,pending.z-128)
    part={h=h};f.parts[i]=part;f.pending[i]=nil
    note("Headlights acquired: "..k.id..(k.throw and " projector" or " surface"))
   elseif f.age>=pending.at+6 then pending.ttl=15;paintOrphans[#paintOrphans+1]=pending;f.pending[i]=nil;f.retry[i]=f.age+4 end
  end
  if part and not model(part.h,k.id) then f.parts[i]=nil;part=nil end
  if part then
   if on then
    local origin=framePoint(bodyO,bodyA,k.x,k.y,k.z)
    if not nativeRoadPart(q,part.h,a,o,origin,bodyA,q.nativeRoad==true) then
     move(part.h,origin[1],origin[2],origin[3]);local x,y,z=toNative(q.calibration,bodyA);rot(part.h,x,y,z)
    end
    if not part.on then visible(part.h,true);part.on=true end
   elseif part.on then
    if not nativeRoadPart(q,part.h,a,o,bodyO,bodyA,false) then
     visible(part.h,false);move(part.h,o[1],o[2],o[3]-128);part.on=false
    end
   end
  elseif on and not queued and not f.pending[i] and f.age>=(f.retry[i] or 0) then
   if not f.requested[i] or f.age-f.requested[i]>1 then
    C("STREAMING::REQUEST_MODEL","u64->",k.id);f.requested[i]=f.age
   end
   if C("STREAMING::HAS_MODEL_LOADED","u64->b",k.id)==true then
    local slot={x=o[1]+(i%3-1)*2,y=o[2]-6-math.floor(i/3)*2,under=o[3]-10}
    local obstruction=false
    for _,orphan in ipairs(paintOrphans) do
     if orphan.id==k.id then obstruction=true;break end
    end
    if not obstruction and createProp(k,slot,5)==1 then
     f.pending[i]={id=k.id,x=slot.x,y=slot.y,z=slot.under,at=f.age};queued=true
    end
   end
  end
 end
end


local function rollingAdvance(angle,velocity,dt,radius)
    -- +Y is forward. Negative X rotation moves the top of the tire toward +Y.
    return ((angle or 0)-math.deg(velocity*dt/radius))%360
end
local function longitudinalVelocity(car,base)
    local _,v=C("ENTITY::GET_ENTITY_SPEED_VECTOR","h,b->v3",car,true)
    if finite(v) and math.abs(v)<200 then return v end
    local x,y,z=C("ENTITY::GET_ENTITY_VELOCITY","h->v3",car)
    if finite(x) and finite(y) and finite(z) then
        return math.max(-200,math.min(200,x*base[2]+y*base[5]+z*base[8]))
    end
    return 0
end

local function fluxRotorAngle(q,dt,assembly)
    local current=q.fluxRotorDegrees or 0
    if not assembly and q.driving and C("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",q.car)==true then
        current=(current+540*math.max(0,math.min(dt,.1)))%360
        q.fluxRotorDegrees=current
    end
    return current
end
local function wingProgress(value,desired,dt)
 -- One reversible clock: extend flat first, then lift. Reversal folds before sliding.
 local travelSeconds,hingeSeconds=.72,.24
 local duration=travelSeconds+hingeSeconds
 local function clamp01(x) return math.max(0,math.min(1,x)) end
 local function ease(p) return p*p*(3-2*p) end
 local p=math.max(0,math.min(duration,value+(desired and 1 or -1)*math.max(0,math.min(dt,.08))))
 local slide=clamp01(p/travelSeconds)
 local lift=clamp01((p-travelSeconds)/hingeSeconds)
 return p,ease(slide),ease(lift)
end
local NAV_WHEEL_WINDDOWN,NAV_WHEEL_CANT_TIME,NAV_WHEEL_CANT_DEG=.40,.48,40
local function render(q,dt,assembly)
    if q.driving and not model(q.car,DONOR) then return false end
    local a,o=R(0,0,q.h),{q.x,q.y,q.z}
    if q.driving then
        a,o=basis(C,q.car)
        q.alphaElapsed=(q.alphaElapsed or 0)+dt
        if q.alphaElapsed>=.25 then
            q.alphaElapsed=0
            if C("ENTITY::GET_ENTITY_ALPHA","h->i32",q.car)~=0 then alpha(q.car,0) end
        end
        if not a then return false end
    end
    local sampledSpeed
    if q.driving and not assembly then sampledSpeed=C("ENTITY::GET_ENTITY_SPEED","h->f32",q.car) end
    local speed=finite(sampledSpeed) and sampledSpeed or 0
    if q.driving and not assembly then nativeRoadMode(q,sampledSpeed,dt) end
    local rollFold,rollBrake=0,0
    if not assembly then
        local f=q.consoleFlight
        local dir=(f and f.phase=="hover") and 1 or -1
        local animationStep=math.min(.08,math.max(0,dt))
        local total=NAV_WHEEL_WINDDOWN+NAV_WHEEL_CANT_TIME
        local p=math.max(0,math.min(total,(q.consoleWheelFold or 0)+dir*animationStep))
        q.consoleWheelFold=p
        local function ease(t)
            t=math.max(0,math.min(1,t))
            return t*t*(3-2*t)
        end
        -- Slow the tire rotation before shifting the mount. Landing follows the same path in reverse.
        rollBrake=ease(p/NAV_WHEEL_WINDDOWN)
        rollFold=ease((p-NAV_WHEEL_WINDDOWN)/NAV_WHEEL_CANT_TIME)
    end
    local longitudinal=q.driving and not assembly and longitudinalVelocity(q.car,a) or 0
    local wheelVelocity=longitudinal*(1-rollBrake)^2
    q.spinFront=rollingAdvance(q.spinFront,wheelVelocity,dt,0.322656221)
    q.spinRear=rollingAdvance(q.spinRear,wheelVelocity,dt,0.354448352)
    local fluxAngle=fluxRotorAngle(q,dt,assembly)
    local steer=0
    if q.driving and not assembly then
        local t=C("VEHICLE::_GET_VEHICLE_STEERING_ANGLE","h->f32",q.car)
        if type(t)=="number" and math.abs(t)<=70 then steer=math.abs(t)<1.2 and math.deg(t) or t end
    end
    local wheelRoll
    if q.driving and not assembly then wheelRoll=sampleYoke(q,a,o,steer,dt) end
    wheelRoll=visualYoke(q,steer,wheelRoll,dt)
    local l,r,b=q.testL and 1 or 0,q.testR and 1 or 0,q.testH and 1 or 0
    if q.driving and not assembly then
        l=nativeRatio(q.car,0)
        r=rightGullwingRatio(q,dt,nativeRatio(q.car,1))
        b=nativeRatio(q.car,4)
    end
    local bar=rearBar(q,assembly)
    local wingBlend,wingLift=0,0
    if not assembly then q.wingProgress,wingBlend,wingLift=wingProgress(q.wingProgress or 0,q.wingsOut==true,dt) end
    local bodyA,bodyO
    if assembly then q.targets={} end
    for i,k in ipairs(PARTS) do
        local h=q.parts[i]
        if not model(h,paintModel(q,i)) then return false end
        local off
        local wheel=i>=5 and i<=8
        local wheelSide=k.x<0 and -1 or 1
        if k.role=="Gullwing left" then off=R(0,60*l,0)
        elseif k.role=="Gullwing right" then off=R(0,-60*r,0)
        elseif k.role=="Hood" then off=R(52*b,0,0)
        elseif k.role=="Steering yoke" then off=R(0,wheelRoll,0)
        elseif wheel then
            local isFront=k.role:sub(8,8)=="F"
            local road=mul(R(0,0,isFront and steer*(1-rollBrake) or 0),R(isFront and q.spinFront or q.spinRear,0,0))
            off=rollFold>0 and mul(R(0,-wheelSide*NAV_WHEEL_CANT_DEG*rollFold,0),road) or road
        end
        local target=off and mul(a,off) or a
        local travel=q.driving and not assembly and suspensionHeight(q,i,a,o,dt) or 0
        local wheelX=k.x
        if wheel and rollFold>0 then
            wheelX=wheelX-wheelSide*.100*rollFold
            travel=travel*(1-rollFold)+.070*rollFold
        end
        local xyz=framePoint(o,a,wheelX+(q.driving and FIT_X or 0),k.y+(q.driving and FIT_Y or 0),k.z+(q.driving and FIT_Z or 0)+travel)
        if (i>=2 and i<=4) or k.role=="Steering yoke" then
            if not (bodyA and bodyO) then return false end
            target=off and mul(bodyA,off) or bodyA
            xyz=framePoint(bodyO,bodyA,k.x,k.y,k.z)
            if i<=4 or k.role=="Steering yoke" then
                -- The directly extracted panels retain the native model origin.
                -- Keep the hinge point stationary while the copied door rotates.
                xyz={xyz[1]-target[1]*k.x-target[2]*k.y-target[3]*k.z,
                     xyz[2]-target[4]*k.x-target[5]*k.y-target[6]*k.z,
                     xyz[3]-target[7]*k.x-target[8]*k.y-target[9]*k.z}
            end
        end
        local lightOn=true
        if i>=13 then
            if not (bodyA and bodyO) then return false end
            -- The main blades are body-space meshes. The tips are pivot-local and share the blade slide.
            if k.role=="FluxDrive rotor" then
                target=mul(bodyA,R(0,fluxAngle,0))
                local hub=framePoint(bodyO,bodyA,k.x,k.y,k.z)
                xyz={hub[1]-target[1]*k.x-target[2]*k.y-target[3]*k.z,
                     hub[2]-target[4]*k.x-target[5]*k.y-target[6]*k.z,
                     hub[3]-target[7]*k.x-target[8]*k.y-target[9]*k.z}
            elseif k.retract then
                target=bodyA
                -- Same reversible B-key slide as the blades; back out along local -Y.
                xyz=framePoint(bodyO,bodyA,k.x,k.y+k.retract*(1-wingBlend),k.z)
                local shown=not assembly and wingBlend>.05
                if (q.rearCyanShown==true)~=shown then visible(h,shown);q.rearCyanShown=shown end
            elseif k.hingeDegrees then
                target=mul(bodyA,R(0,k.hingeDegrees*wingLift,0))
                xyz=framePoint(bodyO,bodyA,k.x+k.slide*wingBlend,k.y,k.z)
            else
                target=bodyA
                xyz=framePoint(bodyO,bodyA,k.slide*wingBlend,0,0)
            end
        elseif i==12 then
            if not (bodyA and bodyO) then return false end
            target=bodyA
            xyz=framePoint(bodyO,bodyA,k.x,k.y,k.z)
        elseif i==10 or i==11 then
            local on=(i==10 and bar==1) or (i==11 and bar==2)
            lightOn=on
            if not (bodyA and bodyO) then return false end
            target=bodyA
            xyz=framePoint(bodyO,bodyA,k.x,k.y,k.z)
            if not on then xyz={xyz[1],xyz[2],xyz[3]-40-i} end
            if not assembly then visible(h,on) end
        end
        local closed=(i~=2 or l<.02) and (i~=3 or r<.02) and (i~=4 or b<.02)
        local followed
        if wheel and q.driving and not assembly and bodyA and bodyO and exists(q.parts[1]) then
            -- Mount to the visible shell like the dashboard, not the hidden donor.
            local link=q.visibleWheelLink
            if not link then link={};q.visibleWheelLink=link end
            local switched=link.car~=q.parts[1]
            link.car=q.parts[1];link.calibration=q.calibration
            link.roadCheck=switched or q.roadCheck
            if switched then link.roadLinks=nil end
            xyz=framePoint(bodyO,bodyA,wheelX,k.y,k.z+travel)
            target=off and mul(bodyA,off) or bodyA
            followed=nativeRoadPart(link,h,bodyA,bodyO,xyz,target,true)
            if followed and not q.wheelBodyLogged then
                q.wheelBodyLogged=true;note("Wheels mounted to the visible Deluxo shell")
            end
        elseif i>=2 and q.driving and not assembly and bodyA and bodyO and exists(q.parts[1]) then
            local link=q.visibleWingLink or {};q.visibleWingLink=link
            local switched=link.car~=q.parts[1]
            link.car=q.parts[1];link.calibration=q.calibration;link.roadCheck=switched or q.roadCheck
            if switched then link.roadLinks=nil end
            followed=nativeRoadPart(link,h,bodyA,bodyO,xyz,target,true)
        else
            local wants=q.driving and not assembly and (i==1 or q.nativeRoad) and closed and lightOn
            followed=nativeRoadPart(q,h,a,o,xyz,target,wants)
        end
        if not followed then
            move(h,xyz[1],xyz[2],xyz[3])
            local rx,ry,rz=toNative(q.calibration,target)
            rot(h,rx,ry,rz)
        end
        if i==1 then
            bodyA,bodyO=a,xyz
            if not assembly and not followed and not q.nativeRoad then
                local measured,origin=basis(C,h)
                if measured and origin then bodyA,bodyO=measured,origin end
            end
        end
        if assembly then q.targets[i]={xyz,target} end
    end
    if not assembly then
        frontStep(q,dt,a,o,bodyA,bodyO,bar)
        if q==live then lcdStep(q,dt,bodyA,bodyO,sampledSpeed) end
        q.consoleOpenAll=l>.95 and r>.95 and b>.95
        publishConsole(q,bodyA,bodyO,dt)
    end
    return true
end
local function verifyPlacement(q)
    local maxPos,maxRot=0,0
    for i,h in ipairs(q.parts) do
        local a,o=basis(C,h)
        if not a then return nil,PARTS[i].name.." has no reported pose" end
        local target=q.targets[i]
        local p=target[1]
        local d=math.sqrt((p[1]-o[1])^2+(p[2]-o[2])^2+(p[3]-o[3])^2)
        local e=rotError(a,target[2])
        if d>.015 or e>.0025 then
            return nil,string.format("%s target delta %.3fm, rotation error %.4f",PARTS[i].name,d,e)
        end
        maxPos=math.max(maxPos,d)
        maxRot=math.max(maxRot,e)
    end
    return string.format("all %d part poses confirmed (max %.3fm, rotation error %.4f)",#PARTS,maxPos,maxRot)
end
local flightAvailableCache
consoleFlightAvailable=function()
    if flightAvailableCache==nil then
        flightAvailableCache=true
        for _,n in ipairs({
            "ENTITY::SET_ENTITY_VELOCITY","ENTITY::GET_ENTITY_VELOCITY","ENTITY::SET_ENTITY_HEADING",
            "ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND","ENTITY::IS_ENTITY_IN_WATER",
            "CAMERA::IS_GAMEPLAY_CAM_RENDERING","CAMERA::IS_SCREEN_FADED_IN"
        }) do
            if supported(n)==false then flightAvailableCache=false;break end
        end
    end
    return flightAvailableCache
end
local function flightClamp(v,a,b)
    return math.min(b,math.max(a,v))
end
local function flightApproach(v,target,delta)
    return v+flightClamp(target-v,-delta,delta)
end
local function consoleDriver(q,p)
    return q==live and q.phase=="ready" and q.driving and exists(p) and model(q.car,DONOR)
        and C("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",q.car,-1,false)==p
        and C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)==q.car
        and C("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",q.car)==true
end
local function consoleAirSample(q)
    local wet=C("ENTITY::IS_ENTITY_IN_WATER","h->b",q.car)
    if wet==true then return nil,"in water" end
    if wet~=false then return nil,"water status unavailable" end
    if C("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")~=true
        or C("CAMERA::IS_SCREEN_FADED_IN","->b")~=true then return nil,"gameplay camera unavailable" end
    local a,o=basis(C,q.car)
    local vx,vy,vz=C("ENTITY::GET_ENTITY_VELOCITY","h->v3",q.car)
    local agl=C("ENTITY::GET_ENTITY_HEIGHT_ABOVE_GROUND","h,b->f32",q.car,true)
    if not (a and o and finite(vx) and finite(vy) and finite(vz) and finite(agl)) then
        return nil,"position, velocity or altitude unavailable"
    end
    if a[9]<.55 or agl<-.15 then return nil,"unsafe attitude or altitude" end
    return {z=o[3],agl=math.max(0,agl),vx=vx,vy=vy,vz=vz,heading=atan2(-a[2],a[5]),
        horizontal=math.sqrt(vx*vx+vy*vy)}
end
local function flightStateMessage(q,msg)
    q.flightMessage=msg
    q.flightMessageUntil=3
    note("Console Fly Mode: "..msg)
end
local function stopConsoleFlight(q,landed,why)
    local f=q.consoleFlight
    if not f then return end
    q.consoleFlight=nil;q.flightActive=false
    q.wingsOut=false -- flight owns the wings and cyan bar, including abnormal shutdown
    flightStateMessage(q,why)
end
local function toggleConsoleFlight(q,p)
    if not consoleFlightAvailable() then flightStateMessage(q,"Flight unavailable on this runner");return end
    if C("PED::IS_PED_SITTING_IN_VEHICLE","h,h->b",p,q.car)~=true then
        flightStateMessage(q,"Fully seated driver required");return
    end
    local f=q.consoleFlight
    if f then
        -- Leave native position, velocity, gravity and collision alone.
        stopConsoleFlight(q,true,"Flight off; falling under GTA physics")
        return
    end
    local s,reason=consoleAirSample(q)
    if not s then flightStateMessage(q,"Flight cannot engage: "..reason);return end
    local rest=q.flightRest or .40
    local airborne=s.agl>rest+.26 and (s.agl>=.85 or s.vz<-.8)
    if airborne then
        if s.horizontal>550/3.6+11 or math.abs(s.vz)>65 then
            flightStateMessage(q,"Too fast to recover flight");return
        end
        local hadWings=q.wingsOut==true
        q.wingsOut=true
        q.consoleFlight={phase="hover",rest=rest,alt=s.z,autoWings=not hadWings,
            motion={phase="fly",goal=s.z,contactAGL=rest,yaw=s.heading,pitch=0,bank=0,
                speed=s.horizontal,boost=0,elapsed=0,catchLimit=math.max(0,math.abs(s.vz)+1)}}
        q.flightActive=true
        flightStateMessage(q,"Flight restored in midair")
        return
    end
    if s.horizontal>3 or math.abs(s.vz)>2 or s.agl>2 then
        flightStateMessage(q,"Stop on clear ground to take off");return
    end
    local hadWings=q.wingsOut==true
    q.wingsOut=true
    rest=flightClamp(s.agl,.04,.95)
    q.flightRest=rest
    q.consoleFlight={phase="takeoff",rest=rest,alt=s.z+.9,autoWings=not hadWings}
    q.flightActive=true
    flightStateMessage(q,"Taking off")
end
local oppositeFlight=(function()
    local math=setmetatable({clamp=flightClamp},{__index=math})
local function flightAxis(pos,neg)
    if pos==neg then return 0 end
    return pos and 1 or -1
end
-- Use VISE's existing SDL/XInput bridge, no controller emulation or rebinding.
local function hyperStick(x,dead)
    local mag=math.abs(x)
    if mag<=dead then return 0 end
    return (x<0 and -1 or 1)*(mag-dead)/(1-dead)
end
local function flightInput(input,keyboardBoost,commandChord,hyper)
    local function key(k) return input.is_key_down(k) end
    local throttle=key(0x57) and 1 or 0
    local brake=key(0x53)
    local yaw=flightAxis(key(0x41),key(0x44))
    local pitch=flightAxis(key(0x20) and not commandChord,key(0x11) and not commandChord)
    local boosting=keyboardBoost
    if not commandChord and type(input.pad_connected)=="function"
        and type(input.pad_axis)=="function" and type(input.pad_is_down)=="function"
        and input.pad_connected() and not input.pad_is_down("START") then
        local function axis(name,low)
            local x=input.pad_axis(name)
            return type(x)=="number" and x==x and math.clamp(x,low,1) or 0
        end
        local rt=axis("RT",0)
        if rt>.035 then throttle=math.max(throttle,(rt-.035)/.965) end
        brake=brake or axis("LT",0)>.20
        local sx,sy=axis("LX",-1),axis("LY",-1)
        if hyper then sx,sy=hyperStick(sx,.18),hyperStick(sy,.16) end
        if yaw==0 then yaw=-sx end -- Positive stick right = negative game heading.
        if pitch==0 then pitch=-sy end -- Pull back to climb, push forward to dive.
        boosting=boosting or input.pad_is_down("A")
    end
    return {throttle=throttle,brake=brake,yaw=yaw,pitch=pitch,roll=0,lift=0,boost=boosting==true}
end
local function towards(v,target,max)
    return v+math.clamp(target-v,-max,max)
end
local function smooth(v,target,k,dt)
    return v+(target-v)*(1-math.exp(-k*dt))
end
local FLIGHT_NORMAL_TOP=350/3.6
local FLIGHT_BOOST_TOP=550/3.6
local FLIGHT_SPEED_GUARD=FLIGHT_BOOST_TOP+11
local HYPER_NORMAL_TOP=3000/3.6
local HYPER_BOOST_TOP=5000/3.6
local function flightSpeedGuard(hyper,speed)
    if hyper then return HYPER_BOOST_TOP*1.12+11 end
    if speed>FLIGHT_BOOST_TOP then return math.max(FLIGHT_SPEED_GUARD,speed*1.12+11) end
    return FLIGHT_SPEED_GUARD
end
local function hyperPlanar(vx,vy,fx,fy,target,acceleration,dt)
    local forward=vx*fx+vy*fy
    local side=-vx*fy+vy*fx
    forward=towards(forward,target,acceleration)
    side=smooth(side,0,18,dt)
    if math.abs(side)<.03 then side=0 end
    return fx*forward-fy*side,fy*forward+fx*side
end
local function flightStep(f,s,i,dt)
    f.elapsed=f.elapsed+dt
    -- Boost is held, not timed. Brake and the low-altitude guard still win.
    f.boost=(i.boost and not i.brake and s.agl>1.6) and 1 or 0
    local ground=s.z-s.agl
    local contact=f.contactAGL or .60
    -- The hidden host still has tires. Keep them clear while gliding,
    -- including the braking portion of a manual landing.
    local liveSpeed=math.max(s.horizontal,math.abs(f.speed))
    -- Deliberate brake hold only: stop fully before engaging reverse.
    local reverseHeld=i.brake and i.throttle<=0 and not i.reverseBlocked and not i.boost
    if not reverseHeld then
        f.reverseHold=0;f.reversing=false
    elseif not f.reversing then
        if s.horizontal<.55 and math.abs(f.speed)<.15 then
            f.reverseHold=(f.reverseHold or 0)+dt
            f.reversing=f.reverseHold>=.42
        else
            f.reverseHold=0
        end
    end
    local wantsDrive=f.reversing or (not i.brake and (i.throttle>0 or f.boost>0))
    -- Engine-on movement always maintains clearance, even at a standstill.
    -- Only the engine-off path hands off to the stock stand.
    local clearance=.36+.16*math.clamp((liveSpeed-3)/22,0,1)
    local floor=ground+contact+clearance
    do
        f.pitch=smooth(f.pitch,i.pitch*math.rad(i.hyper and 30 or 24),i.hyper and 13 or 7.2,dt)
        f.visualPitch=smooth(f.visualPitch or 0,i.pitch*math.rad(i.hyper and 22 or 17.5),i.hyper and 11 or 6.1,dt)
        -- Arc into a turn and roll out of it instead of snapping the heading.
        local cruise=math.clamp(liveSpeed/34,0,1)
        local handling=math.clamp(FLIGHT_BOOST_TOP/math.max(FLIGHT_BOOST_TOP,liveSpeed),.16,1)
        if i.hyper then
            handling=math.clamp(FLIGHT_BOOST_TOP/math.max(FLIGHT_BOOST_TOP,liveSpeed),.58,1)*1.55
        end
        local turnTarget=i.yaw*(1.44-.58*cruise)*handling
        if i.hyper and i.yaw==0 then
            f.turnRate=0 -- neutral steering holds the new heading immediately
        else
            f.turnRate=smooth(f.turnRate or 0,turnTarget,i.hyper and 13 or (i.yaw==0 and 7.7 or 7.1),dt)
        end
        local air=math.clamp((s.agl-contact-.65)/1.45,0,1)
        f.bank=smooth(f.bank,-math.clamp(f.turnRate/1.44,-1,1)*math.rad(23)*cruise*air,i.hyper and 9.35 or 5.6,dt)
        f.yaw=(f.yaw+f.turnRate*dt+math.pi)%(2*math.pi)-math.pi
        -- Pitch for thrust and the model is resolved together below.
        -- Altitude setpoint is maintained after horizontal drive is resolved.
        if f.phase=="takeoff" and (s.agl>contact+.15 or f.elapsed>.9) then f.phase="fly" end
    end
    local boosting=f.boost>0 and not i.brake
    local normalTop=i.hyper and HYPER_NORMAL_TOP or FLIGHT_NORMAL_TOP
    local boostTop=i.hyper and HYPER_BOOST_TOP or FLIGHT_BOOST_TOP
    local targetSpeed=f.reversing and -(50/3.6) or (i.brake and 0 or (boosting and boostTop or i.throttle*normalTop))
    -- From a stationary Ctrl touchdown, lift before applying flight thrust.
    if not wantsDrive or s.agl<contact+.12 then
        f.clearForThrust=false
    elseif s.agl>=contact+.27 then
        f.clearForThrust=true
    end
    if wantsDrive and not f.clearForThrust and s.agl<contact+.27 then targetSpeed=0 end
    -- No autonomous forward creep: back off throttle to slow and hover.
    local speedRate=f.reversing and 8 or (f.speed<0 and not wantsDrive and 15) or (i.brake and 32) or
        (boosting and 35 or (targetSpeed<f.speed and 8.8 or 16))
    local hyperMotion=i.hyper or f.speed>FLIGHT_BOOST_TOP+.01 or s.horizontal>FLIGHT_SPEED_GUARD
    local released=not wantsDrive and not i.brake
    local coasting=released and f.speed>=0
    if hyperMotion and not f.reversing and not (i.hyper and released) and not coasting then
        local rate=i.brake and 490 or (targetSpeed<f.speed and 310 or (boosting and 445 or 290))
        speedRate=rate
    end
    -- Blend the rider's airbrake in, then taper drag as speed falls.
    -- Collision recovery keeps its original stronger braking path.
    local airbraking=i.brake and not i.collisionBrake and not f.reversing
    if airbraking then
        f.airBrake=smooth(f.airBrake or 0,1,5.5,dt)
        local drag=math.clamp(math.max(0,f.speed)*(.95+ (hyperMotion and .1 or 0)),
            hyperMotion and 14 or 10,hyperMotion and 260 or 62)
        speedRate=math.max(8.8,drag*f.airBrake)
    else
        f.airBrake=0
    end
    local coastLoss=0
    if coasting then
        -- Ease drag in on release, then reduce it as speed drops.
        f.coastBlend=smooth(f.coastBlend or 0,1,5.5,dt)
        local drag=hyperMotion and math.min(235,7+.52*liveSpeed)
          or math.min(58,3+.53*liveSpeed)
        speedRate=drag*f.coastBlend
        coastLoss=speedRate*dt
    else
        f.coastBlend=0
    end
    f.speed=towards(f.speed,targetSpeed,speedRate*dt)
    local fx,fy=-math.sin(f.yaw),math.cos(f.yaw)
    local acceleration=(hyperMotion and (i.brake and 535 or 515) or (i.brake and 34 or (boosting and 36 or 29)))*dt
    if airbraking then acceleration=math.max(acceleration,(speedRate+6)*dt) end
    local nosePitch=f.rotationUnavailable and 0 or f.pitch*math.clamp((s.agl-contact-.10)/.48,0,1)
    local horizontalSpeed=f.speed
    local pitchedDrive=targetSpeed>0 and f.speed>0 and math.abs(nosePitch)>.001
    local verticalCap=i.hyper and 35 or 20; local vgoal
    if pitchedDrive then
        horizontalSpeed=f.speed*math.cos(nosePitch)
        vgoal=math.clamp(f.speed*math.sin(nosePitch),-verticalCap,verticalCap)
        f.goal=math.max(floor,s.z)
    else
        local climb=f.pitch*(i.hyper and 72 or 50)+i.lift*3.9
        local lead=verticalCap/3.15
        f.goal=math.max(floor,math.clamp(f.goal+climb*dt,s.z-lead,s.z+lead))
        vgoal=math.clamp((f.goal-s.z)*3.15,-verticalCap,verticalCap)
    end
    -- Start braking high enough to preserve low-hover clearance even
    -- after a long dive. Keep the old gentle close-to-ground limits below.
    local room=math.max(0,s.z-floor-.18)
    vgoal=math.max(vgoal,-math.sqrt(2*12.0*room))
    if s.agl<contact+clearance+.27 then
        -- Ease out of a steep descent before the physical wheels can bite.
        vgoal=math.max(vgoal,math.clamp((contact+clearance-s.agl)*5,-1.35,3.0))
    end
    if s.agl<contact+.70 then
        vgoal=math.max(vgoal,-1.10)
        if s.agl<contact+.075 and vgoal<=0 then vgoal=0 end
    end
    local vx,vy
    if coasting then
        -- Let existing momentum fade without adding thrust in a new direction.
        local ratio=math.max(0,s.horizontal-coastLoss)/math.max(.001,s.horizontal)
        vx,vy=s.vx*ratio,s.vy*ratio
    elseif hyperMotion and not f.reversing then
        vx,vy=hyperPlanar(s.vx,s.vy,fx,fy,horizontalSpeed,acceleration,dt)
    else
        vx,vy=towards(s.vx,fx*horizontalSpeed,acceleration),towards(s.vy,fy*horizontalSpeed,acceleration)
    end
    -- Climb/dive input still controls height; only the visible attitude is level in a vertical hover.
    local longitudinal=math.abs(s.vx*fx+s.vy*fy)
    local lean=math.clamp((longitudinal-.35)/(3.0-.35),0,1)
    lean=lean*lean*(3-2*lean)
    return {
      x=vx,y=vy,
      z=towards(s.vz,vgoal,(i.hyper and 57 or 32)*dt), yaw=f.yaw, pitch=(f.rotationUnavailable and 0 or f.visualPitch)*math.clamp((s.agl-contact-.10)/.48,0,1)*lean,
      visualLean=lean
    }
end
return {input=flightInput,step=flightStep,guard=flightSpeedGuard}
end)()
local function stepConsoleFlight(q,p,dt)
    if q.flightMessageUntil then
        q.flightMessageUntil=math.max(0,q.flightMessageUntil-dt)
        if q.flightMessageUntil==0 then q.flightMessage=nil;q.flightMessageUntil=nil end
    end
    local f=q.consoleFlight
    if not f then return end
    if not consoleDriver(q,p) or C("PED::IS_PED_SITTING_IN_VEHICLE","h,h->b",p,q.car)~=true then
        stopConsoleFlight(q,false,"Driver left or ignition switched off");return
    end
    local s,reason=consoleAirSample(q)
    if not s then
        if reason=="in water" then stopConsoleFlight(q,false,"Car entered water");return end
        -- Do not disarm flight on camera transitions or missing/invalid telemetry.
        -- Never steer on a bad sample. Retain the phase, wheels and B-to-land state.
        if f.sampleHold~=reason then
            f.sampleHold=reason
            note("Console Fly Mode: holding "..f.phase.." ("..reason..")")
        end
        return
    end
    if f.sampleHold then
        f.sampleHold=nil
        if f.motion then
            f.motion.last=nil
            f.motion.wasHit=false
            f.motion.goal=s.z
        end
        note("Console Fly Mode: resumed "..f.phase.." after valid sample")
    end
    dt=flightClamp(dt,.004,.05)
    if f.phase=="takeoff" and s.agl>=f.rest+.68 then
        f.phase="hover"
        f.motion={phase="fly",goal=s.z,contactAGL=f.rest,yaw=s.heading,pitch=0,bank=0,
            speed=s.horizontal,boost=0,elapsed=0}
    end
    if f.phase=="hover" then
        local m=f.motion
        local last=m.last
        local verticalGuard=math.max(24,math.min(41,(last and math.abs(last.z) or 0)+5),m.catchLimit or 0)
        if s.horizontal>oppositeFlight.guard(false,m.speed) or math.abs(s.vz)>verticalGuard then
            stopConsoleFlight(q,false,"Oppressor flight speed guard; stock control resumed");return
        end
        m.bumpTimer=math.max(0,(m.bumpTimer or 0)-dt)
        local hit=s.agl>2.4 and m.elapsed>1.3 and C("ENTITY::HAS_ENTITY_COLLIDED_WITH_ANYTHING","h->b",q.car)==true
        if hit then
            local impulse=last and math.sqrt((s.vx-last.x)^2+(s.vy-last.y)^2+(s.vz-last.z+9.81*dt)^2) or 0
            if impulse>=15 then stopConsoleFlight(q,false,"Hard collision; stock control resumed");return end
            if not m.wasHit then
                m.bumpTimer=.85;m.speed=math.min(m.speed,s.horizontal);m.goal=s.z;m.boost=0
            elseif m.bumpTimer<.15 then m.bumpTimer=.15 end
        end
        m.wasHit=hit
        local input=vise.input
        local chord=input.is_key_down(0x11) and input.is_key_down(0x10)
        local controls=setmetatable({pad_is_down=input.pad_is_down or function()return false end},{__index=input})
        local keys=oppositeFlight.input(controls,input.is_key_down(0x10) and not chord,chord,false)
        keys.hyper=false;keys.reverseBlocked=m.bumpTimer>0 or chord
        if m.bumpTimer>0 then
            keys.throttle=0;keys.brake=true;keys.boost=false;keys.pitch=0;keys.lift=0;keys.collisionBrake=true
        end
        local o=oppositeFlight.step(m,s,keys,dt)
        local attitude=false
        if not m.rotationUnavailable and s.agl>f.rest+.10 then
            local bank=flightClamp((s.agl-f.rest-.52)/.85,0,1)
            attitude=pcall(vise.native.call,"ENTITY::SET_ENTITY_ROTATION","h,v3,i32,b->",
                q.car,o.pitch,m.bank*bank*o.visualLean,o.yaw,2,true)
            if not attitude then m.rotationUnavailable=true end
        end
        if not attitude then attitude=pcall(vise.native.call,"ENTITY::SET_ENTITY_HEADING","h,f32->",q.car,o.yaw) end
        if m.catchLimit then m.catchLimit=math.abs(o.z)>22 and math.max(24,math.min(m.catchLimit,math.abs(o.z)+1)) or nil end
        m.last=o
        if not attitude or not pcall(vise.native.call,"ENTITY::SET_ENTITY_VELOCITY","h,v3->",q.car,o.x,o.y,o.z) then
            stopConsoleFlight(q,false,"Runner rejected Oppressor flight motion")
        end
        return
    end
    local goalX,goalY=0,0
    local correction=10
    local floor,ground=f.rest+.72,s.z-s.agl
    local goalZ,descent
    if f.phase=="landing" then
        local deployingWheels=(q.consoleWheelFold or 0)>.0001
        if s.agl<=f.rest+.22 and s.horizontal<=1.2 and not deployingWheels then
            stopConsoleFlight(q,true,"Landed");return
        end
        correction=14
        if deployingWheels then
            f.unfoldZ=f.unfoldZ or s.z
            goalZ=math.max(f.unfoldZ,ground+floor)
            descent=1
        else
            goalZ=ground+f.rest+.06
            descent=2.5
        end
    else
        goalZ=math.max(f.alt,ground+f.rest+.83)
        descent=2
    end
    -- The original Deluxo landing wrapper keeps the 40-degree wheel animation and touchdown interlock.
    -- Fade the airframe level before the chassis hands back to normal road physics.
    if f.phase=="landing" and f.motion and not f.motion.rotationUnavailable then
        f.motion.visualPitch=flightApproach(f.motion.visualPitch or 0,0,2.3*dt)
        f.motion.bank=flightApproach(f.motion.bank,0,2.3*dt)
        local ok=pcall(vise.native.call,"ENTITY::SET_ENTITY_ROTATION","h,v3,i32,b->",q.car,f.motion.visualPitch,f.motion.bank,s.heading,2,true)
        if not ok then f.motion.rotationUnavailable=true end
    end
    local vzGoal=flightClamp((goalZ-s.z)*3.7,-descent,3.8)
    -- Acceleration is bounded and no position is teleported, even when the frame hitches.
    local vx=flightApproach(s.vx,goalX,correction*dt)
    local vy=flightApproach(s.vy,goalY,correction*dt)
    local vz=flightApproach(s.vz,vzGoal,32*dt)
    if not pcall(vise.native.call,"ENTITY::SET_ENTITY_VELOCITY","h,v3->",q.car,vx,vy,vz) then
        stopConsoleFlight(q,false,"Runner rejected flight motion")
    end
end
-- Per-vehicle radio only. Accept both forms of the 32-bit game station hash.
local CONSOLE_RADIO_FALLBACK={0xF3992334,0xF2082835,0xE3D4F136,0xA9A65866,0xCBC02B72,0x6C585BEC,0x89290E4E,0xBD3EE99F,0xBD4F1E73,0xEF31C3E4,0x1E46DD6F,0x0D1D1DEF,0xFD094486,0x2D31AB60,0xCBECB4F9,0x52D5C2C4,0x5869FB39,0x914C61B6,0xCBCA9AA8,0xC93A6878,0xA7E557A1,0xF7AA5DA0,0x8AA15692,0xACBC6409}
local function consoleStationHash(v)
    if type(v)~="number" or v%1~=0 or v< -2147483648 or v>4294967295 then return nil end
    v=v%4294967296
    if v==0 or v==0x077E9145 or v==0xffffffff then return nil end
    return v
end
local function consoleRadioStations(q)
    if q.radioStationList then return q.radioStationList end
    local count=C("AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS","->i32")
    local names,seen={},{}
    if finite(count) and count%1==0 and count>=1 and count<=255 then
        for i=0,math.min(count+12,255)-1 do
            local station=consoleStationHash(C("AUDIO::GET_RADIO_STATION_NAME","i32->u32",i))
                or consoleStationHash(C("0xFB9357464D7135EA","i32->i32",i))
            if station and not seen[station] then names[#names+1]=station;seen[station]=true end
            if #names>=count then break end
        end
    end
    if #names==0 then
        names=CONSOLE_RADIO_FALLBACK
        note("Console radio: game returned no station IDs; using the shipped station list")
    else
        note(string.format("Console radio: game reported %d unique station IDs",#names))
    end
    q.radioStationList=names
    return names
end
local walkRadio={held={},clock=0,clockPoll=0,clockProbe=0,serial=0}
local function requestExactRadio(scope,hash,q)
    if not walkRadio.native or not vise.events then return false end
    walkRadio.serial=walkRadio.serial%1000000000+1
    local serial=walkRadio.serial
    walkRadio.pending={serial=serial,target=hash,scope=scope,car=q,at=walkRadio.clock}
    local sent=pcall(vise.events.emit,"sav.deluxo.radio.native.request.v1",string.format("%s:%u:%u",scope,hash,serial))
    if not sent then walkRadio.pending=nil end
    return sent
end
local function consoleVehicleRadio(q,action)
    local c=q.car
    local on=C("AUDIO::_GET_ENTITY_RADIO_IS_ON","h,b->b",c,false)
    local cur=consoleStationHash(C("AUDIO::_GET_ENTITY_TUNED_RADIO_STATION","h->u32",c))
        or consoleStationHash(C("AUDIO::_GET_ENTITY_RADIO_STATION","h->u32",c))
    if action=="radio_toggle" and cur and not q.radioPaused and on~=false then
        if requestExactRadio("car",0,q) then q.radioLast=cur;return end
        local off=C("AUDIO::_TURN_ENTITY_RADIO_OFF","h,b->b",c,true)
        if off==true then q.radioLast=cur or q.radioLast;q.radioPaused=true end
        note(off==true and "Console radio: paused (station saved)" or "Console radio: pause request rejected")
        return
    end
    local names=consoleRadioStations(q)
    local target
    local step=action=="radio_prev" and -1 or 1
    local start
    for i,station in ipairs(names) do
        if station==(q.radioPaused and q.radioLast or cur or q.radioLast) then start=i;break end
    end
    if action=="radio_toggle" then
        target=q.radioPaused and q.radioLast or cur or q.radioLast or names[1]
    else
        target=names[start and (start-1+step)%#names+1 or (step<0 and #names or 1)]
    end
    if requestExactRadio("car",target,q) then return end
    local started
    if action=="radio_toggle" or on~=true or q.radioPaused then
        started=C("AUDIO::_TURN_ENTITY_RADIO_ON","h,b->b",c,true)
    end
    local tuned=C("AUDIO::_CHANGE_ENTITY_RADIO_STATION","h,u32,b,b->b",c,target,true,false)
    if tuned==true or started==true then q.radioPaused=false end
    if tuned==true then q.radioLast=target end
    note(string.format("Console radio: %s 0x%08x; tune=%s power=%s",
        action,target,tostring(tuned),tostring(started)))
end
local function phoneRadioPublish(w,available,refresh)
    if not vise.events or (not refresh and w.phoneAvailable==available and w.clock<(w.phoneNext or 0)) then return end
    w.phoneNext=w.clock+.24;w.phoneAvailable=available
    pcall(vise.events.emit,"sav.deluxo.radio.phone.state.v1",{
        available=available and w.native==true,playing=available and w.playing==true,
        station=w.footStation or w.last,
        stations=available and consoleRadioStations(w) or {},
        needsClef=available and w.needsClef==true
    })
end
local function phoneRadioCommand(msg)
    if type(msg)~="table" then return end
    local action=msg.action
    if action~="status" and action~="play_toggle" and action~="prev" and action~="next" and action~="select" then return end
    local station
    if action=="select" then station=consoleStationHash(msg.station);if not station then return end end
    local w=walkRadio
    w.phoneUntil=w.clock+1.3
    if action~="status" then w.phoneCommand={action=action,station=station};w.clockPoll=0 end
end
local function phoneRadioApply(w,cmd)
    local names=consoleRadioStations(w)
    local action=cmd.action
    local current=w.footStation or w.last
    local target
    if action=="select" then
        for _,station in ipairs(names) do if station==cmd.station then target=station;break end end
        if not target then return end
        if w.playing and w.footStation==target then target=0 end
    elseif action=="play_toggle" then
        target=w.playing and 0 or current or names[1]
    else
        local at
        for i,station in ipairs(names) do if station==current then at=i;break end end
        local dir=action=="prev" and -1 or 1
        target=names[at and (at-1+dir)%#names+1 or (dir<0 and #names or 1)]
    end
    if not target then return end
    w.clefPending=nil;w.personalStarted=true
    if target==0 then
        if not requestExactRadio("foot",0) then C("AUDIO::_TURN_LOCAL_PLAYER_RADIO_OFF","b->",true) end
    elseif w.playing or w.managedPaused then
        if not requestExactRadio("foot",target) then note("SAV Radio phone: exact tuning bridge not ready") end
    else
        C("AUDIO::_TURN_PLAYER_RADIO_ON","b->b",true)
        w.footWarm={target=target,untilAt=w.clock+2}
    end
    w.clockPoll=0
end
-- Only the phone app sends on-foot input; no global radio HUD or hotkeys.
local function updateWalkRadio(q,p,dt,clear)
    local w=walkRadio
    w.clock=w.clock+dt
    local phoneActive=w.clock<(w.phoneUntil or 0)
    local cmd=w.phoneCommand;w.phoneCommand=nil
    if w.pending and w.clock-w.pending.at>4 then w.pending=nil end
    if not q and not w.armed and not phoneActive and not w.footWarm and not w.clefPending then return end
    if not w.native and w.clock>=w.clockProbe and vise.events then
        w.clockProbe=w.clock+3;pcall(vise.events.emit,"sav.deluxo.radio.native.probe.v1",true)
    end
    if clear or not exists(p) then
        if phoneActive then phoneRadioPublish(w,false,cmd~=nil) end
        w.armed=false;w.seated=false;w.handoff=nil;w.footWarm=nil;w.clefPending=nil;w.personalStarted=false;return
    end
    local v=C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)
    local same=q and q.phase=="ready" and q.driving and q.car==v and C("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",v,-1,false)==p
    if same then
        if not w.seated then
            -- A station deliberately selected in headphones carries back into the Deluxo.
            if w.personalStarted and w.last and w.playing and C("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",v)==true then requestExactRadio("car",w.last,q) end
            w.armed=true;w.seated=true;w.handoff=nil;w.footWarm=nil;w.clefPending=nil;w.personalStarted=false;w.checkCar=0
        end
        if w.clock>=(w.checkCar or 0) then
            w.checkCar=w.clock+.15
            w.carPlaying=C("AUDIO::_GET_ENTITY_RADIO_IS_ON","h,b->b",v,false)==true
            local cur=consoleStationHash(C("AUDIO::_GET_ENTITY_TUNED_RADIO_STATION","h->u32",v))
                or consoleStationHash(C("AUDIO::_GET_ENTITY_RADIO_STATION","h->u32",v))
            if cur then w.last=cur end
            w.carStation=cur or q.radioLast or w.last
        end
        if phoneActive then phoneRadioPublish(w,false,cmd~=nil) end
        return
    end
    if w.seated then
        w.seated=false
        if w.carPlaying and w.carStation then w.handoff=w.carStation end
    end
    if exists(v) then
        if phoneActive then phoneRadioPublish(w,false,cmd~=nil) end
        w.handoff=nil;w.footWarm=nil;w.clefPending=nil;w.personalStarted=false;return
    end
    local phoneAPI=vise.gameui and vise.gameui.phone
    local stockPhoneOpen=false
    if phoneActive and phoneAPI and type(phoneAPI.is_open)=="function" then
        local ok,open=pcall(phoneAPI.is_open);stockPhoneOpen=ok and open==true
    end
    -- The stock phone may override gameplay camera while open; it may never override pause or fade.
    if (not stockPhoneOpen and C("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")~=true)
        or C("CAMERA::IS_SCREEN_FADED_IN","->b")~=true or C("HUD::IS_PAUSE_MENU_ACTIVE","->b")==true then
        if phoneActive then phoneRadioPublish(w,false,cmd~=nil) end
        return
    end
    if w.clock>=w.clockPoll then
        w.clockPoll=w.clock+.22
        local personal=C("AUDIO::_GET_LOCAL_PLAYER_RADIO_IS_ON","->b")
        w.playing=personal==true
        w.footStation=w.playing and consoleStationHash(C("AUDIO::_GET_PLAYER_RADIO_STATION_HASH","->u32")) or nil
        if w.footStation then w.last=w.footStation end
        if w.playing then w.needsClef=false end
    end
    if w.handoff then
        local goal=w.handoff;w.handoff=nil
        if w.playing~=true then
            C("AUDIO::_TURN_PLAYER_RADIO_ON","b->b",true)
            w.footWarm={target=goal,untilAt=w.clock+2,handoff=true};w.clockPoll=0
        elseif w.footStation~=goal then requestExactRadio("foot",goal) end
        w.personalStarted=true
        note(string.format("Walk radio: requested Deluxo handoff 0x%08x",goal))
    end
    if w.footWarm then
        local warm=w.footWarm
        if w.playing then
            w.footWarm=nil
            if w.footStation~=warm.target then requestExactRadio("foot",warm.target) end
        elseif w.clock>=warm.untilAt then
            w.footWarm=nil;w.needsClef=true
            if warm.handoff then w.clefPending={target=warm.target,untilAt=w.clock+60} end
            note("Walk radio: game did not start its personal radio (enable Clef with the stock radio once)")
        end
    end
    if w.clefPending then
        if w.clock>=w.clefPending.untilAt or cmd then
            w.clefPending=nil
        elseif w.playing then
            local goal=w.clefPending.target;w.clefPending=nil
            if w.footStation~=goal then requestExactRadio("foot",goal) end
        end
    end
    -- Ignore phone command packets unless the native phone is genuinely on screen.
    if cmd and stockPhoneOpen then phoneRadioApply(w,cmd) end
    if phoneActive then phoneRadioPublish(w,stockPhoneOpen,cmd~=nil) end
end
local function queueConsoleCommand(msg)
    local q=live
    if type(msg)~="table" or not q or q.phase~="ready" or not q.driving then return end
    if type(msg.car)~="string" or #msg.car~=32 or msg.car~=q.navHandleHex then return end
    local action=msg.action
    if action=="paint" then
        local i=msg.index
        if type(i)~="number" or i<1 or i>#paintNames or i%1~=0 then return end
    elseif action=="radio_select" then
        local i=msg.index
        if not q.radioStationList or type(i)~="number" or i%1~=0 or not q.radioStationList[i] then return end
    elseif action~="open_all" and action~="flight_toggle" and action~="radio_prev"
        and action~="radio_next" and action~="radio_toggle" and action~="radio_catalog" then return end
    -- No native calls in the bus callback. Recheck driver and actual donor in the game tick.
    q.consoleCommands=q.consoleCommands or {}
    local slot=action=="radio_catalog" and "radioCatalog" or (action:sub(1,6)=="radio_" and "radio" or action)
    q.consoleCommands[slot]={car=msg.car,index=msg.index,action=action}
end
local function applyConsoleCommands(q,p,flightKey)
    local inbox=q.consoleCommands
    q.consoleCommands=nil
    if (not inbox and not flightKey) or not consoleDriver(q,p) then return end
    inbox=inbox or {}
    if inbox.radioCatalog and inbox.radioCatalog.car==q.navHandleHex then
        local names=consoleRadioStations(q)
        local current=consoleStationHash(C("AUDIO::_GET_ENTITY_TUNED_RADIO_STATION","h->u32",q.car))
            or consoleStationHash(C("AUDIO::_GET_ENTITY_RADIO_STATION","h->u32",q.car)) or q.radioLast
        if vise.events then pcall(vise.events.emit,"sav.deluxo.console.stations.v1",{car=q.navHandleHex,stations=names,current=current}) end
    end
    if inbox.radio and inbox.radio.car==q.navHandleHex then
        if inbox.radio.action=="radio_select" then
            local station=q.radioStationList and q.radioStationList[inbox.radio.index]
            if station then
                local on=C("AUDIO::_GET_ENTITY_RADIO_IS_ON","h,b->b",q.car,false)
                local actual=consoleStationHash(C("AUDIO::_GET_ENTITY_TUNED_RADIO_STATION","h->u32",q.car))
                    or consoleStationHash(C("AUDIO::_GET_ENTITY_RADIO_STATION","h->u32",q.car))
                local target=on==true and actual==station and 0 or station
                if not requestExactRadio("car",target,q) then
                    if target==0 then consoleVehicleRadio(q,"radio_toggle")
                    else note("Station list: exact tuning bridge not ready") end
                end
            end
        else consoleVehicleRadio(q,inbox.radio.action) end
    end
    if inbox.paint and inbox.paint.car==q.navHandleHex then
        -- Use the existing atomic paint pipeline; paintIndex remains committed until it succeeds.
        q.paintWant=inbox.paint.index
    end
    if inbox.open_all and inbox.open_all.car==q.navHandleHex then
        local prior=q.showcaseOpenTarget
        if prior==nil then prior=q.consoleOpenAll==true end
        local open=not prior
        q.showcaseOpenTarget=open
        if open then
            C("VEHICLE::SET_VEHICLE_DOOR_OPEN","h,i32,b,b->",q.car,0,false,false)
            commandRightGullwing(q,true)
            C("VEHICLE::SET_VEHICLE_DOOR_OPEN","h,i32,b,b->",q.car,4,false,false)
        else
            C("VEHICLE::SET_VEHICLE_DOOR_SHUT","h,i32,b->",q.car,0,false)
            commandRightGullwing(q,false)
            C("VEHICLE::SET_VEHICLE_DOOR_SHUT","h,i32,b->",q.car,4,false)
        end
        note(open and "Console Open All: doors and hood" or "Console Close All: doors and hood")
    end
    if flightKey or (inbox.flight_toggle and inbox.flight_toggle.car==q.navHandleHex) then
        toggleConsoleFlight(q,p)
    end
end
if vise.events and vise.events.on then
    vise.events.on("sav.deluxo.radio.phone.command.v1",phoneRadioCommand)
    vise.events.on("sav.deluxo.radio.native.ready.v1",function(value) walkRadio.native=value==true end)
    vise.events.on("sav.deluxo.radio.native.result.v1",function(value)
        local p=walkRadio.pending
        if not p or type(value)~="table" or value.serial~=p.serial then return end
        walkRadio.pending=nil;walkRadio.clockPoll=0;walkRadio.checkCar=0
        if value.ok==true then
            if p.car and p.car==live then
                p.car.radioPaused=p.target==0
                if p.target~=0 then p.car.radioLast=p.target end
            end
            if p.scope=="foot" then walkRadio.managedPaused=p.target==0 end
            if p.scope=="car" then
                walkRadio.carPlaying=p.target~=0
                if p.target~=0 then walkRadio.carStation=p.target end
            end
            if p.target~=0 then walkRadio.last=p.target end
        end
        local reason=type(value.reason)=="string" and value.reason:sub(1,80) or "no status"
        note("Radio bridge: "..p.scope.." "..(value.ok and "confirmed" or "not confirmed").." ("..reason..")")
    end)
    vise.events.on("sav.deluxo.console.ready.v1",function(p)
        if job and job.phase=="mapwarm" and type(p)=="table" and p.car==job.navHandleHex then job.navPrepared=true end
    end)
    vise.events.on("sav.deluxo.console.command.v1",queueConsoleCommand)
end
local function finishAssembly(q)
    if q.car then freeze(q.car,false) end
    q.consoleWait=0
    q.phase="ready"
    table.insert(garage.cars,q);job=nil
    garage.showroomDelay=5
    hint(q.driving and "Driveable Deluxo ready ("..#garage.cars.."/"..garage.limit..")." or "Stationary Deluxo ready.")
end
local function advance(q,dt)
    q.t=q.t+dt
    if q.t>120 then fail("spawn timed out after two minutes");return end
    if q.phase=="load" then
        local ready,valid=0,0
        local first=nil
        for _,m in ipairs(PARTS) do
            local reported=C("STREAMING::IS_MODEL_VALID","u64->b",m.id)
            if reported~=false then valid=valid+1 end
            if C("STREAMING::HAS_MODEL_LOADED","u64->b",m.id)==true then ready=ready+1
            elseif not first then first=m.name end
        end
        local donorValid=C("STREAMING::IS_MODEL_VALID","u64->b",DONOR)
        local donorReady=C("STREAMING::HAS_MODEL_LOADED","u64->b",DONOR)
        if q.t>(q.nextDiag or 0) then
            q.nextDiag=q.t+3
            note("ready "..ready.."/"..#PARTS.."; valid "..valid.."/"..#PARTS.."; Coquette valid="..tostring(donorValid).." loaded="..tostring(donorReady).."; first="..tostring(first).."; VISE spawn="..tostring(supported("VISE::_CREATE_OBJECT")))
            if ready<#PARTS then
                for _,m in ipairs(PARTS) do
                    if C("STREAMING::IS_MODEL_VALID","u64->b",m.id)==true then C("STREAMING::REQUEST_MODEL","u64->",m.id) end
                end
            end
        end
        
        
        if ready<#PARTS or (q.driving and donorReady~=true) then return end
        q.phase="objects";note("all requested Deluxo parts loaded")
    elseif q.phase=="objects" then
        local k=PARTS[q.i]
        if not k then q.phase="calibrate";return end
        local h=at(q,k.id,q.i,q.queued[q.i])
        if h then
            if not q.queued[q.i] then fail("unexpected object at the test point");return end
            visible(h,false);freeze(h,true)
            C("ENTITY::SET_ENTITY_COLLISION","h,b,b,b->",h,false,false,false)
            q.parts[q.i]=h;q.i=q.i+1;q.wait=0;q.nextWaitLog=nil
        elseif not q.queued[q.i] then
            local s=createProp(k,q,q.i)
            if s==1 then q.queued[q.i]=true;note("object queued once: "..k.name)
            elseif s~=0 then fail("Object spawn unavailable for "..k.name.." ("..tostring(s)..").");return end
        else
            q.wait=q.wait+dt
            if q.wait >= (q.nextWaitLog or 10) then
                q.nextWaitLog=q.wait+10
                note("queued piece still pending: "..k.name.."; assembly continues until the spawn timeout")
            end
        end
    elseif q.phase=="calibrate" then
        local status=calibrate(C,q,q.parts[1])
        if status==false then fail("could not verify the game rotation convention.");return end
        if status==true then
            note("native rotation convention calibrated")
            q.phase=q.driving and "spawncar" or "show"
        end
    elseif q.phase=="spawncar" then
        if stock(q,q.under) then fail("staging point already occupied");return end
        local s=C("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",DONOR,q.x,q.y,q.under,q.h)
        if s==1 then q.carQueued=true;q.phase="car"
        elseif s~=0 then fail("stock Coquette could not be queued") end
    elseif q.phase=="car" then
        q.car=stock(q,q.under)
        if q.car then
            freeze(q.car,true);alpha(q.car,0)
            if C("ENTITY::GET_ENTITY_ALPHA","h->i32",q.car)~=0 then fail("could not hide the test donor");return end
            for _,door in ipairs({0,1,4}) do C("VEHICLE::SET_VEHICLE_DOOR_SHUT","h,i32,b->",q.car,door,false) end
            move(q.car,q.x,q.y,q.z+.35);q.deployed=true;q.phase="show"
        end
    elseif q.phase=="show" then
        if not render(q,0,true) then fail("could not place the full overlay");return end
        q.phase="verify"
    elseif q.phase=="verify" then
        local message,why=verifyPlacement(q)
        if not message then
            if q.t>(q.nextPlaceNote or 0) then
                note("waiting for aligned parts: "..why)
                q.nextPlaceNote=q.t+3
            end
            if not render(q,0,true) then fail("could not place the full overlay");return end
            return
        end
        note(message)
        for i,h in ipairs(q.parts) do
            visible(h,(i<10 or i>=12) and not PARTS[i].retract)
            unrequest(PARTS[i].id)
        end
        if not live and q.driving and vise.events and q.targets[1] then
            q.consoleWait=0;q.phase="mapwarm";q.navDeadline=q.t+4.5
            local pose=q.targets[1];publishConsole(q,pose[2],pose[1],0)
            note("Body assembled; dashboard map warming before ready")
        else finishAssembly(q) end
    elseif q.phase=="mapwarm" then
        local pose=q.targets[1];publishConsole(q,pose[2],pose[1],dt)
        lcdStep(q,dt,pose[2],pose[1],0,true)
        if live or q.navPrepared or q.t>=q.navDeadline then
            note(q.navPrepared and "Initial map mounted before driveable-ready" or "Map warm-up timed out; completing in background")
            finishAssembly(q)
        end
    end
end
local held={}
vise.on_tick(function(dt)
    if type(dt)~="number" or dt<=0 or dt>.5 then dt=.016 end
    garage.showroomDelay=math.max(0,garage.showroomDelay-dt)
    lcdSweep(dt);paintSweep(dt);yokeSweep(dt)
    local ctrl,shift=vise.input.is_key_down(0x11),vise.input.is_key_down(0x10)
    local mods=ctrl and shift
    local alt=vise.input.is_key_down(0x12)
    local plus=not ctrl and not alt and (vise.input.is_key_down(0x6B) or vise.input.is_key_down(0xBB))
    local drive=plus and not held.plus;held.plus=plus
    local bDown=vise.input.is_key_down(0x42)
    local bTap=bDown and not held[0x42]
    held[0x42]=bDown
    local flightKey=bTap and not ctrl and not shift and not vise.input.is_key_down(0x12)
        and not vise.input.is_key_down(0x5B) and not vise.input.is_key_down(0x5C)
        and ((live and live.consoleFlight~=nil)
            or (C("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b")==true and C("CAMERA::IS_SCREEN_FADED_IN","->b")==true))
    local p=C("PLAYER::PLAYER_PED_ID","->h")
    local pValid=exists(p)
    local used=pValid and C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false) or nil
    local seated=exists(used)
    local selected=nil
    if seated then
        for _,q in ipairs(garage.cars) do
            if q.car==used and C("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",used,-1,false)==p then
                selected=q;break
            end
        end
    end
    if live~=selected then
        if live then
            local prev=live;prev.consoleCommands=nil
            local lcd=prev.lcd
            if lcd then
                for k in pairs(lcd.shown or {}) do
                    local e=lcd.pool[k];if e and model(e.h,e.id) then visible(e.h,false) end
                end
                lcd.shown={};lcd.wasOn=false
            end
            live=nil
            if prev.consoleFlight then stepConsoleFlight(prev,p,dt) end
            clearConsole()
        end
        live=selected
        if live then live.consoleWait=0 end
    end
    if drive then
        if not pValid then note("Spawn key seen; waiting for a playable character")
        else
            if seated then note("Spawn key seen; assembly will wait until you are on foot")
            else note("Spawn key seen; checking for a clear bay") end
            queueSpawn()
        end
    end
    if late then
        local h
        if late.donor then h=stock(late.q,late.q.under) else h=at(late.q,PARTS[late.i].id,late.i,true) end
        if h then
            if late.donor then move(h,late.q.x,late.q.y,late.q.z+.6);removeDonor(h)
            else dispose(h,PARTS[late.i].id) end
            late=nil
        else late.left=late.left-dt;if late.left<=0 then late=nil end end
    end
    -- Advance before draining: a ready frame never initiates a second assembly.
    if job then advance(job,dt)
    else advanceQueue(p,dt) end
    updateWalkRadio(live,p,dt,false)
    if live then
        if live.driving and exists(p) then
            local sat=C("PED::GET_VEHICLE_PED_IS_USING","h,b->h",p,false)==live.car
            if sat~=live.cabinLastSeat then
                live.cabinLastSeat=sat
                live.cabinSamples=sat and 32 or 3;live.cabinNext=0
            end
            if (live.cabinSamples or 0)>0 then
                live.cabinNext=live.cabinNext-dt
                if live.cabinNext<=0 then
                    live.cabinNext=.5;live.cabinSamples=live.cabinSamples-1
                    local body=C("ENTITY::IS_ENTITY_OCCLUDED","h->b",live.parts[1])
                    local donor=C("ENTITY::IS_ENTITY_OCCLUDED","h->b",live.car)
                    note("seated visibility check: seated="..tostring(sat)..", direct drawable body occluded="..tostring(body)..", left door occluded="..tostring(C("ENTITY::IS_ENTITY_OCCLUDED","h->b",live.parts[2]))..", right door occluded="..tostring(C("ENTITY::IS_ENTITY_OCCLUDED","h->b",live.parts[3]))..", yoke occluded="..tostring(C("ENTITY::IS_ENTITY_OCCLUDED","h->b",live.parts[9]))..", donor occluded="..tostring(donor))
                end
            end
        end
        applyConsoleCommands(live,p,flightKey)
        stepConsoleFlight(live,p,dt)
    end
    for i=#garage.cars,1,-1 do
        local q=garage.cars[i]
        local elapsed=(q.parkedTime or 0)+dt
        if q==live or elapsed>=.11 then
            q.parkedTime=0
            if not render(q,elapsed) then
                q.bad=(q.bad or 0)+elapsed
                if q.bad>.6 then
                    recover(q,false);table.remove(garage.cars,i)
                    if live==q then live=nil end
                    note("Removed a Deluxo after a missing part or donor")
                end
            else
                q.bad=0
                if q==live or q.paintJob then paintStep(q,elapsed) end
            end
        else q.parkedTime=elapsed end
    end
end)
vise.on_unload(function()
    phoneRadioPublish(walkRadio,false,true)
    recover(job,true)
    for _,q in ipairs(garage.cars) do recover(q,false) end
    table.clear(garage.cars);table.clear(garage.queue);job=nil;live=nil
end)
note("V59 direct ZFT drawable on Coquette; direct native gullwings with preserved hinges; same body; hood extracted directly; wait for queued parts. + or = queues up to four driveable cars")



