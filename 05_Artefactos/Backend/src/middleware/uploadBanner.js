const fs = require('fs');
const path = require('path');
const multer = require('multer');

// Diretório onde os banners das lojas enviados serão guardados no servidor
const uploadDir = path.join(__dirname, '../../uploads/banners');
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
    cb(null, `banner_${userId}_${Date.now()}${ext}`);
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
        `Formato de imagem inválido (mime: ${mime || 'desconhecido'}, ext: ${ext || 'nenhuma'}). Usa JPG, PNG, WEBP ou HEIC.`
      ),
      false
    );
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 8 * 1024 * 1024, // 8 MB
  },
});

module.exports = (req, res, next) => {
  upload.single('banner')(req, res, (err) => {
    if (err) {
      return res.status(400).json({
        message: err.message || 'Erro ao processar o ficheiro de imagem.',
      });
    }
    return next();
  });
};