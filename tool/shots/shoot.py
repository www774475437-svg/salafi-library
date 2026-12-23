"""Raw pictures of the app for the store pages, taken from a web build in a phone-sized window
(430x932 at 3x = 1290x2796) or an iPad-sized one (1024x1366 at 2x = 2048x2732).

    flutter build web --release --base-href / --dart-define=SHOTS=true     (shows what the phone app shows)
    (cd build/web && python3 -m http.server 8123) &
    python3 tool/shots/shoot.py tool/shots/steps.json RAW_DIR phone
    python3 tool/shots/shoot.py tool/shots/steps_ipad.json RAW_DIR ipad
    python3 tool/shots/compose.py RAW_DIR OUT_DIR                          (the finished store pictures)

Steps: [name, [[action, ...args], ...]]; each step ends with a picture named after it.
"""
import sys, json, asyncio, os
from playwright.async_api import async_playwright
steps=json.loads(open(sys.argv[1]).read()); out=sys.argv[2]; pad = len(sys.argv)>3 and sys.argv[3]=='ipad'
URL=(sys.argv[4] if len(sys.argv)>4 else 'http://localhost:8123/')+'?shots=1'
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=os.environ.get('CHROME','/usr/bin/google-chrome'), args=['--no-sandbox','--use-gl=swiftshader','--enable-unsafe-swiftshader'])
        ctx=await b.new_context(viewport={'width':1024,'height':1366} if pad else {'width':430,'height':932}, device_scale_factor=2 if pad else 3, is_mobile=True, has_touch=True, locale='ar',
            user_agent=('Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' if pad else 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'))
        page=await ctx.new_page()
        await page.goto(URL, wait_until='load'); await page.wait_for_timeout(10000)
        for name, acts in steps:
            for a,*q in acts:
                if a=='tap': await page.touchscreen.tap(q[0],q[1])
                elif a=='click': await page.mouse.click(q[0],q[1])
                elif a=='wait': await page.wait_for_timeout(q[0])
                elif a=='scroll':
                    await page.mouse.move(512 if pad else 215,500); await page.mouse.wheel(0,q[0])
                elif a=='swipe':
                    cdp=await ctx.new_cdp_session(page)
                    x=q[1] if len(q)>1 else (512 if pad else 215); y0=q[2] if len(q)>2 else 700; d=q[0]; n=max(8,abs(d)//12)
                    await cdp.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x,'y':y0}]})
                    for i in range(1,n+1):
                        await cdp.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x,'y':y0-d*i/n}]}); await page.wait_for_timeout(16)
                    await page.wait_for_timeout(350)
                    await cdp.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]})
                elif a=='type': await page.keyboard.type(q[0], delay=60)
                elif a=='key': await page.keyboard.press(q[0])
                elif a=='back': await page.go_back()
                elif a=='reload':
                    await page.goto(URL+'&r='+str(q[0] if q else 1), wait_until='load'); await page.wait_for_timeout(9000)
                await page.wait_for_timeout(700)
            await page.wait_for_timeout(1500)
            if name: await page.screenshot(path=f'{out}/{name}.png'); print('shot',name)
        await b.close()
asyncio.run(main())
