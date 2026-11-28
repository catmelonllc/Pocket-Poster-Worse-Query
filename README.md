<div align="center">
   <img width="150" height="150" src="Pocket Poster/Assets.xcassets/AppIcon.appiconset/pocket_poster_transparent.png">
</div>

<div align="center">
  <h1><b>Pocket Poster — worse_query</b></h1>
  <p><i>Custom PosterBoard Wallpapers with on-device detection on supported iOS versions</i></p>
  <a href="https://celloserenity.github.io/altdirect/?url=https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/refs/heads/main/other/pocketposter_source.json" target="_blank">
   <img src="https://raw.githubusercontent.com/CelloSerenity/altdirect/refs/heads/main/assets/png/AltSource_White.png" width="150">
  </a>
  &nbsp;&nbsp;&nbsp;
  <a href="https://github.com/catmelonllc/Pocket-Poster-Worse-Query/releases" target="_blank">
   <img src="https://raw.githubusercontent.com/CelloSerenity/altdirect/refs/heads/main/assets/png/Download_White.png" width="150">
  </a>
</div>

## Download and install

Download the latest **Pocket-Poster-unsigned.ipa** from the [GitHub Releases page](https://github.com/catmelonllc/Pocket-Poster-Worse-Query/releases). Each successful build from the `main` branch is published there as a GitHub pre-release.

The IPA is an unsigned build package. Install it through a compatible sideloading app such as **SideStore**, which will sign and provision it for your Apple Account. Do not download the original Pocket Poster IPA from the upstream repository for this `worse_query` build.

## Choose the version for your iOS version

### Supported by `worse_query` — no computer required

This repository uses `worse_query`. According to the [upstream compatibility information][worseQueryGitHub], its currently stated supported versions are:

- **iOS 26.0–26.7.2**
- **iOS 27.2**

If your exact iOS version is in that supported range, install the app with a compatible sideloading method and use **Settings → Detect On-Device** (or press **Apply** to trigger automatic detection). You do **not** need a computer to find the PosterBoard App Hash/UUID on a supported `worse_query` version.

The exploit's supported versions can change. Check the upstream `worse_query` project before installing, and do not assume that an unlisted iOS version is compatible.

### Supported by `bad_query` — use Bad Poster

If your device is on a version supported by `bad_query` rather than this repository's `worse_query` build, use **[Bad Poster / Worse Poster][BadPosterGitHub]** instead.

The upstream [`bad_query` compatibility information][badQueryGitHub] currently lists:

- **iOS 26.0–26.6.1**
- **iOS 27.0 beta 4**

Bad Poster has its own on-device detection workflow for supported `bad_query` versions, so a computer is not required for that detection path. Follow the Bad Poster repository's current instructions and compatibility notes.

> **Important:** The ranges overlap on iOS 26.0–26.6.1. Those versions are listed by both exploit projects; this repository is the `worse_query` implementation, while Bad Poster is the alternative for users following the `bad_query` workflow. iOS 27.0 beta 4 is a specific beta build, not the iOS 27.0.1 public release.

### Other iOS versions / legacy workflow

If your exact build is not listed as supported by either exploit, do not assume on-device detection will work. The older workflow may require a computer to obtain the PosterBoard App Hash/UUID:

1. Download [Nugget][NuggetGitHub] on a computer and connect your phone.
2. Open the **Settings** page in Nugget and choose **Pocket Poster Helper**.
3. In Pocket Poster, open **Settings** and tap **Detect**.

Compatibility of the legacy workflow depends on the iOS version and device. Check the project's current issues and documentation if your version is not listed above.

Community-made wallpapers can be found on the [official Cowabun.ga site][CowabungaWallpapersPage]. Join the [Cowabunga Discord Server][CowabungaDiscord] for additional help.

## worse_query integration

The PosterBoard descriptor write path uses the `worse_query` sandbox-extension API instead of the legacy `.Trash` symlink write path. The upstream Objective-C implementation and separate `pathleak` helper are included under `Pocket Poster/Controllers/WorseQuery`.

**App Group signing:** the installed app must have the Pocket Poster App Group authorized by its signing profile. The source entitlement uses `group.catmelonllc.Pocket-Poster-Worse-Query`. Some signing workflows, including SideStore's free-account provisioning flow, may append the Apple Team ID to a custom App Group identifier. At runtime, Pocket Poster reads its signed App Group entitlement and uses the exact provisioned identifier rather than assuming the unsuffixed source value.

You do **not** need a paid Apple Developer Program membership solely for this integration when using a compatible signer such as SideStore that successfully provisions the App Group for your free Apple account. SideStore free-account signing still has Apple's normal limits and short provisioning/refresh lifetime. If the installed build does not contain an authorized App Group, the app will report that the entitlement or container is unavailable; changing the identifier in source code alone cannot grant that permission.

GitHub Actions builds the app, packages the unsigned IPA, and publishes it as a GitHub pre-release when a build on `main` succeeds. CarPlay continues to use the existing symlink implementation and is not changed by this integration.

## Credits

- Translations crowdsourced using [POEditor][POEditorJoin]. Thank you everyone who assisted in the translation effort!
- [PosterRestore][PosterRestoreDiscord] for their help with PosterBoard
- [dootskyre][dootskyreX] for the fallback shortcut
- [Nathan][NathanGitHub] and [DuyKhanhTran][DuyKhanhTranGitHub] for the exploit
- [SerStars][SerStarsX] for creating the website
- [forcequitOS][worseQueryGitHub] for `worse_query`

[CowabungaWallpapersPage]: https://cowabun.ga/wallpapers
[NuggetGitHub]: https://github.com/leminlimez/Nugget
[CowabungaDiscord]: https://discord.gg/cowabunga
[PosterRestoreDiscord]: https://discord.gg/gWtzTVhMvh
[POEditorJoin]: https://poeditor.com/join/project/MPZOsunwVj
[dootskyreX]: https://x.com/dootskyre
[NathanGitHub]: https://github.com/verygenericname
[DuyKhanhTranGitHub]: https://github.com/khanhduytran0
[SerStarsX]: https://x.com/SerStars
[worseQueryGitHub]: https://github.com/forcequitOS/worse_query
[badQueryGitHub]: https://github.com/forcequitOS/bad_query
[BadPosterGitHub]: https://github.com/nxtcoreee3/Worse-Poster
