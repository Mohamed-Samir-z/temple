"""Record an 11-second gameplay clip as PNG frames for ffmpeg.

The clip has to show what the game actually is now: a menu of numbered rooms
that never ends, a first puzzle, a board with a law written on it, a board the
game generated for itself, and the side door that opens a random one.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from capture_screens import BACK, handler  # noqa: E402  local asset router

from playwright.sync_api import sync_playwright

FRAMES = '/tmp/clip'
coords = json.load(open('/tmp/coords.json'))
solutions = json.load(open('/tmp/solutions.json'))
cells = coords['cells']

first = coords['tiles']['1']
sixth = coords['tiles']['6']
row_step = sixth[1] - first[1]
col_step = first[0] - coords['tiles']['2'][0]


def tile(number):
    row, col = divmod(number - 1, 5)
    return (first[0] - col * col_step, first[1] + row * row_step)


os.makedirs(FRAMES, exist_ok=True)
for name in os.listdir(FRAMES):
    os.remove(os.path.join(FRAMES, name))

index = 0


def frames(page, count, hold=125):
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
    page.wait_for_timeout(2500)
    page.evaluate("window.localStorage.setItem('flutter.highest_completed', '20')")
    page.reload(wait_until='load')
    page.wait_for_timeout(6000)

    # the menu: numbered rooms, no end in sight
    frames(page, 8)

    # the first puzzle, solved with the burst in shot
    page.mouse.click(*tile(1)); page.wait_for_timeout(1600)
    frames(page, 5)
    for row, col in solutions['gen-01']:
        page.mouse.click(*cells['gen-01:%d,%d' % (row, col)])
        frames(page, 12, hold=80)

    page.mouse.click(*BACK); page.wait_for_timeout(1100)
    frames(page, 4)

    # a board with a law on it
    page.mouse.click(*tile(13)); page.wait_for_timeout(1600)
    frames(page, 7)
    for row, col in solutions['gen-13']:
        page.mouse.click(*cells['gen-13:%d,%d' % (row, col)])
        page.wait_for_timeout(700)
    frames(page, 14, hold=80)

    page.mouse.click(*BACK); page.wait_for_timeout(1100)
    frames(page, 4)

    # a board the game built for itself
    page.mouse.click(*tile(21)); page.wait_for_timeout(2000)
    frames(page, 8)
    page.mouse.click(*BACK); page.wait_for_timeout(1100)
    frames(page, 3)

    # two laws at once
    page.mouse.click(*tile(16)); page.wait_for_timeout(1800)
    frames(page, 9)
    page.mouse.click(*BACK); page.wait_for_timeout(1100)
    frames(page, 3)

    # the side door
    page.mouse.click(*coords['random']); page.wait_for_timeout(2200)
    frames(page, 9)

    browser.close()
print('frames', index)
