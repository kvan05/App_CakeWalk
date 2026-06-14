// routes/auth.js
const express = require('express');
const router = express.Router();

router.post('/login', (req, res) => {
  res.json({ message: 'Login API - Coming soon' });
});

router.post('/register', (req, res) => {
  res.json({ message: 'Register API - Coming soon' });
});

module.exports = router;