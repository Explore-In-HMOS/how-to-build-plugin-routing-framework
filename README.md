> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/how-to-build-plugin-routing-framework/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How to Build Plugin Routing Framework

A HarmonyOS wearable application demonstrating a plugin routing framework with MVVM architecture. Complication widgets are registered against string keys and resolved at runtime, then mounted into named injection points arranged around a circular path optimized for round watch screens. Built with ArkTS and ArkUI, the project showcases dynamic component injection through `ContentSlot`, `NodeContent` and `BuilderNode`, page-stack navigation with custom wearable transitions, and text curved along the watch bezel. Screen geometry is measured at runtime with `@ohos.display` so the ring layout and bezel text adapt to the panel rather than assuming a fixed size. The modular structure makes it easy to extend with additional plugins by adding a single `@Builder` and one registry entry. Perfect for developers learning HarmonyOS wearable development and dynamic UI composition patterns.

# Preview

<div>
  <img src="./screenshots/1.png" width="24%" />
  <img src="./screenshots/2.png" width="24%" />
  <img src="./screenshots/3.png" width="24%" />
  <img src="./screenshots/4.png" width="24%" />
</div>

# Use Cases

- Runtime plugin resolution from a string key to a rendered UI subtree
- Component injection via `Content` / `ContentSlot` / `NodeContent` / `BuilderNode`
- Controller-hosted plugin subtrees via `NodeContainer` / `NodeController`
- Circular ring layout derived from live `@ohos.display` measurements
- Per-glyph curved bezel text rendered on a Canvas
- Page-stack routing with custom wearable enter/exit transitions
- Deep-link entry into the app through a custom URI scheme
- Link-handler probing with `canOpenLink`, and an in-app web viewer fallback
- Graceful degradation where an API is unavailable on the device

# Technology

## Stack

- **Languages**: ArkTS, ArkUI
- **Frameworks**: HarmonyOS SDK 6.1.1 (API 24)
- **Tools**: DevEco Studio NEXT
- **Libraries**:
    - `@kit.PerformanceAnalysisKit`
    - `@kit.ArkUI`
    - `@kit.AbilityKit`
    - `@kit.BasicServicesKit`
    - `@kit.ArkWeb`

# Directory Structure

```
└── entry/src/main/ets/
├── model/
│   ├── PluginModel.ets
│   └── Constants.ets
├── viewmodel/
│   └── FrameworkViewModel.ets
└── pages/
│   ├── Index.ets
│   ├── DetailPage.ets
│   ├── WebViewPage.ets
│   └── EmbeddedProviderPage.ets
├── components/
│   ├── HeaderComponent.ets
│   ├── CurvedTextBezel.ets
│   ├── PluginSlotContainer.ets
│   └── ExternalLinkHandler.ets
├── plugins/
│   └── PluginBuilders.ets
├── entryability/
│   └── EntryAbility.ets
├── entrybackupability/
│   └── EntryBackupAbility.ets
├── extensionability/
│   └── EmbeddedProviderAbility.ets
```

# Constraints and Restrictions

## Supported Devices

- Huawei Watch 5
- DevEco Studio wearable simulator

# LICENSE

**How to Build Plugin Routing Framework** is distributed under the terms of the MIT License.
See the [LICENSE](./LICENSE) for more information.
