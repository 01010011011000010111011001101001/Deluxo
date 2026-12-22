#include "bridge.cpp"
#include <cassert>
#include <string>
static std::string eventName,eventPayload;
static int attempts{}, unregisters{};
static vise_event_fn cbRequest{}, cbProbe{};
static vise_tick_fn cbTick{};
static vise_status_t VISE_CALL tickReg(void*,vise_tick_fn f,void*,vise_handle_t* h){cbTick=f;h->id=1;return VISE_OK;}
static vise_status_t VISE_CALL del(void*,vise_handle_t){++unregisters;return VISE_OK;}
static vise_status_t VISE_CALL sub(void*,vise_str_view_t n,vise_event_fn f,void*,vise_handle_t* h){
    if(std::string_view(n.data,n.len)==Req){cbRequest=f;h->id=2;}
    else {cbProbe=f;h->id=3;}
    return VISE_OK;
}
static vise_status_t VISE_CALL event(void*,vise_str_view_t n,vise_str_view_t p,uint32_t flags){
    assert(flags==VISE_EVENT_EMIT_DEFERRED);
    eventName.assign(n.data,n.len);eventPayload.assign(p.data,p.len);return VISE_OK;
}
static vise_status_t VISE_CALL unavailable(void*,vise_target_image_info_v1*){return VISE_ERR_UNAVAILABLE;}
static vise_status_t VISE_CALL native(void*,uint64_t,vise_native_ctx_v1*){++attempts;return VISE_ERR_UNAVAILABLE;}
static vise_status_t VISE_CALL resolve(void*,vise_str_view_t,uint64_t*){++attempts;return VISE_ERR_UNAVAILABLE;}
int main(){
    Request r{};
    assert(parse("\"car:0:1\"",r) && r.scope==Scope::Car && !r.station && r.serial==1);
    assert(parse("\"foot:4294967295:1000000000\"",r) && r.scope==Scope::Foot && r.station==UINT32_MAX);
    for(auto s:{"car:0:1","\"car:0:0\"","\"car:000:1\"","\"foo:1:1\"","\"foot:+1:1\"","\"foot:4294967296:1\"",
                "\"car:1:1000000001\"","\"car:1:1:1\"","\"car:1:1\" ","\"foot:125735237:1\""})
        assert(!parse(s,r));
    alignas(8) unsigned char e[0x400]{};
    alignas(8) unsigned char stBuf[0x18]{}, pwBuf[0x14]{};
    auto ep=reinterpret_cast<uintptr_t>(e), sp=reinterpret_cast<uintptr_t>(stBuf), pp=reinterpret_cast<uintptr_t>(pwBuf);
    const uint32_t one=1, keep=0xabcdef08;
    std::memcpy(e+0x294,&one,4);std::memcpy(e+0x298,&sp,8);
    std::memcpy(e+0x2B4,&one,4);std::memcpy(e+0x2B8,&pp,8);
    std::memcpy(stBuf+12,&keep,4);
    Pending q{}; q.radio.emitter=ep;q.sa=sp;q.pa=pp;q.st={0,0};q.newSt={109,1};
    q.pw={0,0};q.newPw={1,1};q.stChanged=true;q.pwChanged=true;
    assert(replace(sp,q.st,q.newSt) && replace(pp,q.pw,q.newPw));
    assert(!replace(sp,q.st,q.newSt)); // unchanged value with a different sequence is not owned
    assert(replace(pp,q.newPw,PowerRec{1,2})); // third party won powers
    rollback(q,q.radio);
    StationRec st{};PowerRec pw{};uint32_t tail{};
    assert(get(sp,st) && same(st,q.st));assert(get(pp,pw)&&pw.seq==2);
    assert(get(sp+12,tail)&&tail==keep); // priority/padding untouched
    assert(!mem(reinterpret_cast<uintptr_t>(Req),sizeof Req,true));
    vise_host_api_v1 h{}; vise_plugin_info_v1 info{};
    h.size=offsetof(vise_host_api_v1,emit_event);h.abi_major=1;h.abi_minor=10;
    assert(vise_plugin_init(&h,&info)==VISE_ERR_ABI_MISMATCH);
    h.size=sizeof h;h.register_tick=tickReg;h.unregister_tick=del;h.subscribe_event=sub;
    h.unsubscribe_event=del;h.emit_event=event;h.target_image=unavailable;h.invoke_native=native;h.resolve_native_name=resolve;
    const auto savedEmit=h.emit_event;h.emit_event=nullptr;
    assert(vise_plugin_init(&h,&info)==VISE_ERR_ABI_MISMATCH && info.size==0);h.emit_event=savedEmit;
    assert(vise_plugin_init(&h,&info)==VISE_OK);assert(cbRequest&&cbProbe&&cbTick);
    assert(info.size==sizeof info && info.abi_major==1 && info.abi_minor==3);
    cbProbe(nullptr,sv(Probe),{});assert(eventName==Ready && eventPayload=="false");
    cbRequest(nullptr,sv(Req),sv("\"car:233:91\""));
    assert(eventName==Result && eventPayload=="{\"serial\":91,\"ok\":false,\"reason\":\"build_unavailable\"}" && !attempts);
    pending.req.serial=91;pending.deadline=0;cbTick(nullptr,0.016);
    assert(pending.req.serial==0 && eventPayload.find("scope_changed")!=std::string::npos);
    vise_plugin_shutdown(&h);assert(!host && unregisters==3);
    std::puts("PASS parser, ABI gates/lifecycle, unsupported-build no writes, tick expiry, exact-record rollback");
}


