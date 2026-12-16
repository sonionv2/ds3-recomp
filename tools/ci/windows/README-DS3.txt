ds3-recomp Rebuild Tool for Windows (sonionv2 fork build)
=========================================================
Builds Dark Souls III's native code library (aot\libbbaot.so) for the Android app from your own dump, the same way the app
builds it on the phone (-O2, ARMv8.2, DS3's catalogs, extra entry points and dispatch guards; 01.03 = game 1.15 has its own set).

1. Double-click "Build DS3 library.bat" and choose the game folder (the one with eboot.bin, sce_module and sce_sys, with the
   01.03 update merged in). The output goes to the "output" folder next to the tool.
2. When it says Done, copy output\aot next to eboot.bin in the game folder on your phone.

Cache: the compiled pieces stay in output\.bbwork, so a second build only recompiles what changed (a new tool version or other
catalogs recompile the pieces they affect). -Fresh clears it.
Logs: every run writes output\logs\build-<date>-<time>.log.
Command line: powershell -ExecutionPolicy Bypass -File Build-DS3-Library.ps1 -Game <folder> [-Out <folder>] [-Build 0103|0100] [-Jobs N] [-Fresh]

No PGO profile: the release's profiles are not public, so this build (like the app's own phone build of 1.15) has none.
The files it makes come from your own game and are for you only: never share them.
