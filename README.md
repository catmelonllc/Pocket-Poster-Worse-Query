<div align="center">
   <img width="150" height="150" src="Pocket Poster/Assets.xcassets/AppIcon.appiconset/pocket_poster_transparent.png">
</div>

<div align="center">
  <h1><b>Worse Poster</b></h1>
  <p><i>Apply custom PosterBoard wallpapers on supported iOS versions using worse_query</i></p>
  <a href="https://github.com/catmelonllc/Worse_Poster/releases" target="_blank">
   <img src="https://raw.githubusercontent.com/CelloSerenity/altdirect/refs/heads/main/assets/png/Download_White.png" width="150">
  </a>
</div>

Worse Poster is a community-maintained build of [Pocket Poster](https://github.com/leminlimez/Pocket-Poster) that integrates [`worse_query`](https://github.com/forcequitOS/worse_query) for on-device PosterBoard detection and wallpaper application on compatible iOS versions.

> **This is not a jailbreak.** `worse_query` is a sandbox escape used here for a specific wallpaper workflow. It does not provide a general jailbreak, tweak injection, or unrestricted device access.

## Download and install

1. Open the [Worse Poster Releases page](https://github.com/catmelonllc/Worse_Poster/releases).
2. Download the latest `Worse-Poster-unsigned.ipa`.
3. Sideload it with a compatible signer such as **SideStore**. The IPA is an unsigned build package; SideStore signs and provisions it for your Apple Account.
4. Open **Worse Poster** and use **Settings → Detect On-Device** if the app hash has not already been detected.

Use the IPA from this repository, not the original Pocket Poster release. Builds from pull requests are for testing; the Releases page contains main-branch builds.

## Add Worse Poster to SideStore

You can add the official Worse Poster source once and receive new main-branch builds through SideStore:

- [Add Worse Poster to SideStore](sidestore://source?url=https%3A%2F%2Fraw.githubusercontent.com%2Fcatmelonllc%2FWorse_Poster%2Fsidestore-source%2Fsidestore-source.json)
- Source JSON: [sidestore-source.json](https://raw.githubusercontent.com/catmelonllc/Worse_Poster/sidestore-source/sidestore-source.json)

The source is maintained automatically by GitHub Actions whenever a main-branch build is published. Each release receives a unique app version so SideStore can detect it as an update. The source's download URL points directly to that release's unsigned IPA.

## Compatibility

The upstream [`worse_query` project](https://github.com/forcequitOS/worse_query) currently describes support for:

- **iOS 26.0–26.7.2**
- **iOS 27.2**

This is the upstream exploit's stated compatibility, not a guarantee that every device/build combination has been tested with Worse Poster. Check the upstream project before installing, and do not assume an unlisted iOS version is supported. Apple beta builds can differ from public releases.

## First detection can take a while

Worse Poster uses a filesystem inode scan to locate the relevant container paths. **The first on-device detection can take several minutes or longer**, depending on how many inodes are present on the device and how quickly iOS responds to filesystem lookups.

- Keep Worse Poster open while detection is running.
- Open the app's **Logs** tab to watch progress.
- The log reports scan progress, elapsed time, and scan speed as it runs.
- A large inode count can mean a longer scan. This does not necessarily mean the app is frozen.
- Avoid repeatedly starting new scans while one is already in progress.

When detection completes, the app should report that the PosterBoard app hash was found. If it fails, save or copy the logs before asking for help; the final diagnostic lines are especially useful.

## Applying wallpapers

Browse or import a compatible wallpaper, then use the app's normal apply flow. Wallpaper descriptors and iOS behavior can vary, so a wallpaper that applies successfully may still need the device's wallpaper/collection UI refreshed before it appears as expected.

Worse Poster includes an optional **Respring** action on the home screen. It uses the WebKit-based resource-exhaustion method adapted from [Erosion](https://github.com/jailbreakdotparty/Erosion), originally developed by neonmodder123 and implemented in Swift by skadz108. It is not an Apple-supported respring API and may instead crash Worse Poster, SpringBoard, or restart the device. The app asks for confirmation twice before starting. Save your work first; respringing is optional.

## Signing and App Group

The installed app needs an App Group authorized by its signing profile. For a normal installation, the source entitlement is `group.catmelonllc.Pocket-Poster-Worse-Query`. Some signing workflows append the Apple Team ID to a custom App Group identifier; at runtime, Worse Poster reads the signed entitlement and uses the provisioned identifier.

**LiveContainer:** guest-app entitlements are not the same as the host process's effective entitlements. Worse Poster therefore resolves an App Group from LiveContainer's running process and asks the container manager for the real group path (rather than relying on LiveContainer's guest-facing stand-in path). The cache directory used by the access request is preserved and restored after the request. LiveContainer itself must still be signed with a valid App Group entitlement; install or re-sign LiveContainer through SideStore or AltStore with a profile that includes App Groups. If LiveContainer exposes no authorized App Group, the guest app cannot grant itself one.

A paid Apple Developer membership is not inherently required for this integration when using a compatible signer that successfully provisions the App Group. Free Apple Account signing still has Apple's normal app limits and short provisioning lifetime. If the running process does not have an authorized App Group, changing the source identifier alone cannot grant that permission.

The optional Erosion respring action is separate from App Group access and does not need the worse_query App Group. It can run as a WebKit view inside LiveContainer, but remains an unstable resource-exhaustion technique and may crash the guest app, SpringBoard, or restart the device.

## Build

GitHub Actions builds Debug and Release configurations on macOS. A successful build on `main` packages an unsigned IPA and publishes it as a GitHub pre-release. Pull-request builds validate compilation but do not publish the public IPA.

## Credits and upstream work

Worse Poster is based on [Pocket Poster by LeminLimez](https://github.com/leminlimez/Pocket-Poster). Credit for the original app, exploit research, and supporting work belongs to the original authors and contributors:

- [LeminLimez / Pocket Poster](https://github.com/leminlimez/Pocket-Poster) — original application
- [forcequitOS / worse_query](https://github.com/forcequitOS/worse_query) — sandbox escape
- [Nathan](https://github.com/verygenericname) and [DuyKhanhTran](https://github.com/khanhduytran0) — exploit research credited by the upstream project
- [SerStars](https://github.com/SerStars) — original website
- [Cowabunga wallpaper collection](https://cowabun.ga/wallpapers) — community wallpapers
- [jailbreakdotparty / Erosion](https://github.com/jailbreakdotparty/Erosion) — WebKit respring method; original method by neonmodder123, Swift implementation by skadz108
- [kolbicz / WQFiles](https://github.com/kolbicz/WQFiles) — LiveContainer App Group path behavior reference

This project is community-maintained and is not affiliated with Apple. Please retain upstream attribution and consult the upstream projects for exploit details and compatibility updates.
