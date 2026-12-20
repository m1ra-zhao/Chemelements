# Elements

Interactive Chemistry Reference & 3D Lab — available on the **Web** and as a native **macOS** app built with SwiftUI, SceneKit, and Liquid Glass styling.

🌐 **Live Web App:** **[https://m1ra-zhao.github.io/Chemelements/](https://m1ra-zhao.github.io/Chemelements/)** *(supports offline PWA installation)*  
💻 **macOS Download:** **[Latest Release (.dmg)](https://github.com/m1ra-zhao/Chemelements/releases)** *(macOS 14+)*

[Send feedback via Wenjuanxing](https://v.wjx.cn/vm/PpDDBSx.aspx#) from the Feedback button on the web or in the Mac app.

## Mac updates

Starting with the packaged 1.3.3 app, use **Elements → Check for Updates…** to check GitHub Releases. Automatic checks run at most once per day while the app is active and can be disabled in the Elements menu. You can defer or skip a release. A manual check also shows skipped versions.

Publish stable releases with a tag like `v1.3.4`, a matching bundle version and an asset named `Elements.dmg`. The app verifies the downloaded file against the size and SHA-256 digest provided by GitHub. When there is no compatible asset or digest, it offers the releases page. Finish installing in Finder after saving work and quitting Elements. Existing older installations need a one-time manual upgrade.

## Features

- **Data Tables:** Interactive 118-element Periodic Table alongside IB Chemistry Data Booklet (First assessment 2025, v1.1) property tables (Electronegativity; Melting & Boiling Points at 101.325 kPa; First Ionization Energy, Electron Affinity & Electronegativity; Atomic & Ionic Radii).
- **Formulas, Constants & Calculators:** Searchable IB Chemistry formulas, physical constants, and reference tables, plus 5 interactive solvers for Ideal Gas (`PV = nRT`), Gibbs Free Energy (`ΔG = ΔH − TΔS`), Dilution (`c₁V₁ = c₂V₂`), `pH / pOH / [H⁺] / [OH⁻]`, and Galvanic Cell potentials (`E°cell`, `ΔG°`).
- **3D Molecule Builder & Atomic Structure:**
  - Drag or click elements from the Periodic Table Palette to build 3D molecules with VSEPR geometry, CPK colors, single/double/triple/coordination bonds, valence orbitals (`s`, `p`, `d`, `f`), electron probability clouds, bond length & angle measurement, 3D net dipole vectors, PNG/XYZ export, and Fisher SDS lookup.
  - Built-in IUPAC, common-name, formula, and **hydrate** parser (e.g. `glucose`, `1,2-difluoroethane`, `CuSO4·5H2O`, `KAl(SO4)2·12H2O`) with 3D coordination-bond rendering.
  - Embedded **Atomic Structure** 3D viewer (`Bohr`, `s/p/d/f`, `Cloud` modes) synchronized with the active element, with interactive proton/neutron/electron controls for isotopes & ions and clickable subshell highlighting.
- **Reactions & Beaker Simulation:** Multi-reactant reaction predictor (combustion, redox, thermite, precipitation, neutralization, 26-metal activity series displacement, and hydrate reactions) with a live Beaker Simulation (phase, color, precipitate, gas, and flame color), built-in **Equation Balancer & Limiting Reagent** calculator, and **Acid–Base Titration Curve Simulator**.
- **Spectrum:** Visible-range (380–750 nm) atomic emission & absorption line spectra with animated quantum electron transitions and photon release, plus an IR functional group peak matcher.

## Spectrum data and limits

Both clients use the [NIST Handbook of Basic Atomic Spectroscopic Data](https://physics.nist.gov/PhysRefData/Handbook/periodictable.htm). The catalog selects neutral atoms (stage I) in the **Strong Lines** tables, within 380–750 nm in standard air. Wavelengths are converted from Å to nm by dividing by ten. This selection has 2,831 entries across 93 elements. An empty result for another element means no entry in this selection. It says nothing about lines outside the selection.

- [Hydrogen](https://physics.nist.gov/PhysRefData/Handbook/Tables/hydrogentable2.htm) shows Balmer transitions between n = 2 and n = 3…9. Fine-structure components remain individually selectable in the wavelength list. For 491 entries with a matching neutral **Persistent Lines** record, the catalog includes lower and upper term values in cm⁻¹, checked against the photon wavenumber within 0.35 cm⁻¹. See the [sodium doublet](https://physics.nist.gov/PhysRefData/Handbook/Tables/sodiumtable3.htm). Unassigned levels have generic labels.
- The energy calculation converts air wavelengths to vacuum using the Peck–Reeder refractive index before applying E = hc/λ. See [NIST wavelength and intensity conventions](https://physics.nist.gov/PhysRefData/ASD/Html/lineshelp.html). Colours and brightness are illustrative. Relative emission intensities depend on the source. Absorption markers indicate possible reverse transitions with occupied lower states. They do not predict absorption strengths or the spectrum of a specific sample.
- The organic IR view illustrates [characteristic group ranges](https://chem.libretexts.org/Ancillary_Materials/Laboratory_Experiments/Wet_Lab_Experiments/Organic_Chemistry_Labs/Lab_I/10%253A_Infrared_Spectroscopy/10.07%253A_Functional_Groups_and_IR_Tables). It uses named examples and idealized dips in transmittance. Use a specific compound name to distinguish isomers. The web MS hints are candidate ions at nominal mass for singly charged ions. Neither panel displays measured data.

After editing `web/spectral_lines.js` or the organic band definitions and aliases, run `node scripts/sync-spectra.js` to update the embedded Swift catalog. Run `node tests/run_ci_tests.js` to check consistency, reference lines and molecular examples.

## Download & Install (macOS 14+)

1. Download **`Elements.dmg`** from the [Releases](https://github.com/m1ra-zhao/Chemelements/releases) page.
2. Open `Elements.dmg` and drag **`Elements.app`** into your **Applications** folder.
3. **First launch:** Because the app is not notarized with a paid Apple Developer account, macOS will show a security warning the first time you open it:
   - Open `Elements.app` once and click **Done** on the warning dialog.
   - Open **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**.
   - *(Alternative)* Run `xattr -cr /Applications/Elements.app` in Terminal.

## Build & Run Locally

### macOS App
Build with Xcode 26 or newer and the macOS 26+ SDK. The minimum runtime is still macOS 14. SwiftUI uses native Liquid Glass on macOS 26+ and alternate materials on older versions.

```bash
swift build -c release
```

To generate a universal, ad-hoc signed test image at `dist/Elements.dmg`, pass the release version to the packaging script.

```bash
./scripts/package-macos.sh 1.3.3
```

The script passes the SDK path to Clang at link time and checks the linked SDK of both architectures before packaging. Check `xcrun vtool -show-build /Applications/Elements.app/Contents/MacOS/Elements` on an installed copy. Expect `minos 14.0` and `sdk 26.0` or later. When comparing Macs, check Liquid Glass in Appearance and Reduce Transparency in Accessibility → Display.

### Web App
Open **[https://m1ra-zhao.github.io/Chemelements/](https://m1ra-zhao.github.io/Chemelements/)**, or serve `web/` locally:

```bash
python3 -m http.server 8080 --directory web
```

The site loads `web/liquid-glass.js` directly. Chromium uses SVG displacement on the backdrop. Safari and Firefox use translucent blur and CSS highlights. The browser effects are independent of SwiftUI. Reload once after the updated service worker activates to use the new cached assets.

## Project Structure

- `Sources/Elements/` — Native macOS app (SwiftUI, SceneKit, chemistry engine & IUPAC parser)
- `web/` — Web application & PWA (`index.html`, `app.js`, `chem_engine.js`, `chem_3d.js`, `ib_tables.js`, `styles.css`)
- `.github/workflows/` — CI & GitHub Pages deployment workflows
