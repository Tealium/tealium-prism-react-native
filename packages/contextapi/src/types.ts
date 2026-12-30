/**
 * Visitor profile data that a Context API engine returns. Mirrors the native
 * Prism `EngineResponse`.
 *
 * Every field is optional. A field is absent when the engine response has no
 * value for it. It is never an empty placeholder.
 */
export interface EngineResponse {
  /** Names of the audiences the visitor belongs to. */
  audiences?: string[];
  /** Names of the badges assigned to the visitor. */
  badges?: string[];
  /** Boolean visitor attributes, keyed by attribute ID. */
  flags?: Record<string, boolean>;
  /**
   * Date visitor attributes, keyed by attribute ID. Each value is a Unix
   * timestamp in milliseconds. Pass it to `new Date(value)` to get a `Date`.
   */
  dates?: Record<string, number>;
  /** Numeric visitor attributes, keyed by attribute ID. */
  metrics?: Record<string, number>;
  /** String visitor attributes, keyed by attribute ID. */
  properties?: Record<string, string>;
}
