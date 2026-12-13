/**
 * Upload do ícone de uma comunidade (multer): valida o tipo de imagem e guarda em
 * uploads/communities.
 */
const fs = require('fs');
const path = require('path');
const multer = require('multer');

// Diretório onde os ícones/imagens das comunidades serão guardados no disco
const uploadDir = path.join(__dirname, '../../uploads/communities');

// Garante que a pasta `uploads/communities` existe antes de salvar ficheiros
fs.mkdirSync(uploadDir, { recursive: true });

// Configuração de armazenamento com nome único por comunidade, utilizador e timestamp
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, uploadDir);
  },
  filename: (req, file, cb) => {
    // Mapeia MIME types permitidos para extensões seguras
    const extMap = {
      'image/jpeg': '.jpg',
      'image/jpg': '.jpg',
      'image/png': '.png',
      'image/webp': '.webp',
      'image/heic': '.heic',
      'image/heif': '.heif',
    };
    const mime = (file.mimetype || '').toLowerCase();
    const ext =
      extMap[mime] ||
      path.extname(file.originalname || '').toLowerCase() ||
      '.jpg';
    const communityId = req.params?.id ?? 'comm';
    const userId = req.user?.id ?? 'anon';
    cb(null, `community_${communityId}_${userId}_${Date.now()}${ext}`);
  },
});

// Aceita apenas formatos de imagem suportados (por MIME type ou extensão)
const fileFilter = (req, file, cb) => {
  const allowedTypes = [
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

  if (allowedTypes.includes(mime) || allowedExts.includes(ext)) {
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

// Limite de 5 MB por imagem, igual ao padrão do upload de avatar
const upload = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024, // 5 MB
  },
});

// Wrapper que processa o campo `icon` e devolve erros de upload em JSON (status 400)
module.exports = (req, res, next) => {
  upload.single('icon')(req, res, (err) => {
    if (err) {
      return res.status(400).json({
        message: err.message || 'Error processing the community image.',
      });
    }
    return next();
  });
};