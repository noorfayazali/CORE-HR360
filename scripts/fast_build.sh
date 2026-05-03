 #!/bin/bash

# Fast Flutter Build Script for Development
# This script optimizes Flutter builds for faster development iterations

echo "🚀 Starting Fast Flutter Build..."

# Clean build cache if requested
if [ "$1" = "--clean" ]; then
    echo "🧹 Cleaning build cache..."
    flutter clean
    rm -rf android/.gradle
    rm -rf android/app/build
fi

# Enable fast build mode
export FLUTTER_BUILD_MODE=debug
export TRACK_WIDGET_CREATION=false

# Build with optimizations
echo "⚡ Building with optimizations..."
flutter build apk --debug \
    --no-track-widget-creation \
    --no-tree-shake-icons \
    --no-pub \
    --build-shared-library

echo "✅ Fast build completed!"
