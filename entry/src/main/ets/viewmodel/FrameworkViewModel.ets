import { display, UIContext, pluginComponentManager, PluginComponentTemplate } from '@kit.ArkUI';
import { deviceInfo } from '@kit.BasicServicesKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Want } from '@kit.AbilityKit';
import { RingGeometry, RingSlot, RingLayout, PluginDescriptor, PluginRenderMode } from '../model/PluginModel';
import { K } from '../model/Constants';

/**
 * Screen measurement, ring layout math, and capability probing.
 *
 * Static methods only: none of this holds mutable state, and pages own their own @State.
 */
export class FrameworkViewModel {

  /**
   * Measure the panel and derive the circular layout, in vp.
   *
   * display.width/height are PHYSICAL PIXELS; every ArkUI layout property consumes vp, so the
   * conversion is mandatory. UIContext.px2vp() is used rather than the global px2vp(), which is
   * @deprecated since 18 and resolves against the default screen rather than this UI instance.
   */
  static readGeometry(ui: UIContext): RingGeometry {
    const geo: RingGeometry = new RingGeometry();
    let d: display.Display | undefined = undefined;
    try {
      d = display.getDefaultDisplaySync();
    } catch (e) {
      // BusinessError 1400001: display not created or already destroyed.
      const err = e as BusinessError;
      console.error(`[FrameworkViewModel] getDefaultDisplaySync failed ${err.code}: ${err.message}`);
    }

    if (d === undefined) {
      // A square fallback keeps the round-screen math coherent rather than half-applied.
      geo.widthVp = 233;
      geo.heightVp = 233;
      geo.isRound = deviceInfo.deviceType === 'wearable';
    } else {
      geo.widthPx = d.width;
      geo.heightPx = d.height;
      geo.widthVp = ui.px2vp(d.width);
      geo.heightVp = ui.px2vp(d.height);
      geo.isRound = FrameworkViewModel.detectRound(d);
    }

    const side: number = Math.min(geo.widthVp, geo.heightVp);
    geo.faceRadiusVp = side / 2;
    geo.cxVp = geo.widthVp / 2;
    geo.cyVp = geo.heightVp / 2;
    // textBaseline is 'middle', so glyph centres — not their tops — sit on this circle.
    geo.bezelRadiusVp = geo.faceRadiusVp - K.BEZEL_MARGIN_VP - (K.BEZEL_FONT_VP / 2);
    return geo;
  }

  /**
   * screenShape is declared optional. Comparing an undefined against ROUND yields false
   * silently, which would ship the rectangular layout onto a round watch — hence the
   * explicit undefined branch rather than a bare ===.
   *
   * Display.getRoundedCorner() is not an option: its syscap (Window.SessionManager) is absent
   * from the wearable device profile and it throws BusinessError 801 there.
   */
  private static detectRound(d: display.Display): boolean {
    const shape: display.ScreenShape | undefined = d.screenShape;
    if (shape !== undefined) {
      return shape === display.ScreenShape.ROUND;
    }
    const t: string = deviceInfo.deviceType;
    return (t === 'wearable' || t === 'liteWearable') && d.width === d.height;
  }

  /**
   * Place n widgets evenly around a circle and solve for the largest legal widget size.
   *
   * Widget size and ring radius cannot be chosen independently — they trade against each other,
   * so they are solved jointly. For a radius R the largest legal square is the smallest of:
   *
   *   chord(R) = 2 R sin(pi/n) PACK_FACTOR    neighbours must not touch   (grows with R)
   *   (rLimit - R) * sqrt(2)                  corners must clear the bezel (shrinks with R)
   *
   * The first grows with R and the second shrinks, so their crossing is the radius that admits
   * the largest widget, and a binary search finds it. Picking a radius first and sizing to it —
   * or sizing first and then clamping the radius — silently breaks whichever constraint was
   * decided first: clamping R inward after sizing pulls neighbours together until they overlap.
   *
   * Angle convention, shared with CurvedTextBezel: phi in radians, 0 = 12 o'clock, positive =
   * clockwise. That matches CanvasRenderer.rotate(), so the ring and the bezel text agree.
   */
  static computeRing(geo: RingGeometry, n: number): RingLayout {
    const layout: RingLayout = new RingLayout();
    // The circle widget corners must stay inside, leaving the bezel text its own band.
    const rLimit: number = geo.faceRadiusVp - K.BEZEL_MARGIN_VP - K.BEZEL_FONT_VP;
    if (n <= 0 || rLimit <= 0) {
      return layout;
    }

    let size: number = 0;
    let orbit: number = 0;

    if (n === 1) {
      size = Math.min(K.WIDGET_MAX_VP, rLimit * Math.SQRT2);
      orbit = Math.max(0, Math.min(geo.faceRadiusVp * K.ORBIT_RATIO, rLimit - size * Math.SQRT2 / 2));
    } else {
      const sin: number = Math.sin(Math.PI / n);
      // Hoisted: both are loop-invariant, and re-reading a static property on every one of the
      // 40 iterations is what @performance/constant-property-referencing-check-in-loops flags.
      const pack: number = K.PACK_FACTOR;
      const root2: number = Math.SQRT2;
      let lo: number = 0;
      let hi: number = rLimit;
      for (let i = 0; i < 40; i++) {
        const mid: number = (lo + hi) / 2;
        const chord: number = 2 * mid * sin * pack;
        const fit: number = (rLimit - mid) * root2;
        if (chord < fit) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      const rCross: number = (lo + hi) / 2;
      size = Math.min(K.WIDGET_MAX_VP, 2 * rCross * sin * pack);
      // Below the cap the crossing radius IS the optimum. At the cap there is slack, so drift
      // out towards the preferred ratio — never past the point where a corner would clip.
      orbit = (size >= K.WIDGET_MAX_VP)
        ? Math.max(rCross, Math.min(geo.faceRadiusVp * K.ORBIT_RATIO, rLimit - size * Math.SQRT2 / 2))
        : rCross;
    }

    // The hub is the largest centred square that clears every widget. Two axis-aligned squares
    // miss each other as soon as they are separated on either axis, so each widget permits a hub
    // half-size of its larger centre offset minus half a widget. Measuring the radial gap instead
    // would only be right for widgets sitting exactly on an axis: with eight plugins the hub
    // corners would reach into the diagonal widgets.
    let hubHalf: number = Number.POSITIVE_INFINITY;

    for (let i = 0; i < n; i++) {
      const phi: number = (2 * Math.PI * i) / n;
      const dx: number = orbit * Math.sin(phi);
      const dy: number = -orbit * Math.cos(phi);
      const clearance: number = Math.max(Math.abs(dx), Math.abs(dy)) - size / 2;
      if (clearance < hubHalf) {
        hubHalf = clearance;
      }
      // .position() addresses the child's top-left corner, not its centre.
      layout.slots.push(
        new RingSlot(i, phi, geo.cxVp + dx - size / 2, geo.cyVp + dy - size / 2, size));
    }

    layout.orbitVp = orbit;
    layout.widgetSizeVp = size;
    // Derived, never fixed: the header can then never collide with a widget on a panel size or
    // plugin count nobody tested. It shrinks to 0 rather than overlapping.
    layout.hubSizeVp = Math.max(0, 2 * (hubHalf - K.HUB_GAP_VP));
    return layout;
  }

  /** The local plugin registry — the data half of plugins/PluginBuilders.ets. */
  static defaultPlugins(): Array<PluginDescriptor> {
    return [
      new PluginDescriptor(K.PLUGIN_HEART, 'Heart', '72', 'bpm', '#FF6B6B',
        PluginRenderMode.CONTENT_SLOT),
      new PluginDescriptor(K.PLUGIN_STEPS, 'Steps', '8,432', 'today', '#4AE290',
        PluginRenderMode.CONTENT_SLOT),
      new PluginDescriptor(K.PLUGIN_BATTERY, 'Battery', '86', '%', '#FFD166',
        PluginRenderMode.NODE_CONTAINER),
      new PluginDescriptor(K.PLUGIN_WEATHER, 'Weather', '21', '°C', '#4A9EFF',
        PluginRenderMode.CONTENT_SLOT)
    ];
  }

  /**
   * Whether EmbeddedComponent can actually render here.
   *
   * EmbeddedComponent compiles and installs on a watch — both its syscaps are in the wearable
   * profile — but its provider, EmbeddedUIExtensionAbility, is documented as unavailable outside
   * PCs/2-in-1s and tablets, and the component needs a device configured with multi-process
   * permissions. That is a ROM property; no manifest entry grants it. On a watch the failure is
   * a runtime onError(1011), not a build error, so it must be probed rather than assumed.
   *
   * deviceInfo.deviceType is a bare string, not a union — typos here are not caught by the
   * compiler, so the wearable cases are tested explicitly rather than inferred by exclusion.
   */
  static embeddedSupported(): boolean {
    const t: string = deviceInfo.deviceType;
    if (t === 'wearable' || t === 'liteWearable') {
      return false;
    }
    return t === 'tablet' || t === '2in1';
  }

  /**
   * Ask pluginComponentManager whether a provider offers a template for `key`.
   *
   * pluginComponentManager itself is NOT a system API and links fine, but nothing can render
   * what it returns: the only consumer of a PluginComponentTemplate is PluginComponent, whose
   * declaration is stripped from the public SDK. So this is used for its request/reply plumbing
   * and its types, and the result is displayed as diagnostics — never as a render path. The UI
   * is identical whether this resolves or not.
   *
   * request() has no promise overload and no off(), and its callback may never fire when no
   * provider answers, so the timeout below is load-bearing.
   */
  static probePluginTemplate(key: string): Promise<PluginComponentTemplate | undefined> {
    return new Promise<PluginComponentTemplate | undefined>(
      (resolve: (v: PluginComponentTemplate | undefined) => void) => {
        let settled: boolean = false;
        const done: (v: PluginComponentTemplate | undefined) => void =
          (v: PluginComponentTemplate | undefined) => {
            if (!settled) {
              settled = true;
              resolve(v);
            }
          };

        setTimeout(() => {
          done(undefined);
        }, K.PC_REQUEST_TIMEOUT_MS);

        try {
          const want: Want = {
            bundleName: K.SELF_BUNDLE,
            abilityName: K.EMBED_ABILITY
          };
          // KVObject is an index-signature alias; bracket assignment is legal on it and
          // sidesteps ArkTS's object-literal strictness.
          const data: pluginComponentManager.KVObject = {};
          data.route = key;

          pluginComponentManager.request(
            {
              want: want,
              name: key,
              data: data
            },
            (err: BusinessError, res: pluginComponentManager.RequestCallbackParameters) => {
              if (err) {
                done(undefined);
                return;
              }
              done(res.componentTemplate);
            });
        } catch (e) {
          const err = e as BusinessError;
          console.info(`[FrameworkViewModel] pluginComponent probe unavailable: ${err.code}`);
          done(undefined);
        }
      });
  }

  /** Human-readable summary of a probe result. PluginComponentTemplate is {source, ability}. */
  static describeTemplate(t: PluginComponentTemplate | undefined): string {
    if (t === undefined) {
      return 'local registry';
    }
    return `${t.source} @ ${t.ability}`;
  }
}
