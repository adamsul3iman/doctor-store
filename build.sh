#!/bin/bash

# Use the Flutter stable release from this store version’s original web build.
echo "Installing Flutter..."
git clone https://github.com/flutter/flutter.git -b 3.41.9 --depth 1 || exit 1
export PATH="$PATH:$(pwd)/flutter/bin"

# Verify installation
flutter doctor

# Enable web support
flutter config --enable-web

# Generate assets/env.txt from environment variables (for Vercel deployment)
echo "Setting up environment variables..."
if [ -n "$SUPABASE_URL" ] && [ -n "$SUPABASE_ANON_KEY" ]; then
    echo "SUPABASE_URL=$SUPABASE_URL" > assets/env.txt
    echo "SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY" >> assets/env.txt
    echo "✅ Generated assets/env.txt from environment variables"
else
    echo "⚠️ Warning: SUPABASE_URL or SUPABASE_ANON_KEY not set. Using existing env.txt if available."
fi

# Get dependencies
echo "Getting dependencies..."
flutter pub get

# Build for web with HTML renderer - pass env vars via --dart-define
echo "Building for web with HTML renderer..."
if [ -n "$SUPABASE_URL" ] && [ -n "$SUPABASE_ANON_KEY" ]; then
    echo "✅ Building with environment variables via --dart-define..."
    flutter build web --release \
        --dart-define=SUPABASE_URL="$SUPABASE_URL" \
        --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
else
    echo "⚠️ Building without environment variables..."
    flutter build web --release
fi || exit 1

# Publish Android App Links directly and as a static fallback for the Vercel rewrite.
mkdir -p build/web/.well-known || exit 1
cp -f web/.well-known/assetlinks.json build/web/.well-known/assetlinks.json || exit 1
cp -f web/.well-known/assetlinks.json build/web/android-assetlinks.json || exit 1

# Ensure PWA/static files are present in the build output (Vercel serves build/web)
cp -f web/manifest.json build/web/manifest.json
cp -f web/favicon.png build/web/favicon.png
cp -f web/service-worker.js build/web/service-worker.js
mkdir -p build/web/icons
cp -f web/icons/* build/web/icons/ 2>/dev/null || true

echo "Build complete!"
