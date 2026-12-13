/**
 * Upload da foto de perfil (multer): aceita JPG/PNG/WEBP/HEIC até ao limite
 * definido e guarda em uploads/avatars.
 */
const fs = require('fs');
const path = require('path');
const multer = require('multer');

// Diretório onde os avatares enviados serão guardados no servidor
const uploadDir = path.join(__dirname, '../../uploads/avatars');
fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    const extMap = {
      'image/jpeg': '.jpg',
      'image/jpg': '.jpg',
      'image/png': '.png',
      'image/webp': '.webp',
      'image/heic': '.heic',
      'image/heif': '.heif',
    };
    const ext =
      extMap[file.mimetype?.toLowerCase()] ||
      path.extname(file.originalname || '').toLowerCase() ||
      '.jpg';
    const userId = req.user?.id ?? 'anon';
    cb(null, `avatar_${userId}_${Date.now()}${ext}`);
  },
});

const fileFilter = (req, file, cb) => {
  const allowedMimes = [
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
    'image/heic',
    'image/heif',
  ];
  const allowedExts = ['.jpg', '.jpeg', '.png', '.webp', '.heic', '.heif'];
  const mime = (file.mimetype || '').toLowerCase();
  const ext = path.extname(file.originalname || '').toLowerCase();

  if (allowedMimes.includes(mime) || allowedExts.includes(ext)) {
    cb(null, true);
  } else {
    cb(
      new Error(
        `Invalid image format (mime: ${mime || 'unknown'}, ext: ${ext || 'none'}). Use JPG, PNG, WEBP or HEIC.`
      ),
      false
    );
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024, // 5 MB
  },
});

module.exports = (req, res, next) => {
  upload.single('avatar')(req, res, (err) => {
    if (err) {
      return res.status(400).json({
        message: err.message || 'Error processing the image file.',
      });
    }
    return next();
  });
};