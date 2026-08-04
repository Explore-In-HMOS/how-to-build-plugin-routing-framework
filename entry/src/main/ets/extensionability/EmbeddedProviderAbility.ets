import { EmbeddedUIExtensionAbility, UIExtensionContentSession, Want } from '@kit.AbilityKit';
import { uiExtension, window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { K } from '../model/Constants';

const TAG: string = '[EmbeddedProviderAbility]';

/**
 * The provider side of EmbeddedComponent, and the app's only reachable use of uiExtension.
 *
 * UIExtensionComponent — the host-side half of the uiExtension story — cannot be used at all:
 * its ets-loader registry entry carries "systemApi": true, its .d.ts is stripped from the public
 * SDK (component/index-full.d.ts still references the missing file), and bundleManager's
 * ExtensionAbilityType enum omits value 12 ("UI") entirely. Naming it is `Cannot find name`.
 *
 * The @ohos.arkui.uiExtension namespace itself, however, carries no @systemapi. The only way to
 * obtain a WindowProxy is from inside a UIExtensionAbility's own session — which is exactly
 * where this class sits. So the host extension surface is genuinely exercised here, from the
 * provider side, via getUIExtensionWindowProxy().
 *
 * This ability must live in this bundle: an EmbeddedUIExtensionAbility can only be started by a
 * UIAbility of the same application, so the demo stays self-contained. On a wearable it is
 * packaged but never started — see FrameworkViewModel.embeddedSupported().
 */
export default class EmbeddedProviderAbility extends EmbeddedUIExtensionAbility {
  onSessionCreate(want: Want, session: UIExtensionContentSession): void {
    this.describeHostWindow(session);

    // A separate process: no AppStorage, singletons, or module state are shared with the host,
    // so the session is handed to the page through this LocalStorage instead.
    const param: Record<string, UIExtensionContentSession> = { 'session': session };
    const storage: LocalStorage = new LocalStorage(param);
    try {
      session.loadContent(K.PAGE_EMBEDDED_PROVIDER, storage);
    } catch (e) {
      const err = e as BusinessError;
      console.error(`${TAG} loadContent failed ${err.code}: ${err.message}`);
    }
  }

  /**
   * Read the host window through the uiExtension proxy and track its geometry.
   *
   * getUIExtensionWindowProxy throws BusinessError 16000050 on internal error, so it is guarded
   * rather than assumed: an unusable proxy must not take the session down with it.
   */
  private describeHostWindow(session: UIExtensionContentSession): void {
    try {
      const proxy: uiExtension.WindowProxy = session.getUIExtensionWindowProxy();
      const props: uiExtension.WindowProxyProperties = proxy.properties;
      console.info(`${TAG} host window rect: ${JSON.stringify(props.uiExtensionHostWindowProxyRect)}`);

      proxy.on('windowSizeChange', (size: window.Size) => {
        console.info(`${TAG} host resized: ${size.width}x${size.height}`);
      });
    } catch (e) {
      const err = e as BusinessError;
      console.error(`${TAG} window proxy unavailable ${err.code}: ${err.message}`);
    }
  }

  onSessionDestroy(session: UIExtensionContentSession): void {
    console.info(`${TAG} onSessionDestroy`);
  }

  onForeground(): void {
    console.info(`${TAG} onForeground`);
  }

  onBackground(): void {
    console.info(`${TAG} onBackground`);
  }
}
