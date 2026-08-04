import { PluginComponentTemplate } from '@kit.ArkUI';
import { Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { K } from '../model/Constants';
import { DetailRouteParams } from '../model/PluginModel';
import { FrameworkViewModel } from '../viewmodel/FrameworkViewModel';
import { PluginHostContainer } from './PluginSlotContainer';
import { ExternalLinkHandler } from './ExternalLinkHandler';

/** One diagnostic key/value row. An interface so the call site can pass an object literal. */
interface StatRow {
  k: string;
  v: string;
}

/**
 * The detail destination. A plain @Component, NOT an @Entry page: it is reached through the
 * NavPathStack and rendered by Index's navDestination builder, so it must not appear in
 * main_pages.json (a listed file with no @Entry is build error 10905402).
 *
 * The param arrives as a constructor property, so it is type-checked at the call site rather
 * than cast from a bare Object.
 */
@Component
export struct DetailContent {
  /** Passed by Index's navDestination builder from the NavPathInfo it pushed. */
  @Prop params: DetailRouteParams;

  /** The stack Index @Provides. Needed for the Back button. */
  @Consume navStack: NavPathStack;

  @State stackDepth: number = 0;
  @State pcStatus: string = 'probing…';
  @State embedStatus: string = '';
  @State embedFailed: boolean = false;

  private embedWant: Want = {
    bundleName: K.SELF_BUNDLE,
    abilityName: K.EMBED_ABILITY
  };

  aboutToAppear(): void {
    // Re-runs on every deep-link re-target, because Index removes the old instance before
    // pushing rather than reusing it via a singleton LaunchMode. So params is never stale.
    this.stackDepth = this.navStack.size();
    FrameworkViewModel.probePluginTemplate(this.params.key)
      .then((t: PluginComponentTemplate | undefined) => {
        this.pcStatus = FrameworkViewModel.describeTemplate(t);
      });
  }

  build() {
    // NavDestination is the root: it is what the Navigation stack renders. On a round 233vp
    // panel the system title bar and its back button have nowhere to go, so both are hidden and
    // the existing in-content Back button drives the stack instead.
    NavDestination() {
      Scroll() {
        Column({ space: 10 }) {
          Column({ space: 2 }) {
            Text(this.params.label)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.params.accent)
            Text(this.params.key)
              .fontSize(8)
              .fontColor(K.TEXT_FAINT)
          }
          .margin({ top: 42 })

          this.Row2({ k: 'route', v: `depth ${this.stackDepth}` })
          this.Row2({ k: 'pluginComponent', v: this.pcStatus })

          Text('NODE CONTAINER HOST')
            .fontSize(8)
            .fontColor(K.TEXT_FAINT)
            .letterSpacing(1)

          PluginHostContainer({
            pluginKey: this.params.key,
            title: this.params.label,
            value: this.params.value,
            unit: this.params.unit,
            accent: this.params.accent,
            hostHeightVp: 62
          })

          Text('EMBEDDED (CROSS-PROCESS)')
            .fontSize(8)
            .fontColor(K.TEXT_FAINT)
            .letterSpacing(1)

          this.EmbeddedSection()

          ExternalLinkHandler({ pluginKey: this.params.key })

          Button('Back')
            .fontSize(11)
            .height(30)
            .width('60%')
            .backgroundColor(K.SLOT_BG)
            .fontColor(K.BEZEL_COLOR)
            .onClick(() => {
              // No argument on purpose: pop(result) selects the pop(result: Object, animated?)
              // overload and fires the pushPath onPop callback.
              this.navStack.pop();
            })
            .margin({ bottom: 40 })
        }
        .width('76%')
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .hideTitleBar(true)
    // The Navigation-native way to animate a destination. The older page-stack transition
    // decorator does not apply here: it is typed against page-stack operations, which Navigation
    // never emits, so it would still compile inside a NavDestination and simply never fire —
    // a silently dead block no build warning would catch.
    .systemTransition(NavigationSystemTransitionType.SLIDE_RIGHT)
    .backgroundColor(K.FACE_BG)
  }

  /**
   * EmbeddedComponent renders here only where it can actually work.
   *
   * It compiles and installs on a watch, but its provider ability is device-gated to
   * PCs/2-in-1s and tablets and it needs multi-process permissions the ROM does not grant, so on
   * a watch it fails at runtime with onError(1011) rather than at build time. The probe keeps
   * that from being a visible dead panel; onError stays as the backstop for anything the probe
   * misjudges. EmbeddedComponent supports no universal events — onTerminated and onError are the
   * entire callback surface — and it needs an explicit size, since constraintSize/aspectRatio/
   * layoutWeight are all ignored on it.
   */
  @Builder
  EmbeddedSection() {
    if (FrameworkViewModel.embeddedSupported() && !this.embedFailed) {
      Column() {
        EmbeddedComponent(this.embedWant, EmbeddedType.EMBEDDED_UI_EXTENSION)
          .width('100%')
          .height(70)
          .onTerminated((info: TerminationInfo) => {
            // info.want is undefined when the provider used terminateSelf() rather than
            // terminateSelfWithResult().
            this.embedStatus = `terminated code=${info.code}`;
          })
          .onError((err: BusinessError) => {
            // 1011: the UIExtension ability could not start — i.e. unsupported device.
            this.embedStatus = `error ${err.code}`;
            this.embedFailed = true;
          })
      }
      .width('100%')
      .height(70)
      .backgroundColor(K.SLOT_BG)
      .borderRadius(12)
      .clip(true)
    } else {
      Column({ space: 3 }) {
        Text('in-process fallback')
          .fontSize(9)
          .fontColor(K.TEXT_DIM)
        Text(this.embedStatus.length > 0
          ? this.embedStatus
          : 'cross-process UI is unavailable on wearable')
          .fontSize(7)
          .fontColor(K.TEXT_FAINT)
          .maxLines(2)
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .height(70)
      .justifyContent(FlexAlign.Center)
      .backgroundColor(K.SLOT_BG)
      .borderRadius(12)
      .border({ width: 1, color: '#2E2E2E', style: BorderStyle.Dashed })
    }
  }

  /**
   * Takes ONE object parameter on purpose. A @Builder with by-value scalar params is generated
   * as a bare call whose arguments are read once at initial render, so a later async change to
   * pcStatus would never repaint the row. The single-object form makes ets-loader emit a
   * parameter proxy, which defers each read into the builder's own update lambdas.
   */
  @Builder
  Row2(p: StatRow) {
    Row() {
      Text(p.k)
        .fontSize(9)
        .fontColor(K.TEXT_FAINT)
      Blank()
      Text(p.v)
        .fontSize(9)
        .fontColor(K.TEXT_DIM)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 5, bottom: 5 })
    .backgroundColor(K.SLOT_BG)
    .borderRadius(8)
  }
}
