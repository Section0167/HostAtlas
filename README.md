# Host Atlas 2.1.0

Dành cho người vừa chơi vừa mở phòng bằng **Host** trên Windows, Project Zomboid 42.20.3. Chỉ máy host cài. Khách không cần Atlas. Các mod khác của phòng vẫn có yêu cầu riêng.

## Cài trên laptop

1. Đăng nhập GitHub bằng tài khoản có quyền xem kho. Tải [HostAtlas-2.1.0-Windows.zip](https://github.com/Section0167/HostAtlas/releases/download/v2.1.0/HostAtlas-2.1.0-Windows.zip) ở Releases.
2. Thoát game. Giải nén, đặt nguyên thư mục **HostAtlas** cạnh **ProjectZomboid64.exe**. Sau khi chép, đường dẫn sẽ là **Project Zomboid/HostAtlas/Install.cmd**. Giữ nguyên tên thư mục.
3. Nhấp đúp **Install.cmd**. Khi thấy **Host Atlas 2.1.0 OK**, mở **ProjectZomboid64.exe** như thường lệ. Giữ thư mục HostAtlas tại chỗ. Bộ cài dùng .NET Framework của Windows và sao lưu ProjectZomboid64.json trước khi sửa.
4. Chọn **Host**, tạo hoặc chọn phòng bất kỳ, rồi **Start**. Sau khi vào thế giới, nhấn **F6** (thử **Fn + F6** trên laptop) hoặc bấm **ATLAS** góc dưới phải. Lần đầu có thể cấp và lưu quyền admin cho host. Không thêm Atlas vào Mods của phòng.

## Sử dụng
- Kéo bản đồ, lăn chuột để thu phóng, chọn người để theo dõi. Dữ liệu được yêu cầu mỗi 0,5 giây khi mở bảng. Sau 3 giây không cập nhật, menu bỏ vị trí cũ.
- Chuột phải ghim điểm trên bản đồ hoặc nhập X, Y, Z. Chọn TP toa do hai lần trong 4,5 giây. Diem truoc điền lại điểm cũ. Xem kỹ nước và sàn trước khi dịch chuyển. Kiểm tra ô có dữ liệu không đảm bảo vị trí đứng an toàn.
- Chọn người rồi nhấn hai lần để đến chỗ họ, kéo họ về, bật hoặc tắt bất tử, tàng hình hay kick.
- Quyen ca nhan, Kho vat pham, Chi so, Thoi tiet, Sandbox, Nguoi dung, Danh sach và Tat ca cong cu mở các bảng gốc. Game vẫn chạy khi mở menu.

## Phạm vi và khôi phục

- Mỗi lần Start, Atlas kiểm tra tệp *_spawnregions.lua của phòng đã chọn. Khi cần thêm phần đồng bộ vị trí, Atlas lưu bản gốc ở Zomboid/Server/HostAtlas-backups. Server kiểm tra quyền admin. Không tắt DoLuaChecksum.
- Nếu có lỗi lúc Start, kiểm tra quyền ghi và tệp vùng sinh. Với cấu hình tự viết, giữ một hàm SpawnRegions hợp lệ. Nếu tệp bị thiếu, sao lưu trước khi lưu lại trong Manage Settings. Không dùng đồng thời với PZHost cũ.
- Để gỡ, thoát game, chạy Remove.cmd rồi mới di chuyển thư mục HostAtlas. Remove.cmd gỡ launcher. Để gỡ cả đồng bộ trong phòng, xóa nguyên khối từ dòng -- BEGIN HostAtlas 2 đến hết dòng -- END HostAtlas 2 trong tệp vùng sinh tương ứng. Giữ nguyên phần còn lại.
- Kiem-tra-cap-nhat.cmd dùng API Releases qua GitHub CLI nếu đã cài ở vị trí mặc định và đăng nhập. Kho riêng tư có thể yêu cầu xem bản mới nhất trong trình duyệt. Không tự cài cập nhật.
- Đã thử co-op cục bộ với hai máy khách trên cùng PC. Chưa thử OnlineFix, Internet, máy chủ dedicated hay build khác. Bản cài này dành cho game chưa cài launcher 2.0. Không chứa game, save hay cấu hình cá nhân.

