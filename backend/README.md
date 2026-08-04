# RouteLab Backend

Python FastAPI server cho graph OpenStreetMap đã build sẵn trong Flutter assets.

## Run

```bash
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

Override graph path nếu cần:

```bash
ROUTELAB_GRAPH_PATH=/path/to/roads.json uvicorn app.main:app --reload
```

## Endpoints

- `GET /health`: trạng thái server.
- `GET /graph`: thông tin graph.
- `POST /snap`: snap một tọa độ vào node gần nhất.
- `POST /route`: tìm đường bằng Dijkstra theo `distance`, `free_flow_time`, hoặc `cycling_time`.

`cycling_time` dùng vận tốc xe đạp mặc định 16 km/h vì graph hiện tại chưa lưu tag riêng cho hạ tầng xe đạp.
