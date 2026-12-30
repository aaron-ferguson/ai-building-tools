#!/bin/sh
# Behaviour test for the level-2 prototype template (0251): a re-render keeps keyboard focus, an enter
# animation plays once per view and once per layer, and a layer traps focus and gives it back.
#
# It loads a copy of the template in headless Chrome with a probe script appended, and counts the
# probe's own ok and FAIL lines. The probe drives the page's real functions and reads the live DOM, so
# nothing here greps the template's text.
#
# The template turns its animations off for a person who asks for reduced motion, so what an enter
# animation should do depends on the browser (0285). The probe reads the preference and says which it
# found; where motion is allowed, the page is loaded again with reduced motion forced on.
#
# Usage:  tests/prototype-template-render.test.sh
#   CHROME=<binary>    use this browser and look for no other
#   TEMPLATE=<file>    probe this file instead of the shipped template, to try a broken copy
#
# With no browser that can load a page headless it prints SKIP and passes nothing.
#
# Requires: sh, python3; Chrome or Chromium to check anything.

set -eu
# Announce an abort instead of exiting silently (0169): a death under `set -eu` otherwise prints the
# passes reached and no tally. TALLIED=1 follows the tally; exiting without it says ABORTED and never
# exits 0. Byte-identical in every tests/*.test.sh, which tests/abort-announce.test.sh asserts.
TALLIED=""
announce_abort() {
  abort_status=$?
  if [ -z "$TALLIED" ]; then
    printf '\nABORTED before the tally: %s passed, %s failed so far (exit %s)\n' \
      "${PASS:-0}" "${FAIL:-0}" "$abort_status"
    [ "$abort_status" -ne 0 ] || abort_status=1
  fi
  if [ "$#" -gt 0 ]; then "$@" || true; fi
  exit "$abort_status"
}
trap announce_abort EXIT

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TEMPLATE="${TEMPLATE:-$ROOT/skills/prototype/assets/prototype-template.html}"
WORK="$(mktemp -d)"
PASS=0
FAIL=0
trap 'announce_abort rm -rf "$WORK"' EXIT

ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; }

# dump <page> <output> [<browser flag>...] — the page's DOM once its scripts have run. A browser that
# prints the DOM and then does not exit is stopped, and one that never prints it is given up on after a
# minute.
dump() {
  python3 - "$BROWSER" "$WORK/profile" "$@" <<'PY'
import pathlib, subprocess, sys, time

browser, profile, page, output, *flags = sys.argv[1:]
command = [browser, "--headless=new", "--disable-gpu", "--no-first-run", "--no-default-browser-check",
           "--disable-background-networking", "--disable-component-update",
           "--user-data-dir=" + profile, *flags, "--dump-dom", pathlib.Path(page).resolve().as_uri()]
with open(output, "wb") as out:
    try:
        process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=out, stderr=subprocess.DEVNULL)
    except OSError:
        sys.exit(1)
    deadline = time.monotonic() + 60
    while process.poll() is None and time.monotonic() < deadline:
        if b"</html>" in pathlib.Path(output).read_bytes():
            break
        try:
            process.wait(timeout=0.1)
        except subprocess.TimeoutExpired:
            pass
    if process.poll() is None:
        process.kill()
        process.wait()
PY
}

skip() {
  printf 'SKIP  %s, so the template was not checked\n' "$1"
  printf '\n%s passed, %s failed, 1 skipped\n' "$PASS" "$FAIL"
  TALLIED=1
  exit 0
}

BROWSER=""
if [ -n "${CHROME:-}" ]; then
  BROWSER="$(command -v "$CHROME" 2>/dev/null || true)"
else
  for candidate in google-chrome google-chrome-stable chromium chromium-browser chrome \
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    "/Applications/Chromium.app/Contents/MacOS/Chromium" \
    "/c/Program Files/Google/Chrome/Application/chrome.exe" \
    "/c/Program Files (x86)/Google/Chrome/Application/chrome.exe"
  do
    BROWSER="$(command -v "$candidate" 2>/dev/null || true)"
    [ -z "$BROWSER" ] || break
  done
fi
[ -n "$BROWSER" ] || skip "no Chrome or Chromium found${CHROME:+ at $CHROME}"

# A browser that cannot load a trivial page here says nothing about the template.
printf '<!DOCTYPE html><html><body><script>document.body.textContent = "control " + "page"</script></body></html>\n' > "$WORK/control.html"
dump "$WORK/control.html" "$WORK/control.out" || true
grep -q 'control page' "$WORK/control.out" || skip "$BROWSER cannot load a page headless here"

cat > "$WORK/probe.html" <<'PROBE'
<script>
(() => {
  const lines = [];
  const check = (name, held, saw) => lines.push(held ? `ok ${name}` : `FAIL ${name}, saw ${saw}`);
  const section = (name, body) => { try { body(); } catch (e) { lines.push(`FAIL ${name} threw ${e.message}`); } };
  const main = document.querySelector('#main');
  const keyed = (key) => document.querySelector(`[data-key="${key}"]`);
  const at = () => { const a = document.activeElement; return a.dataset.key || a.tagName; };
  const press = (key, shiftKey = false) => document.activeElement.dispatchEvent(new KeyboardEvent('keydown', { key, shiftKey, bubbles: true, cancelable: true }));
  const animationOf = (node) => getComputedStyle(node).animationName;
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  lines.push(`MOTION ${reduced ? 'reduced' : 'allowed'}`);
  const checkEnters = (name, node, plays) => {
    const saw = animationOf(node);
    if (reduced) check(`${name}, held off by reduced motion`, saw === 'none', saw);
    else check(name, plays(saw), saw);
  };
  const isFade = (animation) => animation === 'fade';
  const isAny = (animation) => animation !== 'none';
  const view = () => main.querySelector('.view');
  const dialog = () => document.querySelector('[role="dialog"]');
  const openDetail = () => { navTo('list'); navTo('detail', { itemId: db.items[1].id }); };
  const openLayer = () => { openDetail(); keyed('adjust').focus(); keyed('adjust').click(); };
  const count = () => db.items[1].quantity;

  section('first load', () => {
    check('FR2 the page loads without taking focus', at() === 'BODY', at());
    checkEnters('FR2 the first view plays its enter animation', view(), isFade);
  });

  section('AC1', () => {
    openDetail();
    const before = keyed('act');
    before.focus(); before.click();
    check('AC1 the click rebuilt the button', keyed('act') !== before && !before.isConnected, 'the same node');
    check('AC1 focus is on the rebuilt button', document.activeElement === keyed('act'), at());
  });

  section('AC2', () => {
    openDetail();
    checkEnters('AC2 a different view runs fade', view(), isFade);
    check('AC2 focus is on the new view h1', document.activeElement === view().querySelector('h1'), at());
    render();
    check('AC2 a re-render of the same view carries no animation', animationOf(view()) === 'none', animationOf(view()));
    navTo('detail', { itemId: db.items[0].id });
    checkEnters('AC2 another item is a different view', view(), isFade);
  });

  section('FR1', () => {
    views.fields = () => el(`<div class="view"><h1>Fields</h1><input type="text" data-key="text" value="hello"><input type="number" data-key="number" value="1">
      ${state.gone ? '' : '<button data-key="going">Going</button>'}<button data-key="off" ${state.off ? 'disabled' : ''}>Off</button><button id="unkeyed">Unkeyed</button></div>`);
    const onHeading = () => document.activeElement === view().querySelector('h1');
    navTo('fields');
    keyed('text').focus(); keyed('text').setSelectionRange(1, 3); render();
    const field = document.activeElement;
    check('FR1 a text field keeps focus and its selection', field === keyed('text') && field.selectionStart === 1 && field.selectionEnd === 3, `${at()} ${field.selectionStart}-${field.selectionEnd}`);
    keyed('number').focus(); render();
    check('FR1 a field with no selection range keeps focus', document.activeElement === keyed('number'), at());
    keyed('going').focus(); state.gone = true; render();
    check('FR1 a control that is gone gives focus to the h1', onHeading(), at());
    keyed('off').focus(); state.off = true; render();
    check('FR1 a control rebuilt disabled gives focus to the h1', onHeading(), at());
    document.querySelector('#unkeyed').focus(); render();
    check('FR1 a control with no data-key gives focus to the h1', onHeading(), at());
    document.querySelector('#themeBtn').focus(); render();
    check('FR1 focus outside the rebuilt area is left alone', document.activeElement.id === 'themeBtn', at());
  });

  section('AC3', () => {
    openLayer();
    checkEnters('AC3 the layer opens with its enter animation', dialog(), isAny);
    check('AC3 focus moves to its first focusable control', document.activeElement === dialog().querySelector('button'), at());
    const start = count();
    keyed('count-up').focus();
    for (let i = 0; i < 3; i++) {
      document.activeElement.click();
      check(`AC3 click ${i + 1} keeps focus on +`, document.activeElement === keyed('count-up'), at());
      check(`AC3 click ${i + 1} does not replay the animation`, animationOf(dialog()) === 'none', animationOf(dialog()));
    }
    check('AC3 the count is three higher', count() === start + 3 && dialog().querySelector('.tnum').textContent === String(start + 3), dialog().textContent);
    check('AC3 the view behind does not replay either', animationOf(view()) === 'none', animationOf(view()));
  });

  section('AC4', () => {
    openLayer();
    const controls = () => [...dialog().querySelectorAll('button')];
    controls().at(-1).focus(); press('Tab');
    check('AC4 Tab from the last control goes to the first', document.activeElement === controls()[0], at());
    press('Tab', true);
    check('AC4 Shift+Tab from the first goes to the last', document.activeElement === controls().at(-1), at());
    document.activeElement.blur(); press('Tab');
    check('AC4 Tab from outside the layer comes back into it', dialog().contains(document.activeElement), at());
    press('Escape');
    check('AC4 Escape closes the layer', !dialog(), 'a dialog');
    check('AC4 focus is on the control that opened it', document.activeElement === keyed('adjust'), at());
    for (const close of ['the first close control', 'the last close control']) {
      openLayer();
      const closers = [...dialog().querySelectorAll('[data-close]')];
      closers.at(close.includes('first') ? 0 : -1).click();
      check(`FR3 ${close} closes it and returns focus`, !dialog() && document.activeElement === keyed('adjust'), at());
    }
    // Safari does not focus a button on a mouse click, so a layer can open with nothing focused.
    openDetail(); document.activeElement.blur(); keyed('adjust').click();
    check('FR3 a layer opened with nothing focused still takes focus', document.activeElement === dialog().querySelector('button'), at());
    openLayer(); dialog().parentElement.click();
    check('FR3 a click on the backdrop closes it', !dialog(), 'a dialog');
    openLayer(); dialog().click();
    check('FR3 a click inside it does not', !!dialog(), 'no dialog');
    navTo('list');
    check('FR3 leaving the view closes the layer', !dialog() && document.activeElement === view().querySelector('h1'), at());
    openLayer(); setDataState('empty');
    check('FR3 switching data away from the item closes the layer', !dialog() && state.view === 'list', state.view);
  });

  const out = document.createElement('pre');
  out.textContent = ['PROBE-BEGIN', ...lines, 'PROBE-END'].join('\n').replace(/[<>&]/g, '?');
  document.body.replaceChildren(out);
})();
</script>
PROBE

awk -v probe="$WORK/probe.html" '
  /^<\/body>/ { while ((getline line < probe) > 0) print line }
  { print }
' "$TEMPLATE" > "$WORK/page.html"

# probe [<browser flag>...] — load the page, count its checks, and set MOTION to the preference the
# browser reported: allowed, reduced, or empty when the probe did not finish.
probe() {
  MOTION=""
  dump "$WORK/page.html" "$WORK/page.out" "$@" || true
  tr -d '\r' < "$WORK/page.out" | sed 's/.*PROBE-BEGIN/PROBE-BEGIN/' > "$WORK/lines"
  if ! grep -q '^PROBE-END' "$WORK/lines"; then
    bad "the probe did not finish, so the template's own script failed or never ran"
    return 0
  fi
  while IFS= read -r line; do
    case "$line" in
      "MOTION "*) MOTION="${line#MOTION }"; printf 'the browser reports motion is %s\n' "$MOTION" ;;
      "ok "*)     ok "${line#ok }" ;;
      "FAIL "*)   bad "${line#FAIL }" ;;
    esac
  done < "$WORK/lines"
}

probe
if [ "$MOTION" = allowed ]; then
  printf '\nagain, with reduced motion forced on\n'
  probe --force-prefers-reduced-motion
  [ "$MOTION" != allowed ] || bad "forcing reduced motion had no effect, so that half was not checked"
fi

printf '\n%s passed, %s failed\n' "$PASS" "$FAIL"
TALLIED=1
[ "$FAIL" = 0 ]
