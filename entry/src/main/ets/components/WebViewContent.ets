import { webview } from '@kit.ArkWeb';
import { K } from '../model/Constants';

/**
 * In-app viewer for an external URL. A plain @Component wrapped in NavDestination, not an @Entry
 * page — it is reached through the NavPathStack, so it is absent from main_pages.json.
 *
 * This is what actually opens a link on a watch. Delegating — openLink, startAbility with an
 * implicit Want, or Hyperlink — asks the system to find another app that declares an http/https
 * skill, and the wearable image ships no browser, so nothing matches and the tap does nothing.
 *
 * The ArkWeb ENGINE is present even though a browser app is not (SystemCapability.Web.Webview.Core
 * is in the wearable profile, and com.huawei.hmos.arkwebcore is installed), so the page can be
 * rendered here instead. Doing so makes the fetch happen in THIS process, which is why the module
 * needs ohos.permission.INTERNET — and why that permission does nothing for the delegating paths.
 */
@Component
export struct WebViewContent {
  /** The stack Index @Provides. Needed for the Close button. */
  @Consume navStack: NavPathStack;

  private controller: webview.WebviewController = new webview.WebviewController();
  @State status: string = 'loading…';
  @State failed: boolean = false;
  @State progress: number = 0;

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        Column() {
          Web({ src: K.EXT_URL, controller: this.controller })
            .width('100%')
            .layoutWeight(1)
            // A watch panel is ~233vp wide; desktop pages need to be zoomed out to be legible.
            .zoomAccess(true)
            .horizontalScrollBarAccess(false)
            .darkMode(WebDarkMode.On)
            .forceDarkAccess(true)
            .onPageBegin(() => {
              this.status = 'loading…';
              this.failed = false;
            })
            .onProgressChange((e: OnProgressChangeEvent) => {
              this.progress = e.newProgress;
            })
            .onPageEnd(() => {
              this.status = 'loaded';
            })
            .onErrorReceive((e: OnErrorReceiveEvent) => {
              // Fires per failed sub-resource too, so only the main frame's failure is fatal.
              if (e.request.isMainFrame()) {
                this.failed = true;
                this.status = `failed: ${e.error.getErrorInfo()}`;
              }
            })
        }
        .width('100%')
        .height('100%')

        // Status chip, overlaid so the page gets the whole panel.
        if (this.status !== 'loaded' || this.failed) {
          Text(this.status)
            .fontSize(9)
            .fontColor(this.failed ? K.ERROR : K.TEXT_DIM)
            .backgroundColor('#CC000000')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(8)
            .maxLines(2)
            .margin({ top: 30 })
        }

        Button('Close')
          .fontSize(10)
          .height(26)
          .backgroundColor('#CC1A1A1A')
          .fontColor(K.BEZEL_COLOR)
          .position({ x: '35%', y: '86%' })
          .onClick(() => {
            // pop() returns NavPathInfo | undefined rather than throwing, so there is nothing
            // to try/catch here.
            this.navStack.pop();
          })
      }
      .width('100%')
      .height('100%')
    }
    .hideTitleBar(true)
    // Matches DetailContent, so both destinations enter the same way.
    .systemTransition(NavigationSystemTransitionType.SLIDE_RIGHT)
    .backgroundColor(K.FACE_BG)
  }
}
