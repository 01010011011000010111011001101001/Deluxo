#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <Windows.h>
#include "vise.h"
#include <algorithm>
#include <charconv>
#include <cstddef>
#include <cstdio>
#include <cstring>
#include <initializer_list>
#include <string_view>

// Radio resolver and exact-build fingerprints adapted from qub3d2/gta6-radio-wheel (MIT).
// No hooks, page protection changes, custom threads, or executable-memory writes.
namespace {
const vise_host_api_v1* host{};
vise_handle_t tickHandle{}, requestHandle{}, probeHandle{};
uintptr_t base{}, verifiedBase{};
enum class Scope {Car, Foot};
struct Request { Scope scope{}; uint32_t station{}, serial{}; };
constexpr uint32_t Off=0x077e9145;
constexpr char Req[]="sav.deluxo.radio.native.request.v1", Result[]="sav.deluxo.radio.native.result.v1",
               Probe[]="sav.deluxo.radio.native.probe.v1", Ready[]="sav.deluxo.radio.native.ready.v1";
vise_str_view_t sv(std::string_view s){ return {s.data(),s.size()}; }
bool num(std::string_view s,uint32_t& n){
    if(s.empty() || s.size()>10 || (s.size()>1 && s[0]=='0')) return false;
    const auto r=std::from_chars(s.data(),s.data()+s.size(),n);
    return r.ec==std::errc{} && r.ptr==s.data()+s.size();
}
bool parse(std::string_view s, Request& out){
    if(s.size()<9 || s.size()>28 || s.front()!='"' || s.back()!='"') return false;
    s.remove_prefix(1);s.remove_suffix(1);
    auto a=s.find(':'); if(a==s.npos) return false;
    auto k=s.substr(0,a); if(k!="car" && k!="foot") return false;
    s.remove_prefix(a+1); a=s.find(':'); if(a==s.npos) return false;
    Request r{}; r.scope=k=="car"?Scope::Car:Scope::Foot;
    if(!num(s.substr(0,a),r.station) || r.station==Off ||
       !num(s.substr(a+1),r.serial) || !r.serial || r.serial>1000000000) return false;
    out=r;return true;
}
struct Site {uint32_t rva; std::initializer_list<unsigned char> code;};
const Site kSites[] = {
    // the player's own radio on?: rax = [audio global]; ecx = [rax+0xFA0]; rdx = [rax+0xFA8]; call lookup;
    // al = [result+0x3D7]
    {0x4C083B0, {0x48, 0x83, 0xEC, 0x28, 0x48, 0x8B, 0x05, 0x3D, 0x4A, 0xF5, 0x05, 0x8B, 0x88, 0xA0, 0x0F, 0x00,
                 0x00, 0x48, 0x8B, 0x90, 0xA8, 0x0F, 0x00, 0x00, 0xE8, 0xE3, 0xC1, 0x3C, 0x00, 0x48, 0x85, 0xC0,
                 0x74, 0x08, 0x8A, 0x80, 0xD7, 0x03, 0x00, 0x00}},
    // the emitter the player hears, the one GET_PLAYER_RADIO_STATION_INDEX reads (+0x1C0): the player's own
    // when its radio is on (+0x3D7), otherwise the one on the entity at audio global +0xF90 (the vehicle)
    {0x4FD4560, {0x56, 0x48, 0x83, 0xEC, 0x20, 0x48, 0x89, 0xCE, 0x8B, 0x89, 0xA0, 0x0F, 0x00, 0x00, 0x48, 0x8B,
                 0x96, 0xA8, 0x0F, 0x00, 0x00, 0xE8, 0x36, 0x00, 0x00, 0x00, 0x48, 0x85, 0xC0, 0x74, 0x09, 0x80,
                 0xB8, 0xD7, 0x03, 0x00, 0x00, 0x00, 0x75, 0x11, 0x48, 0x8B, 0x8E, 0x90, 0x0F, 0x00, 0x00}},
    // the lookup of the player's own emitter
    {0x4FD45B0, {0x4C, 0x8B, 0x05, 0x81, 0x28, 0xB8, 0x05, 0xE9, 0x64, 0x00, 0x00, 0x00}},
    // station by index: count at +0x840, pointers at +0x40
    {0x5335960, {0x39, 0x91, 0x40, 0x08, 0x00, 0x00, 0x76, 0x08, 0x89, 0xD0, 0x48, 0x8B, 0x44, 0xC1, 0x40, 0xC3}},
    // emitter update: current +0x1C0 against requested +0x1D0
    {0x2432456, {0x48, 0x8B, 0x86, 0xC0, 0x01, 0x00, 0x00, 0x48, 0x8B, 0xBE, 0xD0, 0x01, 0x00, 0x00}},
    // the station request resolver: list count +0x294, list +0x298
    {0x5259E40, {0x56, 0x57, 0x48, 0x83, 0xEC, 0x28, 0x83, 0xB9, 0x94, 0x02, 0x00, 0x00, 0x00, 0x48, 0x89, 0xD0,
                 0x74, 0x70, 0x48, 0x8B, 0x91, 0x98, 0x02, 0x00, 0x00}},
    // the on/off request resolver: list count +0x2B4, list +0x2B8 (0x14-byte records, value first)
    {0x5259D40, {0x56, 0x57, 0x48, 0x83, 0xEC, 0x28, 0x83, 0xB9, 0xB4, 0x02, 0x00, 0x00, 0x00, 0x48, 0x89, 0xD0,
                 0x74, 0x59, 0x48, 0x8B, 0x91, 0xB8, 0x02, 0x00, 0x00}},
    // emitter update: +0x200 == 1 turns the radio on, == 2 off (into +0x3D7)
    {0x24323AF, {0x8B, 0x86, 0x00, 0x02, 0x00, 0x00, 0x83, 0xF8, 0x01, 0x74, 0x09, 0x83, 0xF8, 0x02, 0x75, 0x0C,
                 0x31, 0xC0, 0xEB, 0x02, 0xB0, 0x01, 0x88, 0x86, 0xD7, 0x03, 0x00, 0x00}},
};
bool mem(uintptr_t a, size_t n, bool write=false){
    MEMORY_BASIC_INFORMATION m{};
    if(!a || !n || !VirtualQuery(reinterpret_cast<void*>(a),&m,sizeof m) ||
       m.State!=MEM_COMMIT || m.Protect&(PAGE_NOACCESS|PAGE_GUARD)) return false;
    auto offset=a-reinterpret_cast<uintptr_t>(m.BaseAddress);
    if(offset>=m.RegionSize || n>m.RegionSize-offset) return false;
    auto p=m.Protect&0xff;
    if(write) return p==PAGE_READWRITE || p==PAGE_WRITECOPY;
    return p==PAGE_READONLY || p==PAGE_READWRITE || p==PAGE_WRITECOPY ||
           p==PAGE_EXECUTE_READ || p==PAGE_EXECUTE_READWRITE || p==PAGE_EXECUTE_WRITECOPY;
}
template <typename T> bool get(uintptr_t a,T& out) {
    if(!mem(a,sizeof(T))) return false;
    __try {std::memcpy(&out,reinterpret_cast<void*>(a),sizeof(T));return true;}
    __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
bool fingerprint(uintptr_t address, const unsigned char* bytes, size_t size){
    if(!mem(address,size)) return false;
    __try{return std::memcmp(reinterpret_cast<void*>(address),bytes,size)==0;}
    __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
bool verify(){
    base=0;
    vise_target_image_info_v1 info{};info.size=sizeof info;
    if(host->target_image(host->ctx,&info)!=VISE_OK || !info.base_address ||
       !info.build.data || std::string_view(info.build.data,info.build.len)!="1.0.2.1" ||
       info.coff_timestamp!=0x6AF783D4u || info.image_size!=184995840u) return false;
    if(verifiedBase==info.base_address){base=verifiedBase;return true;}
    verifiedBase=0;
    for(auto& s:kSites){
        if(s.rva>=info.image_size || s.code.size()>info.image_size-s.rva) return false;
        if(!fingerprint(info.base_address+s.rva,s.code.begin(),s.code.size())) return false;
    }
    base=verifiedBase=info.base_address;return true;
}
bool call(const char* name,std::initializer_list<uint64_t> args,vise_native_ctx_v1& c){
    uint64_t hash{}; c={};c.size=sizeof c;
    if(host->resolve_native_name(host->ctx,sv(name),&hash)!=VISE_OK || !hash || args.size()>VISE_NATIVE_MAX_ARGS) return false;
    c.arg_count=static_cast<uint32_t>(args.size());std::copy(args.begin(),args.end(),c.args);
    return host->invoke_native(host->ctx,hash,&c)==VISE_OK && c.return_count>0;
}
struct Owner { uint64_t ped[2]{},car[2]{}; };
bool same(const Owner& a,const Owner& b){return a.ped[0]==b.ped[0] && a.ped[1]==b.ped[1] && a.car[0]==b.car[0] && a.car[1]==b.car[1];}
bool owned(Scope scope,Owner& o){
    vise_native_ctx_v1 c{};
    if(!call("PLAYER::PLAYER_PED_ID",{},c) || !(c.returns[0]||c.returns[1])) return false;
    o.ped[0]=c.returns[0];o.ped[1]=c.returns[1];
    if(!call("PED::GET_VEHICLE_PED_IS_USING",{o.ped[0],o.ped[1],0},c))return false;
    o.car[0]=c.returns[0];o.car[1]=c.returns[1];
    if(scope==Scope::Foot) return !o.car[0] && !o.car[1] &&
       call("PED::IS_PED_IN_ANY_VEHICLE",{o.ped[0],o.ped[1],0,0,0},c) && !c.returns[0];
    return (o.car[0]||o.car[1]) &&
       call("VEHICLE::GET_PED_IN_VEHICLE_SEAT",{o.car[0],o.car[1],UINT32_MAX,0},c) &&
       c.returns[0]==o.ped[0] && c.returns[1]==o.ped[1] &&
       call("AUDIO::DOES_PLAYER_VEH_HAVE_RADIO",{},c) && c.returns[0];
}
struct Radio{uintptr_t audio{},personal{},emitter{},station{}; bool power{};};
using Lookup=uintptr_t(__fastcall*)(uint32_t,uintptr_t);
using Heard=uintptr_t(__fastcall*)(uintptr_t);
bool emitters(Scope scope,Radio& r){
    if(!base) return false;
    int32_t disp{}; const auto at=base+0x4C083B0;
    uint32_t handle{}; uintptr_t ref{},g{};
    if(!get(at+7,disp) || !get(at+11+static_cast<intptr_t>(disp),g) ||
       !get(g+0xFA0,handle) || !get(g+0xFA8,ref)) return false;
    if(ref && !mem(ref,sizeof(uintptr_t))) return false;
    __try {
        r.personal=reinterpret_cast<Lookup>(base+0x4FD45B0)(handle,ref);
        r.emitter=scope==Scope::Foot?r.personal:reinterpret_cast<Heard>(base+0x4FD4560)(g);
    } __except(EXCEPTION_EXECUTE_HANDLER){return false;}
    unsigned char power{};
    if(!r.emitter || (scope==Scope::Car && r.emitter==r.personal) || !get(r.emitter+0x3D7,power) || power>1) return false;
    r.power=power!=0;r.audio=g;return true;
}
bool tuneObj(Radio& r,uint32_t hash){
    if(!hash) return true;
    uint32_t n{};
    if(!get(r.audio+0x840,n) || n==0 || n>256) return false;
    for(uint32_t i=0;i<n;++i){
        vise_native_ctx_v1 c{};
        if(!call("AUDIO::GET_RADIO_STATION_NAME",{i},c)) return false;
        if(static_cast<uint32_t>(c.returns[0])==hash)
            return get(r.audio+0x40+sizeof(uintptr_t)*i,r.station) && r.station && mem(r.station,0x400);
    }
    return false;
}
struct StationRec {uintptr_t value;uint32_t seq;};
struct PowerRec {uint32_t value,seq;};
template<class T> bool record(uintptr_t e,size_t countAt,size_t listAt,size_t span,uintptr_t& a,T& r){
    uint32_t n{};
    return get(e+countAt,n) && n>0 && n<=64 && get(e+listAt,a) && mem(a,span,true) && get(a,r);
}
bool same(StationRec a,StationRec b){return a.seq==b.seq && a.value==b.value;}
bool same(PowerRec a,PowerRec b){return a.seq==b.seq && a.value==b.value;}
template<class T> bool replace(uintptr_t a,const T& was,const T& now){
    T check{};
    if(!mem(a,offsetof(T,seq)+sizeof(uint32_t),true)||!get(a,check)||!same(check,was)) return false;
    __try{
        // Only the value and sequence, never the padding/priority.
        std::memcpy(reinterpret_cast<void*>(a),&now,offsetof(T,seq)+sizeof(uint32_t));return true;
    }__except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
struct Pending {
    Request req{}; Owner owner{}; Radio radio{};
    uintptr_t sa{},pa{},original{};
    StationRec st{},newSt{};
    PowerRec pw{},newPw{};
    bool stChanged{},pwChanged{};
    ULONGLONG deadline{};
} pending{};
uintptr_t ownedOffEmitter{}; uint32_t ownedOffSeq{};
bool already(const Radio& r,uint32_t station,uintptr_t expected,Scope scope){
    uintptr_t active{};
    if(!get(r.emitter+0x1C0,active)) return false;
    if(scope==Scope::Foot){
        vise_native_ctx_v1 c{};
        if(!call("AUDIO::_GET_LOCAL_PLAYER_RADIO_IS_ON",{},c) || bool(c.returns[0])!=r.power) return false;
    }
    if(!station) return !r.power;
    if(!r.power || !expected || active!=expected) return false;
    vise_native_ctx_v1 c{};
    return call("AUDIO::_GET_PLAYER_RADIO_STATION_HASH",{},c) && static_cast<uint32_t>(c.returns[0])==station;
}
void publish(uint32_t serial,bool ok,const char* why){
    char json[160];
    auto n=std::snprintf(json,sizeof json,"{\"serial\":%u,\"ok\":%s,\"reason\":\"%s\"}",serial,ok?"true":"false",why);
    if(n>0 && n<static_cast<int>(sizeof json)) host->emit_event(host->ctx,sv(Result),{json,static_cast<size_t>(n)},VISE_EVENT_EMIT_DEFERRED);
}
void rollback(Pending& q,const Radio& r){
    if(r.emitter!=q.radio.emitter) return;
    uintptr_t active{};
    if(!get(r.emitter+0x1C0,active)||active!=q.original||r.power!=q.radio.power) return;
    uintptr_t a{};StationRec st{};PowerRec pw{};
    if(q.stChanged && record(r.emitter,0x294,0x298,0x18,a,st) && a==q.sa)
        replace(a,q.newSt,q.st);
    if(q.pwChanged && record(r.emitter,0x2B4,0x2B8,0x14,a,pw) && a==q.pa)
        replace(a,q.newPw,q.pw);
}
void VISE_CALL onRequest(void*,vise_str_view_t,vise_str_view_t payload){
    Request req{};
    if(!payload.data || !parse({payload.data,payload.len},req))return;
    if(pending.req.serial){if(pending.req.serial!=req.serial)publish(req.serial,false,"busy");return;}
    Pending q{};q.req=req;
    if(!verify()){publish(req.serial,false,"build_unavailable");return;}
    if(!owned(req.scope,q.owner)){publish(req.serial,false,"wrong_scope");return;}
    if(!emitters(req.scope,q.radio)){publish(req.serial,false,"emitter_unavailable");return;}
    if(!tuneObj(q.radio,req.station)){publish(req.serial,false,"unknown_station");return;}
    if(req.scope==Scope::Foot && !q.radio.power){
        uintptr_t proof{};PowerRec p{};
        if(!req.station){publish(req.serial,already(q.radio,0,0,req.scope),"already_off");return;}
        if(q.radio.emitter!=ownedOffEmitter || !record(q.radio.emitter,0x2B4,0x2B8,0x14,proof,p) ||
           p.value!=2 || p.seq!=ownedOffSeq){
            publish(req.serial,false,"headphones_inactive");return;
        }
    }
    if(already(q.radio,req.station,q.radio.station,req.scope)){publish(req.serial,true,"confirmed");return;}
    if(!get(q.radio.emitter+0x1C0,q.original) ||
       !record(q.radio.emitter,0x294,0x298,0x18,q.sa,q.st) ||
       !record(q.radio.emitter,0x2B4,0x2B8,0x14,q.pa,q.pw) ||
       q.st.seq==UINT32_MAX || q.pw.seq==UINT32_MAX || q.pw.value>2){
        publish(req.serial,false,"request_records_unavailable");return;
    }
    q.newSt={q.radio.station,q.st.seq+1};
    q.newPw={req.station?1u:2u,q.pw.seq+1};
    if(req.station){
        q.stChanged=replace(q.sa,q.st,q.newSt);
        if(!q.stChanged){publish(req.serial,false,"station_record_changed");return;}
    }
    if(!req.station || !q.radio.power || q.pw.value!=1){
        q.pwChanged=replace(q.pa,q.pw,q.newPw);
        if(!q.pwChanged){rollback(q,q.radio);publish(req.serial,false,"power_record_changed");return;}
    }
    q.deadline=GetTickCount64()+2500;pending=q;
}
void VISE_CALL onTick(void*,double){
    if(!pending.req.serial)return;
    auto q=pending;Owner owner{};Radio r{};
    if(!owned(q.req.scope,owner)||!same(q.owner,owner)||!emitters(q.req.scope,r)||r.emitter!=q.radio.emitter){
        if(GetTickCount64()<q.deadline)return;
        pending={};publish(q.req.serial,false,"scope_changed");return;
    }
    if(already(r,q.req.station,q.radio.station,q.req.scope)){
        pending={};
        if(q.req.scope==Scope::Foot){
            if(!q.req.station && q.pwChanged){ownedOffEmitter=r.emitter;ownedOffSeq=q.newPw.seq;}
            if(q.req.station){ownedOffEmitter=0;ownedOffSeq=0;}
        }
        publish(q.req.serial,true,"confirmed");return;
    }
    if(GetTickCount64()>=q.deadline){
        pending={};rollback(q,r);publish(q.req.serial,false,"readback_timeout");
    }
}
void VISE_CALL onProbe(void*,vise_str_view_t,vise_str_view_t){
    host->emit_event(host->ctx,sv(Ready),sv(verify()?"true":"false"),VISE_EVENT_EMIT_DEFERRED);
}
}
VISE_PLUGIN_ENTRY(const vise_host_api_v1* h,vise_plugin_info_v1* info){
    if(!h||h->size<offsetof(vise_host_api_v1,emit_event)+sizeof(h->emit_event)||
       h->abi_major!=1||h->abi_minor<3||!info||
       !h->subscribe_event||!h->unsubscribe_event||!h->emit_event||!h->target_image||
       !h->invoke_native||!h->resolve_native_name||!h->register_tick||!h->unregister_tick)
       return VISE_ERR_ABI_MISMATCH;
    // VISE supplies a zero-initialized output object, not a size-prefilled input.
    host=h;*info={};info->size=sizeof(*info);info->abi_major=1;info->abi_minor=3;info->name=sv("SAV Deluxo Radio Native Bridge");
    info->version=sv("1.0.1");info->author=sv("SAV; audio resolver: qub3d2");
    auto status=h->register_tick(h->ctx,onTick,nullptr,&tickHandle);
    if(status==VISE_OK)status=h->subscribe_event(h->ctx,sv(Req),onRequest,nullptr,&requestHandle);
    if(status==VISE_OK)status=h->subscribe_event(h->ctx,sv(Probe),onProbe,nullptr,&probeHandle);
    if(status!=VISE_OK){
        if(vise_handle_valid(requestHandle))h->unsubscribe_event(h->ctx,requestHandle);
        if(vise_handle_valid(tickHandle))h->unregister_tick(h->ctx,tickHandle);
        host=nullptr;
    }
    return status;
}
VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* h){
    if(!h||h!=host)return;
    h->unsubscribe_event(h->ctx,probeHandle);h->unsubscribe_event(h->ctx,requestHandle);
    h->unregister_tick(h->ctx,tickHandle);
    pending={};host=nullptr;ownedOffEmitter=0;ownedOffSeq=0;base=verifiedBase=0;
}



