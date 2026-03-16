# FlashForge Creator Pro 2 / Creator Pro 3 for PrusaSlicer

PrusaSlicer does not natively emit FlashForge `.gx` files. This repo adds:

- FlashForge vendor profiles for **Creator Pro 2** and **Creator Pro 3**
- Single, dual, ditto, and mirror printer presets
- A Python post-processor that converts PrusaSlicer's output into printer-ready `.gx`
- A **Windows installer** so you can get slicing quickly

## Quick start on Windows

### Option 1: download the repo and run the installer

1. Download this repo as a ZIP and extract it
2. Open PowerShell in the extracted folder
3. Run:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### Option 2: one-liner with curl

```powershell
curl -L https://raw.githubusercontent.com/tazomatalax/flashforge-prusaslicer-creatorpro2-3/main/install.ps1 -o install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## What the installer does

- Finds your PrusaSlicer config folder
- Finds Python 3
- Installs Pillow if needed
- Copies `vendor/FlashForge.ini` and `vendor/FlashForge.idx` into `%APPDATA%\PrusaSlicer\vendor`
- Copies `post-processor/ff-creator-post-processor.py` into `%APPDATA%\PrusaSlicer\post-processor`
- Patches the `post_process` command in the vendor profile automatically

## After installing

1. Open or restart **PrusaSlicer**
2. Go to **Configuration > Configuration Wizard**
3. Under **Other Vendors**, enable **FlashForge**
4. Select the **Creator Pro 2** or **Creator Pro 3** profiles you want
5. Slice normally

The output filename format is already set to `.gx`, and the post-processor runs automatically.

## Included printer modes

### Creator Pro 2
- Right only
- Left only
- Dual extrusion
- Ditto
- Mirror

### Creator Pro 3
- Right only
- Left only
- Dual extrusion
- Ditto
- Mirror

## Notes

- Python 3 is required
- Pillow is required for thumbnail conversion; the installer handles this
- Ditto and mirror modes rely on FlashForge-specific startup commands and calpad insertion in the post-processor
- Start with a small test print before trusting a long job

## Repo layout

- `vendor/FlashForge.ini` - PrusaSlicer vendor and preset definitions
- `vendor/FlashForge.idx` - version metadata
- `post-processor/ff-creator-post-processor.py` - `.gx` converter
- `install.ps1` - Windows installer
