// config/dbConfig.js
const sql = require('mssql');
require('dotenv').config();

const dbConfig = {
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  server: process.env.DB_SERVER,
  database: process.env.DB_NAME,
  port: parseInt(process.env.DB_PORT) || 1433,
  options: {
    encrypt: true, // Cho Azure/Windows
    trustServerCertificate: true, // Cho local dev
  },
  pool: {
    max: 10,
    min: 0,
    idleTimeoutMillis: 30000
  }
};

const connectDB = async () => {
  try {
    const pool = await sql.connect(dbConfig);
    console.log(`✅ SQL Server Connected to: ${process.env.DB_NAME}`);
    return pool;
  } catch (error) {
    console.error(`❌ SQL Server Connection Error: ${error.message}`);
    // Đừng exit(1) ở đây nếu muốn server vẫn chạy khi DB chưa sẵn sàng
  }
};

module.exports = {
  sql,
  connectDB
};