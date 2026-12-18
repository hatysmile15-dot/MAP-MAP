# BandNav cho Amazfit Active 3 Premium trên iPhone (Đóng gói file .IPA không cần máy Mac)

## Cách đóng gói file `.ipa` miễn phí trên Windows (dùng GitHub Actions)
Vì `xcodebuild` chỉ chạy trên macOS, gói này đã tích hợp sẵn file tự động build `.github/workflows/build-ipa.yml` chạy trên máy chủ macOS miễn phí của GitHub:

1. Tạo một kho (repository) mới trên **GitHub** (để Public hoặc Private đều được).
2. Tải toàn bộ thư mục giải nén này lên kho GitHub (đảm bảo giữ nguyên thư mục `.github/workflows/build-ipa.yml` và `ios-companion/`).
3. Mở tab **Actions** trên GitHub → chọn workflow **Build BandNav iOS IPA (No Mac Needed)** → bấm **Run workflow**.
4. Chờ khoảng 2–3 phút build xong → kéo xuống mục **Artifacts** để tải file **`BandNavAmazfitIOS.ipa`** về máy Windows.

## Cài file `.ipa` lên iPhone từ Windows 11
1. Tải và cài **Sideloadly** (hoặc **AltStore**) trên Windows 11.
2. Cắm iPhone vào máy tính, kéo thả file `BandNavAmazfitIOS.ipa` vào Sideloadly, nhập Apple ID của bạn và bấm **Start**.
3. Trên iPhone: vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** để tin cậy chứng chỉ Apple ID.
   *(Lưu ý: với tài khoản Apple ID miễn phí, chứng chỉ ký app có hạn 7 ngày và cần gia hạn lại qua Sideloadly/AltStore; hoặc dùng chứng chỉ nhà phát triển để dùng 1 năm.)*

## Cài phần đồng hồ (`zepp-app/`) lên Amazfit Active 3 Premium
Mở PowerShell trong thư mục `zepp-app/` và chạy:
```powershell
npm install
zeus login
zeus preview
```
Chọn **Amazfit Active 3 Premium** và quét mã QR bằng Chế độ nhà phát triển trong Zepp App trên iPhone.
