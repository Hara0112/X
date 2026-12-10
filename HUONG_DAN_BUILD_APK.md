# Hướng dẫn build APK tự động bằng GitHub Actions

Mình đã thêm 2 thứ vào project Godot của bạn:

- `export_presets.cfg` — preset xuất bản Android (bản debug, dùng debug keystore có sẵn trong máy build, không cần bạn tự tạo keystore).
- `.github/workflows/android-build.yml` — workflow tự động build file `.apk` mỗi khi bạn push code lên GitHub.

## Các bước thực hiện

1. **Tạo repo mới trên GitHub** (có thể để Private), ví dụ tên `astral-legends`. Chưa cần thêm README/.gitignore gì cả, để trống.

2. **Giải nén file zip này**, mở terminal vào đúng thư mục chứa file `project.godot`, rồi chạy:

   ```bash
   git init
   git add .
   git commit -m "Initial commit"
   git branch -M main
   git remote add origin https://github.com/<ten-user>/<ten-repo>.git
   git push -u origin main
   ```

3. Vào GitHub → repo của bạn → tab **Actions**. Workflow "Build Android APK" sẽ tự chạy (mất khoảng 5–10 phút vì phải tải Godot export template).

4. Khi job chạy xong (dấu tích xanh ✅), bấm vào lần chạy đó → kéo xuống phần **Artifacts** → tải file `astral_legends-apk.zip` về, giải nén ra là có file `.apk` để cài lên điện thoại Android.

## Lưu ý quan trọng

- Đây là **bản debug** (ký bằng debug keystore mặc định) — cài thử trên máy/điện thoại được, nhưng **không** nộp lên Google Play được. Nếu sau này muốn phát hành chính thức, cần tạo keystore release riêng và thêm 1 job build release (mình có thể giúp làm tiếp phần này).
- Tên gói ứng dụng hiện đặt tạm là `com.astrallegends.game` trong `export_presets.cfg` — đổi lại nếu bạn muốn.
- Nếu muốn đổi tên nhánh mặc định không phải `main`/`master`, nhớ sửa lại dòng `branches:` trong file workflow.
