#!/usr/bin/env python3
"""Regression checks for the TubePod YouTube player bootstrap."""
import re
import shutil
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
HTML_PATH = ROOT / "Resources" / "YTPlayerView-iframe-player.html"
NATIVE_PATH = ROOT / "Sources" / "YTPlayerView.m"
CONTROLLER_PATH = ROOT / "Sources" / "TPPlayerViewController.m"


class PlayerLoadingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.html = HTML_PATH.read_text(encoding="utf-8")
        cls.native = NATIVE_PATH.read_text(encoding="utf-8")
        cls.controller = CONTROLLER_PATH.read_text(encoding="utf-8")

    def test_uses_documented_global_callback_before_loading_api(self):
        self.assertIn("function onYouTubeIframeAPIReady()", self.html)
        self.assertNotIn("YT.ready(", self.html)
        callback_position = self.html.index("function onYouTubeIframeAPIReady()")
        api_position = self.html.index("https://www.youtube.com/iframe_api")
        self.assertLess(callback_position, api_position)

    def test_native_delegate_is_installed_before_html_load_and_timeout_is_present(self):
        delegate_position = self.native.index("self.webView.navigationDelegate = self;", self.native.index("- (BOOL)loadWithPlayerParams:"))
        load_position = self.native.index("[self.webView loadHTMLString:embedHTML", delegate_position)
        self.assertLess(delegate_position, load_position)
        self.assertIn("25 * NSEC_PER_SEC", self.native)
        self.assertIn("didFailProvisionalNavigation", self.native)
        self.assertIn("webViewWebContentProcessDidTerminate", self.native)
        self.assertIn("[self.delegate playerView:self receivedError:kYTPlayerErrorUnknown]", self.native)

    def test_error_status_has_actionable_fallback(self):
        self.assertIn("Falha ao conectar. Confira a rede ou abra no YouTube.", self.controller)
        self.assertIn("self.statusLabel.numberOfLines = 2;", self.controller)

    @unittest.skipUnless(shutil.which("node"), "Node.js indisponível para executar o teste JS")
    def test_javascript_bootstrap_and_callbacks_execute(self):
        match = re.search(r"<script>\s*(.*?)\s*</script>\s*<script src=", self.html, re.DOTALL)
        self.assertIsNotNone(match, "script inline não encontrado antes do script da API")
        script = match.group(1).replace(
            "%@",
            "{ videoId: 'test-video', playerVars: {}, events: { "
            "onReady: 'onReady', onStateChange: 'onStateChange', "
            "onPlaybackQualityChange: 'onPlaybackQualityChange', onError: 'onPlayerError' } }",
        )
        harness = r"""
const vm = require('vm');
const assert = require('assert');
const source = Buffer.from(process.argv[1], 'base64').toString('utf8');
const navigations = [];
let intervalMs = null;
let sizeCalls = 0;
const window = {
  innerWidth: 320,
  innerHeight: 180,
  location: {},
  setInterval: function (_callback, ms) { intervalMs = ms; return 1; }
};
Object.defineProperty(window.location, 'href', {
  set: function (url) { navigations.push(url); }
});
const YT = {
  PlayerState: { PLAYING: 1 },
  Player: function (_element, options) {
    this.options = options;
    this.setSize = function () { sizeCalls += 1; };
    this.getPlayerState = function () { return 1; };
    this.getCurrentTime = function () { return 3.5; };
  }
};
const context = { window: window, YT: YT };
vm.runInNewContext(source, context, { timeout: 2000 });
context.onYouTubeIframeAPIReady();
assert(context.player, 'player constructor was not called');
assert.strictEqual(sizeCalls, 1, 'initial player size was not applied');
context.onReady({ data: 1 });
assert.strictEqual(intervalMs, 500, 'play-time callback timer was not started');
assert(navigations.includes('ytplayer://onReady?data=1'), 'onReady was not bridged to native code');
context.onPlayerError({ data: 101 });
assert(navigations.includes('ytplayer://onError?data=101'), 'player error was not bridged to native code');
context.reportYouTubePlayerLoadFailure();
assert(navigations.includes('ytplayer://onYouTubeIframeAPIFailedToLoad'), 'API load failure was not bridged');
window.onresize();
assert.strictEqual(sizeCalls, 2, 'resize handler did not update player size');
"""
        import base64

        encoded = base64.b64encode(script.encode("utf-8")).decode("ascii")
        subprocess.run(["node", "-e", harness, encoded], check=True, capture_output=True, text=True)


if __name__ == "__main__":
    unittest.main()
