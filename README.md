# Imponte Deluxo · Flight Edition

**A flying car for GTA VI Story Mode.** Drive through Leonida, lift off from the road and hit **400 km/h+ boost**. Retracting wings, folding wheels and an interactive cockpit transform the Deluxo from a sports car into a futuristic flying machine.

![Deluxo Flight Edition overview](deluxo-flight-edition.png)

*Promotional overview. The current v1.1 default controls and package names are listed below.*

- Smooth hover flight, rolling takeoff, mid-air recovery and boost
- Retractable wings, folding wheels and animated cyan rear light bar
- 12 glossy paint finishes, including purple-to-hot-pink
- Working centre-console navigation and radio with station artwork
- Interactive digital instruments, gullwing doors and hood
- Remappable keyboard and controller controls, with queued multi-spawn

![Purple Deluxo in GTA VI](deluxo-purple-day.png)

![White Deluxo at night](deluxo-white-night.png)

![Live centre-console navigation](deluxo-console-navigation.png)

## Windows installer

![Deluxo Flight Edition Setup 1.1](deluxo-setup-1.1.png)

Download **[Deluxo-Setup-1.1.exe](https://github.com/01010011011000010111011001101001/Deluxo/releases/download/v1.1/Deluxo-Setup-1.1.exe)** from [Releases](https://github.com/01010011011000010111001101001/Deluxo/releases/tag/v1.1). Close the game and runner, open Setup, select the runner's executable, then choose **Install**. **All controls** lets you remap bindings. Setup reuses a compatible VISE installation and can uninstall Deluxo without removing shared VISE. The **Updates** button opens GitHub Releases.

## Manual installation

Download **[Deluxo-1.1-manual-install.zip](https://github.com/01010011011000010111001101001/Deluxo/releases/download/v1.1/Deluxo-1.1-manual-install.zip)** from [Releases](https://github.com/01010011011000010111001101001/Deluxo/releases/tag/v1.1). It contains the 348 mod files. Verify either download with [SHA256SUMS.txt](https://github.com/01010011011000010111001101001/Deluxo/releases/download/v1.1/SHA256SUMS.txt). If VISE is not installed, use a compatible VISE runtime or the Windows installer above. The [older V59 snapshot](https://github.com/01010011011000010111001101001/Deluxo/releases/tag/v59-working-20261222) is retained for reference.

Use a compatible **GTA VI 1.0.2.1 Story Mode runner** with working **VISE, ViceHook, Luau and VFS stream overrides**. Tested on VODKA; not every runner or build is verified.

Close GTA and the runner. Merge the manual ZIP's **scripts**, **mods** and **plugins** folders beside the runner executable, preserving their directory structure. Vise Forge is not required and no original GTA archive needs to be replaced.

## Default controls (1.1)

| Action | Keyboard | Controller |
| --- | --- | --- |
| Spawn Deluxo | + / = (either) | Unassigned |
| Flight mode | B | L3 / left stick click |
| Throttle / reverse | W / S | RT / R2 and LT / L2 |
| Steer | A / D | Left stick left / right |
| Climb / descend | Space / Ctrl | Left stick up / down |
| Boost | Shift | A / Cross |
| Vehicle console | P | Unassigned |
| Radio player | O / I | Unassigned |
| Open station list | Enter on radio page | Assign Select |
| Change station / navigate | Left / Right arrows | Unassigned |
| Play / pause radio | Down arrow | Unassigned |
| Select / back | Enter / Backspace | Unassigned |
| Toggle map rendering | L | Unassigned |

All controls can be customised in Setup. Doors, hood, paint, UI theme and flight mode can also be controlled through the centre console.

**Client-side only:** the custom Deluxo, paint and console are not synced to other players. This is a Story Mode mod.

## Known bugs

- **Black screen flashes:** Borderless mode with Frame Generation may cause full-screen flashing. Disabling Frame Warp or Frame Generation can help.
- **Chassis alignment after damage:** The visible chassis can gradually shift if the hidden donor car takes damage.
- **Red glass:** Windows or wing-mirror glass may occasionally show an unintended red tint.
- **Multi-spawn:** Brief script stalls may occur while cars assemble. A runner crash was observed once after multiple spawns; the cause is unconfirmed.

## Source and credits

Installer written in C#, vehicle and console runtime in Luau. Credits to VISE, ViceHook and the respective original game and tool authors.
