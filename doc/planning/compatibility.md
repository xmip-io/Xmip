# Compatibility

What runs where: each feature against each target Xmip is to run on or reach.
A draft of 2026-10-06, to be worked on.

The owner, 2026-10-06: *As an endpoint we must be able to target MCUs*
(microcontrollers). Rust compiles to bare metal as C does, so an MCU
endpoint is a `no_std` build.
And: *It is Rust aka C, the basics should run on all devices.* So the
foundation is to be `no_std` throughout; today only `xmip-core` is.
The owner, 2026-10-08: an MCU node runs the whole message path like any
other node type, validating what it receives and what it sends, and has no
Operation (ADR-0015, amendment 2026-10-08, quotes him).

| Feature | Windows x64 | Linux x64 | Edge (Linux boards: Raspberry Pi, Arduino UNO Q / Portenta X8) | MCU (Meadow, Pico, Arduino, ESP32, STM32 …) |
| --- | --- | --- | --- | --- |
| Foundation `xmip-core` | built | tested | written, not run | `no_std`, not run |
| Foundation message, journey, stream, event, party, context | built | tested | written, not run | needs `no_std` |
| Xmip Service (node) | built | tested | as Linux, untested | does not apply: no OS |
| Xmip Host Service | in-process | in-process, tested | written, not run | does not apply |
| Embedded Storage (RocksDB) | built | tested | written, not run | does not apply |
| Ledger, Journeys, retry | built | tested | written, not run | does not apply |
| Receive and Send Locations | built | tested; the kernel's links (CAN, Ethernet, Bluetooth, IEEE 802.15.4) on Linux alone | written, not run | needs `no_std` |
| Device transports (MQTT, CoAP, Modbus …) | node side | node side, tested | written, not run | `no_std` client, not designed |
| Contract validation | the technologies built; at a Location, decided | the technologies tested | written, not run | needs `no_std` |
| Transform | decided | decided | decided | decided, needs `no_std` |
| Prepare | decided | decided | decided | decided, needs `no_std` |
| Work Process | built | tested | written, not run | needs `no_std` |
| Identity and TLS (X.509 and hybrid) | built: a tcp Receive Location's TLS, Storage's mutual TLS, an https send | tested | written, not run | needs a `no_std` TLS |
| Audit | built | tested | written, not run | forwarded to a node |
| Operation surfaces (CLI, PowerShell, GUI) | built | CLI and PowerShell tested | written, not run | none: no Operation on a device |
| Desktop GUI (.NET MAUI) | built | through Avalonia's backend for .NET MAUI (preview) | as Linux | none: no Operation on a device |
| GPU for routing, transformation and processing | open | open | open | does not apply |
| Service registration | Windows service | systemd | systemd | does not apply |

*Does not apply* is where Xmip stands today, not a limit: a cell loses it once
that piece is designed, coded, built and tested for the target.

The desktop GUI is .NET MAUI, which is cross-platform: Microsoft's targets
are Windows, macOS, Android and iOS, and Linux comes through Avalonia's
backend for .NET MAUI, a preview on .NET 11
(<https://avaloniaui.net/blog/maui-avalonia-preview-1>). The owner,
2026-10-13: *We are keeping CLI, PowerShell, Desktop via MAUI, Web via
Blazor. All (G)UI Tools has there purpose*; and 2026-10-19: *.NET MAUI is
cross platform* (ADR-0014, amendments 2026-10-13 and 2026-10-19).

*Tested*: the estate's internal tests, Xmip.Test.Estate and Xmip.Test.Module, run on
a Linux test computer by `Start-XmipTest -ComputerName` (ADR-0028,
amendments 2026-11-23 and 2026-11-27). *Written, not run*: the code is written for the
target, and nothing runs there yet. The owner, 2026-11-02: *Just build
Windows, we can get back to other OS and target*: the continuous
integration builds and tests on Windows alone, the desktop GUI is built
for Windows alone, and the iOS and device builds wait. The phone app is
built for Android again (the owner, 2026-11-24: *of course Android is a
Phone App*): `Build-XmipService -Remote Android -Package apk` makes the APK
a person side-loads.
