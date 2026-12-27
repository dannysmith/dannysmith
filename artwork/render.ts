// Renders each .artwork element in index.html to ../images/<id>-light.png and <id>-dark.png,
// which the README shows according to the visitor's GitHub theme.
//
//   bun install && bunx playwright install chromium-headless-shell   (once)
//   bun run render
//
// Run it on a Mac, so that emoji are drawn in Apple's style.
import { chromium } from 'playwright'

const browser = await chromium.launch({
  // Chromium can't start its helper processes inside the Claude Code sandbox.
  args: process.env.SANDBOX_RUNTIME ? ['--single-process'] : [],
})
const page = await browser.newPage({ viewport: { width: 1800, height: 1200 } })
await page.goto(new URL('index.html', import.meta.url).href)

for (const mode of ['light', 'dark'] as const) {
  await page.emulateMedia({ colorScheme: mode })
  await page.evaluate(() =>
    Promise.all([document.fonts.ready, ...[...document.images].map(image => image.decode())]),
  )
  for (const artwork of await page.locator('.artwork').all()) {
    const name = `${await artwork.getAttribute('id')}-${mode}.png`
    await artwork.screenshot({
      path: new URL(`../images/${name}`, import.meta.url).pathname,
      omitBackground: true,
    })
    console.log(name)
  }
}

await browser.close()
