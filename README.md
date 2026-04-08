# dolar_menubar_swift

macOS menu bar app that shows the current USD/BRL exchange rate.

## Features

- Shows USD buy rate in the menu bar (e.g. `US$ 5.67 ▲ 0.3%`)
- Auto-refreshes every 5 minutes
- Click to see buy, sell, and variation details
- No dock icon (runs as menu bar only)
- Free API, no API key needed

## Requirements

- macOS
- Xcode Command Line Tools (`xcode-select --install`)

## Build & Run

```bash
bash build.sh
open build/DolarMenuBar.app
```

## Install

```bash
cp -r build/DolarMenuBar.app /Applications/
```
