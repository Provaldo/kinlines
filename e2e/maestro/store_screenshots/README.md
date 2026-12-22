# App Store screenshots (iOS)

Not tests: these flows take the App Store screenshots on the iOS simulator. The `ios-screenshots` workflow in
`/codemagic.yaml` runs them, once per language (`APP_LANG=en`, `APP_LANG=el`). They live in their own folder, so
`maestro test e2e/maestro/` does not pick them up.

Order: `main.yaml` runs `setup.yaml` (fresh install, app language, the dev *Add screenshot sample* button, invented people only),
then `light.yaml` (01–05); then the workflow switches the simulator to dark mode for `dark.yaml` (08), and back to light
for `security.yaml` (07, last, because it turns the app lock on). Names match the Play screenshots in
`shared/brand/store/screenshots/`; 06 (My card) is Play only.

Variables: `APP_ID` (`app.kinlines` on iOS, which has no flavors), `APP_LANG`. Screenshots go to Maestro's `--test-output-dir`; the workflow copies them to
`build/store_screenshots/<lang>/`.

These are raw captures (iPhone Pro simulator, 1206 × 2622). The images for App Store Connect add a headline and a
phone frame: `node shared/brand/store/frame.mjs` (see `docs/product/store-listing.md`).
