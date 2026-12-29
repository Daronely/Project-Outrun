# Meridian Windows launcher

A Go launcher for the 64-bit Godot game. Windows 10 or 11 supplies WinHTTP and the native UI. No external Go modules, administrator privileges or updater service are needed. The standalone v2.0.0 game does not call this launcher. Start Meridian.exe to opt in.

## Version 2.4.0

The home screen uses a rendered view of the player coupe in studio.png. Settings retain display, size, view and camera response.

Verification finishes before Play becomes available. The launcher waits for a click or Enter and keeps the update mutex until startup succeeds. Settings are saved in launcher.json beside active.txt. Window size selects windowed mode. Fullscreen and maximized follow the desktop. Only allow-listed display flags and camera arguments are passed to Godot. Arrow keys, Tab, Enter and Esc work alongside the mouse. Camera follow in the launcher overrides the in-game setting at the next launch.

![Home](launcher.png) ![Settings](settings.png)

## Installation and trust

The client checks the public [stable channel](https://raw.githubusercontent.com/Daronely/Project-Outrun/meridian-data/stable.txt) on every launch. The channel is controlled by publishers with write access to this repository. Requests use the Windows trust store and a fixed HTTPS host and repository. No token, custom URL, external script or redirect is used. A plain HTTP CONNECT proxy set via HTTPS_PROXY is supported. GitHub caching can delay a new version for several minutes.

The manifest pins a full Git commit for both objects. Every file is checked by SHA-256 and length before and after bounded gzip extraction. The manifest contains no executable arguments or local filenames. This verifies file integrity. The launcher and manifest have no independent publisher signature. Protect write access to meridian-data like a release signing credential.

Runtime and game packs are cached under %LOCALAPPDATA%\Daronely\Meridian using their hashes. The game receives an explicit --main-pack argument. The offline ZIP ships the same compressed objects in payload next to Meridian.exe. They are checked against the embedded baseline. No first-run internet is required for this kit.

A local mutex prevents concurrent updates. Staging and atomic renames preserve the active installation until the replacement process has started and survived a three-second startup check. One previous version is retained where available. The client can fall back on connection failures, invalid feeds, corrupt downloads or immediate startup errors. A later crash cannot trigger this automatic fallback. A higher version can reuse known good payloads to roll back a bad release. Save data remains under %APPDATA%\Godot\app_userdata\Outrun 2 - Meridian.

## Rebuild

Run from Launcher with Go 1.24 or newer. The published build used Go 1.25.5 on Linux.

```sh
# Optional when changing the icon. The resource is checked in.
go run github.com/akavel/rsrc@v0.10.2 -arch amd64 -ico meridian.ico -o icon_windows_amd64.syso
go test ./...
GOOS=windows GOARCH=amd64 go vet ./...
GOOS=windows GOARCH=amd64 go build -buildvcs=false -trimpath -ldflags '-s -w -H windowsgui' -o Meridian.exe .
python3 offline.py Meridian.exe /path/to/meridian-data Meridian-Offline.zip
```

## Publish subsequent game updates

Use a separate checkout of the meridian-data branch. Keep stable.txt unchanged until both objects are available remotely and tested. Keep prior commits available. The updater does not follow GitHub release tags alone.

1. Export a separate pack from the [Godot source](https://github.com/Daronely/Project-Outrun/tree/godot-2/Godot) with the matching standard Godot editor and Windows templates. Run `godot --headless --import` then `godot --headless --export-pack "Windows Desktop" /path/to/Meridian.pck` in the Godot directory.
2. Run `python3 package.py 2.4.1 /path/to/windows_release_x86_64.exe /path/to/Meridian.pck /path/to/meridian-data` with a strictly increasing version. Supply the official unmodified Windows release template. The tool reuses unchanged gzip objects.
3. In the data checkout, commit only the new .gz objects and push meridian-data. Verify their hashes over HTTPS. Run the new engine with `--main-pack /path/to/Meridian.pck --headless --fixed-fps 100 -- test` and check a graphical launch.
4. In that checkout use `printf '%s %s\n' "$(cat release.txt)" "$(git rev-parse HEAD)" > stable.txt`. Review the version, hashes and commit. Commit and push stable.txt to publish. Do not reuse a version number. Existing clients will fetch only changed objects.
5. For a refreshed offline kit, copy stable.txt to Launcher/baseline.txt, rebuild and retest. Publish launcher changes through the independent channel below. Update the public download links and SHA256SUMS together.

## Launcher updates

Version 2.2 and earlier require a one-time manual replacement. Starting with 2.3 the launcher checks meridian-data/launcher.txt before the content check. Declining a newer build or missing the channel continues to the game. Accepting downloads a size-limited Windows executable from the pinned commit in this repository. A staged process waits for the old UI mutex, checks both file hashes, atomically replaces the executable and restarts it in place. If starting the process fails, it restores the prior bytes. Keep the launcher in a writable folder. This channel relies on HTTPS and repository permissions, with no independent signature.

Increment launcherVersion in selfupdate.go, build and test. Publish Meridian.exe at the root of meridian-data, verify it by commit and then publish launcher.txt containing one line in the following format.

```text
launcher-1 VERSION FULL_GIT_COMMIT LOWERCASE_SHA256 BYTE_COUNT
```

The version must match the compiled binary. Never advance the channel before the referenced commit is readable. Confirm the upgrade using a separate test copy built with a lower version. Wine 10 upgraded the published 2.3.0 executable in place to 2.4.0. The restarted launcher reached Ready and its SHA-256 matched the release.

## Verification

Go tests cover strict version and path validation, first install, unchanged versions, independent engine and pack changes, stale versions, offline launch, partial or corrupt payloads, failed startup, repair and atomic state preservation. Version 2.4.0 passed Go tests and Windows amd64 vet. Wine 10 testing covered local payload installation, online self-update, Settings, Play and a 1280×720 graphical start. The Windows runtime passed 77 game checks. The test machine used software graphics and dummy audio. Native Windows hardware was unavailable.
