// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { News } from "../../assets/javascripts/views/misc/news.js";
import { Notif } from "../../assets/javascripts/views/misc/notif.js";
import { Tip } from "../../assets/javascripts/views/misc/tip.js";
import { Updates } from "../../assets/javascripts/views/misc/updates.js";

// The tips and the updates used to inherit the 15 seconds, because of a typo.
test("each notification stays up for as long as it asks to", () => {
  assert.equal(Notif.defaultOptions.autoHide, 15000);
  assert.equal(News.defaultOptions.autoHide, 30000);
  assert.equal(Updates.defaultOptions.autoHide, 30000);
  assert.equal(Tip.defaultOptions.autoHide, false);
});
