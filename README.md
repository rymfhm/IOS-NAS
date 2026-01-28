# D-Link NAS Mobile Application

This project provides a mobile application for accessing and managing your D-Link NAS storage device, along with a gateway server for secure access.

## Architecture Overview

The solution consists of:

1. **iOS Client** - A SwiftUI-based application for iOS devices
2. **Gateway Server** - A Node.js service that acts as a bridge between the mobile app and the NAS
3. **Infrastructure** - Docker and systemd configurations for deployment

## Project Structure

```
├── mobile/                 # iOS mobile application
│   └── ios/
│       └── NASClientApp/   # Main iOS app
├── backend/               # Gateway server
│   ├── controllers/       # Request handlers
│   ├── middleware/        # Authentication and validation
│   ├── models/            # Data models
│   ├── routes/            # API route definitions
│   ├── services/          # Business logic
│   ├── utils/             # Utility functions
│   ├── server.js          # Main server entry point
│   └── package.json       # Dependencies
├── infrastructure/        # Deployment configurations
│   ├── docker-compose.yml # Docker setup
│   ├── nginx.conf         # Reverse proxy configuration
│   └── systemd/           # Systemd service files
└── README.md              # This file
```

## iOS Client Features

- **MVVM Architecture** with Clean boundaries
- **SwiftUI** for modern, declarative UI
- **Combine Framework** for reactive programming
- **File Provider Extension** support for iOS Files app integration
- **Core Data** for local caching
- **WebSocket Support** for real-time updates
- **Background Upload/Download** for large files

## Gateway Server Features

- **REST API** for file operations
- **WebSocket Support** for real-time notifications
- **Authentication** with JWT tokens
- **Secure File Access** with proper validation
- **File Streaming** for large files
- **Multipart Upload** for file transfers

## Setup Instructions

### Backend Setup

1. Navigate to the backend directory:
```bash
cd backend
```

2. Install dependencies:
```bash
npm install
```

3. Configure environment variables:
```bash
cp .env.example .env
# Edit .env with your configuration
```

4. Start the server:
```bash
npm run dev
```

### iOS Client Setup

1. Open `mobile/ios/NASClientApp.xcodeproj` in Xcode
2. Build and run the project

## Configuration

### Environment Variables

The backend requires the following environment variables in the `.env` file:

- `NAS_PATH` - Path to your NAS storage (e.g., `//192.168.1.100/shared_folder`)
- `NAS_USERNAME` - Username for NAS authentication
- `NAS_PASSWORD` - Password for NAS authentication
- `JWT_SECRET` - Secret key for JWT tokens
- `PORT` - Port for the server (default: 3000)

### NAS IP Configuration

The project is configured to connect to your NAS at IP address `192.168.1.100`. Make sure this matches your actual NAS IP address.
- Backend connects to NAS at `//192.168.1.100/shared_folder` (configured in .env)
- iOS client connects to gateway server at `http://192.168.1.100:3000`

### Docker Deployment

To deploy using Docker:

```bash
cd infrastructure
docker-compose up -d
```

### Systemd Service Deployment

To deploy as a systemd service:

1. Copy the service file to `/etc/systemd/system/`
2. Copy your application to `/opt/nas-gateway/`
3. Enable and start the service:
```bash
sudo systemctl enable nas-gateway
sudo systemctl start nas-gateway
```

## Security Considerations

- Use HTTPS with proper SSL certificates
- Implement strong authentication
- Validate all file paths to prevent directory traversal
- Limit file upload sizes
- Use rate limiting to prevent abuse
- Regular security audits of the codebase

## Development Guidelines

- Follow MVVM pattern for iOS code
- Use Combine for reactive programming
- Implement proper error handling
- Add unit tests for business logic
- Follow iOS Human Interface Guidelines
- Use modern Swift and SwiftUI practices

## Future Enhancements

- SMB/WebDAV direct protocol support
- Advanced file management features
- Sharing capabilities
- Offline file caching
- Photo/video thumbnail generation
- Batch operations
- Transfer resumption for large files

## License

MIT License - See LICENSE file for details.