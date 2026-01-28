#!/bin/bash

# Build script for NAS Mobile Application

echo "Building NAS Mobile Application..."

# Backend setup
echo "Setting up backend..."
cd backend
npm install

# Create mock NAS directory if it doesn't exist
mkdir -p mock_nas

echo "Backend setup complete."

# iOS setup
echo "Setting up iOS project..."
cd ../mobile/ios

# If CocoaPods is available, install pods
if command -v pod &> /dev/null; then
    pod install
    echo "CocoaPods dependencies installed."
else
    echo "CocoaPods not found. Skipping pod installation."
fi

echo "iOS setup complete."

echo "Build process completed!"
echo ""
echo "To run the backend server:"
echo "  cd backend && npm run dev"
echo ""
echo "To open the iOS project:"
echo "  cd mobile/ios && open NASClientApp.xcworkspace"