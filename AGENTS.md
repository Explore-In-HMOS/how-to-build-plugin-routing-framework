# How to Build Plugin Routing Framework

HarmonyOS smart watch codelab for runtime plugin routing (MVVM). Four complication widgets (heart rate, steps, battery, weather) are `@Builder`s registered under string keys (`plugin.heart`, …) in a `REGISTRY` map and resolved at runtime, then mounted into injection points laid out on a ring computed from live `display` measurements. Widgets are injected through `ContentSlot`/`NodeContent`/`BuilderNode`, or hosted by `NodeContainer`/`NodeController`; text is drawn per glyph along the bezel on a `Canvas`. Tapping a widget pushes a `detail` `NavDestination`; a link section probes `bundleManager.canOpenLink`, opens the app's own `hwplugin://route/detail?key=` deep link, and falls back to an in-app `Web` viewer. `EmbeddedComponent` and `pluginComponentManager` are attempted but degrade gracefully where the watch does not support them. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | Smart wearable (HarmonyOS watch), `deviceTypes: ["wearable"]` |
| Language | ArkTS with ArkUI, Stage model, MVVM; `pages/Index` hosts `Navigation` with `detail` and `webview` destinations; `pages/EmbeddedProviderPage` is loaded only by the embedded UI extension |
| SDK | HarmonyOS 6.1.1(24), target and compatible (`build-profile.json5`) |
| Kits | ArkUI (`BuilderNode`, `NodeContent`, `NodeController`, `display`, `pluginComponentManager`, `EmbeddedComponent`), ArkWeb, Ability Kit (`bundleManager.canOpenLink`, `openLink`, `EmbeddedUIExtensionAbility`), Basic Services Kit (`deviceInfo`) |
| Extension abilities | `EmbeddedProviderAbility` (`embeddedUI`, inert on wearables), `EntryBackupAbility` |
| Permissions | `ohos.permission.INTERNET` (for the in-app `Web` viewer) |
| Other config | `querySchemes`: `https`, `http`, `hwplugin`; `EntryAbility` skill for `hwplugin://route` (`ohos.want.action.viewData`, `entity.system.browsable`) |
| Tested on | Huawei Watch 5, DevEco Studio wearable simulator |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/Index.ets` | Owns `NavPathStack`, home face (ring + bezel), `navDestination` builder, deep-link watcher (`@StorageLink`) |
| `entry/src/main/ets/plugins/PluginBuilders.ets` | Widget `@Builder`s, `wrapBuilder` handles, `REGISTRY`, `resolvePlugin(key)` |
| `entry/src/main/ets/model/PluginModel.ets` | `PluginParams`, `PluginDescriptor`, `PluginRenderMode`, ring geometry and slots, route params |
| `entry/src/main/ets/model/Constants.ets` | `K`: geometry, palette, plugin keys, page and destination names, deep-link scheme, `EXT_URL`, timeouts, bezel text |
| `entry/src/main/ets/viewmodel/FrameworkViewModel.ets` | Screen geometry (px to vp, round detection), ring layout, plugin list, `pluginComponentManager` probe with timeout |
| `entry/src/main/ets/components/PluginSlotContainer.ets` | `ContentSlot`/`NodeContent` and `NodeContainer`/`NodeController` hosts |
| `entry/src/main/ets/components/CurvedTextBezel.ets` | Per-glyph curved text on `Canvas` (ASCII only) |
| `entry/src/main/ets/components/DetailContent.ets`, `WebViewContent.ets`, `ExternalLinkHandler.ets`, `HeaderComponent.ets` | Detail destination (with gated `EmbeddedComponent`), web viewer, link probes and launchers, header |
| `entry/src/main/ets/entryability/EntryAbility.ets` | Parses `hwplugin://route/detail?key=` in `onCreate`/`onNewWant` into `AppStorage` key `deepLinkKey` |
| `entry/src/main/ets/extensionability/EmbeddedProviderAbility.ets`, `pages/EmbeddedProviderPage.ets` | Same-bundle embedded UI provider |

## Before it runs

- `K.EXT_URL` in `Constants.ets` is the placeholder `xxx.xxxx.xxx`: set a real `https://` URL before testing the external link and the in-app web viewer.
- A watch usually has no browser: external links fail by design, which is why the app probes with `canOpenLink` and offers the in-app viewer. Any scheme you probe must be listed in `querySchemes`, or `canOpenLink` throws 17700056.

## How plugins are added

- Write a `@Builder` taking `PluginParams`, wrap it with `wrapBuilder`, add a key in `K` and one `REGISTRY` entry. Nothing else changes.
- `detail` and `webview` are `NavDestination`s, not pages; do not add them to `main_pages.json` (a listed file without `@Entry` fails the build).
- `display` reports physical pixels; convert to vp before layout.

## Build and run

1. Open the repository root in DevEco Studio 6.1.1 or later (SDK 6.1.1(24)).
2. Signing: `signingConfigs` in `build-profile.json5` is empty on purpose. Use File > Project Structure > Signing Configs > Automatically generate signature.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default`.
4. Run on a watch or the wearable emulator: [Run on a Smart Wearable](https://github.com/Explore-In-HMOS/hmos-index/blob/main/docs/GETTING_STARTED.md#5-run-on-a-smart-wearable).

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized.
- Keep `SELF_BUNDLE` in `Constants.ets` equal to the `bundleName` in `AppScope/app.json5`.
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`).
- License: MIT, `Copyright (c) <year> Explore-In-HMOS`.
