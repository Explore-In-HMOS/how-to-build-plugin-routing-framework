import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { K } from '../model/Constants';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      // The watch face is drawn on black; letting the system flip it to light would invert
      // the bezel text against its own background.
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    this.route(want);
  }

  /** Cold launch arrives at onCreate; a launch while already running lands here instead. */
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onNewWant');
    this.route(want);
  }

  /**
   * Receive hwplugin://route/detail?key=<pluginKey> and hand the key to Index via AppStorage.
   *
   * This is what makes the deep-link path observable on a watch: an https link needs a browser
   * that may not be installed, but this scheme is declared in our own skills block, so it always
   * resolves and always does something visible.
   */
  private route(want: Want): void {
    const uri: string | undefined = want.uri;
    if (uri === undefined) {
      return;
    }
    const key: string = EntryAbility.queryParam(uri, 'key');
    if (key.length === 0) {
      return;
    }
    hilog.info(DOMAIN, 'testTag', 'deep link key: %{public}s', key);
    AppStorage.setOrCreate<string>(K.AS_DEEPLINK, key);
  }

  /**
   * Read one query parameter out of a URI.
   *
   * This ability is exported, so the URI is attacker-controlled: the value has to terminate at
   * the next '&' rather than swallowing the rest of the query string, and it has to be matched
   * as a whole parameter name so that '?otherkey=x' does not read as 'key=x'.
   */
  private static queryParam(uri: string, name: string): string {
    const q: number = uri.indexOf('?');
    if (q < 0) {
      return '';
    }
    const pairs: Array<string> = uri.substring(q + 1).split('&');
    for (let i = 0; i < pairs.length; i++) {
      const eq: number = pairs[i].indexOf('=');
      if (eq < 0) {
        continue;
      }
      if (pairs[i].substring(0, eq) === name) {
        try {
          return decodeURIComponent(pairs[i].substring(eq + 1));
        } catch (e) {
          // Malformed percent-encoding: treat as absent rather than propagating a throw.
          return '';
        }
      }
    }
    return '';
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent(K.PAGE_INDEX, (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
