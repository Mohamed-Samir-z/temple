"""Capture real gameplay screenshots from the release web build.

Runs a headless Chrome over build/web with every request served from disk, so
no network is needed. Coordinates come from test/layout_probe_test.dart and the
taps come from tool/print_solutions.dart, so nothing here is guessed.
"""
import glob
import json
import os
import sys
from urllib.parse import urlparse

from playwright.sync_api import sync_playwright

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'build', 'web')
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'docs', 'screens')
COORDS = '/tmp/coords.json'
SOLUTIONS = '/tmp/solutions.json'
BACK = (34.0, 28.0)   # the HUD menu button, top-left

MIME = {'.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript',
        '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png',
        '.otf': 'font/otf', '.ttf': 'font/ttf', '.css': 'text/css', '.map': 'application/json',
        '.symbols': 'text/plain', '.ico': 'image/x-icon', '.wav': 'audio/wav'}

ROBOTO = '/tmp/sdk/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf'
ARABIC = glob.glob('/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf')
ARABIC = ARABIC[0] if ARABIC else glob.glob('/usr/share/fonts/truetype/noto/NotoKufiArabic-Regular.ttf')[0]


def local_for(url):
    u = urlparse(url)
    name = os.path.basename(u.path)
    if 'fonts.gstatic' in u.netloc:
        return ROBOTO if 'roboto' in u.path.lower() else ARABIC
    if 'gstatic' in u.netloc or 'googleapis' in u.netloc:
        for base in ('canvaskit', 'assets', ''):
            cand = os.path.join(ROOT, base, name)
            if os.path.isfile(cand):
                return cand
        return None
    path = u.path.lstrip('/') or 'index.html'
    cand = os.path.join(ROOT, path)
    return cand if os.path.isfile(cand) else None


def handler(route):
    found = local_for(route.request.url)
    if found is None:
        route.fulfill(status=404, body='missing')
        return
    route.fulfill(path=found,
                  content_type=MIME.get(os.path.splitext(found)[1], 'application/octet-stream'))


def main():
    coords = json.load(open(COORDS))
    cells = coords['cells']
    solutions = json.load(open(SOLUTIONS))

    first = coords['tiles']['1']
    sixth = coords['tiles']['6']
    row_step = sixth[1] - first[1]
    col_step = first[0] - coords['tiles']['2'][0]

    def tile(number):
        row, col = divmod(number - 1, 5)
        return (first[0] - col * col_step, first[1] + row * row_step)

    def tap_solution(page, level_id, settle=1500):
        for row, col in solutions[level_id]:
            page.mouse.click(*cells['%s:%d,%d' % (level_id, row, col)])
            page.wait_for_timeout(900)
        page.wait_for_timeout(settle)

    def solve_and_catch_burst(page, level_id, name):
        """Taps the answer, then shoots while the light is still flying."""
        answer = solutions[level_id]
        for row, col in answer[:-1]:
            page.mouse.click(*cells['%s:%d,%d' % (level_id, row, col)])
            page.wait_for_timeout(900)
        row, col = answer[-1]
        page.mouse.click(*cells['%s:%d,%d' % (level_id, row, col)])
        page.wait_for_timeout(230)
        page.screenshot(path=os.path.join(OUT, name + '.png'))
        print('shot', name, '(mid-burst)')
        page.wait_for_timeout(1200)

    os.makedirs(OUT, exist_ok=True)

    def shot(page, name):
        page.screenshot(path=os.path.join(OUT, name + '.png'))
        print('shot', name)

    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path='/usr/bin/google-chrome',
                                    args=['--no-sandbox', '--disable-dev-shm-usage'])
        page = browser.new_page(viewport={'width': 720, 'height': 1600}, device_scale_factor=2)
        page.route('**/*', handler)
        page.on('pageerror', lambda e: print('PAGEERROR', str(e)[:200]))

        page.goto('http://temple.local/', wait_until='load')
        page.wait_for_timeout(3000)
        # A player twenty rooms in: the window is three past the last win, so
        # the menu needs a save that far along to show a real campaign.
        page.evaluate("window.localStorage.setItem('flutter.highest_completed', '20')")
        page.reload(wait_until='load')
        page.wait_for_timeout(6000)
        shot(page, '01_home')

        # today's puzzle under its law
        if 'daily' in coords:
            page.mouse.click(*coords['daily'])
            page.wait_for_timeout(1800)
            shot(page, '09_daily_law')
            tap_solution(page, 'daily-one-colour')
            shot(page, '10_daily_solved')
            page.mouse.click(*BACK)
            page.wait_for_timeout(1400)

        # the tutorial room
        page.mouse.click(*tile(1))
        page.wait_for_timeout(1800)
        shot(page, '02_level1_start')
        solve_and_catch_burst(page, 'gen-01', '03_level1_solved')
        page.mouse.click(*BACK)
        page.wait_for_timeout(1400)

        # three taps
        page.mouse.click(*tile(8))
        page.wait_for_timeout(1800)
        shot(page, '04_level8_start')
        tap_solution(page, 'gen-08')
        shot(page, '05_level8_solved')
        page.mouse.click(*BACK)
        page.wait_for_timeout(1400)

        # the first law: the beam may bounce only so many times
        page.mouse.click(*tile(13))
        page.wait_for_timeout(1800)
        shot(page, '06_level13_law')
        tap_solution(page, 'gen-13')
        shot(page, '07_level13_solved')
        page.mouse.click(*BACK)
        page.wait_for_timeout(1400)

        # two laws at once
        page.mouse.click(*tile(16))
        page.wait_for_timeout(1800)
        shot(page, '08_level16_laws')
        page.mouse.click(*BACK)
        page.wait_for_timeout(1400)

        # past twenty: the board the game builds for itself
        page.mouse.click(*tile(21))
        page.wait_for_timeout(2200)
        shot(page, '11_level21_generated')
        page.mouse.click(*BACK)
        page.wait_for_timeout(1400)

        # the side door: a generated room from a random number
        if 'random' in coords:
            page.mouse.click(*coords['random'])
            page.wait_for_timeout(2400)
            shot(page, '12_random_level')

        browser.close()


if __name__ == '__main__':
    sys.exit(main())
