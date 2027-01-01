# Nutries

Ứng dụng theo dõi dinh dưỡng, calo, tập luyện và thể chất cá nhân (local-first SQLite, không module thanh toán, hỗ trợ API AI riêng hoặc Offline 100%).

## Tính năng chính
- **Tổng quan ngày**: vòng cung calo, macro/chất xơ, uống nước, điểm dinh dưỡng, thực phẩm bổ sung, nhắc nhở thông minh, chế độ nghỉ phép (Vacation mode) giữ streak.
- **Quét & Ghi nhanh**: chụp ảnh món ăn AI, mô tả món bằng văn bản, quét thực đơn quán ăn (`Menu Photo Scan`), quét mã vạch (SQLite cache + OpenFoodFacts tùy chọn), OCR nhãn dinh dưỡng bằng ML Kit, kho món ăn offline.
- **Thực đơn tuần & Công thức**: công thức nấu ăn, nhập công thức từ link/mô tả bằng AI, lập thực đơn tuần, tổng hợp danh sách đi chợ.
- **Thể chất**: nhật ký buổi tập (tính calo đốt theo MET, HRV, nhịp tim nghỉ, khối lượng tập), giấc ngủ, Body Scan (ước tính % mỡ U.S. Navy).
- **Xu hướng & Tiến độ**: ảnh trước–sau trên máy, biểu đồ cân nặng & calo 7 ngày, thanh BMI, tổng kết tuần & huy hiệu, đề xuất chỉnh calo thích ứng.
- **Cô lập API**: chọn **Gemini API**, **Ollama (LAN/Local)**, **API riêng chuẩn OpenAI-compatible** (`/v1/chat/completions`), hoặc **Offline 100%**.
- **Sao lưu**: Export / Import toàn bộ dữ liệu SQLite dưới dạng JSON (không kèm API key).

## Build APK & iOS IPA qua GitHub Actions
Mỗi lần push lên `main` hoặc `master`, workflow [`.github/workflows/build.yml`](.github/workflows/build.yml) sẽ tự động chạy `flutter analyze`, `flutter test`, build **`Nutries-Android.apk`** và **`Nutries-iOS-unsigned.ipa`** rồi đính kèm vào tab **Actions** và **Releases**.
