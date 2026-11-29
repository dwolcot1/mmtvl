#if DEBUG
import Foundation

/// M16 step 2 spike (throwaway, Debug only; deleted in step 7): the page scripts of `-callsSpike place`, and the
/// fixed words the Swift side maps their answers to. L2: only `dump` returns page strings (aria-labels, titles), and
/// those go to the dump file only, never to the log. Everything logged is a count or one of the constants here.
nonisolated enum CallsSpikePlaceScripts {
    /// Shortcuts (row 2). All on google.com, so the main-frame allow-list takes them.
    static let meetCallingURL = URL(string: "https://meet.google.com/home?calling=1")!
    static let chatURL = URL(string: "https://chat.google.com/")!
    static let gmailChatURL = URL(string: "https://mail.google.com/chat/")!

    /// Watch: whether a visible control's aria-label starts with one of these. Only these constants are ever
    /// logged, never the rest of a label.
    static let labelPrefixes = [
        "Leave call", "Turn off microphone", "Turn on microphone", "Turn off camera", "Turn on camera",
        "Call", "Video call", "Start video call", "Start a video call", "Start a call", "Ringing", "Calling",
        "Decline", "Answer", "Join", "Ask to join", "Hang up", "End call", "Cancel",
        // Step 3 (ringing):
        "Accept", "Dismiss", "Incoming", "Video call from", "Call from", "Voice call from", "Reject", "Ignore",
    ]

    static let peerConnectionStates = ["new", "connecting", "connected", "disconnected", "failed", "closed"]

    /// Shared by every script: the main document and same-origin frames, piercing open shadow roots (closed ones
    /// read as null and are skipped); a same-origin element's offset from the top viewport; and visibility.
    private static let helpers = #"""
    const __roots = () => {
      const out = []; let frames = 0, crossOrigin = 0;
      const walk = (root, frame) => {
        out.push({ root, frame });
        for (const el of root.querySelectorAll('*')) {
          if (el.shadowRoot) walk(el.shadowRoot, frame);
          if (el.tagName === 'IFRAME' || el.tagName === 'FRAME') {
            const id = ++frames;
            let doc = null;
            try { doc = el.contentDocument; } catch (e) {}
            if (doc && doc.documentElement) walk(doc, id); else crossOrigin++;
          }
        }
      };
      walk(document, 0);
      return { roots: out, frames, crossOrigin };
    };
    const __offset = (el) => {
      let x = 0, y = 0;
      let win = el.ownerDocument.defaultView;
      while (win && win.frameElement) {
        const f = win.frameElement, r = f.getBoundingClientRect();
        x += r.left + f.clientLeft; y += r.top + f.clientTop;
        win = win.parent;
      }
      return { x, y };
    };
    const __visible = (el) => {
      const r = el.getBoundingClientRect();
      if (r.width < 1 || r.height < 1) return false;
      const cs = el.ownerDocument.defaultView.getComputedStyle(el);
      return cs.visibility !== 'hidden' && cs.display !== 'none' && parseFloat(cs.opacity || '1') > 0;
    };

    """#

    /// Dump Controls, in the spike's own content world (the page can't see it). Keeps the elements in that world's
    /// `__mmtvlSpikeDump` for Click #. Returns attributes only, never text content.
    static let dump = helpers + #"""
    const SEL = 'button, a, input, textarea, select, [role="button"], [role="link"], [role="menuitem"], '
      + '[role="menuitemcheckbox"], [role="menuitemradio"], [role="option"], [role="listitem"], [role="tab"], '
      + '[role="checkbox"], [role="switch"], [role="textbox"], [role="searchbox"], [role="combobox"], '
      + '[contenteditable=""], [contenteditable="true"]';
    const { roots, frames, crossOrigin } = __roots();
    const vw = window.innerWidth, vh = window.innerHeight;
    const stableID = (id) => (id && id.length <= 40 && /^[A-Za-z][A-Za-z_-]*[0-9]{0,2}$/.test(id)) ? id : null;
    const seen = new Set(), elements = [], controls = [];
    let truncated = false;
    outer: for (const { root, frame } of roots) {
      for (const el of root.querySelectorAll(SEL)) {
        if (seen.has(el)) continue;
        seen.add(el);
        if (controls.length >= 4000) { truncated = true; break outer; }
        const r = el.getBoundingClientRect(), o = __offset(el), visible = __visible(el);
        const x = Math.round(r.left + o.x), y = Math.round(r.top + o.y);
        const w = Math.round(r.width), h = Math.round(r.height);
        const attr = (n) => el.getAttribute(n);
        const data = {};
        let dataCount = 0;
        for (const a of el.attributes) {
          if (a.name.startsWith('data-') && dataCount < 16) { data[a.name] = a.value.length <= 40 ? a.value : null; dataCount++; }
        }
        controls.push({
          index: elements.length, tag: el.tagName.toLowerCase(), role: attr('role'),
          ariaLabel: attr('aria-label'), tooltip: attr('data-tooltip'), title: attr('title'),
          id: stableID(el.id), jsname: attr('jsname'), jscontroller: attr('jscontroller'),
          type: attr('type'), placeholder: attr('placeholder'), ariaPressed: attr('aria-pressed'),
          ariaExpanded: attr('aria-expanded'), ariaHaspopup: attr('aria-haspopup'),
          ariaDisabled: attr('aria-disabled'), disabled: !!el.disabled, hasHref: el.hasAttribute('href'),
          data, visible, inViewport: visible && x < vw && y < vh && x + w > 0 && y + h > 0,
          box: { x, y, w, h }, frame, shadow: root.nodeType === 11
        });
        elements.push(el);
      }
    }
    globalThis.__mmtvlSpikeDump = elements;
    return { controls, frames, crossOrigin, truncated, viewport: { w: vw, h: vh } };
    """#

    /// Click (button and command files), in the spike's content world. Arguments: `mode` (index | css | label |
    /// labelPrefix), `value`, `nth` (which match, from 0), `anyVisibility` (also hidden matches; index mode always
    /// takes the dumped element) and `method` (events: pointer/mouse over, enter, down, focus, up and a synthetic
    /// click; click: the same with `.click()` instead of the synthetic click; native: only scrolls it into view and
    /// returns its centre, for real mouse events from AppKit; find: nothing, only counts). Returns `result` (ok |
    /// notFound | badSelector), `matches`, `hit` (hit | covered) and the centre in top-viewport CSS px.
    static let click = helpers + #"""
    let matches = [];
    if (mode === 'index') {
      const list = globalThis.__mmtvlSpikeDump || [];
      const i = parseInt(value, 10);
      if (Number.isInteger(i) && i >= 0 && i < list.length && list[i].isConnected) matches = [list[i]];
    } else {
      const { roots } = __roots();
      for (const { root } of roots) {
        let found;
        if (mode === 'css') {
          try { found = root.querySelectorAll(value); } catch (e) { return { result: 'badSelector', matches: 0 }; }
        } else {
          found = Array.from(root.querySelectorAll('[aria-label]')).filter(c => {
            const l = c.getAttribute('aria-label') || '';
            return mode === 'labelPrefix' ? l.startsWith(value) : l === value;
          });
        }
        for (const c of found) if (anyVisibility || __visible(c)) matches.push(c);
      }
    }
    const n = Number.isInteger(nth) && nth >= 0 ? nth : 0;
    if (method === 'find') return { result: matches.length > n ? 'ok' : 'notFound', matches: matches.length };
    const el = matches[n];
    if (!el) return { result: 'notFound', matches: matches.length };
    el.scrollIntoView({ block: 'center', inline: 'center' });
    const r = el.getBoundingClientRect(), o = __offset(el);
    const cx = r.left + r.width / 2, cy = r.top + r.height / 2;
    const doc = el.ownerDocument, view = doc.defaultView;
    const at = doc.elementFromPoint(cx, cy);
    const hit = (at && (at === el || el.contains(at))) ? 'hit' : 'covered';
    if (method !== 'native') {
      const base = { bubbles: true, cancelable: true, composed: true, view, clientX: cx, clientY: cy,
                     screenX: cx + o.x, screenY: cy + o.y, button: 0 };
      const P = (t, extra) => {
        if (view.PointerEvent) el.dispatchEvent(new view.PointerEvent(t, Object.assign({}, base,
          { pointerId: 1, pointerType: 'mouse', isPrimary: true }, extra || {})));
      };
      const M = (t, extra) => el.dispatchEvent(new view.MouseEvent(t, Object.assign({}, base, extra || {})));
      P('pointerover'); M('mouseover');
      P('pointerenter', { bubbles: false }); M('mouseenter', { bubbles: false });
      P('pointerdown', { buttons: 1 }); M('mousedown', { buttons: 1, detail: 1 });
      try { el.focus({ preventScroll: true }); } catch (e) {}
      P('pointerup', { buttons: 0 }); M('mouseup', { buttons: 0, detail: 1 });
      if (method === 'click') el.click(); else M('click', { buttons: 0, detail: 1 });
    }
    return { result: 'ok', matches: matches.length, hit, x: cx + o.x, y: cy + o.y };
    """#

    /// The deepest focused element, through open shadow roots and same-origin frames; null when it's the body.
    private static let activeHelper = #"""
    const __active = () => {
      let el = document.activeElement;
      for (;;) {
        if (el && el.shadowRoot && el.shadowRoot.activeElement) { el = el.shadowRoot.activeElement; continue; }
        if (el && (el.tagName === 'IFRAME' || el.tagName === 'FRAME')) {
          let doc = null;
          try { doc = el.contentDocument; } catch (e) {}
          if (doc && doc.activeElement && doc.activeElement !== doc.body) { el = doc.activeElement; continue; }
        }
        break;
      }
      return (!el || el.tagName === 'BODY' || el.tagName === 'HTML') ? null : el;
    };

    """#

    /// Key (command files, script method), in the spike's content world: keydown (keypress for Enter) and keyup
    /// with `key`, `code` and the legacy `keyCode`/`which`, on the focused element, else the body. Returns
    /// `result` ok and `target` (focused | body).
    static let key = activeHelper + #"""
    const el = __active();
    const target = el || document.body;
    const view = target.ownerDocument.defaultView;
    const types = key === 'Enter' ? ['keydown', 'keypress', 'keyup'] : ['keydown', 'keyup'];
    for (const t of types) {
      target.dispatchEvent(new view.KeyboardEvent(t, { key, code, keyCode, which: keyCode,
        charCode: t === 'keypress' ? keyCode : 0, bubbles: true, cancelable: true, composed: true }));
    }
    return { result: 'ok', target: el ? 'focused' : 'body' };
    """#

    /// Type, in the spike's content world: `text` into the deepest focused element (through shadow roots and
    /// same-origin frames). Inputs and text areas: the native value setter (replacing the value), then beforeinput,
    /// input and change. Contenteditable: `execCommand('insertText')`. Returns `result` (ok | noFocus |
    /// notEditable | failed) and `kind` (input | editable | none).
    static let typeText = activeHelper + #"""
    const el = __active();
    if (!el) return { result: 'noFocus', kind: 'none' };
    const view = el.ownerDocument.defaultView;
    if (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA') {
      const proto = el.tagName === 'INPUT' ? view.HTMLInputElement.prototype : view.HTMLTextAreaElement.prototype;
      const setter = Object.getOwnPropertyDescriptor(proto, 'value').set;
      el.dispatchEvent(new view.InputEvent('beforeinput',
        { bubbles: true, cancelable: true, composed: true, inputType: 'insertText', data: text }));
      setter.call(el, text);
      el.dispatchEvent(new view.InputEvent('input', { bubbles: true, composed: true, inputType: 'insertText', data: text }));
      el.dispatchEvent(new view.Event('change', { bubbles: true }));
      return { result: 'ok', kind: 'input' };
    }
    if (el.isContentEditable) {
      const ok = el.ownerDocument.execCommand('insertText', false, text);
      return { result: ok ? 'ok' : 'failed', kind: 'editable' };
    }
    return { result: 'notEditable', kind: 'none' };
    """#

    /// Document start, main frame, page world (with the step 1 peer-connection hook): remembers the tracks
    /// `getUserMedia` hands out (weakly), so Watch can count live capture tracks. Off with `-callsSpikeNoRTCStats`.
    /// Patched on `MediaDevices.prototype` (step 2 fix): step 2's first hook replaced the method on the
    /// `navigator.mediaDevices` instance only, which a call through the prototype (`MediaDevices.prototype
    /// .getUserMedia.call(…)`) bypasses; the user's calls showed 0 tracks with capture granted. Watch also counts
    /// the peer connections' sending tracks and local tracks on video elements, so the count holds either way.
    static let captureHook = #"""
    (() => {
      const MD = window.MediaDevices;
      if (!MD || !MD.prototype || typeof MD.prototype.getUserMedia !== 'function' || window.__mmtvlSpikeTracks) return;
      const list = [];
      Object.defineProperty(window, '__mmtvlSpikeTracks', { value: list, enumerable: false });
      const orig = MD.prototype.getUserMedia;
      const patched = function getUserMedia(constraints) {
        return orig.call(this, constraints).then(stream => {
          try {
            for (const t of stream.getTracks()) list.push(new WeakRef(t));
            if (list.length > 50) list.splice(0, list.length - 50);
          } catch (e) {}
          return stream;
        });
      };
      Object.defineProperty(MD.prototype, 'getUserMedia', { value: patched, writable: true, configurable: true });
    })();
    """#

    /// Watch's page-world message handler.
    static let watchHandlerName = "mmtvlSpikeWatch"

    /// Watch's state, shared by Watch and the `state` command (both in the page world; argument `prefixes`).
    /// Capture tracks: live tracks from the getUserMedia hook, the peer connections' senders and the video
    /// elements' streams, without the peer connections' received tracks.
    private static let watchCompute = helpers + #"""
    const __titleTrack = { last: null, changes: 0 };
    const __watchState = () => {
      const { roots } = __roots();
      let videos = 0, playing = 0, maxW = 0, maxH = 0, audioPlaying = 0, audioLoop = false, dialogs = 0, assertive = 0;
      let audioMuted = 0, audioSilent = 0, audioStream = 0, audioFile = 0;
      const labels = prefixes.map(() => 0);
      const isPlaying = (m) => !m.paused && !m.ended && m.readyState > 2;
      const local = new Set();
      const addTracks = (s) => { try { if (s && typeof s.getTracks === 'function') for (const t of s.getTracks()) local.add(t); } catch (e) {} };
      for (const { root } of roots) {
        for (const v of root.querySelectorAll('video')) {
          videos++;
          if (isPlaying(v)) {
            playing++;
            if (v.videoWidth * v.videoHeight > maxW * maxH) { maxW = v.videoWidth; maxH = v.videoHeight; }
          }
          addTracks(v.srcObject);
        }
        for (const a of root.querySelectorAll('audio')) {
          if (!isPlaying(a)) continue;
          audioPlaying++;
          if (a.loop) audioLoop = true;
          if (a.muted) audioMuted++;
          if (a.volume === 0) audioSilent++;
          if (a.srcObject) audioStream++; else if (a.currentSrc || a.src) audioFile++;
        }
        for (const d of root.querySelectorAll('[role="dialog"], [role="alertdialog"], [aria-modal="true"]')) {
          if (__visible(d)) dialogs++;
        }
        for (const d of root.querySelectorAll('[aria-live="assertive"]')) if (__visible(d)) assertive++;
        for (const c of root.querySelectorAll('[aria-label]')) {
          const l = c.getAttribute('aria-label');
          if (!l) continue;
          let visible = null;
          for (let i = 0; i < prefixes.length; i++) {
            if (l.startsWith(prefixes[i])) {
              if (visible === null) visible = __visible(c);
              if (visible) labels[i]++;
            }
          }
        }
      }
      const pcs = (window.__mmtvlSpikePCs || []).map(r => r.deref()).filter(p => p);
      const states = {};
      const received = new Set();
      for (const p of pcs) {
        states[p.connectionState] = (states[p.connectionState] || 0) + 1;
        try { for (const s of p.getSenders()) if (s.track) local.add(s.track); } catch (e) {}
        try { for (const r of p.getReceivers()) if (r.track) received.add(r.track); } catch (e) {}
      }
      for (const r of (window.__mmtvlSpikeTracks || [])) { const t = r.deref(); if (t) local.add(t); }
      const tracks = Array.from(local).filter(t => t.readyState === 'live' && !received.has(t));
      const acs = { running: 0, suspended: 0, closed: 0, other: 0 };
      for (const r of (window.__mmtvlSpikeACs || [])) {
        const c = r.deref();
        if (c) acs[c.state in acs ? c.state : 'other']++;
      }
      if (__titleTrack.last !== null && document.title !== __titleTrack.last) __titleTrack.changes++;
      __titleTrack.last = document.title;
      let focus = false;
      try { focus = document.hasFocus(); } catch (e) {}
      return {
        videos, playing, maxW, maxH, audioPlaying, audioLoop, audioMuted, audioSilent, audioStream, audioFile, dialogs, assertive,
        pcs: pcs.filter(p => p.connectionState !== 'closed').length,
        states, capture: tracks.length, captureVideo: tracks.filter(t => t.kind === 'video').length,
        hooks: !!window.__mmtvlSpikePCs, visibility: document.visibilityState, focus,
        titleLength: document.title.length, titleChanges: __titleTrack.changes, acs, acHook: !!window.__mmtvlSpikeACs, labels
      };
    };

    """#

    /// Watch, installed in the page world (it needs the hooks' lists): a MutationObserver (at most every 300 ms)
    /// and a 1 s poll post the state to `mmtvlSpikeWatch` only when it changed. The state is counts, booleans, the
    /// fixed state words and one count per prefix; Swift reads only those (`watchLine`), since any page script could
    /// post to the handler too.
    static let watchInstall = watchCompute + #"""
    if (window.__mmtvlSpikeWatchStop) window.__mmtvlSpikeWatchStop();
    let last = '', pending = null;
    const post = (s) => { try { window.webkit.messageHandlers.mmtvlSpikeWatch.postMessage(s); } catch (e) {} };
    const tick = () => {
      pending = null;
      let s;
      try { s = __watchState(); } catch (e) { return; }
      const k = JSON.stringify(s);
      if (k !== last) { last = k; post(s); }
    };
    const mo = new MutationObserver(() => { if (!pending) pending = setTimeout(tick, 300); });
    mo.observe(document.documentElement, { subtree: true, childList: true, attributes: true,
      attributeFilter: ['aria-label', 'role', 'aria-modal', 'hidden', 'style', 'class'] });
    const iv = setInterval(tick, 1000);
    document.addEventListener('visibilitychange', tick);
    window.__mmtvlSpikeWatchStop = () => {
      mo.disconnect(); clearInterval(iv); document.removeEventListener('visibilitychange', tick);
      if (pending) clearTimeout(pending);
      delete window.__mmtvlSpikeWatchStop;
    };
    tick();
    return true;
    """#

    /// The `state` command, page world: Watch's state, the path's length, the query's parameter names (never
    /// values) and the href, which Swift only compares with the last one and never writes or logs.
    static let state = watchCompute + #"""
    const names = [];
    try { for (const k of new URLSearchParams(location.search).keys()) if (!names.includes(k)) names.push(k); } catch (e) {}
    return { facts: __watchState(), pathLength: location.pathname.length, params: names.slice(0, 50), href: location.href };
    """#

    static let watchStop = "if (window.__mmtvlSpikeWatchStop) window.__mmtvlSpikeWatchStop(); return true;"

    // MARK: - Frames (step 2 follow-up: Chat's call is a cross-origin meet.google.com iframe)

    /// For the place spike, the page-world hooks go into every frame but act only in the main frame and in https
    /// meet.google.com frames; Chat's own and ad frames stay untouched.
    static func allFrames(_ hook: String) -> String {
        "if (window === window.top || (location.protocol === 'https:' && location.hostname === 'meet.google.com')) {\n"
            + hook + "\n}"
    }

    /// Document start, every frame, the spike's content world (the page can't reach this handler): one hello per
    /// frame load, so Swift gets a WKFrameInfo for the frame. The body is ignored; Swift judges the frame by its
    /// WKFrameInfo only.
    static let frameHelloHandlerName = "mmtvlSpikeFrame"
    static let frameHello = #"""
    try { window.webkit.messageHandlers.mmtvlSpikeFrame.postMessage(0); } catch (e) {}
    """#

    /// The `frames` step, content world, top document (and same-origin frames): every iframe's host (from its
    /// document when same-origin, else its src), size, and whether it's visible, same-origin and allowed the
    /// camera and microphone. Hosts only, never a URL.
    static let iframes = helpers + #"""
    const list = [];
    const { roots } = __roots();
    for (const { root, frame } of roots) {
      for (const f of root.querySelectorAll('iframe, frame')) {
        let host = 'none', sameOrigin = false;
        try { const d = f.contentDocument; if (d) { sameOrigin = true; host = d.location.protocol === 'about:' ? 'about:blank' : d.location.hostname; } } catch (e) {}
        if (!sameOrigin) {
          const src = f.getAttribute('src');
          if (f.hasAttribute('srcdoc')) host = 'srcdoc';
          else if (src) {
            try {
              const u = new URL(src, f.ownerDocument.baseURI);
              host = u.protocol === 'about:' ? 'about:blank' : (u.protocol === 'https:' || u.protocol === 'http:') ? u.hostname : u.protocol.replace(':', '');
            } catch (e) { host = 'invalid'; }
          }
        }
        const r = f.getBoundingClientRect(), allow = (f.getAttribute('allow') || '');
        list.push({ host, w: Math.round(r.width), h: Math.round(r.height), visible: __visible(f), sameOrigin, inFrame: frame,
                    allowCamera: /(^|;)\s*camera/.test(allow), allowMicrophone: /(^|;)\s*microphone/.test(allow) });
      }
    }
    return list.slice(0, 100);
    """#

    /// Native clicks in a meet.google.com frame: that iframe's content-box origin in the top viewport, when exactly
    /// one visible iframe loads https meet.google.com (else `count` only).
    static let meetFrameOffset = helpers + #"""
    const found = [];
    const { roots } = __roots();
    for (const { root } of roots) {
      for (const f of root.querySelectorAll('iframe')) {
        let host = null;
        try { host = new URL(f.getAttribute('src') || '', f.ownerDocument.baseURI); } catch (e) {}
        if (host && host.protocol === 'https:' && host.hostname === 'meet.google.com' && __visible(f)) found.push(f);
      }
    }
    if (found.length !== 1) return { count: found.length };
    const f = found[0], r = f.getBoundingClientRect(), o = __offset(f);
    return { count: 1, x: r.left + o.x + f.clientLeft, y: r.top + o.y + f.clientTop };
    """#

    /// Once per page load, page world: words only.
    static let notificationFacts = #"""
    const t = typeof Notification;
    return { t, p: t === 'undefined' ? 'none' : String(Notification.permission), sw: ('serviceWorker' in navigator) };
    """#

    // MARK: - Reading answers (fixed words and counts only)

    static func word(_ value: Any?, from allowed: [String], other: String = "other") -> String {
        guard let text = value as? String else { return other }
        return allowed.contains(text) ? text : other
    }

    static func count(_ dict: [String: Any], _ key: String) -> Int {
        min(max((dict[key] as? NSNumber)?.intValue ?? 0, 0), 99_999)
    }

    /// A Watch message or a `state` answer, reduced to counts, booleans, state words from `peerConnectionStates`
    /// and the prefixes from `labelPrefixes` with their counts. Nothing the page wrote is copied as text.
    static func watchFacts(_ body: Any?) -> [String: Any]? {
        guard let state = body as? [String: Any] else { return nil }
        func flag(_ key: String) -> Bool { (state[key] as? NSNumber)?.boolValue == true }
        let states = state["states"] as? [String: Any] ?? [:]
        var stateCounts: [String: Int] = [:]
        for name in peerConnectionStates where count(states, name) > 0 { stateCounts[name] = count(states, name) }
        let others = states.filter { !peerConnectionStates.contains($0.key) }
            .reduce(0) { $0 + min(max(($1.value as? NSNumber)?.intValue ?? 0, 0), 999) }
        if others > 0 { stateCounts["other"] = others }
        let flags = state["labels"] as? [Any] ?? []
        var labels: [String: Int] = [:]
        for (index, prefix) in labelPrefixes.enumerated() where index < flags.count {
            let n = min(max((flags[index] as? NSNumber)?.intValue ?? 0, 0), 9_999)
            if n > 0 { labels[prefix] = n }
        }
        let acs = state["acs"] as? [String: Any] ?? [:]
        var audioContexts: [String: Int] = [:]
        for name in ["running", "suspended", "closed", "other"] where count(acs, name) > 0 { audioContexts[name] = count(acs, name) }
        return [
            "videos": count(state, "videos"), "videosPlaying": count(state, "playing"),
            "largestPlayingVideo": "\(count(state, "maxW"))x\(count(state, "maxH"))",
            "audioPlaying": count(state, "audioPlaying"), "audioLoop": flag("audioLoop"),
            "audioPlayingMuted": count(state, "audioMuted"), "audioPlayingVolumeZero": count(state, "audioSilent"),
            "audioPlayingStream": count(state, "audioStream"), "audioPlayingFile": count(state, "audioFile"),
            "audioContexts": audioContexts, "audioContextHook": flag("acHook"),
            "peerConnections": count(state, "pcs"),
            "peerConnectionStates": stateCounts, "peerConnectionHook": flag("hooks"),
            "dialogs": count(state, "dialogs"), "assertiveLive": count(state, "assertive"),
            "liveCaptureTracks": count(state, "capture"),
            "liveCaptureVideoTracks": count(state, "captureVideo"),
            "visibility": word(state["visibility"], from: ["visible", "hidden", "prerender"]),
            "focus": flag("focus"), "titleLength": count(state, "titleLength"),
            "titleChanges": count(state, "titleChanges"),
            "labels": labels,
        ]
    }

    /// The log line for a Watch message, from `watchFacts`.
    static func watchLine(_ body: Any) -> String? {
        guard let facts = watchFacts(body) else { return nil }
        func n(_ key: String) -> Int { facts[key] as? Int ?? 0 }
        func yes(_ key: String) -> String { facts[key] as? Bool == true ? "yes" : "no" }
        let states = facts["peerConnectionStates"] as? [String: Int] ?? [:]
        let stateParts = (peerConnectionStates + ["other"]).compactMap { name in states[name].map { "\(name) \($0)" } }
        let acs = facts["audioContexts"] as? [String: Int] ?? [:]
        let acParts = ["running", "suspended", "closed", "other"].compactMap { name in acs[name].map { "\(name) \($0)" } }
        let labels = facts["labels"] as? [String: Int] ?? [:]
        let present = labelPrefixes.compactMap { prefix in labels[prefix].map { "\(prefix) \($0)" } }
        let hooks = facts["peerConnectionHook"] as? Bool == true ? "" : " (peer-connection hook off)"
        let largest = n("videosPlaying") > 0 ? ", largest \(facts["largestPlayingVideo"] as? String ?? "0x0")" : ""
        return "videos \(n("videos")) (\(n("videosPlaying")) playing\(largest)), audio playing \(n("audioPlaying"))"
            + " (loop \(yes("audioLoop")), muted \(n("audioPlayingMuted")), volume 0 \(n("audioPlayingVolumeZero")), "
            + "stream \(n("audioPlayingStream")), file \(n("audioPlayingFile"))), audio contexts [\(acParts.isEmpty ? "none" : acParts.joined(separator: ", "))], "
            + "peer connections \(n("peerConnections")) "
            + "[\(stateParts.isEmpty ? "none" : stateParts.joined(separator: ", "))]\(hooks), dialogs "
            + "\(n("dialogs")), assertive \(n("assertiveLive")), live capture tracks \(n("liveCaptureTracks")) "
            + "(video \(n("liveCaptureVideoTracks"))), page \(facts["visibility"] as? String ?? "other"), focus \(yes("focus")), "
            + "title \(n("titleLength")) chars (changed \(n("titleChanges")) times); labels: "
            + (present.isEmpty ? "none" : present.joined(separator: " | "))
    }

    // MARK: - Listen (step 3)

    static let listenMeetURL = URL(string: "https://meet.google.com/home?calling=1")!
    static let listenChatURL = URL(string: "https://chat.google.com/")!

    static let notificationModes = ["passthrough", "granted", "denied"]
    static let notifyHandlerName = "mmtvlSpikeNotify"

    /// Document start, page world, every frame (behind `allFrames`): AudioContexts (weakly, for Watch) and a
    /// Notification wrapper. `mode`: passthrough only observes; granted / denied report that permission, resolve
    /// requestPermission to it, and turn `new Notification` and `showNotification` into inert stand-ins. Each use
    /// posts its kind and the lengths of title and body (never the text) to `mmtvlSpikeNotify`. A service worker's
    /// own `registration.showNotification` runs in the worker and isn't seen here.
    static func ringHook(mode: String) -> String {
        let mode = notificationModes.contains(mode) ? mode : "passthrough"
        return "const __mmtvlNotifyMode = '\(mode)';\n" + #"""
        (() => {
          if (!window.__mmtvlSpikeACs) {
            const list = [];
            Object.defineProperty(window, '__mmtvlSpikeACs', { value: list, enumerable: false });
            for (const name of ['AudioContext', 'webkitAudioContext']) {
              const Orig = window[name];
              if (typeof Orig !== 'function') continue;
              class SpikeAC extends Orig {
                constructor(...args) { super(...args); list.push(new WeakRef(this)); if (list.length > 50) list.shift(); }
              }
              window[name] = SpikeAC;
            }
          }
          if (window.__mmtvlSpikeNotify) return;
          Object.defineProperty(window, '__mmtvlSpikeNotify', { value: true, enumerable: false });
          const mode = __mmtvlNotifyMode;
          const post = (kind, title, opts) => {
            try {
              window.webkit.messageHandlers.mmtvlSpikeNotify.postMessage({
                kind, title: String(title == null ? '' : title).length,
                body: String((opts && opts.body) == null ? '' : opts.body).length,
                tag: !!(opts && opts.tag), requireInteraction: !!(opts && opts.requireInteraction) });
            } catch (e) {}
          };
          const N = window.Notification;
          if (typeof N === 'function') {
            const Wrapped = function Notification(title, options) {
              post('constructed', title, options);
              if (mode === 'passthrough') return new N(title, options);
              const inert = new EventTarget();
              Object.assign(inert, { title: String(title), body: String((options && options.body) || ''),
                tag: String((options && options.tag) || ''), onclick: null, onclose: null, onerror: null, onshow: null,
                close() {} });
              return inert;
            };
            Wrapped.prototype = N.prototype;
            Object.defineProperty(Wrapped, 'permission', { get: () => mode === 'passthrough' ? N.permission : mode });
            Wrapped.requestPermission = function requestPermission(callback) {
              post('requestPermission', '', null);
              if (mode === 'passthrough') return N.requestPermission(callback);
              if (typeof callback === 'function') { try { callback(mode); } catch (e) {} }
              return Promise.resolve(mode);
            };
            if ('maxActions' in N) Object.defineProperty(Wrapped, 'maxActions', { get: () => N.maxActions });
            window.Notification = Wrapped;
          }
          const SWR = window.ServiceWorkerRegistration;
          if (SWR && SWR.prototype && typeof SWR.prototype.showNotification === 'function') {
            const orig = SWR.prototype.showNotification;
            Object.defineProperty(SWR.prototype, 'showNotification', { configurable: true, writable: true,
              value: function showNotification(title, options) {
                post('showNotification', title, options);
                return mode === 'passthrough' ? orig.call(this, title, options) : Promise.resolve();
              } });
          }
        })();
        """#
    }

    /// Document start, page world, main frame: a 1 s timer that records how late it fires (timer throttling).
    static let heartbeatTimer = #"""
    (() => {
      if (window.__mmtvlSpikeHB) return;
      const hb = { ticks: 0, maxDrift: 0, last: performance.now() };
      Object.defineProperty(window, '__mmtvlSpikeHB', { value: hb, enumerable: false });
      setInterval(() => {
        const now = performance.now(), d = now - hb.last - 1000;
        if (d > hb.maxDrift) hb.maxDrift = d;
        hb.last = now; hb.ticks++;
      }, 1000);
    })();
    """#

    /// The heartbeat's page-world reading (main frame), which resets the timer's counts.
    static let heartbeatRead = #"""
    const hb = window.__mmtvlSpikeHB;
    const pcs = (window.__mmtvlSpikePCs || []).map(r => r.deref()).filter(p => p && p.connectionState !== 'closed').length;
    if (!hb) return { hooked: false, pcs };
    const out = { hooked: true, ticks: hb.ticks, maxDrift: Math.round(hb.maxDrift),
                  sinceLast: Math.round(performance.now() - hb.last), pcs };
    hb.ticks = 0; hb.maxDrift = 0;
    return out;
    """#

    /// Open peer connections in a frame (page world).
    static let peerConnectionCount = #"""
    return (window.__mmtvlSpikePCs || []).map(r => r.deref()).filter(p => p && p.connectionState !== 'closed').length;
    """#

    /// The real visibility and focus, read in the spike's content world (out of reach of `alwaysVisible`).
    static let realVisibility = "return { v: document.visibilityState, f: document.hasFocus() };"

    /// `-callsSpikeAlwaysVisible YES`: YouTube's technique (`YouTubeKeyMap.alwaysVisibleScript`, copied, not
    /// shared): the page always reads visible and never gets visibilitychange.
    static let alwaysVisible = #"""
    Object.defineProperty(document, 'hidden', { get: () => false });
    Object.defineProperty(document, 'webkitHidden', { get: () => false });
    Object.defineProperty(document, 'visibilityState', { get: () => 'visible' });
    Object.defineProperty(document, 'webkitVisibilityState', { get: () => 'visible' });
    for (const type of ['visibilitychange', 'webkitvisibilitychange']) {
      document.addEventListener(type, (e) => e.stopImmediatePropagation(), true);
    }
    """#
}
#endif
