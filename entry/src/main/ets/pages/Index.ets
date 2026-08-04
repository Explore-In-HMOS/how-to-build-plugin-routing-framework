import { FrameworkViewModel } from '../viewmodel/FrameworkViewModel';
import { RingGeometry, RingLayout, PluginDescriptor, DetailRouteParams } from '../model/PluginModel';
import { K } from '../model/Constants';
import { HeaderComponent } from '../components/HeaderComponent';
import { CurvedTextBezel } from '../components/CurvedTextBezel';
import { PluginSlotContainer } from '../components/PluginSlotContainer';
import { DetailContent } from '../components/DetailContent';
import { WebViewContent } from '../components/WebViewContent';

/**
 * The only @Entry page in the app, and the only thing windowStage.loadContent() names.
 *
 * It owns the NavPathStack and hosts the Navigation. The home face is the Navigation's navBar
 * content, and detail/webview are NavDestinations rather than pages.
 */
@Entry
@Component
struct Index {
  /**
   * The single source of truth for routing.
   *
   * @Provide, so any descendant — including ExternalLinkHandler, nested inside the detail
   * NavDestination — can @Consume it without being handed it down through props. The Navigation
   * subtree is built by this component's own @Builder, so it is part of this component's tree
   * and the provide/consume link resolves across the NavDestination boundary.
   *
   * Matched by PROPERTY NAME, with no alias. Passing an alias equal to the property name —
   * @Provide('navStack') navStack — registers the same key twice and throws at runtime:
   * "duplicate @Provide property with name navStack", which fails the whole page build and
   * renders a blank screen.
   */
  @Provide navStack: NavPathStack = new NavPathStack();

  @State geo: RingGeometry = new RingGeometry();
  @State layout: RingLayout = new RingLayout();
  @State plugins: Array<PluginDescriptor> = [];
  @State selected: number = -1;

  /** Set by EntryAbility when the app is opened via hwplugin://route/detail?key=... */
  @StorageLink(K.AS_DEEPLINK) @Watch('onDeepLink') deepLinkKey: string = '';

  aboutToAppear(): void {
    this.plugins = FrameworkViewModel.defaultPlugins();
    this.geo = FrameworkViewModel.readGeometry(this.getUIContext());
    this.layout = FrameworkViewModel.computeRing(this.geo, this.plugins.length);
  }

  /**
   * A deep link can arrive while the detail destination is already open: this component hosts the
   * Navigation and never leaves the tree, so its @StorageLink keeps firing regardless of what is
   * on top of the stack.
   */
  private onDeepLink(): void {
    const key: string = this.deepLinkKey;
    if (key.length === 0) {
      return;
    }
    // Consume it, so returning to the home face does not re-trigger the push.
    AppStorage.setOrCreate<string>(K.AS_DEEPLINK, '');
    for (let i = 0; i < this.plugins.length; i++) {
      if (this.plugins[i].key === key) {
        this.openDetail(this.plugins[i], true);
        return;
      }
    }
    console.info(`[Index] deep link for unknown plugin key: ${key}`);
  }

  /**
   * @param retarget a detail destination may already be open (only the deep-link path can hit
   *        that). Drop it before pushing rather than stacking a second one.
   */
  private openDetail(d: PluginDescriptor, retarget: boolean): void {
    const params: DetailRouteParams = {
      key: d.key,
      label: d.label,
      value: d.value,
      unit: d.unit,
      accent: d.accent
    };
    if (retarget) {
      // NOT LaunchMode.MOVE_TO_TOP_SINGLETON: that REUSES the live instance, so DetailContent's
      // aboutToAppear would not re-run and it would keep rendering the previously routed plugin.
      // removeByName destroys any existing instance, so the push below constructs a fresh one
      // with the new param.
      this.navStack.removeByName(K.NAV_DETAIL);
    }
    // pushPath returns void and does not throw: destinations are resolved by name against the
    // builder, so there is no url to mistype and nothing to catch.
    this.navStack.pushPath({ name: K.NAV_DETAIL, param: params });
  }

  /**
   * Still needed for the COLD-LAUNCH deep link: EntryAbility.onCreate publishes the key before
   * this page exists, so @Watch never fires for it (it reports changes, not the initial value).
   * A warm deep link arrives through @Watch instead, and by then the key has been consumed so
   * this is a no-op.
   */
  onPageShow(): void {
    if (this.deepLinkKey.length > 0) {
      this.onDeepLink();
    }
  }

  /**
   * Maps a stack entry name to its component.
   *
   * The param is typed as Object rather than unknown. navigation.d.ts:3212 declares the builder's
   * param as unknown, but ArkTS rejects unknown in first-party code under arkts-no-any-unknown
   * (error 10605008), so the SDK's own declared type cannot be written here. Object is assignable
   * to that parameter position, and each branch casts to whatever it pushed.
   */
  @Builder
  destinationMap(name: string, param: Object) {
    if (name === K.NAV_DETAIL) {
      DetailContent({ params: param as DetailRouteParams })
    } else if (name === K.NAV_WEBVIEW) {
      WebViewContent()
    }
  }

  build() {
    // On a 233vp round panel there is no room for a title bar, and Stack mode keeps this from
    // ever splitting into a two-column layout.
    Navigation(this.navStack) {
      this.HomeFace()
    }
    .navDestination(this.destinationMap)
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .hideToolBar(true)
    .backgroundColor(K.FACE_BG)
    .width('100%')
    .height('100%')
  }

  /** The home face: the Navigation's navBar content, i.e. what shows at stack depth 0. */
  @Builder
  HomeFace() {
    Stack() {
      CurvedTextBezel({
        topText: K.BEZEL_TOP,
        bottomText: K.BEZEL_BOTTOM,
        bezelRadiusVp: this.geo.bezelRadiusVp,
        accent: K.ACCENT
      })

      HeaderComponent({
        title: 'Plugin Router',
        subtitle: `${Math.round(this.geo.widthVp)} x ${Math.round(this.geo.heightVp)} vp`,
        isRound: this.geo.isRound,
        pluginCount: this.plugins.length,
        hubSizeVp: this.layout.hubSizeVp
      })

      // Iterates the plugins rather than the ring slots so the key can be the plugin's own id.
      // Keying by position instead would tie each node's identity to where it sits, so a
      // reordered ring would rebuild every node rather than move them — which is what
      // @performance/foreach-index-check warns about.
      //
      // Positioned children are laid out against this Stack's own box, so cx/cy must come from
      // the same space — the Stack is full-bleed and the geometry is the display's.
      ForEach(this.plugins, (d: PluginDescriptor, index: number) => {
        if (index < this.layout.slots.length) {
          Column() {
            PluginSlotContainer({
              pluginKey: d.key,
              title: d.label,
              value: d.value,
              unit: d.unit,
              accent: d.accent,
              slotHeightVp: this.layout.slots[index].sizeVp,
              slotWidthVp: this.layout.slots[index].sizeVp,
              showChrome: true
            })
          }
          .position({
            x: this.layout.slots[index].leftVp,
            y: this.layout.slots[index].topVp
          })
          .scale(this.selected === index
            ? { x: 0.92, y: 0.92 }
            : { x: 1.0, y: 1.0 })
          .animation({ duration: 120, curve: Curve.EaseOut })
          .onClick(() => {
            this.selected = index;
            this.openDetail(d, false);
          })
        }
      }, (d: PluginDescriptor, index: number) => d.key)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(K.FACE_BG)
  }
}
