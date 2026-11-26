<div align="center">

<img src="icons/icon.svg" alt="Project Logo" width="64em" style="display: block; margin: 1em auto;" />

# Copy Font Awesome Icon Class Name

A cross-browser extension for Firefox, Chrome, and Microsoft Edge that lets you copy Font Awesome icon class names with a single click.

![Platform Support](https://img.shields.io/badge/platform-Firefox%20%7C%20Chrome%20%7C%20Edge-orange)
![Manifest Version](https://img.shields.io/badge/manifest-V3-blue)
[![GitHub License](https://img.shields.io/github/license/mtueih/copy-font-awesome-icon-class-name)](LICENSE)
[![Firefox Add-on Version](https://img.shields.io/amo/v/copy-fa-icon-class-name)](https://addons.mozilla.org/firefox/addon/copy-fa-icon-class-name/)
[![Firefox Add-on Users](https://img.shields.io/amo/users/copy-fa-icon-class-name)](https://addons.mozilla.org/firefox/addon/copy-fa-icon-class-name/)
[![Firefox Add-on Rating](https://img.shields.io/amo/rating/copy-fa-icon-class-name)](https://addons.mozilla.org/firefox/addon/copy-fa-icon-class-name/reviews/)

</div>

## Introduction

This extension adds a button to the Font Awesome icon details page. Clicking this button allows you to copy the class name of the current icon with a single click.

## Installation

### Firefox

Install from [Firefox Add-ons](https://addons.mozilla.org/firefox/addon/copy-fa-icon-class-name/).

### Chrome / Microsoft Edge

The extension is not yet published on the Chrome Web Store or the Microsoft Edge Add-ons store. For now, you can install it from source:

1. Download or clone this repository.
2. Open `chrome://extensions` in Chrome or `edge://extensions` in Edge.
3. Enable **Developer mode**.
4. Click **Load unpacked** and select the project root directory.

> Chrome and Edge 121 or later are required: newer Chromium versions ignore the Firefox-only `background.scripts` entry and use `background.service_worker` instead.

## Development

The extension uses a single `manifest.json` that works in both Firefox and Chromium-based browsers:

- `background.scripts` is used by Firefox (event page), while `background.service_worker` is used by Chrome and Edge.
- The scripts normalize the extension API namespace with `globalThis.browser ??= globalThis.chrome`.
- PNG icons are used because Chromium does not support SVG icons in the manifest.

## License

This project is licensed under the [ISC License](https://www.isc.org/licenses/) - see the [LICENSE](LICENSE) file for details.
