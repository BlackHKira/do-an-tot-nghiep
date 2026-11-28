// scripts/seed-data.mjs
// DỮ LIỆU MẪU cho DHHShop — tách riêng khỏi logic seed để sửa nội dung
// không phải đụng code.
//
// CÁC QUY TẮC PHẢI TUÂN THEO (kiểm chứng bằng tests/firestore.rules.test.mjs):
//   • `products` TUYỆT ĐỐI không chứa stock_on_hand / stock_reserved /
//     stock_available — tồn kho nằm ở collection `inventory` riêng.
//   • `users/{uid}` phải có `role` là một trong ['customer','seller','admin']
//     và `is_active == true` (kiểm bằng `validRole`).
//   • `settings/store` chỉ admin được ghi.

export const CATEGORIES = [
  { id: 'pc-gaming', name: 'PC Gaming', sort_order: 1 },
  { id: 'pc-workstation', name: 'PC Workstation 2D 3D', sort_order: 2 },
  { id: 'pc-amd', name: 'PC AMD Gaming', sort_order: 3 },
  { id: 'pc-mini', name: 'PC Mini', sort_order: 4 },
  { id: 'pc-van-phong', name: 'PC Văn Phòng', sort_order: 5 },
];

/// `specs` là Map<tên spec, giá trị> — mỗi cặp thành một doc con
/// `products/{id}/specs/{key}`.
export const PRODUCTS = [
  {
    id: 'pc-gaming-001',
    name: 'PC Gaming Cấp Entry - i5-12400F',
    sku: 'PC-G-001',
    price: 14990000,
    category_id: 'pc-gaming',
    is_available: true,
    description: '# PC Gaming Cấp Entry\n\nCấu hình đủ chơi mọi tựa game phổ thế ở mức 1080p.\n\n- **CPU:** Intel Core i5-12400F (6 nhân 12 luồng)\n- **GPU:** NVIDIA RTX 3060 12GB\n- **RAM:** 16GB DDR4 3200MHz\n- **SSD:** 512GB NVMe Gen3\n\n> Đổi trả trong 7 ngày. Bảo hành linh kiện 12 tháng.',
    specs: { CPU: 'Intel Core i5-12400F', GPU: 'NVIDIA RTX 3060 12GB', RAM: '16GB DDR4 3200MHz', SSD: '512GB NVMe Gen3', 'Nguồn': '550W 80+ Bronze' },
    options: [
      {
        name: 'Màu sắc vỏ Case',
        type: 'color',
        choices: [
          { label: 'Đen Huyền Bí', price_diff: 0 },
          { label: 'Trắng Tuyết', price_diff: 0 },
        ],
      },
      {
        name: 'RAM',
        type: 'ram',
        choices: [
          { label: 'RAM 16GB DDR4', price_diff: 0 },
          { label: 'RAM 32GB DDR4', price_diff: 1200000 },
        ],
      },
      {
        name: 'Ổ cứng SSD',
        type: 'storage',
        choices: [
          { label: 'SSD 500GB', price_diff: 0 },
          { label: 'SSD 1TB', price_diff: 950000 },
        ],
      },
      {
        name: 'Tản nhiệt',
        type: 'cooling',
        choices: [
          { label: 'Tản nhiệt khí', price_diff: 0 },
          { label: 'Tản nhiệt nước AIO 360', price_diff: 1650000 },
        ],
      },
    ],
  },
  {
    id: 'phone-ip14-promax',
    name: 'iPhone 14 Pro Max',
    sku: 'IP-14PM-VN',
    price: 26990000,
    category_id: 'pc-mini',
    is_available: true,
    description: '# iPhone 14 Pro Max\n\nĐỉnh cao công nghệ Apple với màn hình Dynamic Island, camera 48MP và chip A16 Bionic mạnh mẽ.\n\n- **Màn hình:** 6.7 inch Super Retina XDR OLED, 120Hz ProMotion\n- **Chip:** Apple A16 Bionic\n- **Camera:** Chính 48MP + Siêu rộng 12MP + Tele 12MP\n- **Pin:** Dùng cả ngày, sạc nhanh 20W\n\n> Bảo hành chính hãng 12 tháng Apple Việt Nam (VN/A).',
    specs: { 'Màn hình': '6.7 inch OLED 120Hz', 'Chip': 'Apple A16 Bionic', 'RAM': '6GB', 'Camera': '48MP + 12MP + 12MP' },
    options: [
      {
        name: 'Màu sắc',
        type: 'color',
        choices: [
          { label: 'Tím Deep Purple', price_diff: 0 },
          { label: 'Vàng Gold', price_diff: 0 },
          { label: 'Đen Space Black', price_diff: 0 },
          { label: 'Bạc Silver', price_diff: 0 },
        ],
      },
      {
        name: 'Dung lượng',
        type: 'storage',
        choices: [
          { label: '128GB', price_diff: 0 },
          { label: '256GB', price_diff: 2500000 },
          { label: '512GB', price_diff: 6000000 },
        ],
      },
    ],
  },
  {
    id: 'pc-gaming-002',
    name: 'PC Gaming Cấp Mid - Ryzen 5 7600',
    sku: 'PC-G-002',
    price: 22990000,
    category_id: 'pc-gaming',
    is_available: true,
    description: '# PC Gaming Cấp Mid\n\nChơi mượt 1440p, chủ động dựng phim cơ bản.\n\n- **CPU:** AMD Ryzen 5 7600\n- **GPU:** NVIDIA RTX 4060 Ti 8GB\n- **RAM:** 16GB DDR5 5600MHz\n- **SSD:** 1TB NVMe Gen4\n\n> Khuyến mãi thêm chuột gaming trị giá 490k.',
    specs: { CPU: 'AMD Ryzen 5 7600', GPU: 'NVIDIA RTX 4060 Ti 8GB', RAM: '16GB DDR5 5600MHz', SSD: '1TB NVMe Gen4', 'Nguồn': '650W 80+ Bronze' },
    options: [
      {
        name: 'Màu sắc Case',
        type: 'color',
        choices: [
          { label: 'Đen Thể Thao', price_diff: 0 },
          { label: 'Trắng Tuyết LED RGB', price_diff: 200000 },
        ],
      },
      {
        name: 'RAM',
        type: 'ram',
        choices: [
          { label: '16GB DDR5', price_diff: 0 },
          { label: '32GB DDR5 (2x16GB)', price_diff: 1400000 },
        ],
      },
      {
        name: 'Dung lượng SSD',
        type: 'storage',
        choices: [
          { label: 'SSD 1TB Gen4', price_diff: 0 },
          { label: 'SSD 2TB Gen4 Siêu Tốc', price_diff: 1800000 },
        ],
      },
    ],
  },
  {
    id: 'pc-gaming-003',
    name: 'PC Gaming Cấp High - i7-13700KF + RTX 4070',
    sku: 'PC-G-003',
    price: 39990000,
    category_id: 'pc-gaming',
    is_available: true,
    description: '# PC Gaming Cấp High\n\nCho game thủ chuyên nghiệp và streamer.\n\n- **CPU:** Intel Core i7-13700KF\n- **GPU:** NVIDIA RTX 4070 12GB\n- **RAM:** 32GB DDR5 6000MHz\n- **SSD:** 1TB NVMe Gen4 + HDD 2TB\n\n> Bảo hành 24 tháng toàn máy.',
    specs: { CPU: 'Intel Core i7-13700KF', GPU: 'NVIDIA RTX 4070 12GB', RAM: '32GB DDR5 6000MHz', SSD: '1TB NVMe Gen4 + HDD 2TB', 'Nguồn': '750W 80+ Gold' },
    options: [
      {
        name: 'Card đồ hoạ (VGA)',
        type: 'gpu',
        choices: [
          { label: 'RTX 4070 12GB', price_diff: 0 },
          { label: 'RTX 4070 Ti Super 16GB', price_diff: 5500000 },
          { label: 'RTX 4080 Super 16GB', price_diff: 12000000 },
        ],
      },
      {
        name: 'Dung lượng RAM',
        type: 'ram',
        choices: [
          { label: '32GB DDR5 6000MHz', price_diff: 0 },
          { label: '64GB DDR5 6000MHz', price_diff: 2800000 },
        ],
      },
      {
        name: 'Tản nhiệt AIO',
        type: 'cooling',
        choices: [
          { label: 'AIO 240mm RGB', price_diff: 0 },
          { label: 'AIO 360mm Màn Hình LCD', price_diff: 1600000 },
        ],
      },
    ],
  },
  {
    id: 'pc-workstation-001',
    name: 'PC Workstation 2D - Ryzen 7 7700',
    sku: 'PC-W-001',
    price: 28990000,
    category_id: 'pc-workstation',
    is_available: true,
    description: '# PC Workstation 2D\n\nDựng Cad, thiết kế kỹ thuật, render 3D nhẹ.\n\n- **CPU:** AMD Ryzen 7 7700\n- **RAM:** 32GB DDR5 5600MHz\n- **SSD:** 1TB NVMe Gen4\n- **GPU:** NVIDIA T400 4GB (chuyên CAD)\n\n> Tư vấn miễn phí phần cứng theo đơn thiết kế.',
    specs: { CPU: 'AMD Ryzen 7 7700', GPU: 'NVIDIA T400 4GB', RAM: '32GB DDR5 5600MHz', SSD: '1TB NVMe Gen4' },
    options: [
      {
        name: 'Bộ nhớ RAM',
        type: 'ram',
        choices: [
          { label: '32GB DDR5', price_diff: 0 },
          { label: '64GB DDR5 ECC', price_diff: 2600000 },
        ],
      },
      {
        name: 'Ổ cứng lưu trữ',
        type: 'storage',
        choices: [
          { label: 'SSD 1TB NVMe', price_diff: 0 },
          { label: 'SSD 2TB NVMe + HDD 2TB', price_diff: 2400000 },
        ],
      },
    ],
  },
  {
    id: 'pc-workstation-002',
    name: 'PC Workstation 3D - Ryzen 9 7950X',
    sku: 'PC-W-002',
    price: 65990000,
    category_id: 'pc-workstation',
    is_available: true,
    description: '# PC Workstation 3D\n\nRender 3D chuyên nghiệp, simulation, AI/ML.\n\n- **CPU:** AMD Ryzen 9 7950X (16 nhân 32 luồng)\n- **GPU:** NVIDIA RTX 4070 Ti Super 16GB\n- **RAM:** 64GB DDR5 5600MHz\n- **SSD:** 2TB NVMe Gen4\n\n> Bảo hành 36 tháng, hỗ trợ kỹ thuật trọn đời.',
    specs: { CPU: 'AMD Ryzen 9 7950X', GPU: 'NVIDIA RTX 4070 Ti Super 16GB', RAM: '64GB DDR5 5600MHz', SSD: '2TB NVMe Gen4' },
    options: [
      {
        name: 'Bộ nhớ RAM Workstation',
        type: 'ram',
        choices: [
          { label: '64GB DDR5', price_diff: 0 },
          { label: '128GB DDR5 (4x32GB)', price_diff: 5500000 },
        ],
      },
      {
        name: 'Dung lượng Lưu trữ',
        type: 'storage',
        choices: [
          { label: '2TB NVMe Gen4', price_diff: 0 },
          { label: '4TB NVMe Gen4 Pro', price_diff: 4200000 },
        ],
      },
    ],
  },
  {
    id: 'pc-amd-001',
    name: 'PC AMD Gaming - Ryzen 5 7500F + RX 6700 XT',
    sku: 'PC-A-001',
    price: 23990000,
    category_id: 'pc-amd',
    is_available: true,
    description: '# PC AMD Gaming\n\nThiết hợp CPU-GPU cùng hãng cho hiệu năng tối ưu.\n\n- **CPU:** AMD Ryzen 5 7500F\n- **GPU:** AMD Radeon RX 6700 XT 12GB\n- **RAM:** 16GB DDR5 5600MHz\n- **SSD:** 1TB NVMe Gen4\n\n> Chơi game AAA ở 1440p với hiệu suất cao.',
    specs: { CPU: 'AMD Ryzen 5 7500F', GPU: 'AMD Radeon RX 6700 XT 12GB', RAM: '16GB DDR5 5600MHz', SSD: '1TB NVMe Gen4' },
    options: [
      {
        name: 'Màu sắc Case',
        type: 'color',
        choices: [
          { label: 'Đen Samurai', price_diff: 0 },
          { label: 'Trắng Băng Giá', price_diff: 150000 },
        ],
      },
      {
        name: 'Dung lượng RAM',
        type: 'ram',
        choices: [
          { label: '16GB DDR5', price_diff: 0 },
          { label: '32GB DDR5', price_diff: 1300000 },
        ],
      },
    ],
  },
  {
    id: 'pc-mini-001',
    name: 'PC Mini Beelink SER7 - Ryzen 7 7840HS',
    sku: 'PC-M-001',
    price: 11990000,
    category_id: 'pc-mini',
    is_available: true,
    description: '# PC Mini Beelink SER7\n\nMáy nhỏ gọn bằng lòng bàn tay, vừa để bàn vừa mang theo.\n\n- **CPU:** AMD Ryzen 7 7840HS\n- **RAM:** 16GB DDR5 5600MHz\n- **SSD:** 500GB NVMe\n\n> Tiết kiệm 90% diện tích so với PC thông thường.',
    specs: { CPU: 'AMD Ryzen 7 7840HS', RAM: '16GB DDR5 5600MHz', SSD: '500GB NVMe' },
    options: [
      {
        name: 'Màu sắc Vỏ máy',
        type: 'color',
        choices: [
          { label: 'Xám Không Gian', price_diff: 0 },
          { label: 'Xanh Rêu Quân Đội', price_diff: 0 },
          { label: 'Cam Năng Động', price_diff: 0 },
        ],
      },
      {
        name: 'Phiên bản Cấu hình',
        type: 'spec',
        choices: [
          { label: '16GB RAM + 500GB SSD', price_diff: 0 },
          { label: '32GB RAM + 1TB SSD', price_diff: 2400000 },
        ],
      },
    ],
  },
  {
    id: 'pc-van-phong-001',
    name: 'PC Văn Phòng - i5-12400 + 16GB',
    sku: 'PC-V-001',
    price: 9990000,
    category_id: 'pc-van-phong',
    is_available: true,
    description: '# PC Văn Phòng\n\nLàm việc ổn định, tiết kiệm điện, hoạt động êm ái.\n\n- **CPU:** Intel Core i5-12400 (có GPU tích hợp)\n- **RAM:** 16GB DDR4 3200MHz\n- **SSD:** 256GB NVMe\n\n> Phù hợp văn phòng, học sinh sinh viên.',
    specs: { CPU: 'Intel Core i5-12400', RAM: '16GB DDR4 3200MHz', SSD: '256GB NVMe' },
    options: [
      {
        name: 'Dung lượng RAM',
        type: 'ram',
        choices: [
          { label: '16GB DDR4', price_diff: 0 },
          { label: '32GB DDR4', price_diff: 950000 },
        ],
      },
      {
        name: 'Dung lượng SSD',
        type: 'storage',
        choices: [
          { label: 'SSD 256GB', price_diff: 0 },
          { label: 'SSD 512GB', price_diff: 450000 },
          { label: 'SSD 1TB', price_diff: 950000 },
        ],
      },
    ],
  },
  {
    id: 'pc-van-phong-002',
    name: 'PC Văn Phòng - i3-12100 + 8GB',
    sku: 'PC-V-002',
    price: 6990000,
    category_id: 'pc-van-phong',
    is_available: true,
    description: '# PC Văn Phòng Tiết Kiệm\n\nĐủ dùng cho Word, Excel, trình duyệt.\n\n- **CPU:** Intel Core i3-12100\n- **RAM:** 8GB DDR4 3200MHz\n- **SSD:** 128GB NVMe\n\n> Giá tốt cho sinh viên, nhân viên văn phòng.',
    specs: { CPU: 'Intel Core i3-12100', RAM: '8GB DDR4 3200MHz', SSD: '128GB NVMe' },
    options: [
      {
        name: 'Bộ nhớ RAM',
        type: 'ram',
        choices: [
          { label: 'RAM 8GB', price_diff: 0 },
          { label: 'RAM 16GB (+Đa nhiệm mượt)', price_diff: 450000 },
        ],
      },
      {
        name: 'Ổ cứng SSD',
        type: 'storage',
        choices: [
          { label: 'SSD 128GB', price_diff: 0 },
          { label: 'SSD 256GB', price_diff: 300000 },
          { label: 'SSD 512GB', price_diff: 700000 },
        ],
      },
    ],
  },
  {
    id: 'pc-gaming-004',
    name: 'PC Gaming Cấp Mid - i5-13600KF + RTX 4060',
    sku: 'PC-G-004',
    price: 27990000,
    category_id: 'pc-gaming',
    is_available: true,
    description: '# PC Gaming Cấp Mid\n\nCân bằng giữa game và công việc sáng tạo.\n\n- **CPU:** Intel Core i5-13600KF\n- **GPU:** NVIDIA RTX 4060 8GB\n- **RAM:** 16GB DDR5 6000MHz\n- **SSD:** 1TB NVMe Gen4\n\n> Hết hàng tạm thời (Chờ nhập đợt linh kiện mới).',
    specs: { CPU: 'Intel Core i5-13600KF', GPU: 'NVIDIA RTX 4060 8GB', RAM: '16GB DDR5 6000MHz', SSD: '1TB NVMe Gen4' },
    options: [
      {
        name: 'RAM',
        type: 'ram',
        choices: [
          { label: '16GB DDR5', price_diff: 0 },
          { label: '32GB DDR5', price_diff: 1400000 },
        ],
      },
    ],
  },
  {
    id: 'pc-amd-002',
    name: 'PC AMD Gaming - Ryzen 7 7800X3D + RX 7800 XT',
    sku: 'PC-A-002',
    price: 42990000,
    category_id: 'pc-amd',
    is_available: true,
    description: '# PC AMD Gaming Cấp Cao\n\nGaming 4K mượt mà, chiến game esports cực nhanh.\n\n- **CPU:** AMD Ryzen 7 7800X3D\n- **GPU:** AMD Radeon RX 7800 XT 16GB\n- **RAM:** 32GB DDR5 6000MHz\n- **SSD:** 2TB NVMe Gen4\n\n> Tối ưu cho game esports 1440p và 4K.',
    specs: { CPU: 'AMD Ryzen 7 7800X3D', GPU: 'AMD Radeon RX 7800 XT 16GB', RAM: '32GB DDR5 6000MHz', SSD: '2TB NVMe Gen4' },
    options: [
      {
        name: 'RAM Gaming',
        type: 'ram',
        choices: [
          { label: '32GB DDR5 6000MHz', price_diff: 0 },
          { label: '64GB DDR5 6000MHz RGB', price_diff: 2900000 },
        ],
      },
      {
        name: 'Ổ cứng SSD',
        type: 'storage',
        choices: [
          { label: 'SSD 2TB Gen4', price_diff: 0 },
          { label: 'SSD 4TB Gen4 Pro', price_diff: 3800000 },
        ],
      },
    ],
  },
];

/// Tồn kho tách riêng — docID = productId. `stock_available` bắt buộc
/// bằng `stock_on_hand - stock_reserved` khi tạo (kiểm bằng `validStock`).
export const INVENTORY = [
  { id: 'pc-gaming-001', stock_on_hand: 15, stock_reserved: 2 },
  { id: 'pc-gaming-002', stock_on_hand: 10, stock_reserved: 1 },
  { id: 'pc-gaming-003', stock_on_hand: 5, stock_reserved: 0 },
  { id: 'pc-workstation-001', stock_on_hand: 7, stock_reserved: 1 },
  { id: 'pc-workstation-002', stock_on_hand: 3, stock_reserved: 0 },
  { id: 'pc-amd-001', stock_on_hand: 12, stock_reserved: 0 },
  { id: 'pc-mini-001', stock_on_hand: 25, stock_reserved: 3 },
  { id: 'pc-van-phong-001', stock_on_hand: 30, stock_reserved: 0 },
  { id: 'pc-van-phong-002', stock_on_hand: 50, stock_reserved: 5 },
  { id: 'pc-gaming-004', stock_on_hand: 0, stock_reserved: 0 },
  { id: 'pc-amd-002', stock_on_hand: 8, stock_reserved: 0 },
  { id: 'phone-ip14-promax', stock_on_hand: 20, stock_reserved: 1 },
];

/// Thông tin cửa hàng — footer và khối chính sách đọc từ doc này.
export const STORE_SETTINGS = {
  store_name: 'DHHShop',
  tagline: 'Điện tử chính hăng, bảo hành uy tín',
  address: '123 Nguyễn Văn Linh, Quận 7, TP. Hồ Chí Minh',
  phone: '088.697.6868',
  email: 'support@dhhshop.vn',
  hotline: '088.697.6868',
  working_hours: '8:00 - 21:00 hằng ngày',
  return_policy: 'Đổi trả miễn phí trong 7 ngày kể từ ngày nhận hàng, áp dụng cho sản phẩm chưa qua sử dụng và còn nguyên bao bì.',
  warranty_policy: 'Bảo hành chính hãng 12 tháng tại các trung tâm bảo hành ủy quyền trên toàn quốc.',
  shipping_policy: 'Giao hàng nội thành trong 2 giờ. Giao hàng toàn quốc 1-3 ngày với đơn từ 500k.',
  payment_policy: 'Chấp nhận thanh toán tiền mặt khi nhận hàng (COD) và chuyển khoản ngân hàng / VietQR.',
  // Phí giao khi địa chỉ không khớp vùng nào trong delivery_zones.
  delivery_fee_flat: 30000,
  // TÀI KHOẢN DEMO — thay bằng tài khoản thật của cửa hàng trước khi chạy
  // thật, nếu không khách sẽ chuyển tiền vào số tài khoản này.
  bank_bin: '970436',
  bank_account_no: '0000000000',
  bank_account_name: 'DHHSHOP DEMO',
};

/// Khu vực giao hàng (composite index `city_district`).
export const DELIVERY_ZONES = [
  { id: 'hcm_quan7', city: 'TP. Hồ Chí Minh', district: 'Quận 7', fee: 20000 },
  { id: 'hcm_quan1', city: 'TP. Hồ Chí Minh', district: 'Quận 1', fee: 20000 },
  { id: 'hcm_quan3', city: 'TP. Hồ Chí Minh', district: 'Quận 3', fee: 20000 },
  { id: 'hn_hoankiem', city: 'Hà Nội', district: 'Hoàn Kiếm', fee: 50000 },
  { id: 'hn_badinh', city: 'Hà Nội', district: 'Ba Đình', fee: 50000 },
];

/// Tài khoản demo — mật khẩu đọc từ `SEED_DEFAULT_PASSWORD` (mặc định `Demo@123456`),
/// Admin SDK `createUser` bypass Security Rules nên tạo thoải mái.
const DEFAULT_DEMO_PASSWORD = process.env.SEED_DEFAULT_PASSWORD || 'Demo@123456';

export const DEMO_USERS = [
  { uid: 'demo-customer-001', email: 'customer@dhhshop.demo', password: DEFAULT_DEMO_PASSWORD, display_name: 'Nguyễn Văn Khách', phone: '0901234567', gender: 'Nam', role: 'customer' },
  { uid: 'demo-seller-001', email: 'seller@dhhshop.demo', password: DEFAULT_DEMO_PASSWORD, display_name: 'Trần Thị Bán', phone: '0909876543', gender: 'Nữ', role: 'seller' },
  { uid: 'demo-admin-001', email: 'admin@dhhshop.demo', password: DEFAULT_DEMO_PASSWORD, display_name: 'Đặng Huy Hoàng', phone: '0905551234', gender: 'Nam', role: 'admin' },
];
