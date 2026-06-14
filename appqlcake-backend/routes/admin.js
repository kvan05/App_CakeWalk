// routes/admin.js
const express = require('express');
const router = express.Router();
const adminController = require('../controllers/adminController');

// Quản lý đơn hàng
router.get('/orders', adminController.getAllOrders);
router.post('/orders/create', adminController.createOrder);
router.patch('/orders', adminController.updateOrderStatus);
router.post('/orders/:id/image', adminController.updateOrderImage);

// Quản lý sản phẩm
router.get('/products', adminController.getAllProducts);
router.post('/products', adminController.createProduct);
router.put('/products/:id', adminController.updateProduct);
router.delete('/products/:id', adminController.deleteProduct);
router.patch('/products', adminController.updateProductStock);

// Quản lý khách hàng
router.get('/users', adminController.getAllUsers);

module.exports = router;
