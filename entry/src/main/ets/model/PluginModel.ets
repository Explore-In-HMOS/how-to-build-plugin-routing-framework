/**
 * Data models for the plugin routing framework.
 *
 * Classes vs interfaces here is a deliberate ArkTS distinction, not style:
 *   - class     -> must be constructed with `new`; an object literal will not type-check.
 *   - interface -> an annotated object literal IS legal, which is what call sites like
 *                  navStack.pushPath({ name: n, param: p }) need.
 */

/** Which of the three rendering mechanisms a slot uses. */
export enum PluginRenderMode {
  /** ContentSlot + NodeContent + BuilderNode — the in-process default. */
  CONTENT_SLOT = 0,
  /** NodeContainer + NodeController — the public analogue of UIExtensionComponent. */
  NODE_CONTAINER = 1,
  /** EmbeddedComponent — cross-process; inert on wearable (see FrameworkViewModel.embeddedSupported). */
  EMBEDDED = 2
}

/**
 * Arguments handed to a plugin's @Builder.
 *
 * A class because BuilderNode<Args extends Object[]> needs a real object, and because a
 * global @Builder has no `this` — every value a plugin renders must arrive through here.
 */
export class PluginParams {
  title: string = '';
  value: string = '';
  unit: string = '';
  accent: string = '';

  constructor(title: string, value: string, unit: string, accent: string) {
    this.title = title;
    this.value = value;
    this.unit = unit;
    this.accent = accent;
  }
}

/**
 * One entry in the plugin registry: a routing key plus the data to render it.
 *
 * @Observed so that a mutation of a single descriptor re-renders only the @ObjectLink child
 * holding it, rather than forcing the whole ring to rebuild.
 */
@Observed
export class PluginDescriptor {
  key: string = '';
  label: string = '';
  value: string = '';
  unit: string = '';
  accent: string = '';
  enabled: boolean = true;
  mode: PluginRenderMode = PluginRenderMode.CONTENT_SLOT;

  constructor(key: string, label: string, value: string, unit: string, accent: string,
              mode: PluginRenderMode) {
    this.key = key;
    this.label = label;
    this.value = value;
    this.unit = unit;
    this.accent = accent;
    this.mode = mode;
  }

}

/** A resolved position on the widget ring. leftVp/topVp are top-left, ready for .position(). */
export class RingSlot {
  index: number = 0;
  /** Clock angle in radians: 0 = 12 o'clock, positive = clockwise. */
  phi: number = 0;
  leftVp: number = 0;
  topVp: number = 0;
  sizeVp: number = 0;

  constructor(index: number, phi: number, leftVp: number, topVp: number, sizeVp: number) {
    this.index = index;
    this.phi = phi;
    this.leftVp = leftVp;
    this.topVp = topVp;
    this.sizeVp = sizeVp;
  }
}

/**
 * Measured screen geometry, in vp.
 *
 * Deliberately NOT @Observed: it is treated as immutable and only ever reassigned wholesale
 * into an @State field, which is what triggers the re-render.
 */
export class RingGeometry {
  widthVp: number = 0;
  heightVp: number = 0;
  /** Radius of the largest circle inscribed in the panel. */
  faceRadiusVp: number = 0;
  cxVp: number = 0;
  cyVp: number = 0;
  /** Radius the bezel text's glyph centres sit on. */
  bezelRadiusVp: number = 0;
  isRound: boolean = false;
  /** Raw physical pixels, surfaced for the diagnostics readout. */
  widthPx: number = 0;
  heightPx: number = 0;
}

/**
 * A solved ring layout.
 *
 * hubSizeVp is an OUTPUT, not an input: it is whatever space the ring leaves free in the middle,
 * so the header can never collide with a widget no matter the panel size or plugin count.
 */
export class RingLayout {
  slots: Array<RingSlot> = [];
  orbitVp: number = 0;
  widgetSizeVp: number = 0;
  hubSizeVp: number = 0;
}

/** Detail destination payload. An interface so the pushPath call site can pass a literal. */
export interface DetailRouteParams {
  key: string;
  label: string;
  value: string;
  unit: string;
  accent: string;
}
