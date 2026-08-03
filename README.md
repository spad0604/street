# RouteLab

Ứng dụng Flutter mô phỏng Dijkstra, A* và Dijkstra hai chiều trên mạng đường phố
OpenStreetMap tại trung tâm Hà Nội.

## Phạm vi và tính đúng đắn

- Chạm A/B rồi chọn hai điểm gần đường có thể định tuyến trong bbox
  `21.0180,105.8350,21.0450,105.8750`.
- Điểm chọn được snap tối đa 300 m vào thành phần liên thông mạnh lớn nhất của
  graph, vì vậy hai đầu mút luôn có khả năng tìm đường tới nhau.
- Tuyến kết quả đi qua đúng các cạnh OSM có hướng; hoạt ảnh loang vẽ từng cạnh
  cha thật trong cây tìm kiếm, không nối các nút không kề nhau. Tuyến tối ưu
  nét đậm chỉ xuất hiện sau khi hoạt ảnh chạm đích.
- Dijkstra hai chiều chạy đồng thời trên graph thuận từ A và reverse graph từ B;
  hai phía dùng màu riêng và dừng khi cận dưới hai hàng đợi không thể cải thiện
  đường tốt nhất đã gặp.
- Chế độ `Km` tối ưu khoảng cách. Chế độ `ETA` tối ưu thời gian theo tốc độ
  free-flow lưu trong graph.
- Lớp TomTom traffic là dữ liệu mật độ trực quan để giảng dạy. Phiên bản hiện
  tại không dùng lớp tile traffic làm trọng số thuật toán và không tuyên bố ETA
  là traffic-aware.

## Chạy ứng dụng

Không commit API key. Truyền key lúc chạy:

```bash
flutter run --dart-define=TOMTOM_API_KEY=YOUR_KEY
```

Có thể dùng `assets/config/app_config.local.json` (đã gitignore) khi phát triển:

```json
{"tomTomApiKey":"YOUR_KEY"}
```

Không có key, ứng dụng dùng style demo MapLibre và vẫn chạy thuật toán cục bộ.

## Dữ liệu

Graph hiện có 9.075 nút và 17.151 cạnh có hướng, được tạo từ OSM Overpass.
Xem [docs/GRAPH_FORMAT.md](docs/GRAPH_FORMAT.md) và chạy lại builder bằng:

```bash
python3 tools/osm_graph_builder/build_hanoi_graph.py
```
