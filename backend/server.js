require('dotenv').config();
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const multer = require('multer');
const rateLimit = require('express-rate-limit');
const WebSocket = require('ws');
const path = require('path');
const fs = require('fs').promises;
const { authenticateToken, generateToken } = require('./middleware/auth');

const app = express();
const PORT = process.env.PORT || 3000;

// Security middleware
app.use(helmet());
app.use(cors());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100 // limit each IP to 100 requests per windowMs
});
app.use(limiter);

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// File upload configuration
const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    cb(null, 'uploads/');
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
    cb(null, file.fieldname + '-' + uniqueSuffix + path.extname(file.originalname));
  }
});
const upload = multer({
  storage: storage,
  limits: {
    fileSize: 10 * 1024 * 1024 // 10MB limit
  }
});

// NAS storage path - mount your NAS drive here
const path = require('path');

// NAS storage path - normalize the path for Windows compatibility
let NAS_ROOT_PATH = process.env.NAS_PATH || './mock_nas';
// Normalize the path to handle Windows drive letters properly
NAS_ROOT_PATH = path.normalize(NAS_ROOT_PATH);

// Ensure NAS directory exists with validation
async function ensureNASDir() {
  try {
    // Test access to the root NAS path
    await fs.access(NAS_ROOT_PATH);

    // Test read permissions by attempting to read the root directory
    await fs.readdir(NAS_ROOT_PATH);

    // Test write permissions by attempting to create a temporary file
    const testFilePath = path.join(NAS_ROOT_PATH, '.nas_test_file');
    await fs.writeFile(testFilePath, 'test', 'utf8');
    await fs.unlink(testFilePath); // Clean up test file

    console.log(`Successfully validated NAS path: ${NAS_ROOT_PATH}`);
    console.log('✓ NAS path accessible');
    console.log('✓ Read permissions confirmed');
    console.log('✓ Write permissions confirmed');
  } catch (err) {
    console.error(`NAS validation failed for path: ${NAS_ROOT_PATH}`);
    console.error(`Error code: ${err.code}`);
    console.error(`Error message: ${err.message}`);
    console.error('Please check:');
    console.error('- Drive mapping exists and is accessible');
    console.error('- Proper read/write permissions are set');
    console.error('- Network connection to NAS is stable');
    process.exit(1); // Hard fail on startup if NAS is not accessible
  }
}
ensureNASDir();

// Authentication routes
app.post('/api/auth/login', async (req, res) => {
  try {
    const { username, password } = req.body;

    // In a real implementation, validate against NAS credentials
    // For demo, just check against env vars
    if (username === process.env.NAS_USERNAME && password === process.env.NAS_PASSWORD) {
      const token = generateToken({ username });
      res.json({ token, success: true });
    } else {
      res.status(401).json({ error: 'Invalid credentials' });
    }
  } catch (error) {
    res.status(500).json({ error: 'Login failed' });
  }
});

// File listing route
app.get('/api/files', authenticateToken, async (req, res) => {
  try {
    let pathParam = req.query.path || '/';

    // Sanitize the path parameter to prevent directory traversal
    pathParam = pathParam.replace(/(\.\.\/|\.\.\\)/g, ''); // Remove any .. references

    // Normalize the requested path
    const normalizedPathParam = path.normalize(pathParam);

    // Ensure the path starts with '/' for consistent handling
    const safePathParam = normalizedPathParam.startsWith('/') ? normalizedPathParam : '/' + normalizedPathParam;

    // Construct the full path using path.join to handle Windows path separators
    const fullPath = path.join(NAS_ROOT_PATH, safePathParam.replace(/^\//, '')); // Remove leading slash for join

    // Validate that the constructed path is within the NAS_ROOT_PATH to prevent escape
    const relativePath = path.relative(NAS_ROOT_PATH, fullPath);
    if (relativePath.startsWith('..') || path.isAbsolute(relativePath)) {
      return res.status(400).json({ error: 'Invalid path: Attempted directory traversal' });
    }

    const items = await fs.readdir(fullPath, { withFileTypes: true });
    const fileList = await Promise.all(items.map(async (item) => {
      const itemPath = path.join(fullPath, item.name);
      let stats;

      try {
        stats = await fs.stat(itemPath);
      } catch (statErr) {
        console.error(`Failed to stat file ${itemPath}:`, statErr);
        throw statErr;
      }

      return {
        id: `${stats.ino || Math.random().toString(36)}`, // Fallback for network drives that might not have ino
        name: item.name,
        size: stats.size,
        type: item.isDirectory() ? 'folder' : getFileType(path.extname(item.name)),
        path: path.posix.join(safePathParam, item.name), // Use POSIX-style path for API consistency
        modifiedDate: stats.mtime,
        thumbnailURL: null
      };
    }));

    res.json(fileList);
  } catch (error) {
    console.error('Error reading directory:', error);
    console.error('Error code:', error.code);
    console.error('Error path:', error.path);

    // Return specific error based on the type of failure
    if (error.code === 'ENOENT') {
      res.status(404).json({ error: 'Directory not found' });
    } else if (error.code === 'EACCES' || error.code === 'EPERM') {
      res.status(403).json({ error: 'Access denied to directory' });
    } else if (error.code === 'ENOTDIR') {
      res.status(400).json({ error: 'Path is not a directory' });
    } else {
      res.status(500).json({ error: `Failed to read directory: ${error.message}` });
    }
  }
});

// File download route
app.get('/api/download/:id', authenticateToken, async (req, res) => {
  try {
    // In a real implementation, you'd map the ID to a file path
    // For now, we'll just stream the file based on path
    const filePath = path.join(NAS_ROOT_PATH, req.query.path || '');

    if (!filePath.startsWith(NAS_ROOT_PATH)) {
      return res.status(400).json({ error: 'Invalid path' });
    }

    res.sendFile(filePath, (err) => {
      if (err) {
        console.error('File download error:', err);
        res.status(404).json({ error: 'File not found' });
      }
    });
  } catch (error) {
    console.error('Download error:', error);
    res.status(500).json({ error: 'Download failed' });
  }
});

// File upload route
app.post('/api/upload', authenticateToken, upload.single('file'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: 'No file uploaded' });
    }

    // Move file to NAS directory
    const destPath = path.join(NAS_ROOT_PATH, req.body.path || '');
    const fileName = req.file.filename;
    const sourcePath = req.file.path;
    const finalPath = path.join(destPath, fileName);

    await fs.rename(sourcePath, finalPath);

    res.json({ success: true, message: 'File uploaded successfully' });
  } catch (error) {
    console.error('Upload error:', error);
    res.status(500).json({ error: 'Upload failed' });
  }
});

// Create folder route
app.post('/api/folders', authenticateToken, async (req, res) => {
  try {
    const { name, path: dirPath } = req.body;
    const fullPath = path.join(NAS_ROOT_PATH, dirPath, name);

    await fs.mkdir(fullPath, { recursive: true });

    res.json({ success: true, message: 'Folder created successfully' });
  } catch (error) {
    console.error('Create folder error:', error);
    res.status(500).json({ error: 'Failed to create folder' });
  }
});

// Delete file/folder route
app.delete('/api/files/:path', authenticateToken, async (req, res) => {
  try {
    const filePath = path.join(NAS_ROOT_PATH, req.params.path);

    if (!filePath.startsWith(NAS_ROOT_PATH)) {
      return res.status(400).json({ error: 'Invalid path' });
    }

    await fs.rm(filePath, { recursive: true, force: true });

    res.json({ success: true, message: 'File deleted successfully' });
  } catch (error) {
    console.error('Delete error:', error);
    res.status(500).json({ error: 'Delete failed' });
  }
});

// WebSocket server for real-time notifications
const server = app.listen(PORT, () => {
  console.log(`NAS Gateway Server running on port ${PORT}`);
  console.log(`Base path: ${NAS_ROOT_PATH}`);
});

const wss = new WebSocket.Server({ server });

wss.on('connection', (ws) => {
  console.log('New WebSocket connection established');

  ws.on('message', (message) => {
    console.log('Received:', message);
  });

  // Send a welcome message
  ws.send(JSON.stringify({ type: 'connected', message: 'Connected to NAS gateway' }));

  ws.on('close', () => {
    console.log('WebSocket connection closed');
  });
});

// Helper function to determine file type
function getFileType(ext) {
  const imageExts = ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'];
  const videoExts = ['.mp4', '.avi', '.mov', '.mkv', '.wmv', '.flv'];
  const audioExts = ['.mp3', '.wav', '.flac', '.aac', '.ogg'];
  const docExts = ['.pdf', '.doc', '.docx', '.txt', '.rtf', '.odt'];
  const archiveExts = ['.zip', '.rar', '.7z', '.tar', '.gz'];

  ext = ext.toLowerCase();

  if (imageExts.includes(ext)) return 'image';
  if (videoExts.includes(ext)) return 'video';
  if (audioExts.includes(ext)) return 'audio';
  if (docExts.includes(ext)) return 'document';
  if (archiveExts.includes(ext)) return 'archive';

  return 'unknown';
}

module.exports = app;