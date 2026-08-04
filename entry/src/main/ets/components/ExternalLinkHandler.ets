import { common, Want, bundleManager } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { K } from '../model/Constants';

/**
 * Deep-link triggers, and an honest report of what this device can actually open.
 *
 * A watch ships no browser: on the wearable image nothing declares a skill for http/https, so an
 * https link matches no ability and cannot open. That is a property of the DEVICE, not of this
 * app — `aa start -U https://...` fails the same way from a shell. No permission changes it;
 * ohos.permission.INTERNET gates this process opening its own sockets (@ohos.net.*), and appears
 * nowhere in UIAbilityContext or Hyperlink.
 *
 * So rather than fail silently, every link is probed with bundleManager.canOpenLink() first and
 * the result is shown before the user taps. The custom hwplugin:// scheme resolves to our own
 * EntryAbility and works on a watch; the https link does not.
 */
@Component
export struct ExternalLinkHandler {
  @Prop pluginKey: string;

  /**
   * This component is a DESCENDANT of the detail NavDestination, not a direct child, so nothing
   * hands it the stack. @Consume reaches Index's @Provide across any depth — including across
   * the NavDestination boundary, because the whole Navigation subtree is built from Index's own
   * @Builder and so lives in Index's component tree.
   *
   * The SDK alternative is this.queryNavigationInfo()?.pathStack (BaseCustomComponent, so it is
   * callable from any @Component). @Consume is preferred here: it is resolved at build time and
   * cannot be undefined, whereas queryNavigationInfo() returns NavigationInfo | undefined and
   * has to be null-checked at every call site.
   *
   * NOTE: this.queryNavDestinationInfo() does NOT work for this — NavDestinationInfo carries
   * navigationId/name/state/index/param, but no pathStack.
   */
  @Consume navStack: NavPathStack;

  @State lastMessage: string = '';
  @State lastOk: boolean = true;
  @State selfOpenable: boolean = false;
  @State extOpenable: boolean = false;
  @State probed: boolean = false;

  aboutToAppear(): void {
    this.selfOpenable = ExternalLinkHandler.canOpen(K.SELF_SCHEME + this.pluginKey);
    this.extOpenable = ExternalLinkHandler.canOpen(K.EXT_URL);
    this.probed = true;
  }

  /**
   * Ask the system whether any installed ability can handle this link.
   *
   * Needs no permission, but every scheme tested must be listed in module.json5's querySchemes
   * or this throws 17700056. Its syscap (BundleManager.BundleFramework.Core) is present on
   * wearable, so it is usable here.
   */
  private static canOpen(link: string): boolean {
    try {
      return bundleManager.canOpenLink(link);
    } catch (e) {
      const err = e as BusinessError;
      // 17700055: malformed link. 17700056: scheme missing from querySchemes.
      console.error(`[ExternalLinkHandler] canOpenLink(${link}) failed ${err.code}: ${err.message}`);
      return false;
    }
  }

  /**
   * openLink is @stagemodelonly and needs a UIAbilityContext; getHostContext() is typed as
   * Context | undefined, so the cast is required.
   */
  private ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  /**
   * Our own scheme, declared in EntryAbility's skills block. This is the one link guaranteed to
   * resolve on a watch, because it needs no browser — the target is this app.
   */
  private openSelf(): void {
    this.ctx().openLink(K.SELF_SCHEME + this.pluginKey, { appLinkingOnly: false })
      .then(() => {
        this.lastOk = true;
        this.lastMessage = 'deep link opened';
      })
      .catch((e: BusinessError) => {
        this.lastOk = false;
        this.lastMessage = `self-link failed (${e.code})`;
      });
  }

  /**
   * An external https URL. Expected to fail on a watch.
   *
   * hideFailureTipDialog is deliberately left at its default of false, so the system shows its
   * own "no app can open this" dialog. Setting it true is what makes a failed tap look like
   * nothing happened at all.
   */
  private openExternal(): void {
    this.ctx().openLink(K.EXT_URL, { appLinkingOnly: false })
      .then(() => {
        this.lastOk = true;
        this.lastMessage = 'browser opened';
      })
      .catch((e: BusinessError) => {
        console.info(`[ExternalLinkHandler] openLink rejected ${e.code}, trying implicit Want`);
        this.fallbackStartAbility();
      });
  }

  /** An implicit Want. Also rejects on no-match, so failure stays observable. */
  private fallbackStartAbility(): void {
    const want: Want = {
      action: K.ACTION_VIEW_DATA,
      entities: [K.ENTITY_BROWSABLE],
      uri: K.EXT_URL
    };
    this.ctx().startAbility(want)
      .then(() => {
        this.lastOk = true;
        this.lastMessage = 'opened via Want';
      })
      .catch((e: BusinessError) => {
        // 16000019 is the expected watch outcome: no browser is installed. Delegation is out of
        // road here, so render the page ourselves rather than dead-end on a failure message.
        console.info(`[ExternalLinkHandler] startAbility rejected ${e.code}, using in-app viewer`);
        this.openInAppViewer();
      });
  }

  /**
   * Render the page in-process with the ArkWeb engine, which the watch has even though it has no
   * browser app. This is the only path that actually opens an external URL here.
   */
  private openInAppViewer(): void {
    // pushPath is synchronous and returns void — it neither throws nor rejects, so there is
    // nothing to catch here. The viewer needs no param.
    this.navStack.pushPath({ name: K.NAV_WEBVIEW, param: null });
    this.lastOk = true;
    this.lastMessage = 'opened in in-app viewer';
  }

  build() {
    Column({ space: 6 }) {
      Text('DEEP LINKS')
        .fontSize(8)
        .fontColor(K.TEXT_FAINT)
        .letterSpacing(1)
      Hyperlink(K.SELF_SCHEME + this.pluginKey, 'Hyperlink → this app')
        .color(K.ACCENT)

      Button('Deep-link into app')
        .fontSize(11)
        .height(28)
        .width('100%')
        .backgroundColor(K.SLOT_BG)
        .fontColor(K.ACCENT)
        .onClick(() => {
          this.openSelf();
        })

      // Always enabled: when no browser exists the tap still opens the page, in-app.
      Button(this.extOpenable ? 'Open external URL' : 'Open docs (in-app)')
        .fontSize(11)
        .height(28)
        .width('100%')
        .backgroundColor(K.SLOT_BG)
        .fontColor(K.BEZEL_COLOR)
        .onClick(() => {
          this.openExternal();
        })

      // The probe result, shown before the user taps anything.
      if (this.probed) {
        Column({ space: 2 }) {
          this.Probe({ scheme: 'hwplugin://', ok: this.selfOpenable })
          this.Probe({ scheme: 'https://', ok: this.extOpenable })
        }
      }

      if (this.lastMessage.length > 0) {
        Text(this.lastMessage)
          .fontSize(8)
          .fontColor(this.lastOk ? K.TEXT_DIM : K.ERROR)
          .maxLines(2)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  /** One object parameter, so ets-loader defers the reads and the row tracks the probe state. */
  @Builder
  Probe(p: ProbeRow) {
    Row({ space: 4 }) {
      Text(p.scheme)
        .fontSize(8)
        .fontColor(K.TEXT_FAINT)
      Text(p.ok ? 'handler found' : 'no handler')
        .fontSize(8)
        .fontColor(p.ok ? '#4AE290' : K.ERROR)
    }
  }
}

/** One canOpenLink probe result. An interface so the @Builder takes an object literal. */
interface ProbeRow {
  scheme: string;
  ok: boolean;
}
