// Pictures of the app for the store, taken from the website in a phone-sized window (430x932 at 3x = 1290x2796).
// Steps come from steps.json: [name, [[action, ...args], ...]]; each step ends with a picture named after it.
import { chromium } from 'playwright';
import fs from 'fs';

const steps = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const out = process.argv[3];
fs.mkdirSync(out, { recursive: true });
const browser = await chromium.launch();
const pad = process.argv[4] === 'ipad';
const ctx = await browser.newContext({
  viewport: pad ? { width: 1024, height: 1366 } : { width: 430, height: 932 }, deviceScaleFactor: pad ? 2 : 3, isMobile: true, hasTouch: true, locale: 'ar',
  userAgent: pad ? 'Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'
                 : 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' });
const page = await ctx.newPage();
await page.goto('https://www774475437-svg.github.io/salafi-library/?shots=' + Date.now(), { waitUntil: 'load' });
await page.waitForTimeout(12000);
for (const [name, acts] of steps) {
  for (const [a, ...p] of acts) {
    if (a === 'tap') await page.touchscreen.tap(p[0], p[1]);
    else if (a === 'click') await page.mouse.click(p[0], p[1]);
    else if (a === 'wait') await page.waitForTimeout(p[0]);
    else if (a === 'scroll') { await page.mouse.move(pad ? 512 : 215, 500); await page.mouse.wheel(0, p[0]); }
    else if (a === 'type') await page.keyboard.type(p[0], { delay: 60 });
    else if (a === 'key') await page.keyboard.press(p[0]);
    else if (a === 'back') { await page.goBack(); }
    else if (a === 'reload') { await page.reload(); await page.waitForTimeout(10000); }
    else if (a === 'goto') { await page.goto(p[0]); await page.waitForTimeout(10000); }
    await page.waitForTimeout(700);
  }
  await page.waitForTimeout(1500);
  if (name) await page.screenshot({ path: `${out}/${name}.png` });
  console.log('shot', name);
}
await browser.close();
