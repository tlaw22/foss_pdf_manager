# FOSS PDF Manager 📄✨

A modern, free, and open-source cross-platform Flutter application for **Windows** and **Android** to **Merge**, **Split**, **Compress**, and **Scan Paper Documents** into PDFs with support for **Full Color** and **Black & White (Grayscale)** document generation.

---

## Key Features 🚀

- 🔀 **Merge PDFs**: Combine multiple PDF files into a single unified document with drag-and-drop page reordering.
- ✂️ **Split PDFs**: Extract custom page ranges (`1-3, 5, 8-10`), split into 1-page individual PDFs, or create chunked PDF files.
- ⚡ **Compress PDFs**: Reduce PDF file size with Low, Medium, or High compression presets and size savings metrics.
- 📷 **Document Camera Scanner**: Capture multi-page paper documents using your camera or pick photos from gallery to build multi-page PDFs.
- 🎨 **Black & White / Grayscale Mode**: Convert documents and scanned photos into crisp black & white PDFs for maximum space savings and clean document presentation.
- 💾 **Persistent Settings**: Saves your preferred Color Mode, Compression Level, and Theme Mode using `SharedPreferences`.
- 📁 **Automated Save Paths**:
  - **Windows**: Automatically saved to `C:\Users\<username>\Documents\PDF_Manager_Files`
  - **Android**: Automatically saved to system `Documents/PDF_Manager_Files` for easy access in native file managers.
- 🔒 **100% Private & Local**: All PDF processing runs 100% on-device. Zero cloud server uploads.

---

## How to Use the App 📖

### 1. Merging PDFs
1. Open the **Merge** tab.
2. Tap **Add PDFs** to select two or more PDF files from your device.
3. Drag items using the handle on the right to reorder pages.
4. Select your preferred **Color Mode** (Full Color or Black & White) and **Compression Level**.
5. Tap **Merge PDFs**. A progress popup dialog will display status and automatically notify you when complete.

### 2. Splitting PDFs
1. Open the **Split** tab and select a PDF file.
2. Choose a splitting method:
   - **Single pages**: Create separate 1-page PDFs.
   - **Chunks**: Split into fixed page chunks (e.g. 2-page or 5-page documents).
   - **Custom ranges**: Enter ranges like `1-3, 5, 8-10`.
3. Tap **Split PDF** to export your new document(s).

### 3. Compressing PDFs
1. Open the **Compress** tab and pick a PDF document.
2. Choose a compression quality:
   - **Low**: Stream & font optimization.
   - **Medium**: Balanced (~150 DPI).
   - **High**: Maximum file reduction (~100 DPI).
3. Toggle **Black & White** mode for maximum size reduction.
4. Tap **Compress PDF** to view saved file percentage and open the result.

### 4. Scanning Paper Documents
1. Open the **Scan** tab.
2. Tap **Take Photo** to capture pages with your camera, or **Pick Photos** from gallery.
3. Reorder or delete individual captured pages.
4. Tap **Create Multipage PDF**.

### 5. Managing Files & Settings
- **Files Tab**: View, open, or delete recently generated PDFs.
- **Theme Toggle**: Switch between Light and Dark themes from the AppBar.
- **About Tab**: View app details and detailed instructions.

---

## Building and Running 🛠️

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.x or higher)
- Android Studio / VS Code with Flutter extensions
- Visual Studio C++ Desktop Development (for Windows Desktop builds)

### Installation Steps

```bash
# Clone the repository
git clone https://github.com/your-repo/foss_pdf_manager.git
cd foss_pdf_manager

# Install dependencies
flutter pub get

# Generate launcher icons
dart run flutter_launcher_icons

# Run on Windows
flutter run -d windows

# Run on Android
flutter run -d android
```

### Build Executables / Packages

```bash
# Build Windows Executable
flutter build windows

# Build Android APK
flutter build apk --release
```

---

## License 📜
This project is licensed under the MIT License - free and open-source for everyone.
