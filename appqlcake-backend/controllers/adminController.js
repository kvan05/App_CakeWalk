// controllers/adminController.js
const { sql } = require('../config/dbConfig');

// --- ORDERS ---

exports.getAllOrders = async (req, res) => {
  try {
    const pool = await sql.connect();
    
    const ordersResult = await pool.request().query(`
      SELECT o.*, u.FullName, u.Email, u.Phone as UserPhone
      FROM Orders o
      LEFT JOIN Users u ON o.UserID = u.UserID
      ORDER BY o.OrderDate DESC
    `);

    const itemsResult = await pool.request().query(`
      SELECT oi.*, p.ProductName, p.ImageURL as ProductImageURL
      FROM OrderItems oi
      LEFT JOIN Products p ON oi.ProductID = p.ProductID
    `);

    const orders = ordersResult.recordset.map(row => {
      // Map về camelCase mà Flutter mong đợi
      return {
        id: row.OrderID,
        userId: row.UserID,
        totalAmount: row.TotalAmount,
        status: row.Status,
        shippingAddress: row.ShippingAddress,
        shippingPhone: row.ShippingPhone,
        deliveryDate: row.DeliveryDate,
        deliveryTime: row.DeliveryTime,
        paymentMethod: row.PaymentMethod,
        note: row.Note,
        finishedImageUrl: row.FinishedImageUrl,
        orderDate: row.OrderDate,
        user: {
          id: row.UserID,
          fullName: row.FullName,
          email: row.Email,
          phone: row.UserPhone
        },
        orderItems: itemsResult.recordset
          .filter(item => item.OrderID === row.OrderID)
          .map(item => ({
            id: item.OrderItemID,
            orderId: item.OrderID,
            productId: item.ProductID,
            quantity: item.Quantity,
            price: item.Price,
            product: {
              id: item.ProductID,
              name: item.ProductName,
              imageUrl: item.ProductImageURL,
              price: item.Price
            }
          }))
      };
    });

    res.json(orders);
  } catch (error) {
    console.error('Error in getAllOrders:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.createOrder = async (req, res) => {
  const { userId, items, totalAmount, shippingAddress, shippingPhone, note, deliveryDate, deliveryTime, paymentMethod, isNewCustomer, customerName } = req.body;
  
  let transaction;
  try {
    const pool = await sql.connect();
    transaction = new sql.Transaction(pool);
    await transaction.begin();

    let finalUserId = userId;

    // Nếu là khách mới hoặc không truyền userId, thử tìm hoặc tạo user mới
    if (isNewCustomer || !userId) {
      const userRequest = new sql.Request(transaction);
      const userCheck = await userRequest
        .input('Phone', sql.VarChar, shippingPhone)
        .query('SELECT UserID FROM Users WHERE Phone = @Phone');
      
      if (userCheck.recordset.length > 0) {
        finalUserId = userCheck.recordset[0].UserID;
      } else {
        const newUserRequest = new sql.Request(transaction);
        const newUserResult = await newUserRequest
          .input('FullName', sql.NVarChar, customerName || 'Khách vãng lai')
          .input('Phone', sql.VarChar, shippingPhone)
          .input('Email', sql.VarChar, `${shippingPhone}@cakewalk.vn`) // Email giả định
          .input('Role', sql.VarChar, 'customer')
          .input('CreatedAt', sql.DateTime, new Date())
          .query(`
            INSERT INTO Users (FullName, Phone, Email, Role, CreatedAt)
            VALUES (@FullName, @Phone, @Email, @Role, @CreatedAt);
            SELECT SCOPE_IDENTITY() AS UserID;
          `);
        finalUserId = newUserResult.recordset[0].UserID;
      }
    }

    const orderRequest = new sql.Request(transaction);
    const orderResult = await orderRequest
      .input('UserID', sql.Int, finalUserId)
      .input('TotalAmount', sql.Decimal(18, 2), totalAmount)
      .input('ShippingAddress', sql.NVarChar, shippingAddress)
      .input('ShippingPhone', sql.VarChar, shippingPhone)
      .input('Note', sql.NVarChar, note)
      .input('DeliveryDate', sql.VarChar, deliveryDate)
      .input('DeliveryTime', sql.VarChar, deliveryTime)
      .input('PaymentMethod', sql.NVarChar, paymentMethod)
      .input('Status', sql.VarChar, 'pending')
      .input('OrderDate', sql.DateTime, new Date())
      .query(`
        INSERT INTO Orders (UserID, TotalAmount, ShippingAddress, ShippingPhone, Note, DeliveryDate, DeliveryTime, PaymentMethod, Status, OrderDate)
        VALUES (@UserID, @TotalAmount, @ShippingAddress, @ShippingPhone, @Note, @DeliveryDate, @DeliveryTime, @PaymentMethod, @Status, @OrderDate);
        SELECT SCOPE_IDENTITY() AS id;
      `);

    const orderId = orderResult.recordset[0].id;
    // ... rest of the items and stock logic remains the same ...

    for (const item of items) {
      const itemRequest = new sql.Request(transaction);
      await itemRequest
        .input('OrderID', sql.Int, orderId)
        .input('ProductID', sql.Int, item.productId)
        .input('Quantity', sql.Int, item.quantity)
        .input('Price', sql.Decimal(18, 2), item.price)
        .query(`
          INSERT INTO OrderItems (OrderID, ProductID, Quantity, Price)
          VALUES (@OrderID, @ProductID, @Quantity, @Price)
        `);
      
      const stockRequest = new sql.Request(transaction);
      await stockRequest
        .input('ProductID', sql.Int, item.productId)
        .input('qty', sql.Int, item.quantity)
        .query(`
          UPDATE Products SET Stock = Stock - @qty WHERE ProductID = @ProductID
        `);
    }

    await transaction.commit();

    // Phát thông báo real-time qua Socket.io
    const io = req.app.get('socketio');
    io.emit('new_order', {
      orderId,
      customerName: isNewCustomer ? customerName : 'Khách hàng cũ',
      totalAmount,
      orderDate: new Date()
    });

    res.status(201).json({ success: true, orderId });
  } catch (error) {
    if (transaction) await transaction.rollback();
    console.error('Error in createOrder:', error);
    res.status(500).json({ error: error.message });
  }
};

// Cầu nối thông báo từ Website bán hàng bên ngoài
exports.notifyExternal = async (req, res) => {
  try {
    const { orderId, customerName, totalAmount } = req.body;
    
    console.log(`🔔 Nhận tín hiệu thông báo đơn mới từ Website: #${orderId}`);

    const io = req.app.get('socketio');
    if (io) {
      io.emit('new_order', {
        orderId: orderId || 'N/A',
        customerName: customerName || 'Khách hàng Web',
        totalAmount: totalAmount || 0,
        orderDate: new Date()
      });
      res.json({ success: true, message: 'Notification broadcasted' });
    } else {
      res.status(500).json({ error: 'Socket.io not initialized' });
    }
  } catch (error) {
    console.error('Error in notifyExternal:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.updateOrderStatus = async (req, res) => {
  const { id, status } = req.body;
  try {
    const pool = await sql.connect();
    await pool.request()
      .input('OrderID', sql.Int, id)
      .input('Status', sql.VarChar, status)
      .query('UPDATE Orders SET Status = @Status WHERE OrderID = @OrderID');
    
    res.json({ success: true });
  } catch (error) {
    console.error('Error in updateOrderStatus:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.updateOrderImage = async (req, res) => {
  const { id } = req.params;
  const { imageUrl } = req.body;
  try {
    const pool = await sql.connect();
    await pool.request()
      .input('OrderID', sql.Int, id)
      .input('ImageUrl', sql.VarChar, imageUrl)
      .query('UPDATE Orders SET FinishedImageUrl = @ImageUrl WHERE OrderID = @OrderID');
    
    res.json({ success: true });
  } catch (error) {
    console.error('Error in updateOrderImage:', error);
    res.status(500).json({ error: error.message });
  }
};

// --- PRODUCTS ---

exports.getAllProducts = async (req, res) => {
  try {
    const pool = await sql.connect();
    const result = await pool.request().query(`
      SELECT p.*, c.CategoryName
      FROM Products p
      LEFT JOIN Categories c ON p.CategoryID = c.CategoryID
    `);
    
    const products = result.recordset.map(row => ({
      id: row.ProductID.toString(),
      name: row.ProductName,
      description: row.Description,
      price: row.Price,
      stock: row.Stock,
      imageUrl: row.ImageURL,
      category: { id: row.CategoryID, name: row.CategoryName }
    }));
    
    res.json(products);
  } catch (error) {
    console.error('Error in getAllProducts:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.updateProductStock = async (req, res) => {
  const { id, stock } = req.body;
  try {
    const pool = await sql.connect();
    await pool.request()
      .input('id', sql.Int, id)
      .input('stock', sql.Int, stock)
      .query('UPDATE Products SET Stock = @stock WHERE ProductID = @id');
    
    res.json({ success: true });
  } catch (error) {
    console.error('Error in updateProductStock:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.createProduct = async (req, res) => {
  const { name, description, price, stock, imageUrl, category } = req.body;
  try {
    const pool = await sql.connect();
    
    // Tìm CategoryID từ tên category hoặc mặc định là 1 (Bánh sinh nhật)
    let categoryId = 1;
    const catResult = await pool.request()
      .input('name', sql.NVarChar, category)
      .query('SELECT CategoryID FROM Categories WHERE CategoryName = @name');
    
    if (catResult.recordset.length > 0) {
      categoryId = catResult.recordset[0].CategoryID;
    }

    await pool.request()
      .input('name', sql.NVarChar, name)
      .input('description', sql.NVarChar, description)
      .input('price', sql.Decimal(18, 2), price)
      .input('stock', sql.Int, stock)
      .input('imageUrl', sql.VarChar, imageUrl)
      .input('categoryId', sql.Int, categoryId)
      .query(`
        INSERT INTO Products (ProductName, Description, Price, Stock, ImageURL, CategoryID)
        VALUES (@name, @description, @price, @stock, @imageUrl, @categoryId)
      `);
    
    res.status(201).json({ success: true });
  } catch (error) {
    console.error('Error in createProduct:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.updateProduct = async (req, res) => {
  const { id } = req.params;
  const { name, description, price, stock, imageUrl, category } = req.body;
  try {
    const pool = await sql.connect();
    
    let categoryId = 1;
    const catResult = await pool.request()
      .input('name', sql.NVarChar, category)
      .query('SELECT CategoryID FROM Categories WHERE CategoryName = @name');
    
    if (catResult.recordset.length > 0) {
      categoryId = catResult.recordset[0].CategoryID;
    }

    await pool.request()
      .input('id', sql.Int, id)
      .input('name', sql.NVarChar, name)
      .input('description', sql.NVarChar, description)
      .input('price', sql.Decimal(18, 2), price)
      .input('stock', sql.Int, stock)
      .input('imageUrl', sql.VarChar, imageUrl)
      .input('categoryId', sql.Int, categoryId)
      .query(`
        UPDATE Products 
        SET ProductName = @name, 
            Description = @description, 
            Price = @price, 
            Stock = @stock, 
            ImageURL = @imageUrl, 
            CategoryID = @categoryId 
        WHERE ProductID = @id
      `);
    
    res.json({ success: true });
  } catch (error) {
    console.error('Error in updateProduct:', error);
    res.status(500).json({ error: error.message });
  }
};

exports.deleteProduct = async (req, res) => {
  const { id } = req.params;
  try {
    const pool = await sql.connect();
    
    // Kiểm tra xem sản phẩm có trong đơn hàng nào không trước khi xóa
    const checkResult = await pool.request()
      .input('id', sql.Int, id)
      .query('SELECT TOP 1 OrderItemID FROM OrderItems WHERE ProductID = @id');
    
    if (checkResult.recordset.length > 0) {
      // Nếu có đơn hàng, chỉ đánh dấu là ngừng kinh doanh/hết hàng hoặc return lỗi
      // Ở đây ta có thể xóa (nếu DB cho phép) hoặc ẩn đi.
      // Tạm thời báo lỗi để bảo vệ dữ liệu.
      return res.status(400).json({ error: 'Không thể xóa sản phẩm đã có trong đơn hàng. Hãy cập nhật trạng thái kho về 0.' });
    }

    await pool.request()
      .input('id', sql.Int, id)
      .query('DELETE FROM Products WHERE ProductID = @id');
    
    res.json({ success: true });
  } catch (error) {
    console.error('Error in deleteProduct:', error);
    res.status(500).json({ error: error.message });
  }
};

// --- USERS ---

exports.getAllUsers = async (req, res) => {
  try {
    const pool = await sql.connect();
    const result = await pool.request().query('SELECT UserID as id, FullName as fullName, Email as email, Phone as phone FROM Users');
    res.json(result.recordset);
  } catch (error) {
    console.error('Error in getAllUsers:', error);
    res.status(500).json({ error: error.message });
  }
};
