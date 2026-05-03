# HR360 Logo Replacement Plan

## Phase 1: File Preparation
- [ ] Convert hr360.jpg to appropriate PNG formats and sizes
- [ ] Generate Android mipmap sizes (hdpi, mdpi, xhdpi, xxhdpi, xxxhdpi)
- [ ] Generate iOS AppIcon sizes (20x20 to 1024x1024)
- [ ] Generate web icon sizes (192x192, 512x512, favicon)
- [ ] Generate Flutter asset size

## Phase 2: Platform Updates
### Android
- [x] Replace mipmap-mdpi/ic_launcher.png
- [x] Replace mipmap-hdpi/ic_launcher.png
- [x] Replace mipmap-xhdpi/ic_launcher.png
- [x] Replace mipmap-xxhdpi/ic_launcher.png
- [x] Replace mipmap-xxxhdpi/ic_launcher.png

### iOS
- [ ] Replace all PNG files in ios/Runner/Assets.xcassets/AppIcon.appiconset/

### Web
- [ ] Replace web/icons/Icon-192.png
- [ ] Replace web/icons/Icon-512.png
- [ ] Replace web/icons/Icon-maskable-192.png
- [ ] Replace web/icons/Icon-maskable-512.png
- [ ] Replace web/favicon.png

### Flutter Assets
- [ ] Replace assets/icons/app_icon.png

## Phase 3: Verification
- [ ] Verify Android build
- [ ] Verify iOS build
- [ ] Verify web build
- [ ] Test app icon display on all platforms
