#!/bin/bash

# Installation and run script for NAS Gateway Server

echo "Installing NAS Gateway Server dependencies..."

# Navigate to backend directory
cd backend

# Install npm packages
npm install

echo "Installation complete!"

echo ""
echo "Before running the server, please update the .env file with your actual NAS credentials:"
echo "NAS_USERNAME=your_actual_username"
echo "NAS_PASSWORD=your_actual_password"
echo "NAS_PATH=//192.168.1.100/your_shared_folder"
echo ""

echo "To run the server in development mode:"
echo "  cd backend && npm run dev"
echo ""
echo "To run the server in production mode:"
echo "  cd backend && npm start"
echo ""
echo "The server will be accessible at http://192.168.1.100:3000"