import { K } from '../model/Constants';

/**
 * Text curved along the watch's circular bezel.
 *
 * There is no textPath in this SDK. `textPath` appears nowhere in component/*.d.ts and in none
 * of the ets-loader's registered components, so `TextPath(){}` will not compile; the hits a grep
 * finds live in the toolchain's bundled TypeScript browser-DOM lib (SVGTextPathElement) and are
 * unreachable from ArkTS. drawing.Font.getTextPath() is a decoy — it vectorises glyphs into an
 * outline Path at a flat (x, y), it does not bend a run along a curve. No ArcText / CurvedText /
 * drawTextOnPath equivalent exists either.
 *
 * So the curve is done here, per glyph, on a Canvas: measure each glyph's advance, convert arc
 * length to angle (theta = s / r), and rotate the canvas to each glyph's tangent before drawing.
 *
 * The ArcList / ArcSwiper family from the wearable's ArkUI.Circle syscap is not an alternative:
 * those are curved *layout* containers that place upright children on an arc; they do not rotate
 * glyphs to follow the tangent.
 */
@Component
export struct CurvedTextBezel {
  @Prop @Watch('redraw') topText: string;
  @Prop @Watch('redraw') bottomText: string;
  @Prop @Watch('redraw') bezelRadiusVp: number;
  @Prop @Watch('redraw') accent: string;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  /** Canvas is imperative: a @Prop change re-runs build() but never repaints. Hence @Watch. */
  private ready: boolean = false;

  private redraw(): void {
    if (this.ready) {
      this.paint();
    }
  }

  private paint(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = ctx.width;
    const h: number = ctx.height;
    if (w <= 0 || h <= 0) {
      return;
    }
    ctx.clearRect(0, 0, w, h);

    const cx: number = w / 2;
    const cy: number = h / 2;
    // Inside a Canvas, work in the canvas's own coordinate space rather than display px.
    const radius: number = this.bezelRadiusVp > 0
      ? this.bezelRadiusVp
      : Math.min(w, h) / 2 - K.BEZEL_MARGIN_VP - K.BEZEL_FONT_VP / 2;

    this.drawBezelRing(ctx, cx, cy, Math.min(w, h) / 2 - 1);
    this.drawArcText(this.topText, cx, cy, radius, 0, false, K.BEZEL_COLOR);
    this.drawArcText(this.bottomText, cx, cy, radius, Math.PI, true, K.BEZEL_DIM_COLOR);
    this.drawTicks(ctx, cx, cy, radius);
  }

  private drawBezelRing(ctx: CanvasRenderingContext2D, cx: number, cy: number, r: number): void {
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.lineWidth = 1;
    ctx.strokeStyle = '#242424';
    ctx.stroke();
  }

  /** Quarter markers, so the bezel reads as a bezel even before any text is set. */
  private drawTicks(ctx: CanvasRenderingContext2D, cx: number, cy: number, radius: number): void {
    for (let i = 0; i < 4; i++) {
      const phi: number = (Math.PI / 2) * i + Math.PI / 4;
      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(phi);
      ctx.translate(0, -radius);
      ctx.beginPath();
      ctx.moveTo(0, -3);
      ctx.lineTo(0, 3);
      ctx.lineWidth = 1;
      ctx.strokeStyle = this.accent;
      ctx.stroke();
      ctx.restore();
    }
  }

  /**
   * Lay `text` along the circle of radius `radius`, centred on clock angle `centrePhi`.
   *
   * phi is in radians, 0 = 12 o'clock, positive = clockwise — CanvasRenderer.rotate()'s own
   * convention, which is why the ring layout in FrameworkViewModel can share it.
   *
   * `flip` is for the bottom of the dial and must change TWO things together: the glyphs need an
   * extra rotate(PI) or they render upside-down, AND the run must advance with decreasing phi,
   * because at the bottom of the circle screen-left-to-right corresponds to 9 -> 6 -> 3 o'clock.
   * Applying only one of the two is the classic bug and yields mirrored-looking text.
   */
  private drawArcText(text: string, cx: number, cy: number, radius: number,
                      centrePhi: number, flip: boolean, color: string): void {
    if (text.length === 0 || radius <= 0) {
      return;
    }
    const ctx: CanvasRenderingContext2D = this.ctx;

    // font must be set BEFORE measuring, or the measurements describe the default
    // "normal normal 14px sans-serif" and the spacing is subtly, convincingly wrong.
    ctx.font = `normal bold ${K.BEZEL_FONT_VP}px sans-serif`;
    ctx.fillStyle = color;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';

    // split('') breaks surrogate pairs and combining marks; bezel copy is ASCII by contract
    // (see K.BEZEL_TOP / K.BEZEL_BOTTOM). Real shaping would need Font.textToGlyphs +
    // Font.getWidths, which still needs this same per-glyph rotate loop.
    const chars: Array<string> = text.split('');
    const widths: Array<number> = [];
    let total: number = 0;
    for (let i = 0; i < chars.length; i++) {
      const cw: number = ctx.measureText(chars[i]).width;
      widths.push(cw);
      total += cw;
    }

    // Arc length -> angle. Bail rather than wrap the text around onto itself.
    const sweep: number = total / radius;
    if (sweep >= Math.PI * 1.6) {
      return;
    }

    const dir: number = flip ? -1 : 1;
    let phi: number = centrePhi - dir * (sweep / 2);

    for (let i = 0; i < chars.length; i++) {
      const step: number = widths[i] / radius;
      phi += dir * (step / 2);

      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(phi);
      ctx.translate(0, -radius);
      if (flip) {
        ctx.rotate(Math.PI);
      }
      ctx.fillText(chars[i], 0, 0);
      ctx.restore();

      phi += dir * (step / 2);
    }
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height('100%')
      // onReady is the only point at which ctx.width/height are valid; drawing before it
      // silently no-ops.
      .onReady(() => {
        this.ready = true;
        this.paint();
      })
  }
}
