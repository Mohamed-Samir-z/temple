"""Record a short gameplay clip (three levels) as PNG frames for ffmpeg."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from capture_screens import BACK, handler  # noqa: E402  local asset router

from playwright.sync_api import sync_playwright

FRAMES = '/tmp/clip'
coords = json.load(open('/tmp/coords.json'))
cards, cells = coords['cards'], coords['cells']
os.makedirs(FRAMES, exist_ok=True)
for name in os.listdir(FRAMES):
    os.remove(os.path.join(FRAMES, name))

index = 0


def frames(page, count, hold=90):
    global index
    for _ in range(count):
        page.screenshot(path=f'{FRAMES}/f{index:03d}.png')
        index += 1
        page.wait_for_timeout(hold)


with sync_playwright() as p:
    browser = p.chromium.launch(executable_path='/usr/bin/google-chrome',
                                args=['--no-sandbox', '--disable-dev-shm-usage'])
    page = browser.new_page(viewport={'width': 720, 'height': 1600}, device_scale_factor=1)
    page.route('**/*', handler)
    page.goto('http://temple.local/', wait_until='load')
    page.wait_for_timeout(6000)

    frames(page, 4)                                   # menu
    page.mouse.click(*cards[0]); page.wait_for_timeout(1500)
    frames(page, 6)
    page.mouse.click(*cells['first-light:4,4']); frames(page, 12)

    page.mouse.click(BACK[0], BACK[1]); page.wait_for_timeout(1100)
    frames(page, 4)
    page.mouse.click(*cards[1]); page.wait_for_timeout(1500)
    frames(page, 6)
    page.mouse.click(*cells['stone:3,2']); frames(page, 6)
    page.mouse.click(*cells['stone:5,2']); frames(page, 12)

    page.mouse.click(BACK[0], BACK[1]); page.wait_for_timeout(1100)
    frames(page, 4)
    page.mouse.click(*cards[2]); page.wait_for_timeout(1500)
    frames(page, 6)
    page.mouse.click(*cells['two-mirrors:0,3']); frames(page, 5)
    page.mouse.click(*cells['two-mirrors:6,3']); frames(page, 5)
    page.mouse.click(*cells['two-mirrors:6,6']); frames(page, 14)

    browser.close()
print('frames', index)
