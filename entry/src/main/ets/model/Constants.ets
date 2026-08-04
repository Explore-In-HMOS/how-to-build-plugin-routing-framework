/**
 * Framework-wide constants.
 *
 * Declared as static readonly members of a class rather than an object literal or an enum:
 * ArkTS rejects untyped object literals, and enums cannot hold mixed value types.
 */
export class K {
  // ── Geometry, in vp ────────────────────────────────────────────────────────
  /** Never draw outside faceRadius - BEZEL_MARGIN_VP: the glass curves away past this. */
  static readonly BEZEL_MARGIN_VP: number = 6;
  static readonly BEZEL_FONT_VP: number = 13;
  /** Preferred ring radius as a fraction of the face radius, honoured only where it is legal. */
  static readonly ORBIT_RATIO: number = 0.62;
  static readonly WIDGET_MAX_VP: number = 46;
  /** Fraction of the neighbour-to-neighbour chord a widget may occupy, leaving a visual gap. */
  static readonly PACK_FACTOR: number = 0.80;
  /** Breathing room between the centre hub and the innermost edge of the widget ring. */
  static readonly HUB_GAP_VP: number = 6;

  // ── Palette ────────────────────────────────────────────────────────────────
  static readonly BEZEL_COLOR: string = '#FFFFFF';
  static readonly BEZEL_DIM_COLOR: string = '#7A7A7A';
  static readonly FACE_BG: string = '#000000';
  static readonly SLOT_BG: string = '#1A1A1A';
  static readonly ACCENT: string = '#4A9EFF';
  static readonly TEXT_DIM: string = '#B0B0B0';
  static readonly TEXT_FAINT: string = '#666666';
  static readonly ERROR: string = '#FF6B6B';

  // ── Plugin registry key space ──────────────────────────────────────────────
  static readonly PLUGIN_HEART: string = 'plugin.heart';
  static readonly PLUGIN_STEPS: string = 'plugin.steps';
  static readonly PLUGIN_BATTERY: string = 'plugin.battery';
  static readonly PLUGIN_WEATHER: string = 'plugin.weather';

  // ── Pages (must match resources/base/profile/main_pages.json) ──────────────
  /**
   * Only real pages live here now. Detail/WebView became NavDestinations inside Index, so they
   * are NOT pages any more and must NOT be listed in main_pages.json — a file listed there
   * without an @Entry decorator is build error 10905402.
   */
  static readonly PAGE_INDEX: string = 'pages/Index';
  /** Loaded by EmbeddedProviderAbility via session.loadContent(): a separate window, not routing. */
  static readonly PAGE_EMBEDDED_PROVIDER: string = 'pages/EmbeddedProviderPage';

  // ── NavDestination names (match the navDestination builder's switch in Index) ──
  static readonly NAV_DETAIL: string = 'detail';
  static readonly NAV_WEBVIEW: string = 'webview';

  // ── Deep linking ───────────────────────────────────────────────────────────
  /**
   * Our own scheme. EntryAbility declares a matching skills block, so this resolves on a
   * watch with no browser installed — unlike EXT_URL, which needs a handler app to exist.
   */
  static readonly SELF_SCHEME: string = 'hwplugin://route/detail?key=';
  static readonly EXT_URL: string = 'xxx.xxxx.xxx';
  /**
   * String literals on purpose: @ohos.ability.wantConstant is @deprecated since 9, and its
   * replacement @ohos.app.ability.wantConstant has no Action enum.
   */
  static readonly ACTION_VIEW_DATA: string = 'ohos.want.action.viewData';
  static readonly ENTITY_BROWSABLE: string = 'entity.system.browsable';

  static readonly SELF_BUNDLE: string = 'com.hmosdemos.wearable.how_to_build_plugin_routing_framework';
  static readonly EMBED_ABILITY: string = 'EmbeddedProviderAbility';

  // ── AppStorage keys ────────────────────────────────────────────────────────
  static readonly AS_DEEPLINK: string = 'deepLinkKey';

  // ── Guards ─────────────────────────────────────────────────────────────────
  /**
   * The pluginComponentManager request API has no promise overload and no unsubscribe, and when
   * no provider answers its callback may never fire at all. This timeout is required to settle
   * the probe, not defensive style.
   */
  static readonly PC_REQUEST_TIMEOUT_MS: number = 600;

  // ── Bezel copy (ASCII only — see CurvedTextBezel: glyphs are split by UTF-16 code unit) ──
  static readonly BEZEL_TOP: string = 'PLUGIN ROUTER';
  static readonly BEZEL_BOTTOM: string = 'HARMONY API 24';
}
