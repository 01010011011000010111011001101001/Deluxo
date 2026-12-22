SAV Deluxo Radio Native Bridge / offline stage
================================================
Source bridge.cpp. API header: VISE v0.7.1, MIT; see vise-license.txt.
Exact radio fingerprints and request-record approach adapted from qub3d2/gta6-radio-wheel (MIT); see radio-license.txt. Reference retained as radio-reference.cpp.txt. Neither dependency needs to be installed as a separate package.

Validated stage expects x64 1.0.2.1, timestamp 0x6AF783D4, image size 184995840 and eight exact fingerprints; VISE ABI 1.3+. It does not patch instructions, change page permissions, edit game files or activate personal audio before a working personal emitter exists. It does not start game automatically. Only the .asi is a candidate for installation; user Lua integration is separate. Results require exact current emitter object and native hash/power readback; first use must be verified in game. If personal headphones never turn on using the game path, the bridge refuses to force them.

Build from an AMD64 VStudio developer command prompt:
cl /nologo /std:c++17 /W4 /WX /O2 /MT /EHsc /LD bridge.cpp /link /OUT:sav-deluxo-radio-bridge.asi
cl /nologo /std:c++17 /W4 /WX /O2 /MT /EHsc bridge_tests.cpp /link /OUT:bridge_tests.exe
bridge_tests.exe
dumpbin /exports sav-deluxo-radio-bridge.asi

Offline tests: strict request payload; old ABI rejection; lifecycle/subscription/real tick; unavailable image emits false without invoking native or mutating; scope-changed expiry; compare-and-restore preserves intervening changed sequence and priority/padding.
1.0.1: tested with ABI 1.10 and a zero-initialized plugin-info output object as provided by VISE. Output size is populated by the plugin; required host callback and prefix checks are unchanged.
