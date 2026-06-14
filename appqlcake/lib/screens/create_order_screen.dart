import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/colors.dart';
import '../core/api_client.dart';
import '../models/product.dart';
import '../models/user.dart';

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  int _currentStep = 0;
  bool _isLoading = false;
  bool _isNewCustomer = false;

  // Data
  List<Product> _allProducts = [];
  List<AppUser> _allUsers = [];
  
  // Selection
  final Map<String, int> _selectedItems = {}; // ProductID -> Quantity
  AppUser? _selectedUser;
  
  // Controllers
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _noteController = TextEditingController();
  final _deliveryDateController = TextEditingController();
  final _deliveryTimeController = TextEditingController();
  String _paymentMethod = 'Tiền mặt';

  @override
  void initState() {
    super.initState();
    _fetchInitialData();
  }

  Future<void> _fetchInitialData() async {
    setState(() => _isLoading = true);
    try {
      final products = await ApiClient.fetchProducts();
      final users = await ApiClient.fetchCustomers();
      setState(() {
        _allProducts = products;
        _allUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching data: $e');
      setState(() => _isLoading = false);
    }
  }

  double get _totalAmount {
    double total = 0;
    _selectedItems.forEach((productId, quantity) {
      final product = _allProducts.firstWhere((p) => p.id == productId);
      total += product.price * quantity;
    });
    return total;
  }

  Future<void> _submitOrder() async {
    if (_selectedUser == null || _selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn khách hàng và sản phẩm')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final orderData = {
      'userId': _isNewCustomer ? null : _selectedUser?.id,
      'isNewCustomer': _isNewCustomer,
      'customerName': _isNewCustomer ? _customerNameController.text : _selectedUser?.fullName,
      'items': _selectedItems.entries.map((e) {
        final product = _allProducts.firstWhere((p) => p.id == e.key);
        return {
          'productId': e.key,
          'quantity': e.value,
          'price': product.price,
        };
      }).toList(),
      'shippingAddress': _addressController.text,
      'shippingPhone': _phoneController.text.isEmpty ? _selectedUser!.phone : _phoneController.text,
      'note': _noteController.text,
      'deliveryDate': _deliveryDateController.text,
      'deliveryTime': _deliveryTimeController.text,
      'paymentMethod': _paymentMethod,
      'totalAmount': _totalAmount,
    };

    final success = await ApiClient.createOrder(orderData);

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Tạo đơn hàng thành công!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('❌ Lỗi khi tạo đơn hàng. Thử lại sau.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Tạo đơn hàng mới', style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppColors.textPrimary))
        : Column(
            children: [
              _buildStepIndicator(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: IndexedStack(
                    index: _currentStep,
                    children: [
                      _buildProductStep(),
                      _buildCustomerStep(),
                      _buildReviewStep(),
                    ],
                  ),
                ),
              ),
              _buildNavigationButtons(),
            ],
          ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showLabels = constraints.maxWidth > 400;
          return Row(
            children: [
              _stepItem(0, 'Sản phẩm', Icons.cake_outlined, showLabels),
              _stepLine(0),
              _stepItem(1, 'Khách hàng', Icons.person_outline, showLabels),
              _stepLine(1),
              _stepItem(2, 'Tổng kết', Icons.check_circle_outline, showLabels),
            ],
          );
        },
      ),
    );
  }

  Widget _stepItem(int index, String label, IconData icon, bool showLabels) {
    bool isActive = _currentStep >= index;
    bool isCurrent = _currentStep == index;
    return Expanded(
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.textPrimary : (isActive ? AppColors.textPrimary.withOpacity(0.1) : Colors.white),
              shape: BoxShape.circle,
              border: Border.all(color: isActive ? AppColors.textPrimary : Colors.grey.shade300, width: 2),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isCurrent ? Colors.white : (isActive ? AppColors.textPrimary : Colors.grey.shade400),
            ),
          ),
          if (showLabels) ...[
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                color: isActive ? AppColors.textPrimary : Colors.grey.shade400,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepLine(int index) {
    bool isActive = _currentStep > index;
    return Container(
      width: 30,
      height: 2,
      margin: const EdgeInsets.only(bottom: 20), // Can bằng với icon và text
      color: isActive ? AppColors.textPrimary : Colors.grey.shade300,
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          if (_currentStep > 0) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _currentStep -= 1),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.textPrimary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Quay lại', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                if (_currentStep < 2) {
                  setState(() => _currentStep += 1);
                } else {
                  _submitOrder();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.textPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                _currentStep == 2 ? 'Xác nhận đơn' : 'Tiếp tục',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bước 1: Chọn sản phẩm
  Widget _buildProductStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Chọn bánh và số lượng', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _allProducts.length,
          itemBuilder: (context, index) {
            final product = _allProducts[index];
            final qty = _selectedItems[product.id] ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(product.imageUrl ?? '', width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.cake)),
                ),
                title: Text(product.name, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                subtitle: Text('${product.price.toInt()} ₫', style: const TextStyle(color: AppColors.accent)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: qty > 0 ? () => setState(() => _selectedItems[product.id] = qty - 1) : null,
                    ),
                    Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.textPrimary),
                      onPressed: () => setState(() => _selectedItems[product.id] = qty + 1),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCustomerStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Khách hàng', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
            Row(
              children: [
                Text('Khách mới', style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary)),
                Switch(
                  value: _isNewCustomer, 
                  onChanged: (v) => setState(() => _isNewCustomer = v),
                  activeColor: AppColors.textPrimary,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_isNewCustomer)
          DropdownButtonFormField<AppUser>(
            value: _selectedUser,
            decoration: InputDecoration(
              hintText: 'Chọn khách hàng có sẵn',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
            items: _allUsers.map((u) => DropdownMenuItem(value: u, child: Text(u.displayName))).toList(),
            onChanged: (u) {
              setState(() {
                _selectedUser = u;
                if (u != null) {
                  _phoneController.text = u.phone ?? '';
                }
              });
            },
          )
        else
          _buildTextField(_customerNameController, 'Tên khách hàng', Icons.person_add_alt_1_outlined),
        const SizedBox(height: 12),
        _buildTextField(_phoneController, 'Số điện thoại', Icons.phone_outlined),
        const SizedBox(height: 24),
        Text('Thông tin giao hàng', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        _buildTextField(_addressController, 'Địa chỉ giao hàng', Icons.location_on_outlined),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildTextField(_deliveryDateController, 'Ngày giao', Icons.calendar_today_outlined)),
            const SizedBox(width: 12),
            Expanded(child: _buildTextField(_deliveryTimeController, 'Giờ giao', Icons.access_time)),
          ],
        ),
        const SizedBox(height: 12),
        _buildTextField(_noteController, 'Ghi chú đơn hàng', Icons.note_alt_outlined, maxLines: 2),
      ],
    );
  }

  // Bước 3: Xem lại
  Widget _buildReviewStep() {
    if (_selectedUser == null) return const Center(child: Text('Vui lòng chọn khách hàng ở bước trước'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Xác nhận thông tin', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              _summaryRow('Khách hàng', _isNewCustomer ? _customerNameController.text : (_selectedUser?.displayName ?? '')),
              _summaryRow('Số điện thoại', _phoneController.text),
              _summaryRow('Địa chỉ', _addressController.text),
              _summaryRow('Ngày giao', _deliveryDateController.text),
              const Divider(height: 32),
              ..._selectedItems.entries.map((e) {
                final product = _allProducts.firstWhere((p) => p.id == e.key);
                return _summaryRow('${product.name} x ${e.value}', '${(product.price * e.value).toInt()} ₫');
              }),
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   const Text('TỔNG THANH TOÁN', style: TextStyle(fontWeight: FontWeight.bold)),
                   Text('${_totalAmount.toInt()} ₫', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.accent)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
