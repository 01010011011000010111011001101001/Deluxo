local ATAN2=math.atan2 or function(y,x) return math.atan(y,x) end
local PI=math.pi
local function C(n,s,...)
    local ok,a,b,c=pcall(vise.native.call,n,s,...)
    if ok then return a,b,c end
end
local function note(s) vise.log("Deluxo console: "..s) end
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
-- Pure map geometry, safe to test without loading the game.
local NAV={span=85,aspect=.68,pitch=.68,anchorX=.50,anchorY=.75,uMin=.042,uMax=.953,vMin=.087,vMax=.90}
local function project(lateral,forward)
 local depth=math.max(.47,1+NAV.pitch*forward)
 return NAV.anchorX+lateral/depth,NAV.anchorY-NAV.aspect*forward/depth
end
local function unproject(u,v)
 local rise=NAV.anchorY-v
 local f=rise/(NAV.aspect-NAV.pitch*rise)
 return (u-NAV.anchorX)*(1+NAV.pitch*f),f
end
local function good(x) return type(x)=="number" and x==x and math.abs(x)<1e7 end
local function worldToMap(car,x,y)
 if not (good(x) and good(y) and good(car.x) and good(car.y) and good(car.heading)) then return end
 local dx,dy=x-car.x,y-car.y
 local c,s=car.cos or math.cos(car.heading),car.sin or math.sin(car.heading)
 return project((dx*c+dy*s)/NAV.span,(-dx*s+dy*c)/NAV.span)
end
local function clip(x,y,u,v)
 local mn,mx,lo,hi=NAV.uMin,NAV.uMax,NAV.vMin,NAV.vMax
 if math.max(x,u)<mn or math.min(x,u)>mx or math.max(y,v)<lo or math.min(y,v)>hi then return end
 local dx,dy=u-x,v-y
 local a,b=0,1
 if dx>0 then a=math.max(a,(mn-x)/dx);b=math.min(b,(mx-x)/dx)
 elseif dx<0 then a=math.max(a,(mx-x)/dx);b=math.min(b,(mn-x)/dx) end
 if dy>0 then a=math.max(a,(lo-y)/dy);b=math.min(b,(hi-y)/dy)
 elseif dy<0 then a=math.max(a,(hi-y)/dy);b=math.min(b,(lo-y)/dy) end
 if a>b then return end
 return x+dx*a,y+dy*a,x+dx*b,y+dy*b
end
local function pathView(car,points)
 local out={}
 local prev
 for _,p in ipairs(points) do
  local x,y=worldToMap(car,p.x,p.y)
  if x and prev then
   local a,b,c,d=clip(prev[1],prev[2],x,y)
   if a and math.abs(c-a)+math.abs(d-b)>1e-5 then
    out[#out+1]={a,b,c,d}
   end
  end
  if x then prev={x,y} else prev=nil end
 end
 return out
end
local function turnHint(points,from)
 for i=math.max(2,from or 2),#points-1 do
  local a,b,c=points[i-1],points[i],points[i+1]
  local ux,uy=b.x-a.x,b.y-a.y
  local vx,vy=c.x-b.x,c.y-b.y
  local u2,v2=ux*ux+uy*uy,vx*vx+vy*vy
  if u2>36 and v2>36 then
   local dot=(ux*vx+uy*vy)/math.sqrt(u2*v2)
   local cross=ux*vy-uy*vx
   if dot<.80 then return cross>0 and "left" or "right",b end
  end
 end
 return "straight"
end
local function nearestRoute(points,c)
 local k,dist=1,math.huge
 for i=1,#points do
  local p=points[i];local d=(p.x-c.x)^2+(p.y-c.y)^2
  if d<dist then k,dist=i,d end
 end
 return k
end
local function mapSegments(data)
 local c=data.car
 local roads={}
 for _,r in ipairs(data.roads or {}) do
  local x,y=worldToMap(c,r.x,r.y);local u,v=worldToMap(c,r.u,r.v)
  if x and u then
   local a,b,e,f=clip(x,y,u,v)
   if a then roads[#roads+1]={a,b,e,f} end
  end
 end
 local route=data.route or {}
 local active=data.waypoint and #route>1
 if active then
  local first,projected,best=1,nil,math.huge
  for i=1,#route-1 do
   local a,b=route[i],route[i+1];local dx,dy=b.x-a.x,b.y-a.y
   local l=dx*dx+dy*dy
   if l>.01 then
    local t=math.max(0,math.min(1,((c.x-a.x)*dx+(c.y-a.y)*dy)/l))
    local x,y=a.x+t*dx,a.y+t*dy
    local rank=(x-c.x)^2+(y-c.y)^2
    if rank<best then first,projected,best=i,{x=x,y=y},rank end
   end
  end
  local cropped={projected or route[first]}
  for i=first+1,math.min(#route,first+100) do cropped[#cropped+1]=route[i] end
  local hint=turnHint(cropped,2)
  return {roads=roads,route=pathView(c,cropped),status=data.routeSource or "Routing",hint=hint,distance=data.routeMetres,marker={NAV.anchorX,NAV.anchorY}}
 end
 return {roads=roads,route={},status=data.waypoint and "Waiting for route" or "Set a waypoint",marker={NAV.anchorX,NAV.anchorY}}
end



-- Optional physical console map. Read-only game navigation, no HUD overlay.
local NAV_MODELS={logo="0x4724F5702C0A774D",levelUpper="0xDD35ACFF443894B1",levelLower="0xB9AFDE792112E284",house="0x8EDA24A6AFA5E425",block="0x50D894BAD6F1E8E6",road_mid="0x3BCE3F9C2310C2F5",road_long="0x87D100884DA9E812",plate="0xF610AC54E5C730B9",road="0x98E24C3D56E36252",route="0x206B3C89ADAD8EC0",pin="0x2113777413DCCA30",left="0xB01E0A7209C23906",right="0x9360495D6E30D5F1",straight="0x9301CD415E0ED1EE"}
local NAV_FRAME={0.993705874,0.111442825,0.011363620,-0.111446227,0.973249913,0.200908800,0.011330202,-0.200910688,0.979544038}
local NAV_O={0.003832836,0.441940125,0.333301366}
local navOrphans={}
local function navFind(p,seen)
 for _,flag in ipairs({false,true}) do
  local h=C("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE","v3,f32,u64,u64,b->h",p.x,p.y,p.z,.45,p.id,0,flag)
  if model(h,p.id) and not seen[h] then return h end
 end
end
local function navSweep(dt)
 for i=#navOrphans,1,-1 do
  local p=navOrphans[i]
  local h=navFind(p,p.seen);p.ttl=p.ttl-dt
  if h then dispose(h,p.id);table.remove(navOrphans,i)
  elseif p.ttl<=0 then table.remove(navOrphans,i) end
 end
end

-- In-console pages use the same body-relative mount as the map. The dark map's
-- model IDs and geometry stay untouched; the optional light models share its slots.
local NAV_LIGHT_MODELS={
 plate="0x15E3B4F56B77F1CD",road="0xDDC805FC5B2DF9B3",road_mid="0x374D85EA209EAF43",
 road_long="0x28C57A6999D27A47",route="0x537B10CFEDBD454A",pin="0xD816B326438AC8D6",
 left="0xFAFFF21928FD9684",right="0x79DAC4F8E159572E",straight="0xFEEF3EFE10BDCED4",
 levelUpper="0x29EBC79D08479FA0",levelLower="0x8DD8CB54EF3ED502",house="0x4ECD104D28B696ED",
 block="0xC52330BA16C95573"
}
local NAV_MENU_MODELS={
 dark={home="0xCEA983B8C7BF8C67",paints="0x3D3EF963B8C4A25B",ui="0xC38B5E42E64A3E5C",radio="0x999BBD43BA4B55FC",stations="0x08A3A9C259EC03E3"},
 light={home="0x2A3CD3FAD1C7F7A8",paints="0x55F76AEBD075C4B6",ui="0x57A76BBDD0D6612E",radio="0xCCCE76CF34A78E52",stations="0x698BF1D1871AA9C6"},
 cursor="0x7E7AE8711993CBAA"
}
local NAV_RADIO_STATION_MODELS={ -- STATION_ART_INSERT
 [0x3844B720]="0xFBD282BA5BD2634C",
 [0xF3992334]="0x114F1E08A784DBED",
 [0xF2082835]="0x7429477422FAAB87",
 [0xE3D4F136]="0x45FD3006037D2294",
 [0xA9A65866]="0x5D29C671CC25AD11",
 [0xCBC02B72]="0x9B74B1560A01F878",
 [0x6C585BEC]="0x31F1A6F11E56674D",
 [0x89290E4E]="0x71CB4F2EDDDEBD56",
 [0xBD3EE99F]="0x5DD9045DD039B686",
 [0xBD4F1E73]="0xBD014586F6EDA7C9",
 [0xEF31C3E4]="0xE6DE68521BCD3EFA",
 [0x4713BFE5]="0xE6DE68521BCD3EFA",
 [0x1E46DD6F]="0x1F4B5A494C248766",
 [0x0D1D1DEF]="0xC40DD22B7081AE90",
 [0x1E892F85]="0xC40DD22B7081AE90",
 [0xFD094486]="0xD2B327762B0DB9F3",
 [0x2D31AB60]="0x7B0F2557BD6E89A2",
 [0xCBECB4F9]="0xD5BD71B3160E8B73",
 [0x52D5C2C4]="0xBA065F6297BEAD58",
 [0x5869FB39]="0x2405BA1A182D16FA",
 [0x914C61B6]="0x7DA2F5B8C3175FB5",
 [0x5C98C981]="0x7DA2F5B8C3175FB5",
 [0xCBCA9AA8]="0x3C659A3590A50172",
 [0xC93A6878]="0x2FD763D7803E5FE2",
 [0xA7E557A1]="0x1D19791E79319F8D",
 [0xF7AA5DA0]="0xAB0253FA4A0C8492",
 [0x8AA15692]="0xBABE0DABC30ED5B0",
 [0xACBC6409]="0x9F895757BC534869",
 [0xB46E0D85]="0x9F895757BC534869",
}
local NAV_WAVE_FRAMES={
 pink={"0xB8248B270B45D0AE","0xCF8F4C7182310E9D","0x2EA228A9011A28E0","0xBB0388703ECF81CA","0x9CE7287DC16D0A09","0xDC5C75A588E3B2B3"},
 blue={"0xB42178C60CFA93A5","0x278BC43B887F5402","0x40DF8813392627AC","0x78326CCA55E3F2E8","0x815632D8AEACC497","0x0E3049D7B4E2CF14"},
 green={"0x9017258FAE9878AB","0xEC35D764A41F83AE","0x4C5FA0A0ACDE43FC","0x69C6572DF0369483","0x9D2514880CE9DED8","0xDB432C07FE678064"},
 gold={"0xE410760FCF5097D6","0xDA5E585B9A24F889","0x655812D637AEA16A","0x86AD0BE4425765E0","0x5120383F9836428E","0x2BE5AAF2CB03FFD6"},
 red={"0xD9CBE1DD40DDC2B3","0x47090DFD0EED83F9","0x968F3392CBF83E0D","0xB3654242D93894E5","0x6CC18281B19C9196","0x983A9E43DBB38DAA"},
 ice={"0xE08665A0FD068489","0x4778DE4FE28330A4","0x69AE0E48DB824D29","0x5DDC9E3D4D9DFC48","0xAF1A9B91DB6CCE1A","0xA9BD69CF98895BA4"},
}
local NAV_WAVE_BAND={
 [0x3844B720]="red",
 [0xF3992334]="green",
 [0xF2082835]="blue",
 [0xE3D4F136]="red",
 [0xA9A65866]="pink",
 [0xCBC02B72]="gold",
 [0x6C585BEC]="red",
 [0x89290E4E]="gold",
 [0xBD3EE99F]="gold",
 [0xBD4F1E73]="gold",
 [0xEF31C3E4]="pink",
 [0x4713BFE5]="pink",
 [0x1E46DD6F]="pink",
 [0x0D1D1DEF]="blue",
 [0x1E892F85]="blue",
 [0xFD094486]="gold",
 [0x2D31AB60]="red",
 [0xCBECB4F9]="blue",
 [0x52D5C2C4]="red",
 [0x5869FB39]="red",
 [0x914C61B6]="red",
 [0x5C98C981]="red",
 [0xCBCA9AA8]="blue",
 [0xC93A6878]="red",
 [0xA7E557A1]="gold",
 [0xF7AA5DA0]="pink",
 [0x8AA15692]="red",
 [0xACBC6409]="gold",
 [0xB46E0D85]="gold",
}

local NAV_STATION_ROWS={
 [0xF3992334]="0xEF0804E161464521",
 [0xF2082835]="0x3AF23985B29664F0",
 [0xE3D4F136]="0x7EAF2FD0A9FDD9B8",
 [0xA9A65866]="0xE5CD7AE233F1450B",
 [0xCBC02B72]="0x9164F535DD217146",
 [0x6C585BEC]="0x5B731879EF7DB03E",
 [0x89290E4E]="0x213A3ADB2EC63A3B",
 [0xBD3EE99F]="0x24FEEFBE61A728F5",
 [0xBD4F1E73]="0x242726790CE15478",
 [0xEF31C3E4]="0x0C332236E8E0E78F",
 [0x4713BFE5]="0x0C332236E8E0E78F",
 [0x1E46DD6F]="0xC55F9A89B16E6BB0",
 [0x0D1D1DEF]="0x4AC059ED2C4FE76D",
 [0x1E892F85]="0x4AC059ED2C4FE76D",
 [0xFD094486]="0x7947D4942697D834",
 [0x2D31AB60]="0x20C6922B14C41C63",
 [0xCBECB4F9]="0x63651AC2CCC9544A",
 [0x52D5C2C4]="0xBFCBBBFB97D36AFD",
 [0x5869FB39]="0xBBC718F41FE2E210",
 [0x914C61B6]="0x7A66B886B6E8DA09",
 [0x5C98C981]="0x7A66B886B6E8DA09",
 [0xCBCA9AA8]="0xD6736739DEE18960",
 [0xC93A6878]="0xAE044D729DD27BCF",
 [0xA7E557A1]="0x04466CF1C3B7C3C0",
 [0xF7AA5DA0]="0x7A46982E2BBA32D4",
 [0x8AA15692]="0x46414FCBED4E638A",
 [0xACBC6409]="0x9ECC584A4F93D088",
 [0xB46E0D85]="0x9ECC584A4F93D088",
 [0x3844B720]="0x4CBEC4077E76D43E",
}
local NAV_STATION_Y={0.22, 0.306, 0.392, 0.478, 0.564, 0.65}
local NAV_STATION_X=0.5
local NAV_STATION_UNKNOWN="0x0bd1af090db5c8e4"
local stationListPacket
local NAV_MENU_ROWS={
 home={350,550,750,950,1150},
 paints={259,355,451,547,643,739,835,931,1027,1123,1219,1315},
 ui={420,690}
}
local NAV_MENU_POINTER={.5-.0646/.155,.5,0}
local consoleTheme="dark"
local keysHeld={}
local function menuKeyEdges()
 local keys={}
 if not vise.input or type(vise.input.is_key_down)~="function" then return keys end
 local bare=not (vise.input.is_key_down(0x10) or vise.input.is_key_down(0x11) or vise.input.is_key_down(0x12) or
  vise.input.is_key_down(0x5B) or vise.input.is_key_down(0x5C))
 for _,key in ipairs({0x50,0x4F,0x49,0x25,0x27,0x28,0x0D,0x08}) do
  local down=vise.input.is_key_down(key)==true
  keys[key]=bare and down and not keysHeld[key]
  keysHeld[key]=down
 end
 return keys
end
local function menuState(n)
 if not n.menu then n.menu={page="map",row=1,parts={},pending={},requested={},seen={},serial=0} end
 return n.menu
end
local function menuShow(k,show)
 if k and show~=k.show then visible(k.h,show);k.show=show end
end

local function menuDropId(m,id)
 if not id then return end
 local k=m.parts[id]
 if k then
  menuShow(k,false);dispose(k.h,id);m.seen[k.h]=nil;m.parts[id]=nil
 end
 local pending=m.pending[id]
 if pending then
  pending.ttl=12;pending.seen=m.seen
  navOrphans[#navOrphans+1]=pending;m.pending[id]=nil
 end
 if m.requested[id] then unrequest(id);m.requested[id]=nil end
end
local function menuWaveDrop(m)
 if m.waveBand then
  for _,id in ipairs(NAV_WAVE_FRAMES[m.waveBand]) do menuDropId(m,id) end
 end
 m.waveBand=nil;m.waveId=nil;m.waveBoot=nil
end
local function menuRadioDrop(m)
 menuDropId(m,m.radioId)
 m.radioId=nil
 menuWaveDrop(m)
end
local function menuRadioInactive(m)
 menuRadioDrop(m);m.radioPoll=nil;m.radioHash=nil;m.radioBlockedHash=nil;m.radioBlockedUntil=nil
end
local function menuRadioChanging(n,m)
 -- Do not leave the prior station card onscreen while an input command settles.
 m.radioBlockedHash=m.radioHash;m.radioBlockedUntil=n.age+.60
 m.radioPoll=n.age+.08
 menuRadioDrop(m)
end

local function menuHide(m)
 for _,k in pairs(m.parts) do menuShow(k,false) end
 m.shown=nil
end
local function menuRelease(n)
 local m=n.menu
 if not m then return end
 for _,p in pairs(m.pending) do p.ttl=12;p.seen=m.seen;navOrphans[#navOrphans+1]=p end
 for _,k in pairs(m.parts) do dispose(k.h,k.id) end
 for id in pairs(m.requested) do unrequest(id) end
 n.menu=nil
end
local function menuChooseTheme(n,theme)
 if theme==n.theme then return end
 if theme=="light" then
  for _,id in pairs(NAV_LIGHT_MODELS) do
   if C("STREAMING::IS_MODEL_VALID","u64->b",id)==false then
    note("Light theme unavailable: a map asset is missing")
    return
   end
  end
 end
 n.theme=theme;consoleTheme=theme;n.themeLoading=n.age
 n.nextCreate=0
 n.retired=n.retired or {}
 for i,k in pairs(n.parts) do
  if i~=160 then
   menuShow(k,false);n.retired[#n.retired+1]=k;n.parts[i]=nil
  end
 end
 for i,p in pairs(n.pending) do
  if i~=160 then
   p.ttl=12;p.seen=n.seen;navOrphans[#navOrphans+1]=p;n.pending[i]=nil
  end
 end
 note("Console UI theme: "..theme)
end
local function menuRetire(n)
 local r=n.retired
 if not r then return end
 for _=1,math.min(#r,6) do
  local k=table.remove(r)
  dispose(k.h,k.id);n.seen[k.h]=nil
 end
 if #r==0 then n.retired=nil end
end
local function menuCommand(q,action,index)
 if not (q.token and vise.events) then return false end
 return pcall(vise.events.emit,"sav.deluxo.console.command.v1",{car=q.token,action=action,index=index})
end
local function menuInput(n,q,on,boot)
 local m=menuState(n)
 if not (on and q.ready and not q.assembling and not boot) then m.page="map";m.holdMap=false;return end
 -- Normally the whole map worker runs at frame rate. Only sample the driver
 -- when the console menu is open, or when P is newly pressed.
 if not (q.fit or q.body) then return end
 local key=q.menuKeys or {}
 if m.page=="map" and not (key[0x50] or key[0x4F] or key[0x49]) then return end
 local ped=C("PLAYER::PLAYER_PED_ID","->h")
 local driver=exists(ped) and C("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32,b->h",q.car,-1,false)==ped
 if not driver then m.page="map";m.holdMap=false;return end
 if C("HUD::IS_PAUSE_MENU_ACTIVE","->b")==true then return end
 if key[0x49] or key[0x4F] then
  if m.page=="stations" then
   m.page="radio";m.row=1
  elseif m.page=="radio" then
   m.page=m.radioReturnPage or "map";m.row=m.radioReturnRow or 1
   m.holdMap=m.page=="map" and n.themeLoading~=nil
  else
   m.radioReturnPage=m.page;m.radioReturnRow=m.row
   m.page="radio";m.row=1;m.holdMap=false
  end
  return
 end
 if key[0x50] then
  if m.page=="map" then m.page="home";m.row=1;m.holdMap=false
  else m.page="map";m.holdMap=n.themeLoading~=nil end
  return
 end
 if m.page=="map" then return end
 if key[0x08] then
  if m.page=="stations" then m.page="radio";m.row=1
  elseif m.page=="home" then m.page="map";m.holdMap=n.themeLoading~=nil else m.page="home";m.row=m.homeRow or 1 end
  return
 end
 -- Do not execute navigation on a page that has not appeared on the screen.
 if not m.shown or m.shown.page~=m.page or m.shown.theme~=n.theme then return end
 if m.page=="radio" then
  if key[0x0D] and menuCommand(q,"radio_catalog") then
   m.page="stations";m.row=1;m.stations=nil;m.stationNext=n.age+.4
   return
  end
  local action=key[0x28] and "radio_toggle" or (key[0x25] and "radio_prev" or (key[0x27] and "radio_next"))
  if action and menuCommand(q,action) then menuRadioChanging(n,m) end
  return
 end
 if m.page=="stations" then
  local p=stationListPacket
  if not m.stations and p and p.token==q.token then
   m.stations=p.stations
   for i,station in ipairs(m.stations) do if station==p.current then m.row=i;break end end
  end
  if not m.stations then
   if n.age>=(m.stationNext or 0) then m.stationNext=n.age+.5;menuCommand(q,"radio_catalog") end
   return
  end
  local dir=key[0x25] and -1 or (key[0x27] and 1 or 0)
  if dir~=0 then m.row=(m.row-1+dir)%#m.stations+1 end
  if key[0x0D] and menuCommand(q,"radio_select",m.row) then
   menuRadioChanging(n,m);m.page="radio";m.row=1
  end
  return
 end
 local rows=NAV_MENU_ROWS[m.page]
 if key[0x25] then m.row=(m.row-2)%#rows+1 end
 if key[0x27] then m.row=m.row%#rows+1 end
 if not key[0x0D] then return end
 if m.page=="home" then
  m.homeRow=m.row
  if m.row==1 then m.page="paints";m.row=q.paintIndex or 1
  elseif m.row==2 then menuCommand(q,"open_all")
  elseif m.row==3 then
   if q.flightAvailable then menuCommand(q,"flight_toggle") else note("Fly Mode is not available on this build") end
  elseif m.row==4 then m.page="ui";m.row=n.theme=="light" and 2 or 1
  elseif m.row==5 then m.radioReturnPage="home";m.radioReturnRow=m.row;m.page="radio";m.row=1 end
 elseif m.page=="paints" then menuCommand(q,"paint",m.row)

 elseif m.page=="ui" and not n.themeLoading then menuChooseTheme(n,m.row==2 and "light" or "dark") end
end

local function navRelease(q)
 local n=q.nav;if not n then return end
 menuRelease(n)
 for _,k in ipairs(n.retired or {}) do dispose(k.h,k.id) end
 for _,p in pairs(n.pending) do p.ttl=12;p.seen=n.seen;navOrphans[#navOrphans+1]=p end
 for i,e in pairs(n.parts) do dispose(e.h,e.id) end
 for id in pairs(n.requested) do unrequest(id) end
 q.nav=nil
end

local function sameWaypoint(a,b)
 if not (a and b) then return a==b end
 if not (a.x and b.x) then return not a.x and not b.x end
 return (a.x-b.x)^2+(a.y-b.y)^2<9
end
local function readGPS(c,n)
 if C("MAP::IS_WAYPOINT_ACTIVE","->b")~=true then return false,{},nil end
 local wx,wy,wz=C("MAP::_GET_WAYPOINT_COORDS","->v3")
 if not good(wx) or not good(wy) then return {},{},nil end
 local target={x=wx,y=wy,z=good(wz) and wz or nil}
 local len=C("PATH::GET_GPS_BLIP_ROUTE_LENGTH","->i32")
 if not good(len) or len<0 then len=nil end
 if n.stockCache and sameWaypoint(target,n.stockCache.target) and
   n.age-n.stockCache.age<.65 and ((c.x-n.stockCache.x)^2+(c.y-n.stockCache.y)^2)<18^2 then
  return target,n.stockCache.points,len
 end
 -- Route slots can be populated independently of the legacy HUD route flag.
 local data=n.gpsPoint or buffer.create(128);n.gpsPoint=data
 local function point(slot,j)
  buffer.writef32(data,0,1e9);buffer.writef32(data,4,1e9)
  if C("PATH::_GET_POINT_OF_ROUTE_IN_GPS_SLOT","i32,buf,u64->b",slot,data,j)~=true then return end
  local x,y=buffer.readf32(data,0),buffer.readf32(data,4)
  if good(x) and good(y) then return {x=x,y=y,index=j} end
 end
 local function nearTarget(p) return (p.x-wx)^2+(p.y-wy)^2 end
 local function nearCar(p) return (p.x-c.x)^2+(p.y-c.y)^2 end
 local chosen,nearest
 for slot=0,3 do
  if C("PATH::_HAS_ROUTE_IN_GPS_SLOT","i32->b",slot)==true then
   local count=C("PATH::_GET_POINTS_COUNT_OF_ROUTE_IN_GPS_SLOT","i32->i32",slot)
   if good(count) and count>=2 and count<=20000 then
    local p0,p1=point(slot,0),point(slot,count-1)
    if p0 and p1 and math.min(nearTarget(p0),nearTarget(p1))<75^2 then
     local step=math.max(1,math.ceil(count/20));local near=p0
     if nearCar(p1)<nearCar(near) then near=p1 end
     for j=step,count-2,step do
      local p=point(slot,j);if p and nearCar(p)<nearCar(near) then near=p end
     end
     local score=nearCar(near)
     -- Densely sample the part next to the vehicle instead of joining sparse
     -- points from a long trip and drawing straight across street corners.
     if step>1 then
      local j0,j1=math.max(0,near.index-step),math.min(count-1,near.index+step)
      local refine=math.max(1,math.ceil((j1-j0)/16))
      for j=j0,j1,refine do
       local p=point(slot,j);if p and nearCar(p)<score then near=p;score=nearCar(p) end
      end
     end
     if score<110^2 and (not nearest or score<nearest) then
      local direction=nearTarget(p0)<nearTarget(p1) and -1 or 1
      local start=math.max(0,math.min(count-1,near.index-direction*6))
      local points={}
      for j=start,start+direction*69,direction do
       if j<0 or j>=count then break end
       local p=point(slot,j)
       if p and (not points[#points] or (points[#points].x-p.x)^2+(points[#points].y-p.y)^2>.5) then
        points[#points+1]=p
       end
      end
      if #points>=2 then chosen=points;nearest=score end
     end
    end
   end
  end
 end
 local result=chosen or {}
 n.stockCache={target=target,x=c.x,y=c.y,age=n.age,points=result}
 return target,result,len
end

-- Road vectors: Open GTA 6 Map (fbritoferreira and contributors), CC BY 4.0.
-- https://github.com/fbritoferreira/gta6 | https://creativecommons.org/licenses/by/4.0/
-- Converted to game coordinates, simplified and indexed locally. No map artwork included.
local ATL_CELL=320
local ATL_SIDE=3
local ATL={}
local atlasNext=1
local atlasModules={"sav_deluxo_atlas_01","sav_deluxo_atlas_02","sav_deluxo_atlas_03","sav_deluxo_atlas_04","sav_deluxo_atlas_05","sav_deluxo_atlas_06","sav_deluxo_atlas_07","sav_deluxo_atlas_08","sav_deluxo_atlas_09","sav_deluxo_atlas_10"}
local function loadAtlasStep()
 if atlasNext>#atlasModules then return true end
 local ok,shard=pcall(require,atlasModules[atlasNext])
 if ok and type(shard)=="table" then
  for k,v0 in pairs(shard) do ATL[k]=v0 end
 else note("A road-data module was unavailable") end
 atlasNext=atlasNext+1
 return atlasNext>#atlasModules
end
local ATL_B64={}
do
 local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
 for i=1,#alphabet do ATL_B64[alphabet:byte(i)]=i-1 end
end
local function atlasDecode(data)
 local bytes={}
 for i=1,#data,4 do
  local a,b,c,d=data:byte(i,i+3)
  local x,y,z,w=ATL_B64[a],ATL_B64[b],ATL_B64[c],ATL_B64[d]
  if not (x and y and z and w) then return "" end
  bytes[#bytes+1]=string.char(x*4+math.floor(y/16),(y%16)*16+math.floor(z/4),(z%4)*64+w)
 end
 return table.concat(bytes)
end
local function atlasI16(s,i)
 local a,b=s:byte(i,i+1);local v=a+b*256
 if v>=32768 then return v-65536 end
 return v
end
local function worldAtlas(n,c)
 if not loadAtlasStep() then return n.atlasRoads or {},false end
 local i,j=math.floor(c.x/ATL_CELL),math.floor(c.y/ATL_CELL)
 if n.atlasX==i and n.atlasY==j and not n.atlasWork then return n.atlasRoads,true end
 local w=n.atlasWork
 if not w or w.i~=i or w.j~=j then
  w={i=i,j=j,index=0,records={},seen={}};n.atlasWork=w
 end
 local allowance=40
 while allowance>0 and w.index<ATL_SIDE*ATL_SIDE do
  if not w.raw then
   local x,y=i+w.index%ATL_SIDE-1,j+math.floor(w.index/ATL_SIDE)-1
   local r=ATL[x..":"..y]
   w.raw=r and atlasDecode(r) or "";w.ptr=1
  end
  while allowance>0 and w.ptr<=#w.raw-8 do
   local p0=w.ptr;local key=w.raw:sub(p0,p0+8)
   if not w.seen[key] then
    w.seen[key]=true
    w.records[#w.records+1]={x=atlasI16(w.raw,p0),y=atlasI16(w.raw,p0+2),u=atlasI16(w.raw,p0+4),v=atlasI16(w.raw,p0+6),paired=w.raw:byte(p0+8)>=4}
   end
   allowance=allowance-1;w.ptr=p0+9
  end
  if w.ptr>#w.raw-8 then w.index=w.index+1;w.raw=nil end
 end
 if w.index>=ATL_SIDE*ATL_SIDE then
  n.atlasX,n.atlasY,n.atlasRoads,n.atlasWork=i,j,w.records,nil
  return n.atlasRoads,true
 end
 return n.atlasRoads or {},false
end


-- Connected local road-atlas guidance when no exact game route is exposed.
-- Road segments are joined ONLY at matching atlas endpoints: do not draw
-- shortcuts across blocks, gaps, intersections at different heights, or water.
local function routeProject(a,b,x,y)
 local dx,dy=b.x-a.x,b.y-a.y
 local t=math.max(0,math.min(1,((x-a.x)*dx+(y-a.y)*dy)/(dx*dx+dy*dy)))
 local u,v=a.x+dx*t,a.y+dy*t
 return t,{x=u,y=v},(u-x)^2+(v-y)^2
end
local function routeHeapPut(heap,node,total)
 local j=#heap+1;local item={node=node,total=total}
 while j>1 do
  local i=math.floor(j*.5)
  if heap[i].total<=total then break end
  heap[j]=heap[i];j=i
 end
 heap[j]=item
end
local function routeHeapPop(heap)
 local top=heap[1];local n=#heap
 if not top then return end
 local tail=heap[n];heap[n]=nil;n=n-1
 if n>0 then
  local i=1
  while i*2<=n do
   local child=i*2
   if child<n and heap[child+1].total<heap[child].total then child=child+1 end
   if tail.total<=heap[child].total then break end
   heap[i]=heap[child];i=child
  end
  heap[i]=tail
 end
 return top.node
end
local function routeNode(w,x,y)
 local key=x*65536+y
 local item=w.nodes[key]
 if not item then
  item={x=x,y=y,near={}};w.nodes[key]=item
 end
 return item
end
local function routeNear(w,n)
 return math.sqrt((n.x-w.target.x)^2+(n.y-w.target.y)^2)
end
local function atlasRouteStep(w)
 if w.phase=="graph" then
  local last=math.min(#w.edges,w.at+109)
  for i=w.at,last do
   local e=w.edges[i]
   local len2=(e.x-e.u)^2+(e.y-e.v)^2
   if len2>=1 and len2<500^2 then
    local a,b=routeNode(w,e.x,e.y),routeNode(w,e.u,e.v)
    local len=math.sqrt(len2)
    a.near[#a.near+1]={b,len};b.near[#b.near+1]={a,len}
    local t,pt,d=routeProject(a,b,w.car.x,w.car.y)
    local heading=(b.x-a.x)*w.car.sine-(b.y-a.y)*w.car.cosine
    local rank=d+(1-math.min(1,math.abs(heading)/len))*9
    if not w.start or rank<w.start.rank then
     w.start={a=a,b=b,t=t,p=pt,rank=rank,d=d,len=len}
    end
    local gt,gp,gd=routeProject(a,b,w.target.x,w.target.y)
    if not w.goal or gd<w.goal.d then w.goal={a=a,b=b,t=gt,p=gp,d=gd,len=len} end
   end
  end
  w.at=last+1
  if w.at<=#w.edges then return end
  if not w.start or w.start.d>38^2 then return {},false end
  if w.goal and w.goal.d<25^2 and w.start.a==w.goal.a and w.start.b==w.goal.b then
   return {w.start.p,w.goal.p},true
  end
  local st=w.start
  st.a.cost=st.t*st.len;st.b.cost=(1-st.t)*st.len
  routeHeapPut(w.heap,st.a,st.a.cost+routeNear(w,st.a))
  routeHeapPut(w.heap,st.b,st.b.cost+routeNear(w,st.b))
  if w.goal and w.goal.d<25^2 then
   w.finish={x=w.goal.p.x,y=w.goal.p.y,near={}}
   local g=w.goal
   g.a.near[#g.a.near+1]={w.finish,g.t*g.len}
   g.b.near[#g.b.near+1]={w.finish,(1-g.t)*g.len}
  end
  w.phase="search"
 end
 local function result(node,endReached)
  if not node then return {},false end
  local reverse,answer={},{}
  while node do
   reverse[#reverse+1]={x=node.x,y=node.y};node=node.parent
  end
  answer[1]=w.start.p
  for i=#reverse,1,-1 do
   local p=reverse[i];local t=answer[#answer]
   if (p.x-t.x)^2+(p.y-t.y)^2>.4 then answer[#answer+1]=p end
  end
  if #answer<2 or (not endReached and routeNear(w,answer[1])-routeNear(w,answer[#answer])<16) then return {},false end
  return answer,endReached
 end
 for _=1,95 do
  local v=routeHeapPop(w.heap)
  if not v or w.expanded>=2200 then return result(w.best,false) end
  if not v.done then
   v.done=true;w.expanded=w.expanded+1
   if v==w.finish then return result(v,true) end
   local h=routeNear(w,v)
   if not w.best or h<w.closest then w.best=v;w.closest=h end
   for _,item in ipairs(v.near) do
    local p,cost=item[1],v.cost+item[2]
    if not p.done and (not p.cost or cost<p.cost) then
     p.parent=v;p.cost=cost
     routeHeapPut(w.heap,p,cost+routeNear(w,p))
    end
   end
  end
 end
end
local function useAtlasRoute(n,c,roads,ready)
 local waypoint=n.waypoint
 if not waypoint or not waypoint.x then return {},false end
 local old=n.atlasRoute
 local work=n.routeWork
 if ready and #roads>0 then
  local change=old and (old.roads~=roads or (c.x-old.x)^2+(c.y-old.y)^2>26^2)
  if not work and (not old or change) and n.age>=(n.routeRetry or 0) then
   work={phase="graph",car={x=c.x,y=c.y,sine=c.sin,cosine=c.cos},target=waypoint,edges=roads,at=1,nodes={},heap={},expanded=0}
   n.routeWork=work
  end
 end
 if work then
  local path,reached=atlasRouteStep(work)
  if path then
   old={path=path,reached=reached,x=work.car.x,y=work.car.y,roads=work.edges}
   n.atlasRoute=old;n.routeWork=nil;n.routeRetry=n.age+.4
  end
 end
 if old and ((c.x-old.x)^2+(c.y-old.y)^2)<125^2 then return old.path,old.reached end
 return {},false
end

-- Footprints from Open GTA 6 Map contributors, CC BY 4.0.
-- Simplified, oriented roof symbols. No building is invented where data is missing.
local buildingGrid
local function buildingView(n,car)
 if not buildingGrid then
  local ok,g=pcall(require,"sav_deluxo_buildings")
  buildingGrid=ok and type(g)=="table" and g or {}
 end
 local ix,iy=math.floor(car.x/ATL_CELL),math.floor(car.y/ATL_CELL)
 local c=n.buildingCache
 if not c or c.ix~=ix or c.iy~=iy then c={ix=ix,iy=iy,cells={},cursor=0};n.buildingCache=c end
 -- Decode one nearby cell per view pass, not all buildings at once.
 if c.cursor<9 then
  local i=c.cursor==0 and 4 or (c.cursor<=4 and c.cursor-1 or c.cursor)
  c.cursor=c.cursor+1
  local data=buildingGrid[(ix+i%3-1)..":"..(iy+math.floor(i/3)-1)]
  if data then
   local bytes=atlasDecode(data);local out={}
   for p=1,#bytes-6,7 do
    local l,w,a=bytes:byte(p+4,p+6)
    out[#out+1]={atlasI16(bytes,p),atlasI16(bytes,p+2),l,w,a}
   end
   c.cells[#c.cells+1]=out
  end
 end
 local small,large={},{}
 for _,list in ipairs(c.cells) do for _,e in ipairs(list) do
  if math.abs(e[1]-car.x)<245 and math.abs(e[2]-car.y)<245 then
   local u,v=worldToMap(car,e[1],e[2])
   if u>.10 and u<.90 and v>.15 and v<.87 then
    local t=e[5]*math.pi/255
    local x2,y2=worldToMap(car,e[1]+math.cos(t)*10,e[2]+math.sin(t)*10)
    local ang=math.deg(atan2((y2-v)*.209,(x2-u)*.155))
    local set=e[3]*e[4]>460 and large or small
    set[#set+1]={u,v,ang,(u-NAV.anchorX)^2+(v-NAV.anchorY)^2}
   end
  end
 end end
 local function closer(a,b)return a[4]<b[4] end
 table.sort(small,closer);table.sort(large,closer)
 return small,large
end

local function roadKey(x,y,z)
 return math.floor(x/2+.5)..":"..math.floor(y/2+.5)..":"..math.floor(z/2+.5)
end
local function combineRoads(edges,c)
 local nodes,used,merged={},{},{}
 local function put(key,pos,k,other)
  if not nodes[key] then nodes[key]={p=pos,edges={}} end
  nodes[key].edges[#nodes[key].edges+1]={key=k,to=other}
 end
 for k,r in pairs(edges) do put(r.ak,r.a,k,r.bk);put(r.bk,r.b,k,r.ak) end
 local function trace(a,e)
  if used[e.key] then return end
  used[e.key]=true
  local origin,current=nodes[a],nodes[e.to]
  local prior=origin
  while #current.edges==2 do
   local n0,n1=current.edges[1],current.edges[2]
   local nextE=used[n0.key] and n1 or n0
   if used[nextE.key] then break end
   local nextNode=nodes[nextE.to]
   local ux,uy=current.p.x-prior.p.x,current.p.y-prior.p.y
   local vx,vy=nextNode.p.x-current.p.x,nextNode.p.y-current.p.y
   local mag=math.sqrt((ux*ux+uy*uy)*(vx*vx+vy*vy))
   if mag<.001 or (ux*vx+uy*vy)/mag<.981 then break end
   used[nextE.key]=true;prior,current=current,nextNode
  end
  if origin~=current then merged[#merged+1]={x=origin.p.x,y=origin.p.y,u=current.p.x,v=current.p.y} end
 end
 for a,n in pairs(nodes) do if #n.edges~=2 then for _,e in ipairs(n.edges) do trace(a,e) end end end
 for a,n in pairs(nodes) do for _,e in ipairs(n.edges) do trace(a,e) end end
 local function near(r) return ((r.x+r.u)*.5-c.x)^2+((r.y+r.v)*.5-c.y)^2 end
 table.sort(merged,function(u,v)return near(u)<near(v) end)
 return merged
end
local function roadUpdate(n,c,z)
 n.roadEdges=n.roadEdges or {}
 if not n.origin or (c.x-n.origin.x)^2+(c.y-n.origin.y)^2>85^2 then
  n.origin={x=c.x,y=c.y,heading=c.heading};n.sample=0;n.samples={}
  local centreX=c.x-math.sin(c.heading)*92
  local centreY=c.y+math.cos(c.heading)*92
  for a=-4,4 do for b=-4,4 do
   n.samples[#n.samples+1]={x=centreX+a*42,y=centreY+b*42,r=a*a+b*b}
  end end
  table.sort(n.samples,function(a,b)return a.r<b.r end)
  for k,e in pairs(n.roadEdges) do
   local x=(e.a.x+e.b.x)*.5;local y=(e.a.y+e.b.y)*.5
   if (x-c.x)^2+(y-c.y)^2>850^2 or n.age-e.age>22 then n.roadEdges[k]=nil end
  end
 end
 if n.sample>=#n.samples then return end
 if not n.roadBuf then n.roadBuf={buffer.create(32),buffer.create(32),buffer.create(16),buffer.create(16),buffer.create(16)} end
 local buffers=n.roadBuf
 for k=1,5 do
  if n.sample>=#n.samples then break end
  n.sample=n.sample+1;local q=n.samples[n.sample]
  local b0,b1,bL,bR,bW=buffers[1],buffers[2],buffers[3],buffers[4],buffers[5]
  buffer.writef32(b0,0,1e9);buffer.writef32(b1,0,1e9)
  if C("PATH::GET_CLOSEST_ROAD","v3,u64,u64,buf,buf,buf,buf,buf->b",q.x,q.y,z,0,0,b0,b1,bL,bR,bW)==true then
   local a={x=buffer.readf32(b0,0),y=buffer.readf32(b0,4),z=buffer.readf32(b0,8)}
   local b={x=buffer.readf32(b1,0),y=buffer.readf32(b1,4),z=buffer.readf32(b1,8)}
   local d2=(a.x-b.x)^2+(a.y-b.y)^2
   if good(a.x) and good(a.y) and good(a.z) and good(b.x) and good(b.y) and good(b.z)
       and d2>=9 and d2<=650^2 and math.abs((a.z+b.z)*.5-z)<45 then
    local ak,bk=roadKey(a.x,a.y,a.z),roadKey(b.x,b.y,b.z)
    if ak~=bk then
     if ak>bk then ak,bk,a,b=bk,ak,b,a end
     n.roadEdges[ak.."|"..bk]={ak=ak,bk=bk,a=a,b=b,age=n.age}
    end
   end
  end
 end
 if n.sample>=#n.samples or n.sample-(n.lastRoadJoin or -12)>=12 or not n.roads[1] then
  n.lastRoadJoin=n.sample;n.roads=combineRoads(n.roadEdges,c)
 end
end
local function roadStrokes(lines)
 local pool={short={},mid={},long={}}
 local overflow=false
 local limit={short=40,mid=32,long=20}
 local lens={short=.009,mid=.018,long=.036}
 for _,s in ipairs(lines) do
  local dx,dy=(s[3]-s[1])*.155,(s[2]-s[4])*.209
  local dist=math.sqrt(dx*dx+dy*dy)
  local ang=math.deg(atan2(-dy,dx))
  local advance=0
  while dist-advance>.003 do
   local rem=dist-advance
   local class=rem>.026 and "long" or (rem>.012 and "mid" or "short")
   if #pool[class]>=limit[class] then
    if class~="mid" and #pool.mid<limit.mid then class="mid"
    elseif class~="short" and #pool.short<limit.short then class="short"
    elseif #pool.long<limit.long then class="long"
    else overflow=true;break end
   end
   local size=lens[class]
   local centre=math.max(size/2,math.min(advance+size/2,dist-size/2))
   if size>dist then centre=dist*.5 end
   local t=centre/dist
   table.insert(pool[class],{s[1]+(s[3]-s[1])*t,s[2]+(s[4]-s[2])*t,ang})
   if advance+size>=dist-.001 then break end
   advance=advance+size-.00035
  end
 end
 return pool,overflow
end
local function strokes(segments,maxCount)
 local out={}
 for _,s in ipairs(segments) do
  local dx,dy=(s[3]-s[1])*.155,(s[2]-s[4])*.209
  local dist=math.sqrt(dx*dx+dy*dy)
  local count=math.max(1,math.ceil(dist/.0085))
  local ang=math.deg(atan2(-dy,dx))
  if dist>.0025 then
   for i=1,count do
    if #out>=maxCount then return out end
    local t=(i-.5)/count
    out[#out+1]={s[1]+(s[3]-s[1])*t,s[2]+(s[4]-s[2])*t,ang}
   end
  end
 end
 return out
end

-- Probe game road endpoints at different elevations. Unverified or missing
-- layer data leaves the conventional atlas unchanged.
local function closestRoad3D(n,x,y,z)
    if not n.levelBuf then n.levelBuf={buffer.create(32),buffer.create(32),buffer.create(16),buffer.create(16),buffer.create(16)} end
    local p=n.levelBuf
    for i=1,2 do for j=0,8,4 do buffer.writef32(p[i],j,1e9) end end
    if C("PATH::GET_CLOSEST_ROAD","v3,u64,u64,buf,buf,buf,buf,buf->b",x,y,z,0,0,p[1],p[2],p[3],p[4],p[5])~=true then return end
    local a,b=p[1],p[2]
    local ax,ay,az=buffer.readf32(a,0),buffer.readf32(a,4),buffer.readf32(a,8)
    local bx,by,bz=buffer.readf32(b,0),buffer.readf32(b,4),buffer.readf32(b,8)
    if not (good(ax) and good(ay) and good(az) and good(bx) and good(by) and good(bz)) then return end
    local l=(bx-ax)^2+(by-ay)^2
    if l<12 or l>660^2 or math.abs(bz-az)>100 then return end
    return {x=ax,y=ay,z=az,u=bx,v=by,w=bz}
end
local function onSegment(r,x,y)
    local dx,dy=r.u-r.x,r.v-r.y
    local t=math.max(0,math.min(1,((x-r.x)*dx+(y-r.y)*dy)/(dx*dx+dy*dy)))
    local a,b=r.x+dx*t,r.y+dy*t
    return a,b,r.z+(r.w-r.z)*t,(a-x)^2+(b-y)^2
end
local function selectLevels(candidates,x,y,z,heading)
    local current,score,cz
    local fx,fy=-math.sin(heading),math.cos(heading)
    for _,r in ipairs(candidates) do
        local _,_,h,dist=onSegment(r,x,y)
        local ux,uy=r.u-r.x,r.v-r.y
        local facing=math.abs((ux*fx+uy*fy)/math.sqrt(ux*ux+uy*uy))
        local dz=math.abs(h-z);local rank=dist+12*dz*dz+(1-facing)*36
        if dz<=3.1 and dist<=13^2 and (not score or rank<score) then current,score,cz=r,rank,h end
    end
    if not current then return end
    local other,best,delta
    for _,r in ipairs(candidates) do
        if r~=current then
            local px,py,h,dist=onSegment(r,x,y)
            local _,_,localZ,gap=onSegment(current,px,py)
            local dz=h-localZ
            if math.abs(dz)>=3.2 and math.abs(dz)<=27 and gap<=12^2 and dist<=28^2 then
                local rank=dist+gap*.75+math.abs(dz)*.20
                if not best or rank<best then other,best,delta=r,rank,dz end
            end
        end
    end
    if other then return current,other,delta end
end
local LEVEL_PROBES={{0,0},{7,-7},{7,7},{0,-13},{0,13},{-8,-6},{-8,6}}
local function updateLevels(n,c,z)
    if not (good(z) and n.age>1) then return end
    if not n.levelWork and n.age>=(n.nextLevel or 0) then
        n.levelWork={x=c.x,y=c.y,z=z-.45,heading=c.heading,idx=1,list={}}
    end
    local w=n.levelWork
    if not w then return end
    local probe=LEVEL_PROBES[w.idx]
    local dx,dy=-math.sin(w.heading)*probe[1],math.cos(w.heading)*probe[1]
    local r=closestRoad3D(n,w.x+dx,w.y+dy,w.z+probe[2])
    if r then w.list[#w.list+1]=r end
    w.idx=w.idx+1
    if w.idx>#LEVEL_PROBES then
        local current,other,delta=selectLevels(w.list,w.x,w.y,w.z,w.heading)
        if current then
            n.roadLevel={current=current,other=other,delta=delta,expiry=n.age+.55,x=w.x,y=w.y}
            if not n.levelActive then note(delta<0 and "Overpass detected; road below retained" or "Underpass detected; overhead road retained") end
            n.levelActive=true
        end
        n.levelWork=nil;n.nextLevel=n.age+.18
    end
    if n.roadLevel and (n.age>n.roadLevel.expiry or (c.x-n.roadLevel.x)^2+(c.y-n.roadLevel.y)^2>42^2) then
        n.roadLevel=nil;n.levelActive=false
    end
end
local function levelMarks(r,c,dz)
    local u,v=worldToMap(c,r.x,r.y);local x,y=worldToMap(c,r.u,r.v)
    if not (u and x) then return {} end
    local drop=math.min(.032,math.max(-.032,-dz*.0024))
    local a,b,j,k=clip(u,v+drop,x,y+drop)
    if not a then return {} end
    local dx,dy=(j-a)*.155,(b-k)*.209
    local dist=math.sqrt(dx*dx+dy*dy)
    local result={}
    if dist<.008 then return result end
    local count=math.min(8,math.max(1,math.ceil(dist/.020)))
    local ang=math.deg(atan2(-dy,dx))
    for i=1,count do
        local t=(i-.5)/count
        result[i]={a+(j-a)*t,b+(k-b)*t,ang}
    end
    return result
end

local function navId(i,theme)
 local modelSet=theme=="light" and NAV_LIGHT_MODELS or NAV_MODELS
 if i==160 then return NAV_MODELS.logo end
 if i==1 then return modelSet.plate end
 if i==2 then return modelSet.pin end
 if i<=42 then return modelSet.road end
 if i<=74 then return modelSet.road_mid end
 if i<=94 then return modelSet.road_long end
 if i<=124 then return modelSet.route end
 if i>=144 then return i<=151 and modelSet.levelUpper or modelSet.levelLower end
 if i>127 then return i<=135 and modelSet.house or modelSet.block end
 return modelSet[({"left","right","straight"})[i-124]]
end

local function navPlacePart(n,q,k,b,base,mark,depth)
    local x,y,z=(mark[1]-.5)*.155,depth,(.5-mark[2])*.209
    local localP=framePoint(NAV_O,NAV_FRAME,x,y,z)
    local localR=mark[3]~=0 and mul(NAV_FRAME,R(0,mark[3],0)) or NAV_FRAME
    -- Paint replaces the visible shell. The hidden donor and its native transform are stable across paint.
    local fit=q.fit
    local parent=(fit and q.car) or q.body
    if fit then localP={localP[1]+fit[1],localP[2]+fit[2],localP[3]+fit[3]} end
    if k.parent and (k.parent~=parent or (n.verifyLinks and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",k.h,k.parent)~=true)) then
        local prior=k.parent
        if exists(prior) and C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",k.h,prior)==true then
            local ok=pcall(vise.native.call,"ENTITY::DETACH_ENTITY","h,b,b->",k.h,false,false)
            if not ok or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",k.h,prior)==true then return end
        end
        k.parent=nil;k.pose=nil;freeze(k.h,true)
    end
    if parent and not k.parent and (not k.retry or n.age>=k.retry) or parent and k.parent then
        local last=k.pose
        if k.parent==parent and last and math.abs(x-last[1])+math.abs(y-last[2])+math.abs(z-last[3])<.00020
            and math.abs(mark[3]-last[4])<.16 then return true end
        if not k.parent then freeze(k.h,false) end
        local rx,ry,rz=toNative(q.calibration,localR)
        local ok=pcall(vise.native.call,"ENTITY::ATTACH_ENTITY_TO_ENTITY","h,h,i32,v3,v3,b,b,b,b,i32->",
            k.h,parent,-1,localP[1],localP[2],localP[3],rx,ry,rz,false,false,false,false,2)
        if ok and (k.parent==parent or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",k.h,parent)==true) then
            k.parent=parent;k.pose={x,y,z,mark[3]};return true
        end
        if k.parent then
            local was=k.parent
            local ok2=pcall(vise.native.call,"ENTITY::DETACH_ENTITY","h,b,b->",k.h,false,false)
            if not ok2 or C("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY","h,h->b",k.h,was)==true then return end
            k.parent=nil;k.pose=nil
        end
        k.retry=n.age+.3;freeze(k.h,true)
    end
    local u=framePoint(base,b,x,y,z)
    local bb=mark[3]~=0 and mul(b,R(0,mark[3],0)) or b
    local bx,by,bz=toNative(q.calibration,bb)
    move(k.h,u[1],u[2],u[3]);rot(k.h,bx,by,bz)
    if q.assembling and (not k.verifyPose or n.age>=k.verifyPose) then
        local gx,gy,gz=pos(k.h,0,0,0)
        k.verifyPose=n.age+.10
        if good(gx) and good(gy) and good(gz) and (gx-u[1])^2+(gy-u[2])^2+(gz-u[3])^2<.000009 then
            k.fallbackMounted=true;return true
        end
        k.fallbackMounted=false
    end
    return k.fallbackMounted==true and q.assembling
end

local function menuResolveLoads(n,m)
 for id,p in pairs(m.pending) do
  local h=navFind(p,m.seen)
  if h then
   m.seen[h]=true;visible(h,false);C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
   freeze(h,true);move(h,p.x,p.y,p.z-28)
   m.parts[id]={h=h,id=id,show=false};m.pending[id]=nil
  elseif n.age-p.at>4 then
   p.ttl=12;p.seen=m.seen;navOrphans[#navOrphans+1]=p;m.pending[id]=nil
   m.retry=n.age+.6
  end
 end
end
local function menuNeed(n,m,q,id,o)
 local k=m.parts[id]
 if k then
  if model(k.h,id) then return end
  m.seen[k.h]=nil;m.parts[id]=nil
 end
 if m.pending[id] or n.age<(m.retry or 0) then return end
 if not m.requested[id] or n.age-m.requested[id]>.75 then
  C("STREAMING::REQUEST_MODEL","u64->",id);m.requested[id]=n.age
 end
 if C("STREAMING::HAS_MODEL_LOADED","u64->b",id)~=true then return end
 m.serial=m.serial+1
 local rank=m.serial%16
 local x,y,z=o[1]+(rank%4-1)*1.8,o[2]+(math.floor(rank/4)-1)*1.8,o[3]-24
 for _,p in pairs(m.pending) do if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1 then return end end
 for _,p in ipairs(navOrphans) do if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1 then return end end
 if C("VISE::_CREATE_OBJECT","u64,v3,b->i32",id,x,y,z,false)==1 then
  m.pending[id]={id=id,x=x,y=y,z=z,at=n.age}
 end
end
local function menuPlace(n,q,m,b,base,page,theme,row)
 local face=m.parts[NAV_MENU_MODELS[theme][page]]
 local cursor=page~="radio" and m.parts[NAV_MENU_MODELS.cursor] or nil
 if not (face and (q.fit or q.body) and model(face.h,face.id)) then return false end
 if page~="radio" and not (cursor and model(cursor.h,cursor.id)) then return false end
 if not navPlacePart(n,q,face,b,base,{.5,.5,0},page=="stations" and -.0009 or 0) then return false end
 if cursor then
  local mark
  if page=="stations" then mark={.065,NAV_STATION_Y[(row-1)%#NAV_STATION_Y+1],0}
  else mark={NAV_MENU_POINTER[1],NAV_MENU_ROWS[page][row]/1536,0} end
  if not navPlacePart(n,q,cursor,b,base,mark,page=="stations" and -.0018 or -.0015) then return false end
 end
 for _,k in pairs(m.parts) do if k~=face and k~=cursor and (page~="radio" or (k.id~=m.radioId and k.id~=m.waveId)) and (page~="stations" or not (m.stationShowing and m.stationShowing[k.id])) then menuShow(k,false) end end
 menuShow(face,true);menuShow(cursor,true)
 m.shown={page=page,theme=theme,row=row}
 return true
end

-- Native attached flipbook. Nothing is drawn as a projected HUD.
local function menuWave(n,q,m,b,base,o,visibleCard)
 local band=visibleCard and NAV_WAVE_BAND[m.radioHash] or nil
 if band~=m.waveBand then menuWaveDrop(m);m.waveBand=band;m.waveBoot=n.age end
 if not band then return end
 local frames=NAV_WAVE_FRAMES[band]
 for _,id in ipairs(frames) do
  if not m.parts[id] and not m.pending[id] then menuNeed(n,m,q,id,o);break end
 end
 local t=n.age-(m.waveBoot or n.age)
 local id=frames[math.floor(t*10)%#frames+1]
 local k=m.parts[id]
 if not k then
  if m.waveId then return end
  for _,candidate in ipairs(frames) do
   if m.parts[candidate] then id=candidate;k=m.parts[id];break end
  end
 end
 if not k then return end
 local ok=model(k.h,id) and navPlacePart(n,q,k,b,base,{.50,.780,0},-.0018)==true
 if ok then
  if m.waveId and m.waveId~=id then menuShow(m.parts[m.waveId],false) end
  m.waveId=id;menuShow(k,true)
 else
  if m.waveId==id then m.waveId=nil end
  menuShow(k,false)
 end
end
local function menuRadioLayer(n,q,m,b,base,o)
 if m.page~="radio" or not m.shown or m.shown.page~="radio" then return end
 if n.age>=(m.radioPoll or 0) then
  m.radioPoll=n.age+.30
  local radioOn=C("AUDIO::_GET_ENTITY_RADIO_IS_ON","h,b->b",q.car,false)
  local station
  if radioOn~=false then
   for _,name in ipairs({"AUDIO::_GET_ENTITY_TUNED_RADIO_STATION","AUDIO::_GET_ENTITY_RADIO_STATION"}) do
    local v=C(name,"h->u32",q.car)
    if type(v)=="number" and v%1==0 and v>=-2147483648 and v<=4294967295 then
     v=v%4294967296
     if v~=0 and v~=0x077E9145 and v~=0xffffffff then station=v;break end
    end
   end
  end
  if station~=m.radioHash then menuRadioDrop(m);m.radioHash=station end
  if station~=m.radioBlockedHash or n.age>=(m.radioBlockedUntil or 0) then
   m.radioBlockedHash=nil;m.radioBlockedUntil=nil
  end
  local wanted=station and not m.radioBlockedHash and NAV_RADIO_STATION_MODELS[station] or nil
  if wanted~=m.radioId then menuRadioDrop(m);m.radioId=wanted end
 end
 local id=m.radioId
 if not id then return end
 menuNeed(n,m,q,id,o)
 local card=m.parts[id]
 if not card then return end
 local ok=model(card.h,id) and navPlacePart(n,q,card,b,base,{.50,.493,0},-.0010)==true
 menuShow(card,ok)
 menuWave(n,q,m,b,base,o,ok)
end

local function menuStationRender(n,q,m,b,base,o)
 local rows=NAV_STATION_Y
 local active={}
 local first=math.floor((m.row-1)/#rows)*#rows
 local wanted={}
 for i,y in ipairs(rows) do
  local station=m.stations and m.stations[first+i]
  local id=station and (NAV_STATION_ROWS[station] or NAV_STATION_UNKNOWN)
  if id and not active[id] then active[id]=true;wanted[#wanted+1]={id,y} end
 end
 for id in pairs(m.stationShowing or {}) do if not active[id] then menuDropId(m,id) end end
 m.stationShowing=active
 for _,entry in ipairs(wanted) do
  local id,y=entry[1],entry[2]
  local k=m.parts[id]
  if k then
   menuShow(k,model(k.h,id) and navPlacePart(n,q,k,b,base,{NAV_STATION_X,y,0},-.0015)==true)
  else menuNeed(n,m,q,id,o) end
 end
end

local function menuRender(n,q,on,boot,b,base,o)
 local m=menuState(n)
 if m.page~="radio" or not on or boot or not q.ready then menuRadioInactive(m) end
 if m.stationShowing and (m.page~="stations" or not on or boot or not q.ready) then
  for id in pairs(m.stationShowing) do menuDropId(m,id) end
  m.stationShowing=nil
 end
 menuResolveLoads(n,m)
 if not on or boot or not q.ready then menuHide(m);return false end
 if m.page=="map" then
  if n.themeLoading and m.holdMap and m.shown then
   local p=m.shown
   if menuPlace(n,q,m,b,base,p.page,p.theme,p.row) then return true end
  end
  menuHide(m)
  return false
 end
 local id=NAV_MENU_MODELS[n.theme][m.page]
 menuNeed(n,m,q,id,o)
 if m.page~="radio" then menuNeed(n,m,q,NAV_MENU_MODELS.cursor,o) end
 if menuPlace(n,q,m,b,base,m.page,n.theme,m.row) then
  if m.page=="radio" then menuRadioLayer(n,q,m,b,base,o)
  elseif m.page=="stations" then menuStationRender(n,q,m,b,base,o) end
  return true
 end
 if m.shown then
  local p=m.shown
  -- Keep the complete prior page until its replacement and cursor both attach.
  if menuPlace(n,q,m,b,base,p.page,p.theme,p.row) then
   if m.page=="radio" and p.page=="radio" then menuRadioLayer(n,q,m,b,base,o) end
   return true
  end
 end
 menuHide(m)
 return false
end

local function warpBasis(from,c)
    if not from or (c.x==from.x and c.y==from.y and c.heading==from.heading) then return nil end
    local ca,sa=math.cos(from.heading),math.sin(from.heading)
    local cb,sb=c.cos or math.cos(c.heading),c.sin or math.sin(c.heading)
    local dx,dy=(from.x-c.x)/from.span,(from.y-c.y)/from.span
    return {ca*cb+sa*sb,sa*cb-ca*sb,dx*cb+dy*sb,-dx*sb+dy*cb}
end
local function navWarp(mark,warp)
    if not warp then return mark end
    local rc,rs,tx,ty=warp[1],warp[2],warp[3],warp[4]
    local function convert(uu,vv)
        local x,y=unproject(uu,vv)
        return project(x*rc-y*rs+tx,x*rs+y*rc+ty)
    end
    local u,v=convert(mark[1],mark[2])
    if u<NAV.uMin or u>NAV.uMax or v<NAV.vMin or v>NAV.vMax then return nil end
    local t=math.rad(mark[3])
    local uu,vv=convert(mark[1]+math.cos(t)*.003,mark[2]+math.sin(t)*.003*.155/.209)
    return {u,v,math.deg(atan2((vv-v)*.209,(uu-u)*.155))}
end
local function navStep(q,dt,a,o)
 if not q.driving then return end
 local n=q.nav
 if not n then
  if #navOrphans>0 then return end
  n={parts={},pending={},seen={},requested={},serial=0,age=0,nextRoute=0,nextView=0,route={},nodes={},roads={},theme=consoleTheme}
  q.nav=n
 end
 n.age=n.age+dt
 local parent=(q.fit and q.car) or q.body
 if n.mountBody~=parent then
  n.mountBody=parent
  for i,k in pairs(n.parts) do
   if not exists(k.h) then n.seen[k.h]=nil;n.parts[i]=nil end
  end
 end
 -- The console is powered by the donor's ignition, not the driver's seat.
 -- Hide every lit layer when off, revealing the fitted solid black screen.
 local running=C("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING","h->b",q.car)
 if type(running)=="boolean" then n.engineOn=running;n.lastIgnition=n.age end
 local on=not q.assembling and n.engineOn==true and n.age-(n.lastIgnition or 0)<=.20
 -- Ignition only controls visibility. Stream and mount map pieces while the screen is black.
 if on and not n.wasOn then
  n.nextLayerPose=0;n.nextRoofPose=0;n.splashUntil=n.parts[160] and n.age+.65 or 0
 end
 local boot=on and n.age<(n.splashUntil or 0) and n.parts[160]~=nil
 n.wasOn=on
 menuInput(n,q,on,boot)
 menuRetire(n)
 local c={x=o[1],y=o[2],heading=atan2(-a[2],a[5])}
 local _,_,z=pos(q.car,0,0,0)
 updateLevels(n,c,good(z) and z or o[3])
 local level=n.roadLevel
 local mainLevel,otherLevel
 if level then
  mainLevel=levelMarks(level.current,c,0)
  otherLevel=levelMarks(level.other,c,level.delta)
 end
 c.cos,c.sin=math.cos(c.heading),math.sin(c.heading)
 if n.age>=n.nextRoute then
  n.nextRoute=n.age+.20
  local waypoint,native,distance=readGPS(c,n)
  if not sameWaypoint(waypoint,n.waypoint) then
   n.routeWork=nil;n.atlasRoute=nil;n.routeRetry=nil
   n.routeStrokes={};n.turn=nil;n.routePoseDue=0
  end
  n.waypoint=waypoint;n.nativeRoute=native;n.distance=distance
  if not waypoint then
   n.route={};n.routeStrokes={};n.turn=nil;n.stockCache=nil
   if n.status~="Set a waypoint" then n.status="Set a waypoint";note(n.status) end
  end
 end
 local traced,atlasReady=worldAtlas(n,c)
 if atlasReady and #traced==0 then roadUpdate(n,c,o[3]) end
 if n.waypoint then
  local native=n.nativeRoute
  if native and #native>=2 then
   n.route=native;n.routeSource="Routing"
  else
   local approx,complete=useAtlasRoute(n,c,#traced>0 and traced or n.roads,atlasReady)
   n.route=approx;n.routeSource=complete and "Road atlas route (approximate)" or "Road atlas guidance (local)"
  end
  if n.age>=(n.routePoseDue or 0) then
   n.routePoseDue=n.age+.075
   local v=mapSegments({car=c,waypoint=n.waypoint,route=n.route,roads={},routeMetres=n.distance,routeSource=n.routeSource})
   n.routeStrokes=strokes(v.route,30);n.turn=v.hint
   n.routeDrawFrame={x=c.x,y=c.y,heading=c.heading,span=NAV.span}
   if v.status~=n.status then n.status=v.status;note(v.status.."; route segments="..#v.route) end
  end
 end
 if not n.viewWork and n.age>=n.nextView then
  local feed=#traced>0 and traced or n.roads
  n.viewWork={car=c,list=feed,ptr=1,roads={},zoom=NAV.span}
 end
 if n.viewWork then
  local w=n.viewWork
  NAV.span=w.zoom
  local finish=math.min(#w.list,w.ptr+47)
  for i=w.ptr,finish do
   local r=w.list[i]
   local localCar=w.car
   if not (math.max(r.x,r.u)<localCar.x-275 or math.min(r.x,r.u)>localCar.x+275 or
           math.max(r.y,r.v)<localCar.y-275 or math.min(r.y,r.v)>localCar.y+275) then
    local x,y=worldToMap(localCar,r.x,r.y);local u,v=worldToMap(localCar,r.u,r.v)
    if x and u then
    local aa,bb,cc,dd=clip(x,y,u,v)
    if aa then w.roads[#w.roads+1]={aa,bb,cc,dd,r.paired} end
    end
   end
  end
  w.ptr=finish+1
  if w.ptr>#w.list then
   -- Start with streets nearest the driver when the fixed stroke pool fills up.
   -- Buckets avoid sorting the whole road atlas or adding more native props.
   local divided,near,mid,far={},{},{},{}
   for _,r in ipairs(w.roads) do
    local u,v=(r[1]+r[3])*.5-NAV.anchorX,(r[2]+r[4])*.5-NAV.anchorY
    local d=u*u+v*v
    local bucket=r[5] and d<.29 and divided or d<.10 and near or d<.26 and mid or far
    bucket[#bucket+1]=r
   end
   for _,bucket in ipairs({near,mid,far}) do for _,r in ipairs(bucket) do divided[#divided+1]=r end end
   local roadTiles=roadStrokes(divided)
   do
    n.roadStrokes=roadTiles;n.drawFrame={x=w.car.x,y=w.car.y,heading=w.car.heading,span=w.zoom}
    if n.age>=(n.nextBuildings or 0) then
     n.nextBuildings=n.age+.14
     n.buildingSmall,n.buildingLarge=buildingView(n,w.car)
     n.buildingFrame=n.drawFrame
     if not n.buildingLogged and (#n.buildingSmall+#n.buildingLarge)>0 then
      n.buildingLogged=true;note("Mapped building layer active; up to 16 local roofs")
     end
    end
    if n.age>2 and not n.atlasLogged and atlasReady and #traced>0 then
     n.atlasLogged=true;note("Atlas active: local source edges="..#traced..", clipped screen edges="..#w.roads)
    end
   end
   n.viewWork=nil;n.nextView=n.age+.028
  end
 end
 local burst=0
 for i,p in pairs(n.pending) do
  local h=navFind(p,n.seen)
  if h then
   n.seen[h]=true;visible(h,false);C("ENTITY::SET_ENTITY_COLLISION","h,b,b->",h,false,false)
   freeze(h,true);move(h,p.x,p.y,p.z-28)
   n.parts[i]={h=h,id=p.id};n.pending[i]=nil
  elseif n.age-p.at>6 then
   p.ttl=12;p.seen=n.seen;navOrphans[#navOrphans+1]=p;n.pending[i]=nil
  else burst=burst+1 end
 end
 local due=n.age>=(n.nextCreate or 0)
 local missing,create=0,0
 local wave=q.assembling and 3 or (n.themeLoading and 2 or 1)
 for slot=1,160 do
  local rank=slot-1
  local i
  if rank==0 then i=160
  elseif rank<=35 then i=rank<=2 and rank or rank+92
  elseif rank<=51 then i=rank+108
  elseif rank<=143 then i=rank-49
  else i=rank-16 end
  local rr=n.roadStrokes
  local needed=i==160 or i<=2 or (i<=42 and rr and rr.short[i-2])
   or (i>42 and i<=74 and rr and rr.mid[i-42])
   or (i>74 and i<=94 and rr and rr.long[i-74])
   or (i>94 and i<=124 and n.routeStrokes and n.routeStrokes[i-94])
   or (i>124 and i<=127 and n.turn and ({"left","right","straight"})[i-124]==n.turn)
   or (i>=128 and i<=135 and n.buildingSmall and n.buildingSmall[i-127])
   or (i>=136 and i<=143 and n.buildingLarge and n.buildingLarge[i-135])
   or (i>=144 and i<=151 and mainLevel and mainLevel[i-143])
   or (i>=152 and i<=159 and otherLevel and otherLevel[i-151])
  if needed and (not n.parts[i] or not n.parts[i].placed) then missing=missing+1 end
  if due and create<wave and burst<6 and needed and not n.parts[i] and not n.pending[i] then
   local id=navId(i,n.theme)
   if not n.requested[id] or n.age-n.requested[id]>.75 then C("STREAMING::REQUEST_MODEL","u64->",id);n.requested[id]=n.age end
   if C("STREAMING::HAS_MODEL_LOADED","u64->b",id)==true then
    n.serial=n.serial+1;local slot=n.serial%72
    local x,y,z=o[1]+(slot%9-4)*1.4,o[2]+(math.floor(slot/9)-3)*1.4,o[3]-11
    local clear=true
    for _,p in pairs(n.pending) do if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1 then clear=false;break end end
    if clear then for _,p in ipairs(navOrphans) do if (x-p.x)^2+(y-p.y)^2+(z-p.z)^2<1 then clear=false;break end end end
    if clear and C("VISE::_CREATE_OBJECT","u64,v3,b->i32",id,x,y,z,false)==1 then
      n.pending[i]={id=id,x=x,y=y,z=z,at=n.age};burst=burst+1
      n.nextCreate=n.age+(q.assembling and .013 or .023);create=create+1
     end
   end
  end
 end
 local mapPoseDue=n.age>=(n.nextLayerPose or 0)
 if mapPoseDue then n.nextLayerPose=n.age+.016 end
 n.verifyLinks=n.age>=(n.linkAudit or 0)
 if n.verifyLinks then n.linkAudit=n.age+.32 end
 local warp=warpBasis(n.drawFrame,c)
 local routeWarp=warpBasis(n.routeDrawFrame,c)
 local buildingWarp=warpBasis(n.buildingFrame,c)
 local buildingDue=n.age>=(n.nextRoofPose or 0)
 if buildingDue then n.nextRoofPose=n.age+.040 end
 local b=mul(a,NAV_FRAME)
 local base=framePoint(o,a,NAV_O[1],NAV_O[2],NAV_O[3])
 local menuVisible=menuRender(n,q,on,boot,b,base,o)
 for i,k in pairs(n.parts) do
  local mark
  if i==1 or i==160 then mark={.5,.5,0}
  elseif i==2 then mark={NAV.anchorX,NAV.anchorY,0}
  elseif i<=42 then mark=n.roadStrokes and n.roadStrokes.short[i-2]
  elseif i<=74 then mark=n.roadStrokes and n.roadStrokes.mid[i-42]
  elseif i<=94 then mark=n.roadStrokes and n.roadStrokes.long[i-74]
  elseif i<=124 then mark=n.routeStrokes and n.routeStrokes[i-94]
  elseif i<=127 and n.turn and ({"left","right","straight"})[i-124]==n.turn then mark={.274,.215,0}
  elseif i>=128 and i<=135 then mark=n.buildingSmall and n.buildingSmall[i-127]
  elseif i>=136 and i<=143 then mark=n.buildingLarge and n.buildingLarge[i-135]
  elseif i>=144 and i<=151 then mark=mainLevel and mainLevel[i-143]
  elseif i>=152 then mark=otherLevel and otherLevel[i-151] end
  if mark and i>=128 and i<=143 then mark=navWarp(mark,buildingWarp) end
  if mark and i>=3 and i<=94 then mark=navWarp(mark,warp) end
  if mark and i>=95 and i<=124 then mark=navWarp(mark,routeWarp) end
  local positioned=mark~=nil and n.parts[1]~=nil
  local show=on and positioned and not menuVisible and ((boot and i==160) or (not boot and i~=160))
  if positioned and ((on and (i<=2 or (i<128 and mapPoseDue) or (i>=128 and i<=143 and buildingDue) or (i>=144 and mapPoseDue))) or not k.placed or not k.parent or k.parent~=q.body) then
   local depth=((i==1 or i==160) and 0) or (i==2 and -.0022) or (i<=94 and -.0008) or (i<=124 and -.0015) or (i>=144 and (i<=151 and -.00176 or -.00103)) or (i>=128 and -.00043) or -.0038
   k.placed=navPlacePart(n,q,k,b,base,mark,depth)==true
  end
  if not on and i==1 and k.placed and not n.loggedWarm then
   n.loggedWarm=true;note("Center nav: prewarming after spawn with screen off")
  end
  if show~=k.show then visible(k.h,show);k.show=show end
  if i==1 and show and not n.loggedPlate then n.loggedPlate=true;note("Center nav: physical display placed") end
 end
 if n.themeLoading then
  local plate,pin=n.parts[1],n.parts[2]
  local wait=n.age-n.themeLoading
  if plate and plate.placed and pin and pin.placed and (missing<=8 or wait>=2.8) then
   n.themeLoading=nil
  elseif wait>=8 and n.theme=="light" and (not plate or not plate.placed or not pin or not pin.placed) then
   note("Light map could not mount; restoring Dark mode")
   menuChooseTheme(n,"dark")
  elseif wait>=10 then
   n.themeLoading=nil
  end
 end
 local built=n.buildingCache and n.buildingCache.cursor>=9
 if q.assembling and q.body and atlasReady and n.drawFrame and built and missing==0 then
  if not n.readySince then n.readySince=n.age end
  if not n.readySent and n.age-n.readySince>=.10 and vise.events and q.token then
   n.readySent=true;pcall(vise.events.emit,"sav.deluxo.console.ready.v1",{car=q.token})
   note("Initial map ready: all local layers mounted before ignition")
  end
 else n.readySince=nil end
 if q.assembling and not n.readySent and n.age>=3 and not n.loggedSlow then
  n.loggedSlow=true;note("Initial map still warming: "..missing.." pending placements; atlas="..tostring(atlasReady).."; buildings="..tostring(built))
 end
end



local packet,seq,seenSeq,silence=nil,0,-1,0
local owner
local function decodeHandle(s)
 if type(s)~="string" or #s~=32 or s:find("[^0-9a-f]") then return nil end
 return (s:gsub("..",function(b)return string.char(tonumber(b,16)) end))
end
vise.events.on("sav.deluxo.console.stations.v1",function(p)
 if type(p)~="table" or type(p.car)~="string" or #p.car~=32 or type(p.stations)~="table" then return end
 local values={}
 for i=1,math.min(#p.stations,255) do
  local v=p.stations[i]
  if type(v)~="number" or v%1~=0 or v<1 or v>4294967295 then return end
  values[i]=v
 end
 if #values>0 then stationListPacket={token=p.car,stations=values,current=p.current} end
end)
vise.events.on("sav.deluxo.console.pose.v1",function(p)
    packet=p;seq=seq+1
end)
vise.on_tick(function(dt)
 if type(dt)~="number" or dt<=0 or dt>.5 then dt=.016 end
 navSweep(dt)
 local menuKeys=menuKeyEdges()
 if seenSeq~=seq then seenSeq=seq;silence=0 else silence=silence+dt end
 local p=packet
 if not p or p.clear or silence>.75 then
  if owner then navRelease(owner);owner=nil end
  return
 end
 local car=decodeHandle(p.car)
 local body=decodeHandle(p.body)
 if not car or not exists(car) then
  if owner then navRelease(owner);owner=nil end
  return
 end
 if not owner or owner.car~=car then
  if owner then navRelease(owner) end
  owner={car=car,driving=true,calibration=p.cfg}
 end
 owner.body=body and exists(body) and body or nil
 -- Retain the last valid local fit across transition packets from the same car.
 local fit=p.fit
 if type(fit)=="table" and good(fit[1]) and good(fit[2]) and good(fit[3])
   and math.abs(fit[1])<=1 and math.abs(fit[2])<=1 and math.abs(fit[3])<=1 then
  if not owner.fit or owner.fit[1]~=fit[1] or owner.fit[2]~=fit[2] or owner.fit[3]~=fit[3] then
   owner.fit={fit[1],fit[2],fit[3]}
   if owner.nav then
    for _,k in pairs(owner.nav.parts) do k.pose=nil end
    for _,k in pairs(owner.nav.menu and owner.nav.menu.parts or {}) do k.pose=nil end
   end
  end
 end
 owner.assembling=p.warming==true;owner.token=p.car
 owner.ready=p.ready==true; owner.menuKeys=menuKeys
 owner.paintIndex=type(p.paintIndex)=="number" and p.paintIndex%1==0 and p.paintIndex>=1 and p.paintIndex<=#NAV_MENU_ROWS.paints and p.paintIndex or 1
 owner.flightAvailable=p.flightAvailable==true;owner.flightActive=p.flightActive==true
 navStep(owner,dt,p.a,p.o)
end)
vise.on_unload(function()if owner then navRelease(owner) end end)
