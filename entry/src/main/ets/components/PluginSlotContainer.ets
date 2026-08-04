import { BuilderNode, FrameNode, NodeContent, NodeController, UIContext } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { PluginParams } from '../model/PluginModel';
import { resolvePlugin } from '../plugins/PluginBuilders';
import { K } from '../model/Constants';

/**
 * The two component-injection mechanisms this framework offers.
 *
 *   PluginSlotContainer -> Content / ContentSlot / NodeContent / BuilderNode
 *   PluginHostContainer -> NodeContainer / NodeController
 *
 * Both take a plugin *key* and resolve it to a UI subtree at runtime. ContentSlot is the SDK's
 * own forward direction here — enums.d.ts deprecates XComponentType.NODE in favour of it.
 *
 * ContentSlot and NodeContainer are declared globally in component/*.d.ts; importing them is a
 * compile error. Content/NodeContent/BuilderNode/FrameNode/NodeController are real module
 * exports and must be imported.
 */

/**
 * A named injection point: wraps a child component tree and exposes a hole a plugin fills.
 */
@Component
export struct PluginSlotContainer {
  @Prop pluginKey: string;
  @Prop title: string;
  @Prop value: string;
  @Prop unit: string;
  @Prop accent: string;
  @Prop slotHeightVp: number;
  @Prop slotWidthVp: number;
  @Prop showChrome: boolean;

  private slot: NodeContent = new NodeContent();
  /**
   * Strong references, and not optional hygiene: NodeContent holds the FrameNode, but nothing
   * holds the BuilderNode. Drop these and the mounted subtree dies with them.
   */
  private nodes: Array<BuilderNode<[PluginParams]>> = [];
  @State resolved: boolean = false;

  aboutToAppear(): void {
    // getUIContext() has no UI instance to return before aboutToAppear.
    this.mount(this.getUIContext());
  }

  aboutToDisappear(): void {
    // Order matters: detach from the NodeContent before disposing the node that owns it.
    // NodeContent has no dispose() of its own — its whole surface is add/removeFrameNode.
    for (let i = 0; i < this.nodes.length; i++) {
      const node: BuilderNode<[PluginParams]> = this.nodes[i];
      const fn: FrameNode | null = node.getFrameNode();
      if (fn !== null) {
        this.slot.removeFrameNode(fn);
      }
      node.dispose();
    }
    this.nodes = [];
  }

  private mount(ui: UIContext): void {
    const wb: WrappedBuilder<[PluginParams]> | undefined = resolvePlugin(this.pluginKey);
    if (wb === undefined) {
      this.resolved = false;
      return;
    }

    const params: PluginParams = new PluginParams(this.title, this.value, this.unit, this.accent);
    const node: BuilderNode<[PluginParams]> = new BuilderNode<[PluginParams]>(ui);
    node.build(wb, params);

    const fn: FrameNode | null = node.getFrameNode();
    if (fn === null) {
      node.dispose();
      this.resolved = false;
      return;
    }

    try {
      // Hand the FrameNode over untouched: setting attributes on a BuilderNode's own
      // FrameNode is documented as undefined behaviour.
      this.slot.addFrameNode(fn);
      this.nodes.push(node);
      this.resolved = true;
    } catch (e) {
      // BusinessError 100025: the node already has a parent and cannot be adopted.
      const err = e as BusinessError;
      console.error(`[PluginSlotContainer] addFrameNode failed ${err.code}: ${err.message}`);
      node.dispose();
      this.resolved = false;
    }
  }

  build() {
    // ContentSlot takes no attributes and no children: ContentSlotAttribute is an empty class
    // that does not extend CommonMethod, and the component is registered as atomic. Size and
    // decorate it through this wrapper instead.
    Column() {
      if (this.resolved) {
        ContentSlot(this.slot)
      } else {
        Column({ space: 1 }) {
          Text('?')
            .fontSize(13)
            .fontColor(K.TEXT_FAINT)
          Text('unmapped')
            .fontSize(7)
            .fontColor(K.TEXT_FAINT)
        }
        .justifyContent(FlexAlign.Center)
        .height('100%')
      }
    }
    .width(this.slotWidthVp > 0 ? this.slotWidthVp : '100%')
    .height(this.slotHeightVp)
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.showChrome ? K.SLOT_BG : Color.Transparent)
    .borderRadius(this.showChrome ? this.slotHeightVp / 2 : 0)
    .border(this.showChrome
      ? { width: 1, color: '#2E2E2E' }
      : { width: 0, color: Color.Transparent })
    .clip(true)
  }
}

/**
 * Hosts a plugin subtree through a controller with a lifecycle.
 *
 * This is the shippable analogue of UIExtensionComponent, which cannot be used: it is registered
 * with "systemApi": true and its .d.ts is stripped from the public SDK, so naming it is a
 * `Cannot find name` at compile time. NodeController gives the same host-a-foreign-subtree shape,
 * and unlike ContentSlot, NodeContainerAttribute extends CommonMethod, so the host box can carry
 * size and gestures directly.
 */
export class PluginNodeController extends NodeController {
  private node: BuilderNode<[PluginParams]> | null = null;
  private key: string = '';
  private params: PluginParams;

  // ArkTS has no constructor parameter properties — fields are declared and assigned explicitly.
  constructor(key: string, params: PluginParams) {
    super();
    this.key = key;
    this.params = params;
  }

  makeNode(uiContext: UIContext): FrameNode | null {
    const wb: WrappedBuilder<[PluginParams]> | undefined = resolvePlugin(this.key);
    if (wb === undefined) {
      return null;
    }
    const n: BuilderNode<[PluginParams]> = new BuilderNode<[PluginParams]>(uiContext);
    n.build(wb, this.params);
    this.node = n;
    return n.getFrameNode();
  }

  refresh(params: PluginParams): void {
    this.params = params;
    this.node?.update(params);
  }

  release(): void {
    this.node?.dispose();
    this.node = null;
  }
}

/** The NodeContainer-based slot, used by DetailContent as the "extension host" panel. */
@Component
export struct PluginHostContainer {
  @Prop pluginKey: string;
  @Prop title: string;
  @Prop value: string;
  @Prop unit: string;
  @Prop accent: string;
  @Prop hostHeightVp: number;

  private controller: PluginNodeController | null = null;

  aboutToAppear(): void {
    this.controller = new PluginNodeController(
      this.pluginKey,
      new PluginParams(this.title, this.value, this.unit, this.accent));
  }

  aboutToDisappear(): void {
    this.controller?.release();
    this.controller = null;
  }

  build() {
    Column() {
      if (this.controller !== null) {
        NodeContainer(this.controller)
          .width('100%')
          .height(this.hostHeightVp)
      }
    }
    .width('100%')
    .height(this.hostHeightVp)
    .backgroundColor(K.SLOT_BG)
    .borderRadius(12)
    .clip(true)
  }
}
