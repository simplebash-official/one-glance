<div align="center">

# One Glance: 304 card game score counter for Android

**Take one photo of a 304 hand and see the points of both teams.** Free, no account, and it works offline.

[![Download the APK](https://img.shields.io/badge/Download-APK_for_Android-CFDB85?style=for-the-badge&labelColor=262626&logo=android&logoColor=white)](https://github.com/simplebash-official/one-glance/releases/latest/download/one-glance.apk) [![Website](https://img.shields.io/badge/Website-simplebash.com-AAA0DD?style=for-the-badge&labelColor=262626)](https://www.simplebash.com/one-glance)

[![Newest version](https://img.shields.io/github/v/release/simplebash-official/one-glance?filter=v*&label=version&labelColor=262626&color=CFDB85)](https://github.com/simplebash-official/one-glance/releases/latest) [![Check](https://img.shields.io/github/actions/workflow/status/simplebash-official/one-glance/check.yml?branch=master&label=tests&labelColor=262626)](https://github.com/simplebash-official/one-glance/actions/workflows/check.yml) [![Licence AGPL-3.0](https://img.shields.io/badge/licence-AGPL--3.0-8FB0E6?labelColor=262626)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.svg">
  <img alt="One Glance, an Android app that counts a 304 hand from one photo in under a second" src="docs/readme/hero-light.svg" width="100%">
</picture>

<br>

<img alt="The One Glance app scanning a fan of playing cards on a Pixel 9a and counting up the 304 points" src="docs/readme/demo.webp" width="300">

<sub>Recorded on a Pixel 9a: the scan line passes, the cards light up, and the total counts up.</sub>

</div>

## Install

1. On your Android phone, **[download the APK](https://github.com/simplebash-official/one-glance/releases/latest/download/one-glance.apk)**.
2. Open the file. Android asks if your browser may install apps: allow it, then press **Install**.
3. Open One Glance once with internet. It downloads its card reader (76 MB), and after that it needs no internet.

It needs **Android 12 or newer** and a **64-bit** phone. To update, download the newest APK and install it over the old one.

<details>
<summary><b>Check that the file is the real one</b></summary>

<br>

Every release has a `one-glance.apk.sha256` file next to the APK. Download both to the same folder on a computer and run:

```bash
shasum -a 256 -c one-glance.apk.sha256
```

</details>

<img src="docs/readme/divider.svg" width="100%" alt="">

## What it does

**304** is a trick-taking card game loved in Sri Lanka. At the end of a round someone has to add up the cards: jacks are 30, nines 20, aces 11 and so on, and a full deck is worth 304. One Glance does that sum from a single photo.

<div align="center">

| 1. Photograph the hand | 2. See every card it found | 3. Both teams, scored |
|:---:|:---:|:---:|
| <img src="docs/readme/shots/light_home.png" width="230" alt="One Glance start screen with the points of each 304 card"> | <img src="docs/readme/shots/light_viewer.png" width="230" alt="Photo of a hand with a box and a label on every playing card"> | <img src="docs/readme/shots/light_result.png" width="230" alt="304 score of both teams: this team 72, other team 232"> |
| Fan the cards so each top-left corner shows. Use the camera or any photo. | A lime box means the card scores. Pinch to zoom: the boxes and labels stay sharp. | This hand has 72, so the other team has 304 − 72 = 232. |

</div>

## The 304 points

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/points-dark.svg">
  <img alt="J 30, 9 20, A 11, 10 10, K 3, Q 2, every other card 0; 304 in a deck" src="docs/readme/points-light.svg" width="100%">
</picture>

Some villages play with their own numbers, for example kings and queens worth nothing. Every value can be changed in **Settings**, including setting it to 0, and the "other team" total follows your numbers.

## Screens

<div align="center">

| | Light | Dark |
|---|:---:|:---:|
| **Home** | <img src="docs/readme/shots/light_home.png" width="220" alt="Home, light"> | <img src="docs/readme/shots/dark_home.png" width="220" alt="Home, dark"> |
| **Result** | <img src="docs/readme/shots/light_result.png" width="220" alt="Result, light"> | <img src="docs/readme/shots/dark_result.png" width="220" alt="Result, dark"> |
| **Zoom** | <img src="docs/readme/shots/light_viewer.png" width="220" alt="Zoom viewer, light"> | <img src="docs/readme/shots/dark_viewer.png" width="220" alt="Zoom viewer, dark"> |
| **Settings** | <img src="docs/readme/shots/light_settings.png" width="220" alt="Settings with standard points"> | <img src="docs/readme/shots/dark_settings_custom.png" width="220" alt="Settings with village points"> |

<sub>Right column, Settings: one player's own village rules, 28 points in a full deck.</sub>

</div>

## Questions

**What is the card game 304?**
A trick-taking card game loved in Sri Lanka, usually played by two teams. Its name is the number of points in the pack.

**How is 304 scored?**
Jack 30, nine 20, ace 11, ten 10, king 3, queen 2, and every other card 0. That is 76 points in each suit and 304 in the pack.

**Does the app work offline?**
Yes. It needs the internet once, to download the card reader when you first open it.

**Are my photos sent anywhere?**
No. Every card is read on the phone itself, and there is no account.

**My village uses other points. Can I change them?**
Yes. Every card's points can be changed in **Settings**.

**What if it reads a card wrong?**
Tap the card to leave it out, or add the right one, and the score follows. If it keeps happening, please [open an issue](https://github.com/simplebash-official/one-glance/issues).

**Is there an iPhone version?**
Not yet.

<img src="docs/readme/divider.svg" width="100%" alt="">

## For developers

One Glance is a Flutter app. It finds playing cards with a YOLO11 object detection model that runs on the phone with LiteRT (TensorFlow Lite), and cleans dim photos with OpenCV.

<div align="center">

<a href="#build-it-yourself"><img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.50%2B-AAA0DD?style=for-the-badge&labelColor=262626"></a> <a href="#how-it-works"><img alt="LiteRT on GPU" src="https://img.shields.io/badge/LiteRT-GPU-8FB0E6?style=for-the-badge&labelColor=262626"></a> <a href="#low-light"><img alt="OpenCV 4.13" src="https://img.shields.io/badge/OpenCV-4.13-F0937E?style=for-the-badge&labelColor=262626"></a> <a href="#build-it-yourself"><img alt="Android 12+" src="https://img.shields.io/badge/Android-12%2B-B8C66A?style=for-the-badge&labelColor=262626"></a> <a href="#license-and-credits"><img alt="Model AGPL-3.0" src="https://img.shields.io/badge/model-AGPL--3.0-CFDB85?style=for-the-badge&labelColor=262626"></a>

</div>

## How it works

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/diagrams/pipeline-dark.png">
  <img alt="Pipeline: photo, light check, OpenCV clean-up when dim, YOLO11s at 960 then 1280 on the GPU, best box per card, points, both teams" src="docs/readme/diagrams/pipeline-light.png" width="100%">
</picture>

1. **Light check.** The app measures how bright the *card faces* are (the 99th percentile of brightness), not the whole photo. A dark table on its own doesn't count as a dark photo.
2. **Clean-up, only when it's dim.** Photos in good light go straight to the model, untouched. Dim or dark photos are denoised and given local contrast with OpenCV first ([details below](#low-light)).
3. **Two looks, on the GPU.** A YOLO11s card model runs through LiteRT on the phone's GPU at 960 px, and its cards appear on screen at once. It then looks again at 1280 px for the small corners it missed.
4. **One box per card.** The model has 52 labels, one per card. Each label keeps only its best box, so a card can never count twice.
5. **Points.** Your rules give this hand's total. The other team's total is the deck total minus this hand.

The model work runs on a worker isolate, so the screen never waits for it.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/diagrams/two-corners-dark.png">
  <img alt="A card shows its rank and suit in two corners; the best box per label means J of spades is counted once" src="docs/readme/diagrams/two-corners-light.png" width="100%">
</picture>

## Speed

Measured on a **Pixel 9a**, release build:

| | |
|---|---|
| First cards on screen | **~0.27 s** |
| Photo to final score | **~0.7 s** (0.72 s for the hand above) |
| Cold start | **~0.25 s** |
| Heaviest frame while counting | **19.8 ms** late (worker isolate) |

<details>
<summary><b>What was tried and dropped</b></summary>

<br>

Each idea was measured on the phone and kept only if every card stayed the same.

- **fp16 on the GPU:** twice as fast, but it moved one box (10♦ on a test photo), so it was dropped.
- **960 px only:** faster, but it lost a card (4♦). The 1280 pass stays.
- **1280 px only, rectangular inputs, more or fewer CPU threads, XNNPACK:** slower, or less than 5 % faster.
- **Brightening dark photos (gamma, stretch, gain):** found *fewer* cards than doing nothing. This led to the OpenCV clean-up below.
- **The Android emulator's GPU** gives wrong answers (it missed 7♠), so the app is only tested on a real phone.

</details>

<img src="docs/readme/divider.svg" width="100%" alt="">

## Low light

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/diagrams/light-dark.png">
  <img alt="Card-face brightness: 150 or more is good, 80 to 149 is dim, under 80 is dark" src="docs/readme/diagrams/light-light.png" width="100%">
</picture>

A dim photo is cleaned up before counting:
1. Shrunk to 1280 px.
2. Non-local-means denoise.
3. CLAHE on the lightness channel.

This was tested on **180 real hands (1,902 cards)**, each darkened three ways. The Dart port gives the same cards as the Python reference on all **540** dark copies, on both the Mac and the phone.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/low-light-dark.svg">
  <img alt="Cards found: 0.2x light 1637 to 1669, 0.1x light 1357 to 1518, 0.05x light 870 to 1154" src="docs/readme/low-light-light.svg" width="100%">
</picture>

**The trade-offs, stated plainly:**
- At 0.05× light, cleaning finds 284 more cards but also 46 more wrong ones, so very dark photos still ask for a retake.
- The clean-up takes about 1.2 s on the phone.
- OpenCV adds about 24 MB to the APK.
- Photos in good light skip all of this.

## Accuracy and tests

- **Same answer as the reference.** On four test photos the phone gives **72, 40, 123 and 77** points, the same three runs in a row. Its boxes are within 4 px of the Python reference.
- **Low light.** All 540 darkened copies give the same cards on the Pixel as on the Mac.
- **Light check.** The light check is tested on 135 photos.

```bash
flutter test                        # everything
flutter test --exclude-tags photos  # what CI runs: the tagged tests need the photos in ../photos
```

| Tests | What they cover |
|---|---|
| `test/score_test.dart`, `settings_test.dart` | points, custom rules (0 allowed), stored settings |
| `test/detector_test.dart`, `photo_overlay_test.dart` | decoding the model, boxes and labels on the photo and in zoom |
| `test/light_test.dart`, `light_photos_test.dart` | the light check on 135 photos |
| `test/model_store_test.dart` | download, resume, damaged and short files |
| `test/clean_test.dart` | the OpenCV clean-up matches the Python reference |
| `test/screens_test.dart` | every screen, both themes, status bar safety |
| `integration_test/*` | on-device parity, frame timing, the 540 dark copies |

## Build it yourself

You need:
- Flutter **3.50+** (the pipeline uses 3.50.1).
- The Android NDK and **cmake**. OpenCV is built from source by a build hook, and only the `imgproc` and `photo` modules are included.
- A real Android 12+ phone with a GPU.

**The model files are not in the app or this repo.** The app downloads them on first open from the [`models-v1` release](https://github.com/simplebash-official/one-glance/releases/tag/models-v1).

To make them again:
1. Download [lgd-cards-gen4](https://huggingface.co/sroot/lgd-cards-gen4).
2. Export it with Ultralytics at both sizes:

```python
from ultralytics import YOLO
for size in (960, 1280):
    YOLO("best.pt").export(format="litert", imgsz=size)   # then name it model_{size}.tflite
```

3. Upload both to a new release, and put its tag, sizes and SHA-256 hashes in `lib/model_store.dart`.

Then run it on the phone:

```bash
flutter run --profile
```

### Release build

Release builds are 64-bit ARM only and need your own key in `android/key.properties` (kept out of git):

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

```bash
flutter build appbundle --release
```

### Publishing a release

Once, put the signing key into the repository's secrets:

```bash
scripts/set-release-secrets.sh ~/one-glance-upload.jks
```

Then push a version tag. GitHub builds the APK, checks it and publishes it:

```bash
git tag v1.0.1 && git push origin v1.0.1
```

The newest APK is always at
`https://github.com/simplebash-official/one-glance/releases/latest/download/one-glance.apk`.

## Project map

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/diagrams/app-map-dark.png">
  <img alt="App map: splash, home, camera, gallery, zoom viewer, settings, about" src="docs/readme/diagrams/app-map-light.png" width="100%">
</picture>

```text
lib/
├── main.dart              app start, themes
├── detector.dart          LiteRT GPU model, letterbox, best box per card, 960 then 1280
├── light.dart             card-face brightness: good, dim, dark
├── clean.dart             OpenCV clean-up for dim photos
├── model_store.dart       downloads and checks the model files
├── wavy_bar.dart          the wavy progress bar of the download screen
├── score.dart             points, custom rules, other team
├── settings.dart          stored points and theme
├── photo_overlay.dart     boxes and labels, sharp at any zoom
├── motion.dart            animation timings
├── theme.dart, widgets.dart
└── screens/               splash, download, home, camera, settings, add card sheet, about
```

## License and credits

- **This app's code** is licensed **AGPL-3.0** ([LICENSE](LICENSE)), the same licence as the card model it uses.
- **The card model** is [lgd-cards-gen4](https://huggingface.co/sroot/lgd-cards-gen4), a fine-tune of Ultralytics YOLO11s, licensed **AGPL-3.0**. An app that ships it inherits those terms.
- **[OpenCV](https://opencv.org)** through [dartcv4](https://pub.dev/packages/dartcv4), and **[LiteRT](https://ai.google.dev/edge/litert)** through [flutter_litert](https://pub.dev/packages/flutter_litert).
- **[Figtree](https://github.com/erikdkennedy/figtree)** font (OFL).
- The diagrams were drawn in [Excalidraw](https://excalidraw.com). Their sources are in [`docs/readme/diagrams`](docs/readme/diagrams).

<div align="center">

<br>

**Made by [SimpleBash](https://www.simplebash.com) · Mayura Sandakalum**

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/readme/stack-dark.svg">
  <img alt="Flutter, YOLO11s lgd-gen4, LiteRT on GPU, OpenCV 4.13, Android 12+, tested on Pixel 9a" src="docs/readme/stack-light.svg" width="100%">
</picture>

</div>
