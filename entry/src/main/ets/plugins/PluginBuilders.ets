import { PluginParams } from '../model/PluginModel';
import { K } from '../model/Constants';

/**
 * The plugin routing table.
 *
 * This is the shippable substitute for PluginComponent. PluginComponent is registered in the
 * ets-loader with "systemApi": true, which means its component/plugin_component.d.ts is stripped
 * from the public SDK — referencing it is a hard `Cannot find name` at compile time, and no
 * permission or signing profile changes that. Loading a UI subtree from a *foreign bundle* is
 * therefore not available to a normal third-party app on any device.
 *
 * What this file provides instead is the part that actually matters at the call site: resolve a
 * string key at runtime -> render the corresponding UI subtree into a hole in the page. Plugins
 * are compiled into this HAP and selected dynamically; see PluginSlotContainer for the
 * BuilderNode -> FrameNode -> NodeContent -> ContentSlot pipeline that mounts them.
 *
 * wrapBuilder / WrappedBuilder are declared globally in component/common.d.ts — importing them
 * is a compile error. wrapBuilder also only accepts a *global* @Builder function, which is why
 * the builders and their wrapBuilder() calls are colocated here.
 */

@Builder
function heartRateCard(p: PluginParams) {
  Column({ space: 2 }) {
    Text(p.title)
      .fontSize(10)
      .fontColor(K.TEXT_DIM)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    Row({ space: 2 }) {
      Text(p.value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(p.accent)
      Text(p.unit)
        .fontSize(8)
        .fontColor(K.TEXT_FAINT)
        .margin({ top: 6 })
    }
    .alignItems(VerticalAlign.Center)
  }
  .width('100%')
  .height('100%')
  .justifyContent(FlexAlign.Center)
}

@Builder
function stepsCard(p: PluginParams) {
  Column({ space: 2 }) {
    Text(p.title)
      .fontSize(10)
      .fontColor(K.TEXT_DIM)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(p.value)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .fontColor(p.accent)
    Text(p.unit)
      .fontSize(8)
      .fontColor(K.TEXT_FAINT)
  }
  .width('100%')
  .height('100%')
  .justifyContent(FlexAlign.Center)
}

@Builder
function batteryCard(p: PluginParams) {
  Column({ space: 3 }) {
    Text(p.title)
      .fontSize(10)
      .fontColor(K.TEXT_DIM)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(p.value + p.unit)
      .fontSize(16)
      .fontWeight(FontWeight.Bold)
      .fontColor(p.accent)
    Progress({ value: Number.parseFloat(p.value), total: 100, type: ProgressType.Linear })
      .width('62%')
      .height(3)
      .color(p.accent)
  }
  .width('100%')
  .height('100%')
  .justifyContent(FlexAlign.Center)
}

@Builder
function weatherCard(p: PluginParams) {
  Column({ space: 2 }) {
    Text(p.title)
      .fontSize(10)
      .fontColor(K.TEXT_DIM)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
    Text(p.value + p.unit)
      .fontSize(17)
      .fontWeight(FontWeight.Bold)
      .fontColor(p.accent)
  }
  .width('100%')
  .height('100%')
  .justifyContent(FlexAlign.Center)
}

export const WB_HEART: WrappedBuilder<[PluginParams]> = wrapBuilder<[PluginParams]>(heartRateCard);
export const WB_STEPS: WrappedBuilder<[PluginParams]> = wrapBuilder<[PluginParams]>(stepsCard);
export const WB_BATTERY: WrappedBuilder<[PluginParams]> = wrapBuilder<[PluginParams]>(batteryCard);
export const WB_WEATHER: WrappedBuilder<[PluginParams]> = wrapBuilder<[PluginParams]>(weatherCard);

/** key -> builder. The dynamic-resolution surface: hosts hold a string, never a component. */
export const REGISTRY: Map<string, WrappedBuilder<[PluginParams]>> =
  new Map<string, WrappedBuilder<[PluginParams]>>([
    [K.PLUGIN_HEART, WB_HEART],
    [K.PLUGIN_STEPS, WB_STEPS],
    [K.PLUGIN_BATTERY, WB_BATTERY],
    [K.PLUGIN_WEATHER, WB_WEATHER]
  ]);

/** Returns undefined for an unknown key; callers render their own unmapped state. */
export function resolvePlugin(key: string): WrappedBuilder<[PluginParams]> | undefined {
  return REGISTRY.get(key);
}
