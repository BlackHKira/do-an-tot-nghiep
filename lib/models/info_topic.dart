// lib/models/info_topic.dart
// Mô hình và dữ liệu 7 chủ đề thông tin tĩnh — prototype §15 (15-info.js).
// Loại bỏ chủ đề "history" (Lịch sử phát triển) theo yêu cầu.

class InfoBlock {
  const InfoBlock({required this.header, required this.items});
  final String header;
  final List<String> items;
}

class InfoJob {
  const InfoJob({
    required this.title,
    required this.pay,
    required this.description,
    required this.requirements,
  });
  final String title;
  final String pay;
  final String description;
  final List<String> requirements;
}

class InfoKeyValue {
  const InfoKeyValue({required this.key, required this.value});
  final String key;
  final String value;
}

class InfoPayMethod {
  const InfoPayMethod({required this.title, required this.description});
  final String title;
  final String description;
}

class InfoOrderStatus {
  const InfoOrderStatus({
    required this.code,
    required this.label,
    required this.description,
  });
  final String code;
  final String label;
  final String description;
}

class InfoTopicData {
  const InfoTopicData({
    required this.id,
    required this.title,
    required this.icon,
    required this.lead,
    this.blocks,
    this.jobs,
    this.contactRows,
    this.tableHead,
    this.tableRows,
    this.okConditions,
    this.noConditions,
    this.payMethods,
    this.bankRows,
    this.orderStatuses,
    this.steps,
    this.note,
    required this.ctaLabel,
    required this.ctaAction,
  });

  final String id;
  final String title;
  final String icon;
  final String lead;
  final List<InfoBlock>? blocks;
  final List<InfoJob>? jobs;
  final List<InfoKeyValue>? contactRows;
  final List<String>? tableHead;
  final List<List<String>>? tableRows;
  final List<String>? okConditions;
  final List<String>? noConditions;
  final List<InfoPayMethod>? payMethods;
  final List<InfoKeyValue>? bankRows;
  final List<InfoOrderStatus>? orderStatuses;
  final List<String>? steps;
  final String? note;
  final String ctaLabel;
  final String ctaAction;
}

/// 7 chủ đề thông tin theo thứ tự logic
const List<String> kInfoTopicOrder = [
  'about',
  'careers',
  'contact',
  'warranty',
  'return7',
  'payguide',
  'track',
];

const Map<String, InfoTopicData> kInfoTopics = {
  'about': InfoTopicData(
    id: 'about',
    title: 'Giới thiệu',
    icon: 'ℹ️',
    lead:
        'DHHShop là cửa hàng điện tử gia đình tại 83–85 Thái Hà, Đống Đa, Hà Nội. '
        'Chúng tôi bán trực tiếp, không qua trung gian, nên giá và tồn kho luôn là số thật.',
    blocks: [
      InfoBlock(
        header: 'Cam kết của chúng tôi',
        items: [
          'Hàng chính hãng, có tem bảo hành — nhận cần kiểm tra tem trước khi giao',
          'Giá và số tồn hiển thị đúng kho, cập nhật ngay khi có người đặt',
          'Báo giá rõ ràng trước khi thanh toán, không phí ẩn phát sinh',
          'Đổi trả trong 7 ngày nếu hàng lỗi, không cần lý do đặc biệt',
        ],
      ),
    ],
    ctaLabel: 'Xem danh mục sản phẩm',
    ctaAction: 'category',
  ),
  'careers': InfoTopicData(
    id: 'careers',
    title: 'Tuyển dụng',
    icon: '💼',
    lead: 'Chúng tôi tuyển 2 vị trí làm việc tại cửa hàng, thời gian linh hoạt.',
    jobs: [
      InfoJob(
        title: 'Nhân viên bán hàng',
        pay: '4 – 5 triệu/tháng',
        description:
            'Tư vấn khách tại quầy, gói hàng, hướng dẫn khách kiểm tra hàng khi nhận.',
        requirements: [
          'Trên 18 tuổi, có xe máy đi lại',
          'Nói chuyện rõ ràng, chịu được ca tối',
        ],
      ),
      InfoJob(
        title: 'Nhân viên kho',
        pay: '4 – 5,5 triệu/tháng',
        description:
            'Kiểm kho hằng ngày, ghi biến động tồn, giữ tem bảo hành cho từng món.',
        requirements: [
          'Cẩn thận với số liệu',
          'Biết dùng máy tính cơ bản',
        ],
      ),
    ],
    ctaLabel: 'Ứng tuyển ngay',
    ctaAction: 'apply',
  ),
  'contact': InfoTopicData(
    id: 'contact',
    title: 'Liên hệ',
    icon: '📞',
    lead:
        'Bạn có thể gọi trực tiếp, nhắn tin, hoặc ghé cửa hàng trong giờ làm việc.',
    contactRows: [
      InfoKeyValue(key: 'Hotline', value: '088 697 6868'),
      InfoKeyValue(key: 'Email', value: 'cuaHangDHH@gmail.com'),
      InfoKeyValue(key: 'Địa chỉ', value: '83–85 Thái Hà, Đống Đa, Hà Nội'),
      InfoKeyValue(key: 'Giờ mở cửa', value: '08:00 – 20:00 · cả 7 ngày'),
      InfoKeyValue(
          key: 'Phản hồi chat', value: 'Trong giờ mở cửa, thường dưới 5 phút'),
    ],
    note:
        'Ngoài giờ mở cửa, bạn vẫn để lại tin nhắn — cửa hàng sẽ gọi lại vào 08:00 sáng hôm sau.',
    ctaLabel: 'Nhắn tin hỗ trợ',
    ctaAction: 'chat',
  ),
  'warranty': InfoTopicData(
    id: 'warranty',
    title: 'Chính sách bảo hành',
    icon: '🛡',
    lead: 'Mọi sản phẩm đều bảo hành ít nhất 12 tháng kể từ ngày nhận hàng.',
    tableHead: ['Nhóm hàng', 'Thời hạn bảo hành', 'Đơn vị xử lý'],
    tableRows: [
      ['Điện thoại, máy tính bảng', '12 tháng', 'Trung tâm bảo hành hãng'],
      ['Laptop, máy tính', '12 tháng', 'Trung tâm bảo hành hãng'],
      ['Tai nghe, loa', '12 tháng', 'Trung tâm bảo hành hãng'],
      ['Sạc, cáp, phụ kiện', '3 tháng', 'Đổi tại cửa hàng'],
      ['Ổ cứng, SSD, RAM', '24 tháng', 'Trung tâm bảo hành hãng'],
    ],
    steps: [
      'Kiểm tra tem bảo hành còn nguyên trên hộp hoặc trên thiết bị.',
      'Gọi hotline 088 697 6868 hoặc mang thiết bị tới cửa hàng trong giờ mở cửa.',
      'Chúng tôi gửi hãng bảo hành và báo lại thời gian xử lý dự kiến.',
    ],
    note:
        'Không cần hoá đơn giấy. Tem bảo hành trên sản phẩm là đủ — đây là điểm khác biệt so với mua hàng không qua cửa hàng.',
    ctaLabel: 'Gọi hotline bảo hành',
    ctaAction: 'call',
  ),
  'return7': InfoTopicData(
    id: 'return7',
    title: 'Đổi trả 7 ngày',
    icon: '↩',
    lead:
        'Bạn có 7 ngày kể từ khi nhận hàng để đổi hoặc trả lại nếu sản phẩm không đúng ý.',
    okConditions: [
      'Sản phẩm chưa qua sử dụng, còn nguyên tem và hộp',
      'Thông báo trong vòng 7 ngày kể từ ngày nhận hàng',
      'Còn hoá đơn hoặc mã đơn hàng của bạn',
    ],
    noConditions: [
      'Sản phẩm đã qua sử dụng, rơi nước hoặc bị va đập',
      'Phụ kiện đi kèm đã mất, tem bảo hành đã bóc',
      'Sản phẩm lỗi do chính người dùng gây ra',
    ],
    steps: [
      'Gọi 088 697 6868 hoặc nhắn tin, cho biết mã đơn và lý do đổi trả.',
      'Cửa hàng xác nhận và hẹn thời gian nhận lại hàng.',
      'Nếu đã thanh toán chuyển khoản, tiền hoàn lại trong 1–3 ngày làm việc. Nếu thanh toán COD, cửa hàng hoàn tiền mặt tại quầy.',
    ],
    ctaLabel: 'Liên hệ đổi trả',
    ctaAction: 'call',
  ),
  'payguide': InfoTopicData(
    id: 'payguide',
    title: 'Hướng dẫn thanh toán',
    icon: '💳',
    lead:
        'DHHShop nhận hai hình thức thanh toán: COD và chuyển khoản QR ngân hàng.',
    payMethods: [
      InfoPayMethod(
        title: 'COD — tiền mặt khi nhận',
        description:
            'Bạn nhận hàng rồi trả tiền mặt cho nhân viên giao hàng. Không cần chuyển khoản trước.',
      ),
      InfoPayMethod(
        title: 'QR ngân hàng',
        description:
            'Quét mã QR trên màn hình thanh toán bằng ứng dụng ngân hàng. Số tiền và mã đơn đã điền sẵn, bạn chỉ cần xác nhận.',
      ),
    ],
    bankRows: [
      InfoKeyValue(key: 'Ngân hàng nhận tiền', value: 'MBBank'),
      InfoKeyValue(key: 'Số tài khoản', value: '0123456789'),
      InfoKeyValue(key: 'Chủ tài khoản', value: 'ĐẶNG HUY HOÀNG'),
      InfoKeyValue(
          key: 'Nội dung chuyển khoản', value: 'Điền đúng mã đơn, ví dụ DH2405'),
    ],
    note:
        'Giữ nguyên nội dung chuyển khoản là mã đơn — đây là cách hệ thống nhận diện đúng đơn của bạn để đối soát. Chuyển sai nội dung sẽ phải chờ cửa hàng tra cứu thủ công.',
    steps: [
      'Ở màn hình thanh toán, chọn QR ngân hàng.',
      'Quét mã bằng ứng dụng ngân hàng, kiểm tra số tiền và mã đơn đã điền sẵn.',
      'Chuyển khoản xong bấm "Tôi đã chuyển khoản".',
      'Cửa hàng mở app ngân hàng đối soát rồi xác nhận đã nhận tiền — đơn bắt đầu được đóng gói.',
    ],
    ctaLabel: 'Khám phá sản phẩm',
    ctaAction: 'category',
  ),
  'track': InfoTopicData(
    id: 'track',
    title: 'Tra cứu đơn hàng',
    icon: '📦',
    lead:
        'Tra cứu bằng mã đơn bắt đầu bằng chữ DH, ví dụ DH2405. Mã đơn nằm trong email xác nhận và trong mục Đơn của tôi.',
    orderStatuses: [
      InfoOrderStatus(
        code: 'pending',
        label: 'Chờ cửa hàng xác nhận',
        description:
            'Đơn đã vào hệ thống, cửa hàng đang kiểm tra tồn kho. Với đơn QR, cửa hàng còn phải xác nhận đã nhận tiền.',
      ),
      InfoOrderStatus(
        code: 'confirmed',
        label: 'Đã xác nhận',
        description: 'Cửa hàng đã nhận đơn và bắt đầu xử lý.',
      ),
      InfoOrderStatus(
        code: 'packing',
        label: 'Đang đóng gói',
        description: 'Hàng đang được đóng thùng, kiểm tra tem bảo hành.',
      ),
      InfoOrderStatus(
        code: 'shipped',
        label: 'Đã gửi hàng',
        description: 'Hàng đã rời cửa hàng và đang trên đường tới bạn.',
      ),
      InfoOrderStatus(
        code: 'delivered',
        label: 'Đã giao',
        description:
            'Bạn đã nhận hàng. Với đơn COD, tiền được thu tại chỗ khi giao hàng.',
      ),
      InfoOrderStatus(
        code: 'completed',
        label: 'Hoàn tất',
        description: 'Đơn kết thúc, tiền đã đối soát xong.',
      ),
    ],
    note:
        'Đơn chờ xác nhận quá 30 phút mà chưa được xử lý, bạn gọi hotline để được ưu tiên.',
    ctaLabel: 'Xem đơn của tôi',
    ctaAction: 'orders',
  ),
};
