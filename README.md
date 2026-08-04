# Street RouteLab

Repo này được tách thành hai phần:

- `mobile/`: ứng dụng Flutter hiện tại, giữ nguyên UI và thuật toán cục bộ.
- `backend/`: Python API server để thử nghiệm thuật toán tìm đường từ graph OpenStreetMap.

## Chạy mobile

```bash
cd mobile
flutter run --dart-define=TOMTOM_API_KEY=YOUR_KEY
```

Không có TomTom API key, app vẫn dùng style demo và chạy thuật toán cục bộ.

## Chạy backend

```bash
cd backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

Mặc định backend đọc graph từ `../mobile/assets/graph/hanoi_inner.roads.json`.

Ví dụ tìm đường bằng tọa độ:

```bash
curl -X POST http://127.0.0.1:8000/route \
  -H 'Content-Type: application/json' \
  -d '{"source":{"latitude":21.0285,"longitude":105.8542},"destination":{"latitude":21.0340,"longitude":105.8460},"costMode":"distance"}'
```
