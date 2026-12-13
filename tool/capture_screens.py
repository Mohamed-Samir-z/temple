"""Capture real gameplay screenshots from the release web build.

Runs a headless Chrome over build/web with every request served from disk, so
no network is needed. Coordinates come from test/layout_probe_test.dart.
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
BACK = (34.0, 28.0)   # the HUD menu button, top-left
DAILY_CARD = (369.9, 882.0)
DAILY_MIRROR_A = (315.25, 707.25)   # row 3, col 2
DAILY_MIRROR_C = (449.5, 640.1)     # row 0, col 2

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
    cards, cells = coords['cards'], coords['cells']
    os.makedirs(OUT, exist_ok=True)

    def shot(page, name):
        page.screenshot(path=os.path.join(OUT, f'{name}.png'))
        print('shot', name)

    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path='/usr/bin/google-chrome',
                                    args=['--no-sandbox', '--disable-dev-shm-usage'])
        page = browser.new_page(viewport={'width': 720, 'height': 1600}, device_scale_factor=2)
        page.route('**/*', handler)
        page.on('pageerror', lambda e: print('PAGEERROR', str(e)[:200]))

        page.goto('http://temple.local/', wait_until='load')
        page.wait_for_timeout(6000)
        shot(page, '01_home')

        # today's puzzle, under the one-colour law
        page.mouse.click(*DAILY_CARD); page.wait_for_timeout(1800)
        shot(page, '09_daily_colour')
        page.mouse.click(*DAILY_MIRROR_A); page.wait_for_timeout(1000)
        shot(page, '10_daily_aim')
        page.mouse.click(*DAILY_MIRROR_C); page.wait_for_timeout(1800)
        shot(page, '11_daily_solved')
        page.mouse.click(BACK[0], BACK[1]); page.wait_for_timeout(1200)

        page.mouse.click(*cards[0]); page.wait_for_timeout(1800)
        shot(page, '02_level1_start')
        page.mouse.click(*cells['first-light:4,4']); page.wait_for_timeout(1700)
        shot(page, '03_level1_solved')

        # Back to the menu through the HUD button, then into the next puzzle.
        page.mouse.click(BACK[0], BACK[1]); page.wait_for_timeout(1400)
        page.mouse.click(*cards[1]); page.wait_for_timeout(1800)
        shot(page, '04_level2_block')
        page.mouse.click(*cells['stone:3,2']); page.wait_for_timeout(1100)
        shot(page, '05_level2_turned')
        page.mouse.click(*cells['stone:5,2']); page.wait_for_timeout(1700)
        shot(page, '06_level2_solved')

        page.mouse.click(BACK[0], BACK[1]); page.wait_for_timeout(1400)
        page.mouse.click(*cards[2]); page.wait_for_timeout(1800)
        shot(page, '07_level3_start')
        for key in ('two-mirrors:0,3', 'two-mirrors:6,3', 'two-mirrors:6,6'):
            page.mouse.click(*cells[key]); page.wait_for_timeout(900)
        page.wait_for_timeout(1000)
        shot(page, '08_level3_solved')
        browser.close()


if __name__ == '__main__':
    sys.exit(main())
