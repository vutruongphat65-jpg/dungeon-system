# Dungeon System (Roblox)

Hệ thống dungeon theo đợt (wave) cho **game Roblox của bạn**, có các tính năng Auto chạy ở phía server.

> Dự án này dùng trong **Roblox Studio** với game do bạn tạo ra. Đây không phải script cho executor,
> và không dùng được kiểu `loadstring(game:HttpGet(...))`.

## Tính năng

| Công tắc | Chức năng |
|---|---|
| Auto Start Dungeon | Tự vào hàng chờ dungeon (một lần mỗi lần bật) |
| Auto Replay | Hết lượt thì tự vào hàng chờ lượt mới |
| Auto Skill | Tự bắn Ki Blast vào quái gần nhất |
| Auto Kill | Tự chạy tới quái gần nhất và đánh cận chiến |
| Auto Charge | Ki thấp thì đứng yên nạp Ki |
| Auto Form | Đủ Ki thì lên dạng Super (sát thương x2, tốn Ki) |
| Auto Difficulty | Tự chọn độ khó cao nhất mà cả nhóm đủ sức |
| Nút Độ khó | Chọn thủ công Dễ / Thường / Khó, được lưu bằng DataStore |

Server kiểm tra mọi thứ (Ki, hồi chiêu, khoảng cách, `MinPower` của độ khó), client chỉ gửi yêu cầu bật/tắt.

## Cấu trúc

```
default.project.json            Cấu hình Rojo (cả các object trong Workspace)
src/
├── ServerScriptService/
│   ├── PlayerStats.server.lua      Chỉ số người chơi, RemoteEvent
│   ├── Combat.lua                  Ki Blast, cận chiến, đổi dạng
│   ├── AutoService.server.lua      Auto Skill / Kill / Charge / Form
│   ├── DungeonService.server.lua   Hàng chờ, wave, thưởng, Auto Start/Replay
│   └── SettingsStore.server.lua    Lưu cài đặt bằng DataStore
├── ServerStorage/
│   ├── DungeonConfig.lua           Cấu hình độ khó, wave, phần thưởng
│   └── DungeonEnemies/             Model quái (.rbxm), xem bên dưới
└── StarterPlayerScripts/
    └── AutoClient.client.lua       Giao diện và Auto Kill (di chuyển)
```

## Cài đặt

1. Cài [Rojo](https://rojo.space/docs/v7/getting-started/installation/) (công cụ + plugin trong Studio).
2. Mở thư mục dự án và chạy:
   ```
   rojo serve
   ```
3. Mở Roblox Studio, tạo place mới, bấm **Rojo → Connect**. Code và các object sẽ được đồng bộ vào place.
4. Thêm quái (xem mục dưới), rồi nhấn **Play (F5)** để thử.

### Thêm quái

Mỗi quái là một Model có `Humanoid` và `HumanoidRootPart`, tên trùng với `Enemy` trong `DungeonConfig.lua`
(ví dụ `Saibaman`, `Raditz`). Cách làm:

1. Dựng model trong Studio, chuột phải → **Save to File...** → lưu thành `Saibaman.rbxm`.
2. Bỏ file vào `src/ServerStorage/DungeonEnemies/`. Rojo sẽ tự đồng bộ.

### DataStore

Bật **Game Settings → Security → Enable Studio Access to API Services** và publish game
thì cài đặt mới được lưu. Muốn lưu thêm công tắc nào, thêm vào bảng `SAVED` trong `SettingsStore.server.lua`.

## Tùy chỉnh

- Độ khó, wave, phần thưởng: `src/ServerStorage/DungeonConfig.lua`
- Ngưỡng Ki, tốc độ hồi Ki, thời gian hồi chiêu: hằng số ở đầu `AutoService.server.lua` và `Combat.lua`
- Số người tối đa, thời gian đếm ngược: đầu `DungeonService.server.lua`

## Đưa lên GitHub

```
git init
git add .
git commit -m "Initial commit: dungeon system"
git branch -M main
git remote add origin https://github.com/<ten-cua-ban>/dungeon-system.git
git push -u origin main
```
