import { K } from '../model/Constants';

/** One status chip. An interface so the @Builder can take it as a single object parameter. */
interface ChipSpec {
  label: string;
  color: string;
}

/**
 * The centre hub of the watch face.
 *
 * Sized by the caller from the solved ring layout, so it occupies exactly the space the widgets
 * leave free and can never reach either the curved edge or a widget. Purely presentational —
 * all measurement happens in FrameworkViewModel.
 */
@Component
export struct HeaderComponent {
  @Prop title: string;
  @Prop subtitle: string;
  @Prop isRound: boolean;
  @Prop pluginCount: number;
  @Prop hubSizeVp: number;

  build() {
    // Every size here is budgeted against hubSizeVp, which the ring solver leaves free — about
    // 72vp on a 466px watch. At 15fp on one line the title ellipsised to "Plugin…" and the
    // second chip was clipped, so the title wraps to two lines and the chips stay terse.
    Column({ space: 2 }) {
      Text(this.title)
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(K.BEZEL_COLOR)
        .maxLines(2)
        .textAlign(TextAlign.Center)
        .lineHeight(13)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.subtitle)
        .fontSize(8)
        .fontColor(K.TEXT_DIM)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: 3 }) {
        this.Chip({
          label: this.isRound ? 'ROUND' : 'RECT',
          color: this.isRound ? K.ACCENT : K.TEXT_FAINT
        })
        this.Chip({ label: `x${this.pluginCount}`, color: K.TEXT_FAINT })
      }
      .margin({ top: 1 })
    }
    .width(this.hubSizeVp)
    .height(this.hubSizeVp)
    .justifyContent(FlexAlign.Center)
    .padding(4)
    // hubSizeVp is solved from the ring, so on a dense ring or a small panel it can shrink to
    // very little. Clip rather than let the header spill out over the widgets.
    .clip(true)
  }

  /**
   * One object parameter, not two scalars: a @Builder with by-value params is generated as a
   * bare call whose arguments are read once at initial render and can never repaint. These
   * inputs happen to be settled before the first build today, but the object form makes
   * ets-loader emit a parameter proxy so that stays true if they ever become live.
   */
  @Builder
  Chip(c: ChipSpec) {
    Text(c.label)
      .fontSize(7)
      .fontColor(c.color)
      .maxLines(1)
      .padding({ left: 4, right: 4, top: 1, bottom: 1 })
      .border({ width: 1, color: c.color, radius: 6 })
  }
}
