import { UIExtensionContentSession } from '@kit.AbilityKit';
import { K } from '../model/Constants';

/**
 * The UI rendered inside the embedded (cross-process) session.
 *
 * Loaded by EmbeddedProviderAbility into the host's EmbeddedComponent. It runs in the provider's
 * process and shares no state with the host page, so the session arrives through the LocalStorage
 * that the ability passes to session.loadContent().
 *
 * useSharedStorage is how that storage is reached. Binding @Entry to a module-scoped
 * `new LocalStorage()` instead would silently bind to a DIFFERENT, empty store: the session
 * would read back undefined and the Close button would be a dead no-op. getSharedLocalStorage()
 * is used over the LocalStorage.getShared() static, which is deprecated since API 18.
 */
@Entry({ useSharedStorage: true })
@Component
struct EmbeddedProviderPage {
  @State private status: string = '';
  private session: UIExtensionContentSession | undefined = undefined;

  aboutToAppear(): void {
    const shared: LocalStorage | undefined = this.getUIContext().getSharedLocalStorage();
    if (shared === undefined) {
      this.status = 'no shared storage';
      return;
    }
    this.session = shared.get<UIExtensionContentSession>('session');
    if (this.session === undefined) {
      this.status = 'no session';
    }
  }

  build() {
    Column({ space: 4 }) {
      Text('Provider process')
        .fontSize(11)
        .fontColor(K.ACCENT)
      Text('rendered cross-process')
        .fontSize(8)
        .fontColor(K.TEXT_FAINT)

      Button('Close')
        .fontSize(9)
        .height(22)
        .enabled(this.session !== undefined)
        .backgroundColor(K.SLOT_BG)
        .fontColor(K.BEZEL_COLOR)
        .onClick(() => {
          this.session?.terminateSelfWithResult({
            resultCode: 1,
            want: {
              bundleName: K.SELF_BUNDLE,
              abilityName: K.EMBED_ABILITY
            }
          });
        })

      if (this.status.length > 0) {
        Text(this.status)
          .fontSize(7)
          .fontColor(K.ERROR)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#101010')
  }
}
