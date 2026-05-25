# The Livingstone Museum Kiosk — Staff Recovery Guide

**Print this page and keep it near the tablets.**

This sheet covers the three things that occasionally need attention. Each procedure assumes the visitor-facing app is already installed.

---

## 1. The looping video stopped playing (or never started)

You'll see a small banner near the top of the screen that reads:

> Video missing for this gallery. Long-press the logo to open Admin → Import videos.

The video file for this gallery is no longer on the tablet. To restore it:

### Easiest: copy the file from a computer

1. Plug the tablet into any computer with a USB cable.
2. On the computer, open the tablet's storage in your file browser (Finder on Mac, This PC on Windows). It will appear as a removable drive.
3. Open the folder **Internal storage → Download**.
4. Create a folder inside it called `livingstone-videos` (or any folder of your choice).
5. Drop the video file for **this gallery** into that folder. The filename must contain the gallery name, e.g. `david_livingstone.mp4`, `entomology.mp4`, `ethnography.mp4`, `plant_diversity.mp4`, `snakes_gallery.mp4`. You can drop multiple files in one go.
6. On the tablet, **long-press the logo for 5 seconds** to open the Admin screen. Enter the PIN.
7. Scroll to **Maintenance** and tap **Import videos**.
8. The picker opens. Navigate to your folder and select the video file(s). Tap **Open**.
9. The progress dialog shows each file being copied. When done, a summary lists which galleries were updated.
10. Tap **Done**, then tap the close (✕) at the top-left to return. The banner should be gone and the video should resume playing.

### Alternative: copy from a USB flash drive (no computer needed)

If you have a USB-C to USB-A adapter (or USB-C flash drive):

1. Put the videos on a flash drive in any folder. Filenames must contain the gallery name (as above).
2. Plug the flash drive into the tablet via the adapter.
3. Long-press the logo → enter PIN → **Maintenance → Import videos**.
4. The picker opens. Tap the **≡ menu** in the picker (top-left) and choose your USB drive.
5. Select the videos and tap **Open**. Wait for the import to finish.
6. Unplug the flash drive.

### Notes

- Files are matched by **filename only**, case-insensitive. As long as the gallery name appears anywhere in the filename — `livingstone.mp4`, `David Livingstone v2.mp4`, `DAVID_LIVINGSTONE.MP4` all match — it goes to the right gallery.
- A file the app cannot match (e.g. `random.mp4`) is skipped and listed in the result dialog.
- Re-importing **replaces** the existing video for that gallery. The previous file is overwritten.

---

## 2. Reset the tablet's content to the bundled defaults

If a tablet's text / images get into a strange state (manual edits, accidental deletion), you can reset everything except videos:

1. Long-press the logo → enter PIN → **Maintenance**.
2. Tap **Reset content from bundled defaults**.
3. Confirm in the dialog.

This wipes the tablet's content folder and reseeds gallery descriptions, sub-topic text, and images from the APK. It **does not** restore videos — you'll need to re-import them via the procedure above.

---

## 3. Reinstall the app from scratch

If the app itself is broken or someone uninstalled it:

1. On the tablet, open the **Chrome / Files** app and navigate to the shared Drive folder for the museum kiosk (the link / QR code you were given).
2. Tap the `livingstone-museum.apk` file. Allow "install from this source" if Android asks.
3. Install. Open the app.
4. **First-launch screen** appears. Tap the gallery this tablet lives in.
5. Long-press the logo → default PIN `4321` → **Idle timeout** to confirm 120 s, **Admin PIN** to change it to your museum PIN.
6. **Re-import the videos** using the procedure in section 1.

---

## When to call for help

- The Admin screen's PIN keypad doesn't respond.
- Tapping **Import videos** shows nothing (no picker opens).
- Videos are imported but the banner stays up after returning.
- The tablet sleeps or shows the Android home screen instead of the app.

For these, contact the developer (Chuma) with a photo of the screen and which gallery is affected.