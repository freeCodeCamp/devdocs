// @ts-check

import { Collection } from "./collection.js";
import { Type } from "../models/type.js";

/** The types within one doc, e.g. "Methods" or "Guides". *
 * @extends {Collection<Type>}
 */
export class Types extends Collection {
  /** @inheritdoc */
  model() {
    return Type;
  }
  static GUIDES_RGX =
    /(^|\()(guides?|tutorials?|reference|book|getting\ started|manual|examples)($|[\):])/i;
  static APPENDIX_RGX = /appendix/i;

  /** @param {unknown[]} [objects] */
  reset(objects) {
    super.reset(objects);

    // @GDScript and GDScript both arrive as "gdscript". Keep the first
    // link working and reserve every original slug before adding suffixes.
    const next = new Map();
    for (const { slug } of this.models) next.set(slug, 1);
    if (next.size === this.models.length) return;

    for (const type of this.models) {
      const { slug } = type;
      let suffix = next.get(slug);
      if (suffix > 1) {
        while (next.has(`${slug}-${suffix}`)) suffix++;
        type.slug = `${slug}-${suffix}`;
      }
      next.set(slug, suffix + 1);
    }
  }

  /**
   * Splits the types into guides, regular types and appendices, in that
   * order, dropping any group that ends up empty.
   *
   * @returns {unknown[][]}
   */
  groups() {
    const result = [];
    for (var type of this.models) {
      const name = this._groupFor(type);
      result[name] ||= [];
      result[name].push(type);
    }
    return result.filter((e) => e.length > 0);
  }

  /**
   * @param {Type} type
   * @returns {number} The index of the group the type belongs in.
   */
  _groupFor(type) {
    if (Types.GUIDES_RGX.test(type.name)) {
      return 0;
    } else if (Types.APPENDIX_RGX.test(type.name)) {
      return 2;
    } else {
      return 1;
    }
  }
}
