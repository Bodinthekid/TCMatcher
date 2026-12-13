/**
 * Ligação ao MySQL: pool de ligações (mysql2/promise) partilhado por todos os models.
 * As credenciais vêm do .env (DB_HOST, DB_USER, DB_PASSWORD, DB_NAME).
 */
const mysql = require('mysql2/promise'); // ⚠️ O '/promise' aqui é obrigatório!
require('dotenv').config();

const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});

module.exports = pool;