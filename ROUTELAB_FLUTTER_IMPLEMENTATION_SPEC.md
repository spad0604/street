# ROUTELAB — ĐẶC TẢ TRIỂN KHAI ỨNG DỤNG SO SÁNH THUẬT TOÁN TÌM ĐƯỜNG TRÊN MOBILE

> **Loại tài liệu:** Software Requirements + Technical Design + UI/UX Design System + Implementation Guide  
> **Đối tượng đọc:** LLM coding agent, lập trình viên Flutter, người kiểm thử  
> **Nền tảng ưu tiên:** Android; kiến trúc phải sẵn sàng cho iOS  
> **Ngày chốt baseline:** 27/07/2026  
> **Tên làm việc:** RouteLab  
> **Ngôn ngữ giao diện mặc định:** Tiếng Việt  
> **Nguyên tắc quan trọng nhất:** Toàn bộ graph routing, thuật toán tìm đường, cập nhật trọng số và benchmark chạy trực tiếp trên thiết bị mobile. Không có routing backend.

---

## 0. CHỈ DẪN BẮT BUỘC DÀNH CHO LLM TRIỂN KHAI

LLM phải đọc toàn bộ tài liệu trước khi tạo code. Không tự ý thay đổi công nghệ hoặc kiến trúc nếu chưa cập nhật lại tài liệu.

### 0.1. Các ràng buộc không được vi phạm

1. Ứng dụng viết bằng Flutter.
2. State management, dependency injection và navigation sử dụng **GetX stable**.
3. UI tuân thủ **Material 3** hoàn toàn.
4. Không dùng gradient ở bất kỳ màn hình, nút, thẻ, biểu đồ hoặc lớp bản đồ nào.
5. Không dùng component Material 2 cũ khi đã có component Material 3 thay thế.
6. Không đặt business logic, thuật toán tìm đường hoặc truy cập dữ liệu trực tiếp trong Widget.
7. Không chạy Dijkstra, A* hoặc parse graph trên main isolate.
8. Không gọi backend để tìm đường. Backend định tuyến không tồn tại trong phạm vi dự án.
9. Tất cả thuật toán trong một lượt benchmark phải dùng cùng source node, target node, graph version và traffic snapshot.
10. Không benchmark các thuật toán song song vì sẽ gây tranh chấp CPU và làm sai kết quả.
11. Không parse toàn bộ file `.osm.pbf` trên điện thoại khi người dùng mở ứng dụng.
12. Dữ liệu OSM phải được preprocess thành graph nhị phân trước khi đưa vào app hoặc cho app tải về.
13. Không hardcode API key, style URL, endpoint hoặc khóa bí mật trong source được commit.
14. Không sử dụng trực tiếp tile server công cộng của OpenStreetMap như một CDN production không giới hạn.
15. Luôn hiển thị attribution của OpenStreetMap và nhà cung cấp traffic/map tile theo điều khoản tương ứng.
16. Domain layer không được import Flutter, GetX, Dio, SQLite, MapLibre hoặc package UI.
17. Mỗi class phải có một trách nhiệm rõ ràng; tránh class “Manager” hoặc “Utils” chứa nhiều hành vi không liên quan.
18. Code phải chạy được sau từng milestone; không tạo hàng loạt file rỗng hoặc TODO không thể build.
19. Khi API package thực tế khác tài liệu, phải kiểm tra package version đã cài và điều chỉnh adapter; không đưa API package vào domain.
20. Mọi lỗi I/O, network, graph, routing và permission phải được chuyển thành failure có kiểu rõ ràng, không nuốt exception.

### 0.2. Cách LLM phải triển khai

- Triển khai theo **vertical slice**, không sinh toàn bộ project một lần rồi mới sửa lỗi.
- Sau mỗi slice phải chạy:

```bash
flutter analyze
flutter test
```

- Với thay đổi native Android/iOS, chạy thêm bản build tối thiểu:

```bash
flutter build apk --debug
```

- Không dùng prerelease GetX 5 trong baseline này.
- Ưu tiên API public ổn định, constructor injection và immutable domain model.
- Chỉ sử dụng `Get.find()` tại presentation/binding hoặc composition root. Không dùng trong entity, use case, repository implementation hoặc routing algorithm.
- Khi thêm dependency mới phải ghi lý do vào `docs/DEPENDENCIES.md` hoặc phần dependency trong README.

---

## 1. TỔNG QUAN SẢN PHẨM

RouteLab là ứng dụng bản đồ trên mobile dùng dữ liệu đường OpenStreetMap và dữ liệu giao thông thời gian thực từ một provider có thể cấu hình. Người dùng chọn điểm bắt đầu, điểm kết thúc và các thuật toán muốn so sánh. Ứng dụng cập nhật trọng số cạnh theo điều kiện giao thông hiện tại, chạy từng thuật toán trực tiếp trên thiết bị, vẽ tuyến đường và hiển thị số liệu benchmark.

### 1.1. Mục tiêu chính

- Minh họa trực quan cách các thuật toán tìm đường hoạt động trên mạng lưới đường thực tế.
- So sánh tốc độ tính toán, số node duyệt, số cạnh relax, bộ nhớ ước lượng, chiều dài và ETA.
- Cho phép chuyển đổi giữa trọng số khoảng cách, thời gian free-flow và thời gian có traffic.
- Hoạt động được với graph offline sau khi region pack đã tải về.
- Có thể chạy routing khi không có mạng bằng free-flow speed hoặc traffic cache gần nhất.
- Cung cấp dữ liệu benchmark có thể lưu và xuất CSV/JSON.

### 1.2. Phạm vi phiên bản đầu

- Android là nền tảng kiểm thử chính.
- Khu vực đầu tiên: một quận hoặc nội thành Hà Nội, không bắt đầu bằng toàn Việt Nam.
- Loại phương tiện đầu tiên: ô tô.
- Cách chọn điểm MVP: vị trí hiện tại, chạm giữ trên bản đồ, kéo marker và chọn lại từ lịch sử.
- Thuật toán MVP:
  - Dijkstra.
  - A*.
  - Bidirectional Dijkstra.
  - Bidirectional A*.
- Thuật toán mở rộng:
  - ALT — A* với Landmarks và Triangle inequality.
- Traffic MVP có hai chế độ:
  - Mô phỏng traffic để kiểm thử thuật toán.
  - Traffic thật thông qua provider adapter.
- Không yêu cầu turn-by-turn voice navigation ở phiên bản đầu.

### 1.3. Ngoài phạm vi MVP

- Điều hướng giọng nói thời gian thực.
- Cập nhật tuyến liên tục từng giây khi người dùng đang lái xe.
- Routing xe máy, xe tải, đi bộ, xe đạp.
- Đồng bộ tài khoản cloud.
- Collaborative traffic từ người dùng.
- Tự tải và preprocess `.osm.pbf` trên điện thoại.
- Routing toàn Việt Nam ngay từ bản đầu.
- Machine learning dự báo traffic.

---

## 2. KIẾN TRÚC TỔNG THỂ

```text
Internet
├── Map style / vector-raster tiles
├── Traffic API
└── Region pack download (tùy chọn)
             │
             ▼
┌──────────────────────────────────────────────────────────────┐
│                         Flutter App                          │
│                                                              │
│  Presentation                                                │
│  ├── Material 3 UI                                           │
│  ├── GetX Controllers                                        │
│  ├── GetX Bindings / Routes                                  │
│  └── MapLibre view                                           │
│                                                              │
│  Domain                                                      │
│  ├── Entities / Value Objects                                │
│  ├── Repository contracts                                   │
│  ├── Use cases                                               │
│  └── Routing contracts                                       │
│                                                              │
│  Data                                                        │
│  ├── Graph binary datasource                                 │
│  ├── Traffic remote/cache datasource                         │
│  ├── Benchmark SQLite datasource                             │
│  ├── Repository implementations                              │
│  └── DTO / Mapper                                            │
│                                                              │
│  Routing Worker Isolate                                      │
│  ├── Graph loader                                            │
│  ├── Spatial index                                           │
│  ├── Dijkstra / A* / Bidirectional / ALT                     │
│  ├── Traffic weight overlay                                  │
│  └── Benchmark runner                                        │
└──────────────────────────────────────────────────────────────┘
```

### 2.1. Clean Architecture theo feature-first

Dự án sử dụng Clean Architecture nhưng tổ chức theo feature để tránh một thư mục `data/`, `domain/`, `presentation/` quá lớn.

```text
Feature
├── data
├── domain
└── presentation
```

### 2.2. Luật dependency

```text
Presentation ─────► Domain
Data ─────────────► Domain
Infrastructure ───► Domain contracts
Domain ───────────► Không phụ thuộc layer nào khác
```

Quy tắc cụ thể:

- Entity không biết JSON, SQLite hoặc GetX.
- Use case chỉ phụ thuộc repository interface.
- Repository implementation chịu trách nhiệm chuyển DTO thành entity.
- Controller chỉ điều phối use case và chuyển state thành UI state.
- Widget chỉ render state và phát user intent cho controller.
- Routing algorithm chỉ phụ thuộc graph interface và weight provider.
- MapLibre được bọc sau `MapFacade` ở presentation/infrastructure để có thể thay package.

---

## 3. TECH STACK VÀ DEPENDENCY BASELINE

### 3.1. Công nghệ bắt buộc

| Thành phần | Lựa chọn |
|---|---|
| UI framework | Flutter stable |
| Design system | Material 3 |
| State/DI/Navigation | GetX 4 stable |
| Map renderer | `maplibre_gl` |
| Network | Dio |
| GPS | Geolocator |
| Local database | SQLite qua `sqflite` |
| Settings nhỏ | SharedPreferences |
| File storage | `dart:io` + path_provider |
| Traffic vector tile | Adapter dùng `vector_tile` hoặc decoder tương thích MVT |
| CPU-heavy work | Dart isolate sống lâu dài |
| Test | flutter_test, integration_test |

### 3.2. Phiên bản đã xác minh tại thời điểm baseline

- `get: ^4.7.3` — stable; không dùng GetX 5 release candidate.
- `maplibre_gl: ^0.26.0`.
- `dio: ^5.11.0`.
- `geolocator: ^14.0.3`.
- `sqflite: ^2.4.3`.
- `vector_tile: ^4.0.0`.

Các package khác phải cài bản stable tương thích với Flutter đang dùng và commit `pubspec.lock` cho ứng dụng.

### 3.3. Lệnh thêm dependency tham khảo

```bash
flutter pub add get maplibre_gl dio geolocator path_provider sqflite path
flutter pub add shared_preferences connectivity_plus permission_handler
flutter pub add vector_tile crypto collection intl uuid share_plus
flutter pub add --dev flutter_lints mocktail
```

Không thêm package chỉ để thay thế một hàm nhỏ có thể viết rõ ràng bằng Dart SDK.

---

## 4. CẤU TRÚC THƯ MỤC CHUẨN

```text
routelab/
├── android/
├── ios/
├── assets/
│   ├── config/
│   │   └── app_config.example.json
│   ├── graph/
│   │   └── demo_hanoi.rtgraph
│   ├── map_styles/
│   │   └── fallback_style.json
│   └── icons/
├── docs/
│   ├── ARCHITECTURE.md
│   ├── GRAPH_FORMAT.md
│   ├── TRAFFIC_MATCHING.md
│   └── TEST_PLAN.md
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── app_binding.dart
│   │   ├── app_pages.dart
│   │   ├── app_routes.dart
│   │   └── bootstrap/
│   │       ├── app_bootstrapper.dart
│   │       ├── bootstrap_controller.dart
│   │       └── bootstrap_page.dart
│   ├── core/
│   │   ├── config/
│   │   │   ├── app_config.dart
│   │   │   ├── app_environment.dart
│   │   │   └── config_loader.dart
│   │   ├── design_system/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_color_scheme.dart
│   │   │   ├── app_spacing.dart
│   │   │   ├── app_radius.dart
│   │   │   ├── app_duration.dart
│   │   │   ├── app_text_theme.dart
│   │   │   ├── app_theme.dart
│   │   │   └── app_theme_extensions.dart
│   │   ├── error/
│   │   │   ├── app_exception.dart
│   │   │   ├── failure.dart
│   │   │   ├── result.dart
│   │   │   └── failure_message_mapper.dart
│   │   ├── network/
│   │   │   ├── dio_factory.dart
│   │   │   ├── network_info.dart
│   │   │   └── interceptors/
│   │   ├── storage/
│   │   │   ├── app_directories.dart
│   │   │   ├── file_store.dart
│   │   │   ├── database_service.dart
│   │   │   └── preferences_service.dart
│   │   ├── geo/
│   │   │   ├── geo_math.dart
│   │   │   ├── tile_math.dart
│   │   │   └── polyline_math.dart
│   │   ├── isolate/
│   │   │   ├── worker_message.dart
│   │   │   └── worker_response.dart
│   │   ├── logging/
│   │   │   ├── app_logger.dart
│   │   │   └── log_event.dart
│   │   └── widgets/
│   │       ├── app_error_view.dart
│   │       ├── app_loading_indicator.dart
│   │       ├── app_empty_state.dart
│   │       └── responsive_scaffold.dart
│   ├── features/
│   │   ├── shell/
│   │   │   └── presentation/
│   │   │       ├── bindings/shell_binding.dart
│   │   │       ├── controllers/shell_controller.dart
│   │   │       └── pages/shell_page.dart
│   │   ├── map/
│   │   │   ├── domain/
│   │   │   │   ├── entities/map_point.dart
│   │   │   │   └── value_objects/map_viewport.dart
│   │   │   └── presentation/
│   │   │       ├── bindings/map_binding.dart
│   │   │       ├── controllers/map_controller.dart
│   │   │       ├── models/map_view_state.dart
│   │   │       ├── pages/map_page.dart
│   │   │       └── widgets/
│   │   ├── location/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   ├── regions/
│   │   │   ├── data/
│   │   │   │   ├── datasources/region_local_data_source.dart
│   │   │   │   ├── datasources/region_remote_data_source.dart
│   │   │   │   ├── models/region_manifest_dto.dart
│   │   │   │   └── repositories/region_repository_impl.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/region_pack.dart
│   │   │   │   ├── repositories/region_repository.dart
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   ├── routing/
│   │   │   ├── data/
│   │   │   │   ├── datasources/graph_binary_data_source.dart
│   │   │   │   ├── models/graph_manifest_dto.dart
│   │   │   │   └── repositories/routing_repository_impl.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   │   ├── route_request.dart
│   │   │   │   │   ├── route_path.dart
│   │   │   │   │   ├── route_metrics.dart
│   │   │   │   │   ├── routing_algorithm_type.dart
│   │   │   │   │   └── routing_cost_mode.dart
│   │   │   │   ├── repositories/routing_repository.dart
│   │   │   │   └── usecases/
│   │   │   ├── engine/
│   │   │   │   ├── graph/
│   │   │   │   │   ├── routing_graph.dart
│   │   │   │   │   ├── csr_routing_graph.dart
│   │   │   │   │   ├── graph_binary_reader.dart
│   │   │   │   │   └── spatial_grid_index.dart
│   │   │   │   ├── algorithms/
│   │   │   │   │   ├── routing_algorithm.dart
│   │   │   │   │   ├── dijkstra_algorithm.dart
│   │   │   │   │   ├── a_star_algorithm.dart
│   │   │   │   │   ├── bidirectional_dijkstra_algorithm.dart
│   │   │   │   │   ├── bidirectional_a_star_algorithm.dart
│   │   │   │   │   └── alt_algorithm.dart
│   │   │   │   ├── heap/
│   │   │   │   │   ├── min_heap.dart
│   │   │   │   │   └── heap_entry.dart
│   │   │   │   ├── weight/
│   │   │   │   │   ├── edge_weight_provider.dart
│   │   │   │   │   └── traffic_edge_weight_provider.dart
│   │   │   │   ├── worker/
│   │   │   │   │   ├── routing_worker.dart
│   │   │   │   │   ├── routing_worker_client.dart
│   │   │   │   │   └── routing_worker_protocol.dart
│   │   │   │   └── benchmark/
│   │   │   │       ├── benchmark_runner.dart
│   │   │   │       └── benchmark_statistics.dart
│   │   │   └── presentation/
│   │   │       ├── bindings/routing_binding.dart
│   │   │       ├── controllers/routing_controller.dart
│   │   │       ├── models/routing_view_state.dart
│   │   │       └── widgets/
│   │   ├── traffic/
│   │   │   ├── data/
│   │   │   │   ├── datasources/traffic_remote_data_source.dart
│   │   │   │   ├── datasources/traffic_cache_data_source.dart
│   │   │   │   ├── models/
│   │   │   │   ├── repositories/traffic_repository_impl.dart
│   │   │   │   └── providers/
│   │   │   │       ├── traffic_provider.dart
│   │   │   │       ├── tomtom_traffic_provider.dart
│   │   │   │       └── simulated_traffic_provider.dart
│   │   │   ├── domain/
│   │   │   │   ├── entities/traffic_segment.dart
│   │   │   │   ├── entities/traffic_snapshot.dart
│   │   │   │   ├── repositories/traffic_repository.dart
│   │   │   │   └── usecases/
│   │   │   ├── matching/
│   │   │   │   ├── traffic_map_matcher.dart
│   │   │   │   ├── match_candidate.dart
│   │   │   │   └── match_score.dart
│   │   │   └── presentation/
│   │   ├── benchmark/
│   │   │   ├── data/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   └── settings/
│   │       ├── data/
│   │       ├── domain/
│   │       └── presentation/
│   └── l10n/
│       ├── app_vi.arb
│       └── app_en.arb
├── test/
│   ├── unit/
│   ├── widget/
│   └── fixtures/
├── integration_test/
└── tools/
    └── osm_graph_builder/
        ├── README.md
        ├── config/
        ├── src/
        └── test/
```

### 4.1. Quy tắc đặt tên

- File: `snake_case.dart`.
- Class, enum: `PascalCase`.
- Biến, method: `camelCase`.
- Boolean bắt đầu bằng `is`, `has`, `can`, `should`.
- DTO kết thúc bằng `Dto`.
- Repository interface không thêm `I` ở đầu.
- Repository implementation kết thúc bằng `Impl`.
- Data source kết thúc bằng `DataSource`.
- Use case dùng động từ: `CalculateRoutes`, `LoadRegionGraph`, `RefreshTrafficSnapshot`.
- Widget chỉ dùng hậu tố `View`, `Card`, `Sheet`, `Tile`, `Chip`, `Button` khi đúng vai trò.

---

## 5. APP BOOTSTRAP, GETX VÀ NAVIGATION

### 5.1. `main.dart`

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final bootstrapper = AppBootstrapper();
  final bootstrapResult = await bootstrapper.prepare();

  runApp(
    RouteLabApp(
      bootstrapResult: bootstrapResult,
    ),
  );
}
```

Không thực hiện parse graph lớn trong `main()`. `prepare()` chỉ:

- Tải config.
- Khởi tạo thư mục.
- Khởi tạo logging.
- Mở preferences/database nhẹ.
- Xác định region đang active.
- Trả trạng thái để Bootstrap page tiếp tục load graph bằng worker isolate.

### 5.2. `GetMaterialApp`

```dart
class RouteLabApp extends StatelessWidget {
  const RouteLabApp({
    required this.bootstrapResult,
    super.key,
  });

  final BootstrapResult bootstrapResult;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'RouteLab',
      debugShowCheckedModeBanner: false,
      initialBinding: AppBinding(bootstrapResult),
      initialRoute: AppRoutes.bootstrap,
      getPages: AppPages.pages,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: const Locale('vi'),
      fallbackLocale: const Locale('en'),
    );
  }
}
```

### 5.3. AppBinding

Chỉ service thực sự dùng toàn app mới được `permanent: true`.

```dart
class AppBinding extends Bindings {
  AppBinding(this.bootstrapResult);

  final BootstrapResult bootstrapResult;

  @override
  void dependencies() {
    Get.put<AppConfig>(bootstrapResult.config, permanent: true);
    Get.put<AppLogger>(AppLoggerImpl(), permanent: true);
    Get.put<PreferencesService>(
      PreferencesServiceImpl(bootstrapResult.preferences),
      permanent: true,
    );
    Get.put<DatabaseService>(
      bootstrapResult.databaseService,
      permanent: true,
    );
    Get.lazyPut<Dio>(() => DioFactory.create(Get.find<AppConfig>()), fenix: true);
    Get.put<RoutingWorkerClient>(RoutingWorkerClient(), permanent: true);
  }
}
```

Không đăng ký mọi controller ở AppBinding.

### 5.4. Routes

```dart
abstract final class AppRoutes {
  static const bootstrap = '/bootstrap';
  static const shell = '/';
  static const map = '/map';
  static const benchmarkHistory = '/benchmarks';
  static const benchmarkDetail = '/benchmarks/:id';
  static const regions = '/regions';
  static const settings = '/settings';
  static const licenses = '/licenses';
}
```

### 5.5. Navigation shell

Destinations chính:

1. Bản đồ.
2. Kết quả đã lưu.
3. Dữ liệu khu vực.
4. Cài đặt.

- Compact width: `NavigationBar`.
- Medium/expanded width: `NavigationRail`.
- Không dùng drawer làm navigation chính.

---

## 6. DESIGN SYSTEM — MATERIAL 3

### 6.1. Định hướng hình ảnh

Ứng dụng có phong cách:

- Tươi tắn, sáng, sạch và thân thiện.
- Ưu tiên xanh ngọc làm màu thương hiệu, xanh lam nhạt làm tertiary.
- Dùng khoảng trắng rõ ràng, bề mặt phân lớp nhẹ và shape bo tròn Material 3.
- Không gradient.
- Không glassmorphism.
- Không neon.
- Không shadow nặng.
- Không lạm dụng màu thương hiệu ở mọi thành phần.
- Bản đồ là nội dung chính; UI overlay phải gọn và không che quá nhiều diện tích.

### 6.2. Quy tắc Material 3 bắt buộc

- `ThemeData(useMaterial3: true)` dù Flutter hiện bật mặc định.
- Mọi component lấy màu từ `ColorScheme` hoặc `ThemeExtension`.
- Không gọi trực tiếp `Colors.blue`, `Colors.grey` trong feature UI.
- Dùng `FilledButton`, `FilledButton.tonal`, `OutlinedButton`, `TextButton`.
- Dùng `NavigationBar` thay cho `BottomNavigationBar` trong app shell.
- Dùng `Card`, `ListTile`, `FilterChip`, `ChoiceChip`, `SegmentedButton`, `Badge`, `SearchBar`, `ModalBottomSheet` theo ngữ cảnh.
- Dùng `IconButton.filled` hoặc `IconButton.filledTonal` cho nút nổi trên bản đồ.
- Không dùng `RaisedButton`, `FlatButton`, `OutlineButton`.
- Không tự vẽ component thay cho Material component nếu không có lý do kỹ thuật.
- Elevation thấp; phân cấp chính bằng surface container và spacing.

### 6.3. Brand palette

```dart
abstract final class AppColors {
  // Brand seed.
  static const brandSeed = Color(0xFF00A66D);

  // Light key colors.
  static const lightPrimary = Color(0xFF006C4C);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFF8AF8C5);
  static const lightOnPrimaryContainer = Color(0xFF002116);

  static const lightSecondary = Color(0xFF4D6357);
  static const lightOnSecondary = Color(0xFFFFFFFF);
  static const lightSecondaryContainer = Color(0xFFCFE9D8);
  static const lightOnSecondaryContainer = Color(0xFF0A1F16);

  static const lightTertiary = Color(0xFF3D6474);
  static const lightOnTertiary = Color(0xFFFFFFFF);
  static const lightTertiaryContainer = Color(0xFFC1E9FA);
  static const lightOnTertiaryContainer = Color(0xFF001F29);

  static const lightError = Color(0xFFBA1A1A);
  static const lightOnError = Color(0xFFFFFFFF);
  static const lightErrorContainer = Color(0xFFFFDAD6);
  static const lightOnErrorContainer = Color(0xFF410002);

  static const lightSurface = Color(0xFFF7FBF7);
  static const lightOnSurface = Color(0xFF181D1A);
  static const lightOutline = Color(0xFF717973);
  static const lightOutlineVariant = Color(0xFFC0C9C2);

  // Dark key colors.
  static const darkPrimary = Color(0xFF6FDBAA);
  static const darkOnPrimary = Color(0xFF003826);
  static const darkPrimaryContainer = Color(0xFF005138);
  static const darkOnPrimaryContainer = Color(0xFF8AF8C5);

  static const darkSecondary = Color(0xFFB3CCBC);
  static const darkOnSecondary = Color(0xFF1F3529);
  static const darkSecondaryContainer = Color(0xFF354B3F);
  static const darkOnSecondaryContainer = Color(0xFFCFE9D8);

  static const darkTertiary = Color(0xFFA5CDDD);
  static const darkOnTertiary = Color(0xFF073543);
  static const darkTertiaryContainer = Color(0xFF244C5B);
  static const darkOnTertiaryContainer = Color(0xFFC1E9FA);

  static const darkSurface = Color(0xFF101512);
  static const darkOnSurface = Color(0xFFDFE4DF);
  static const darkOutline = Color(0xFF8A938C);
  static const darkOutlineVariant = Color(0xFF404942);
}
```

Các surface role còn lại phải sinh từ `ColorScheme.fromSeed` rồi override các key color trên. Không tạo một bộ màu surface tùy ý không liên quan seed.

### 6.4. Semantic colors ngoài ColorScheme

Semantic color phải được đặt trong `ThemeExtension`, không dùng static trực tiếp trong Widget.

```dart
@immutable
class RouteLabSemanticColors extends ThemeExtension<RouteLabSemanticColors> {
  const RouteLabSemanticColors({
    required this.trafficFree,
    required this.trafficLight,
    required this.trafficModerate,
    required this.trafficHeavy,
    required this.trafficSevere,
    required this.roadClosed,
    required this.dijkstra,
    required this.aStar,
    required this.bidirectionalDijkstra,
    required this.bidirectionalAStar,
    required this.alt,
    required this.pointStart,
    required this.pointDestination,
  });

  final Color trafficFree;
  final Color trafficLight;
  final Color trafficModerate;
  final Color trafficHeavy;
  final Color trafficSevere;
  final Color roadClosed;

  final Color dijkstra;
  final Color aStar;
  final Color bidirectionalDijkstra;
  final Color bidirectionalAStar;
  final Color alt;

  final Color pointStart;
  final Color pointDestination;

  @override
  RouteLabSemanticColors copyWith({/* đầy đủ các field */}) => throw UnimplementedError();

  @override
  RouteLabSemanticColors lerp(
    covariant RouteLabSemanticColors? other,
    double t,
  ) => throw UnimplementedError();
}
```

Giá trị light baseline:

| Vai trò | Màu |
|---|---|
| Traffic thông thoáng | `#2E7D32` |
| Traffic đông nhẹ | `#7CB342` |
| Traffic trung bình | `#F9A825` |
| Traffic đông | `#EF6C00` |
| Traffic nghiêm trọng | `#C62828` |
| Đường đóng | `#7F1D1D` |
| Dijkstra | `#1565C0` |
| A* | `#7B1FA2` |
| Bidirectional Dijkstra | `#00838F` |
| Bidirectional A* | `#EF6C00` |
| ALT | `#AD1457` |
| Điểm bắt đầu | `#006C4C` |
| Điểm đích | `#C62828` |

Không chỉ phân biệt bằng màu. Mỗi thuật toán và mức traffic phải có label, icon hoặc pattern phù hợp.

### 6.5. Traffic legend

| Tỷ lệ `currentSpeed / freeFlowSpeed` | Trạng thái |
|---:|---|
| `>= 0.85` | Thông thoáng |
| `0.65 .. < 0.85` | Đông nhẹ |
| `0.45 .. < 0.65` | Trung bình |
| `0.25 .. < 0.45` | Đông |
| `< 0.25` | Nghiêm trọng |
| `roadClosure == true` | Đóng đường |

Đây là rule nội bộ có thể cấu hình, không được mô tả là phân loại chính thức của traffic provider.

### 6.6. Typography Material 3

Không bắt buộc bundle font riêng. Dùng system font để giữ hiệu năng và khả năng hiển thị tiếng Việt. Nếu sau này dùng custom font, phải bảo đảm đầy đủ glyph tiếng Việt và license.

```dart
abstract final class AppTextTheme {
  static TextTheme build(ColorScheme scheme) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 57,
        height: 64 / 57,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.25,
        color: scheme.onSurface,
      ),
      displayMedium: TextStyle(
        fontSize: 45,
        height: 52 / 45,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      displaySmall: TextStyle(
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        color: scheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: scheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: scheme.onSurface,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        height: 16 / 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}
```

Mapping usage:

| Thành phần | Text style |
|---|---|
| Tiêu đề màn hình | `headlineSmall` hoặc `titleLarge` |
| Tiêu đề bottom sheet | `titleLarge` |
| Tiêu đề card | `titleMedium` |
| Số benchmark nổi bật | `headlineMedium` |
| Nội dung thông thường | `bodyMedium` |
| Mô tả phụ | `bodySmall` |
| Nút/chip | `labelLarge` |
| Nhãn biểu đồ | `labelSmall` |

Không tự đặt `fontSize` trong feature Widget trừ component đồ thị hoặc bản đồ đặc thù.

### 6.7. Spacing

```dart
abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 40.0;
  static const huge = 48.0;
}
```

Quy tắc:

- Screen horizontal padding compact: 16.
- Card internal padding: 16.
- Khoảng giữa các section: 24.
- Khoảng icon và text: 8 hoặc 12.
- Không dùng số spacing ngẫu nhiên như 13, 17, 19.

### 6.8. Shape

```dart
abstract final class AppRadius {
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const extraLarge = 24.0;
  static const full = 999.0;
}
```

- Search/selection card: 24.
- Card thông thường: 16.
- Bottom sheet top: 28 hoặc theme mặc định M3.
- Chip/button: theo Material 3 theme; không ép mọi component thành pill.
- Marker bubble: 12.

### 6.9. Elevation và surface

- Map floating controls: elevation 3.
- Bottom sheet: elevation 1–3.
- Card danh sách: elevation 0 hoặc 1.
- Dialog: elevation theme mặc định M3.
- Không dùng `BoxShadow` thủ công nếu `Material`/`Card` đáp ứng được.
- Dùng `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh` để tạo phân cấp.

### 6.10. Motion

```dart
abstract final class AppDuration {
  static const fast = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 200);
  static const emphasized = Duration(milliseconds: 300);
  static const mapCamera = Duration(milliseconds: 500);
}
```

- Không dùng animation vô hạn để trang trí.
- Loading graph có progress cụ thể nếu biết dung lượng.
- Tôn trọng reduce motion nếu platform cung cấp.

### 6.11. Theme skeleton

```dart
abstract final class AppTheme {
  static ThemeData light() {
    final generated = ColorScheme.fromSeed(
      seedColor: AppColors.brandSeed,
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );

    final scheme = generated.copyWith(
      primary: AppColors.lightPrimary,
      onPrimary: AppColors.lightOnPrimary,
      primaryContainer: AppColors.lightPrimaryContainer,
      onPrimaryContainer: AppColors.lightOnPrimaryContainer,
      secondary: AppColors.lightSecondary,
      onSecondary: AppColors.lightOnSecondary,
      secondaryContainer: AppColors.lightSecondaryContainer,
      onSecondaryContainer: AppColors.lightOnSecondaryContainer,
      tertiary: AppColors.lightTertiary,
      onTertiary: AppColors.lightOnTertiary,
      tertiaryContainer: AppColors.lightTertiaryContainer,
      onTertiaryContainer: AppColors.lightOnTertiaryContainer,
      error: AppColors.lightError,
      onError: AppColors.lightOnError,
      errorContainer: AppColors.lightErrorContainer,
      onErrorContainer: AppColors.lightOnErrorContainer,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightOnSurface,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightOutlineVariant,
    );

    return _build(scheme);
  }

  static ThemeData dark() {
    final generated = ColorScheme.fromSeed(
      seedColor: AppColors.brandSeed,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );

    final scheme = generated.copyWith(
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkOnPrimary,
      primaryContainer: AppColors.darkPrimaryContainer,
      onPrimaryContainer: AppColors.darkOnPrimaryContainer,
      secondary: AppColors.darkSecondary,
      onSecondary: AppColors.darkOnSecondary,
      secondaryContainer: AppColors.darkSecondaryContainer,
      onSecondaryContainer: AppColors.darkOnSecondaryContainer,
      tertiary: AppColors.darkTertiary,
      onTertiary: AppColors.darkOnTertiary,
      tertiaryContainer: AppColors.darkTertiaryContainer,
      onTertiaryContainer: AppColors.darkOnTertiaryContainer,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkOnSurface,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkOutlineVariant,
    );

    return _build(scheme);
  }

  static ThemeData _build(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: AppTextTheme.build(scheme),
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[
        RouteLabSemanticColors.lightOrDark(scheme.brightness),
      ],
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
    );
  }
}
```

LLM phải điều chỉnh type của theme data theo Flutter SDK thực tế nếu API đổi, nhưng giữ nguyên token và ý nghĩa.

### 6.12. Accessibility

- Touch target tối thiểu 48 × 48 dp.
- Không chỉ dùng màu để truyền trạng thái.
- Mọi icon-only button có tooltip và semantic label.
- Hỗ trợ text scale tối thiểu 200% mà không vỡ layout nghiêm trọng.
- Khi marker A/B được chọn phải có label “Điểm bắt đầu” và “Điểm đến”.
- Route polyline có casing tương phản với nền bản đồ.
- Bottom sheet phải hỗ trợ screen reader theo thứ tự hợp lý.
- Trạng thái loading và lỗi phải được announce qua semantics khi phù hợp.

### 6.13. Responsive layout

| Window width | Loại |
|---:|---|
| `< 600` | Compact |
| `600–839` | Medium |
| `>= 840` | Expanded |

Compact:

- `NavigationBar` ở dưới.
- Result là draggable bottom sheet.
- Map toàn màn hình.

Medium/expanded:

- `NavigationRail` bên trái.
- Panel chọn điểm và kết quả nằm bên phải, rộng 360–440 dp.
- Map chiếm phần còn lại.

---

## 7. ĐẶC TẢ MÀN HÌNH VÀ LUỒNG UI

## 7.1. Bootstrap / Splash

### Mục đích

- Đọc config.
- Kiểm tra database.
- Xác định region pack active.
- Khởi tạo routing worker isolate.
- Load graph vào worker.
- Kiểm tra graph checksum và version.

### Giao diện

- Nền `colorScheme.surface`.
- Logo đơn sắc dùng `primary` và `primaryContainer`, không gradient.
- Tên RouteLab dùng `headlineMedium`.
- Progress indicator Material 3.
- Dòng trạng thái ngắn: “Đang tải dữ liệu đường Hà Nội…”.
- Nếu load lâu và có phần trăm, dùng `LinearProgressIndicator(value: progress)`.

### State

```dart
sealed class BootstrapViewState {
  const BootstrapViewState();
}

final class BootstrapLoading extends BootstrapViewState {
  const BootstrapLoading({required this.message, this.progress});
  final String message;
  final double? progress;
}

final class BootstrapNeedsRegion extends BootstrapViewState {
  const BootstrapNeedsRegion();
}

final class BootstrapReady extends BootstrapViewState {
  const BootstrapReady();
}

final class BootstrapFailed extends BootstrapViewState {
  const BootstrapFailed(this.failure);
  final Failure failure;
}
```

### Điều hướng

- Ready → shell/map.
- NeedsRegion → region page.
- Failed → error view có retry, chọn region khác và xem chi tiết kỹ thuật.

---

## 7.2. App Shell

### Destinations

```dart
const destinations = <NavigationDestination>[
  NavigationDestination(
    icon: Icon(Icons.map_outlined),
    selectedIcon: Icon(Icons.map),
    label: 'Bản đồ',
  ),
  NavigationDestination(
    icon: Icon(Icons.analytics_outlined),
    selectedIcon: Icon(Icons.analytics),
    label: 'Kết quả',
  ),
  NavigationDestination(
    icon: Icon(Icons.download_outlined),
    selectedIcon: Icon(Icons.download),
    label: 'Dữ liệu',
  ),
  NavigationDestination(
    icon: Icon(Icons.settings_outlined),
    selectedIcon: Icon(Icons.settings),
    label: 'Cài đặt',
  ),
];
```

Map state không được bị reset mỗi lần đổi tab. Dùng `IndexedStack` hoặc navigation nested phù hợp; map controller và map widget phải có lifecycle rõ ràng.

---

## 7.3. Màn hình Bản đồ

### Thành phần compact

```text
┌─────────────────────────────────────┐
│ Safe area                           │
│ ┌─────────────────────────────────┐ │
│ │ A  Chọn điểm bắt đầu            │ │
│ │ B  Chọn điểm đến                │ │
│ └─────────────────────────────────┘ │
│                                     │
│              MAP                    │
│                                     │
│                          [Layers]   │
│                          [Traffic]  │
│                          [Locate]   │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ Bottom sheet                   ─│ │
│ │ Chọn hai điểm / Kết quả route   │ │
│ └─────────────────────────────────┘ │
│ NavigationBar                       │
└─────────────────────────────────────┘
```

### Top point selector card

- `Material`/`Card` elevation 3.
- Radius 24.
- Margin 12 hoặc 16.
- Hai row A và B.
- Drag handle bên trái để đổi thứ tự là optional.
- Nút swap điểm dùng `IconButton`.
- Nút clear chỉ xuất hiện khi có dữ liệu.
- Row được tap để chuyển sang point selection mode.
- A dùng icon tròn có chữ A; B dùng pin có chữ B.

### Chọn điểm

- Tap row A/B → controller set `selectionMode`.
- Chạm giữ bản đồ → snap tọa độ vào road graph gần nhất.
- Marker có thể kéo.
- Khi kéo marker, chỉ snap sau khi kết thúc drag; không route lại mỗi pixel.
- Current location → kiểm tra permission trước.
- Nếu ngoài bounds region, hiển thị message và CTA tải region phù hợp.

### Floating map controls

- `IconButton.filledTonal`.
- Kích thước touch 48.
- Controls:
  - Layers/style.
  - Traffic overlay.
  - Current location.
  - Fit selected route khi đã có route.
- Tách controls thành nhóm có `Material` surface, không vẽ shadow tùy ý.

### Attribution

Attribution luôn nhìn thấy, không bị bottom sheet che hoàn toàn:

```text
© OpenStreetMap contributors • Traffic © Provider
```

Cho phép tap để mở màn hình license/copyright.

### Map interactions

- Tap map khi không selection: deselect route/feature.
- Long press: chọn điểm theo selection mode.
- Tap route polyline: chọn thuật toán tương ứng.
- Double tap/pinch: map default.
- Khi UI bottom sheet mở rộng, map padding phải cập nhật để route vẫn nhìn thấy.

---

## 7.4. Bottom sheet trạng thái chưa đủ điểm

Nội dung:

- Tiêu đề: “Chọn hành trình”.
- Hướng dẫn: “Chạm giữ trên bản đồ để đặt điểm bắt đầu và điểm đến.”
- `FilledButton.tonalIcon`: “Dùng vị trí hiện tại”.
- `OutlinedButton`: “Chọn khu vực dữ liệu”.

Không hiển thị skeleton không cần thiết.

---

## 7.5. Bottom sheet cấu hình thuật toán

Hiển thị khi đã có A/B nhưng chưa chạy.

### Input

- Cost mode bằng `SegmentedButton`:
  - Khoảng cách.
  - Free-flow ETA.
  - Traffic ETA.
- Chọn thuật toán bằng `FilterChip` multi-select.
- Tùy chọn benchmark:
  - Số lần đo: 3, 5, 7, 10.
  - Warm-up: mặc định 1, không cho 0 ở release research mode.
  - Lưu kết quả sau khi chạy: switch.
- Traffic snapshot info:
  - Thời điểm cập nhật.
  - Nguồn.
  - Số edge có traffic.
  - Confidence trung bình.

### CTA

- `FilledButton.icon`: “So sánh thuật toán”.
- Disable khi:
  - Chưa chọn thuật toán.
  - Graph chưa ready.
  - Source/target invalid.
- Khi traffic ETA được chọn nhưng không có traffic:
  - Cho phép fallback nếu setting bật.
  - Hiển thị `AssistChip`: “Đang dùng tốc độ mặc định”.

---

## 7.6. Trạng thái đang tính toán

- Không khóa toàn bộ map.
- Bottom sheet hiển thị thuật toán đang chạy và tiến độ theo số thuật toán.
- Có nút “Hủy”.
- Hủy gửi message tới worker; worker kiểm tra cancellation flag theo chu kỳ, ví dụ sau mỗi 2.048 node pop.
- Không hiển thị timer cập nhật mỗi millisecond gây rebuild liên tục.

```text
Đang chạy A* (2/4)
Đã hoàn thành: Dijkstra
[Linear progress]
[Hủy]
```

---

## 7.7. Kết quả so sánh

### Summary

- Thuật toán nhanh nhất theo computation median.
- Route có ETA thấp nhất.
- Route có quãng đường ngắn nhất.
- Traffic snapshot timestamp.

### Algorithm result card

Mỗi card:

- Màu chỉ báo thuật toán.
- Tên thuật toán.
- Badge “Nhanh nhất”, “ETA tốt nhất” khi phù hợp.
- Median computation time.
- P95.
- Visited nodes.
- Relaxed edges.
- Distance.
- ETA.
- Path cost.
- Route found/not found.
- Nút “Hiển thị tuyến”.
- Nút “Chi tiết”.

### Sorting

Dùng `SegmentedButton` hoặc menu:

- Thời gian tính.
- ETA.
- Khoảng cách.
- Số node duyệt.

### Visualization

Biểu đồ thanh phẳng, không gradient:

- Mỗi thanh dùng algorithm semantic color.
- Có giá trị text cạnh thanh.
- Không bắt buộc package chart; có thể viết `CustomPainter` đơn giản.
- Không so sánh hai đại lượng khác đơn vị trong cùng trục.

### Route drawing

- Route active: line width 7, opacity 1.0, casing tương phản width 11.
- Route inactive: line width 4, opacity 0.45.
- Nếu bật traffic overlay, route phải nổi hơn traffic lines.
- Không vẽ tất cả route cùng opacity 1 nếu geometry gần trùng nhau.

---

## 7.8. Chi tiết thuật toán

Nội dung:

- Tên và mô tả ngắn.
- Công thức heuristic nếu có.
- Điều kiện tối ưu.
- Metrics lần chạy hiện tại.
- Danh sách benchmark samples.
- Graph/traffic metadata.
- Có thể hiển thị “nodes expanded heatmap” ở phase sau.

Không tuyên bố một thuật toán “luôn nhanh nhất”. Kết luận phải dựa vào kết quả hiện tại.

---

## 7.9. Lịch sử benchmark

### List

- Ngày giờ.
- Region.
- Source/destination rút gọn.
- Số thuật toán.
- Traffic/free-flow.
- Fastest algorithm.

### Filters

- Region.
- Algorithm.
- Cost mode.
- Khoảng ngày.

### Actions

- Mở chi tiết.
- Chạy lại với graph hiện tại.
- Xuất CSV.
- Xuất JSON.
- Xóa một kết quả hoặc xóa tất cả có confirmation dialog.

---

## 7.10. Region data

Mỗi region card:

- Tên khu vực.
- Version graph.
- OSM source timestamp.
- Dung lượng download.
- Dung lượng sau cài.
- Bounds.
- Trạng thái: not installed/downloading/installed/update available/corrupted.
- CTA tương ứng.

Download:

- Hỗ trợ pause/cancel nếu data source hỗ trợ.
- Tải file tạm `.part`.
- Xác minh SHA-256 trước rename atomically.
- Không active graph mới nếu checksum sai.
- Không xóa graph active trước khi graph mới được verify.

---

## 7.11. Settings

Nhóm cài đặt:

### Giao diện

- Theme: system/light/dark.
- Map style: danh sách style cấu hình sẵn.
- Hiển thị traffic mặc định.

### Routing

- Cost mode mặc định.
- Algorithms mặc định.
- Số benchmark runs.
- Traffic fallback.
- Search corridor padding.

### Traffic

- Provider.
- Refresh interval, không thấp hơn policy/quota cho phép.
- Cho phép dùng traffic cache.
- Hiển thị quota/session estimate.

### Dữ liệu

- Active region.
- Cache size.
- Clear traffic cache.
- Clear map cache.
- Benchmark database size.

### About

- App version.
- Graph format version.
- OSM attribution.
- Traffic attribution.
- Open-source licenses.

---

## 8. DOMAIN MODEL

Các entity phải immutable. Có thể dùng class thủ công; không bắt buộc code generation.

### 8.1. GeoPoint

```dart
final class GeoPoint {
  const GeoPoint({
    required this.latitude,
    required this.longitude,
  })  : assert(latitude >= -90 && latitude <= 90),
        assert(longitude >= -180 && longitude <= 180);

  final double latitude;
  final double longitude;
}
```

### 8.2. GeoBounds

```dart
final class GeoBounds {
  const GeoBounds({
    required this.southWest,
    required this.northEast,
  });

  final GeoPoint southWest;
  final GeoPoint northEast;

  bool contains(GeoPoint point) => throw UnimplementedError();
}
```

### 8.3. RouteEndpoint

```dart
final class RouteEndpoint {
  const RouteEndpoint({
    required this.coordinate,
    required this.snappedCoordinate,
    required this.nodeId,
    this.label,
    required this.snapDistanceMeters,
  });

  final GeoPoint coordinate;
  final GeoPoint snappedCoordinate;
  final int nodeId;
  final String? label;
  final double snapDistanceMeters;
}
```

### 8.4. RoutingAlgorithmType

```dart
enum RoutingAlgorithmType {
  dijkstra,
  aStar,
  bidirectionalDijkstra,
  bidirectionalAStar,
  alt,
}
```

### 8.5. RoutingCostMode

```dart
enum RoutingCostMode {
  distance,
  freeFlowTravelTime,
  trafficTravelTime,
}
```

### 8.6. RouteRequest

```dart
final class RouteRequest {
  const RouteRequest({
    required this.requestId,
    required this.sourceNodeId,
    required this.targetNodeId,
    required this.algorithm,
    required this.costMode,
    required this.graphVersion,
    required this.trafficSnapshotId,
  });

  final String requestId;
  final int sourceNodeId;
  final int targetNodeId;
  final RoutingAlgorithmType algorithm;
  final RoutingCostMode costMode;
  final String graphVersion;
  final String? trafficSnapshotId;
}
```

### 8.7. RouteMetrics

```dart
final class RouteMetrics {
  const RouteMetrics({
    required this.durationMicroseconds,
    required this.visitedNodeCount,
    required this.relaxedEdgeCount,
    required this.queuePushCount,
    required this.queuePopCount,
    required this.pathNodeCount,
    required this.distanceMeters,
    required this.estimatedTravelTimeSeconds,
    required this.totalCost,
    required this.wasFound,
  });

  final int durationMicroseconds;
  final int visitedNodeCount;
  final int relaxedEdgeCount;
  final int queuePushCount;
  final int queuePopCount;
  final int pathNodeCount;
  final double distanceMeters;
  final double estimatedTravelTimeSeconds;
  final double totalCost;
  final bool wasFound;
}
```

### 8.8. RoutePath

```dart
final class RoutePath {
  const RoutePath({
    required this.algorithm,
    required this.nodeIds,
    required this.coordinates,
    required this.metrics,
  });

  final RoutingAlgorithmType algorithm;
  final List<int> nodeIds;
  final List<GeoPoint> coordinates;
  final RouteMetrics metrics;
}
```

Ở boundary isolate, không gửi `List<GeoPoint>` object lớn. Gửi typed data rồi chuyển thành entity ở repository/client layer.

### 8.9. TrafficSegment

```dart
final class TrafficSegment {
  const TrafficSegment({
    required this.providerSegmentId,
    required this.geometry,
    required this.currentSpeedKph,
    required this.freeFlowSpeedKph,
    required this.confidence,
    required this.isClosed,
    required this.observedAt,
    this.roadCategory,
    this.directionDegrees,
  });

  final String providerSegmentId;
  final List<GeoPoint> geometry;
  final double currentSpeedKph;
  final double freeFlowSpeedKph;
  final double confidence;
  final bool isClosed;
  final DateTime observedAt;
  final String? roadCategory;
  final double? directionDegrees;
}
```

### 8.10. TrafficSnapshot

```dart
final class TrafficSnapshot {
  const TrafficSnapshot({
    required this.id,
    required this.provider,
    required this.createdAt,
    required this.validUntil,
    required this.graphVersion,
    required this.edgeCountWithTraffic,
    required this.averageConfidence,
    required this.isFallback,
  });

  final String id;
  final String provider;
  final DateTime createdAt;
  final DateTime validUntil;
  final String graphVersion;
  final int edgeCountWithTraffic;
  final double averageConfidence;
  final bool isFallback;
}
```

### 8.11. Benchmark entities

```dart
final class BenchmarkConfiguration {
  const BenchmarkConfiguration({
    required this.algorithms,
    required this.costMode,
    required this.warmupRuns,
    required this.measuredRuns,
  });

  final List<RoutingAlgorithmType> algorithms;
  final RoutingCostMode costMode;
  final int warmupRuns;
  final int measuredRuns;
}

final class AlgorithmBenchmarkResult {
  const AlgorithmBenchmarkResult({
    required this.algorithm,
    required this.samples,
    required this.medianMicroseconds,
    required this.p95Microseconds,
    required this.representativeRoute,
  });

  final RoutingAlgorithmType algorithm;
  final List<RouteMetrics> samples;
  final int medianMicroseconds;
  final int p95Microseconds;
  final RoutePath representativeRoute;
}
```

---

## 9. RESULT, FAILURE VÀ ERROR HANDLING

Không dùng exception làm control flow xuyên layer.

```dart
sealed class Result<T> {
  const Result();

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  });
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class ErrorResult<T> extends Result<T> {
  const ErrorResult(this.failure);
  final Failure failure;
}
```

### 9.1. Failure taxonomy

```dart
sealed class Failure {
  const Failure({required this.code, required this.debugMessage});
  final String code;
  final String debugMessage;
}

final class NetworkFailure extends Failure { /* ... */ }
final class PermissionFailure extends Failure { /* ... */ }
final class GraphNotLoadedFailure extends Failure { /* ... */ }
final class GraphCorruptedFailure extends Failure { /* ... */ }
final class GraphVersionMismatchFailure extends Failure { /* ... */ }
final class PointOutsideRegionFailure extends Failure { /* ... */ }
final class RouteNotFoundFailure extends Failure { /* ... */ }
final class RoutingCancelledFailure extends Failure { /* ... */ }
final class TrafficUnavailableFailure extends Failure { /* ... */ }
final class TrafficQuotaFailure extends Failure { /* ... */ }
final class StorageFailure extends Failure { /* ... */ }
final class UnknownFailure extends Failure { /* ... */ }
```

### 9.2. User message

- `Failure.debugMessage` không hiển thị thẳng cho người dùng.
- `FailureMessageMapper` đổi failure thành title, message và action.
- Log kỹ thuật phải loại bỏ API key và dữ liệu nhạy cảm.

Ví dụ:

| Failure | User message | Action |
|---|---|---|
| PointOutsideRegion | Điểm này nằm ngoài dữ liệu Hà Nội đã cài. | Chọn lại / Tải khu vực |
| TrafficUnavailable | Chưa thể tải giao thông hiện tại. | Dùng tốc độ mặc định / Thử lại |
| GraphCorrupted | Dữ liệu đường bị lỗi. | Tải lại region |
| RoutingCancelled | Đã hủy tính toán. | Không cần dialog |

---

## 10. REPOSITORY CONTRACTS VÀ USE CASES

### 10.1. RoutingRepository

```dart
abstract interface class RoutingRepository {
  Future<Result<GraphInfo>> loadGraph(String regionId);

  Future<Result<RouteEndpoint>> snapPoint({
    required GeoPoint point,
    required double maxDistanceMeters,
  });

  Future<Result<RoutePath>> calculateRoute(RouteRequest request);

  Future<Result<BenchmarkReport>> benchmarkRoutes({
    required RouteEndpoint source,
    required RouteEndpoint destination,
    required BenchmarkConfiguration configuration,
    required TrafficSnapshot? trafficSnapshot,
  });

  Future<Result<void>> applyTrafficSnapshot(TrafficSnapshotData snapshot);

  Future<Result<void>> cancel(String operationId);

  Stream<RoutingWorkerStatus> watchStatus();
}
```

### 10.2. TrafficRepository

```dart
abstract interface class TrafficRepository {
  Future<Result<TrafficSnapshotData>> refreshSnapshot({
    required GeoBounds bounds,
    required String graphVersion,
    required TrafficRefreshPolicy policy,
  });

  Future<Result<TrafficSnapshotData?>> getCachedSnapshot({
    required GeoBounds bounds,
    required Duration maxAge,
  });

  Future<Result<void>> clearCache();
}
```

### 10.3. RegionRepository

```dart
abstract interface class RegionRepository {
  Future<Result<List<RegionPack>>> getAvailableRegions();
  Future<Result<List<RegionPack>>> getInstalledRegions();
  Future<Result<RegionPack?>> getActiveRegion();
  Future<Result<void>> downloadRegion(String regionId);
  Future<Result<void>> activateRegion(String regionId);
  Future<Result<void>> deleteRegion(String regionId);
  Stream<RegionDownloadProgress> watchDownload(String regionId);
}
```

### 10.4. BenchmarkRepository

```dart
abstract interface class BenchmarkRepository {
  Future<Result<void>> save(BenchmarkReport report);
  Future<Result<List<BenchmarkSummary>>> list(BenchmarkFilter filter);
  Future<Result<BenchmarkReport>> getById(String id);
  Future<Result<void>> deleteById(String id);
  Future<Result<void>> deleteAll();
  Future<Result<String>> exportCsv(BenchmarkFilter filter);
  Future<Result<String>> exportJson(String benchmarkId);
}
```

### 10.5. Use case list

- `InitializeRoutingEngine`.
- `LoadActiveRegionGraph`.
- `SnapRouteEndpoint`.
- `RefreshTrafficSnapshot`.
- `GetUsableTrafficSnapshot`.
- `CalculateSingleRoute`.
- `BenchmarkSelectedAlgorithms`.
- `CancelRoutingOperation`.
- `SaveBenchmarkReport`.
- `GetBenchmarkHistory`.
- `ExportBenchmarkCsv`.
- `DownloadRegionPack`.
- `ActivateRegionPack`.
- `ClearTrafficCache`.

Use case phải nhỏ, tên rõ và có `call()`.

```dart
final class BenchmarkSelectedAlgorithms {
  const BenchmarkSelectedAlgorithms(
    this._routingRepository,
    this._benchmarkRepository,
  );

  final RoutingRepository _routingRepository;
  final BenchmarkRepository _benchmarkRepository;

  Future<Result<BenchmarkReport>> call(
    BenchmarkSelectedAlgorithmsParams params,
  ) async {
    final result = await _routingRepository.benchmarkRoutes(
      source: params.source,
      destination: params.destination,
      configuration: params.configuration,
      trafficSnapshot: params.trafficSnapshot,
    );

    if (result case Success(value: final report)) {
      if (params.shouldSave) {
        await _benchmarkRepository.save(report);
      }
    }

    return result;
  }
}
```

---

## 11. GETX STATE MANAGEMENT

### 11.1. Nguyên tắc

- GetX chỉ nằm ở presentation/composition root.
- Controller không trực tiếp dùng Dio, SQLite hoặc đọc file.
- Controller gọi use case.
- Widget dùng `GetView<Controller>` hoặc constructor injection.
- Dùng `Obx` quanh vùng nhỏ cần rebuild, không bọc cả page nếu không cần.
- Không tạo hàng chục `Rx` rời rạc khó đồng bộ. Với state phức tạp, dùng immutable `Rx<ViewState>`.
- `GetBuilder` chỉ dùng cho state đơn giản có update id rõ ràng.
- Worker isolate không phụ thuộc GetX.

### 11.2. MapController

```dart
final class MapController extends GetxController {
  MapController({
    required SnapRouteEndpoint snapRouteEndpoint,
    required GetCurrentLocation getCurrentLocation,
    required RefreshTrafficSnapshot refreshTrafficSnapshot,
  })  : _snapRouteEndpoint = snapRouteEndpoint,
        _getCurrentLocation = getCurrentLocation,
        _refreshTrafficSnapshot = refreshTrafficSnapshot;

  final SnapRouteEndpoint _snapRouteEndpoint;
  final GetCurrentLocation _getCurrentLocation;
  final RefreshTrafficSnapshot _refreshTrafficSnapshot;

  final Rx<MapViewState> state = const MapViewState.initial().obs;

  Future<void> selectPointFromMap(GeoPoint point) async {
    // Chỉ điều phối use case và cập nhật state.
  }

  Future<void> useCurrentLocationAsStart() async { /* ... */ }

  void swapEndpoints() { /* ... */ }

  void clearEndpoints() { /* ... */ }

  void toggleTrafficOverlay() { /* ... */ }

  void selectRoute(RoutingAlgorithmType algorithm) { /* ... */ }
}
```

### 11.3. RoutingController

```dart
final class RoutingController extends GetxController {
  RoutingController({
    required BenchmarkSelectedAlgorithms benchmarkSelectedAlgorithms,
    required CancelRoutingOperation cancelRoutingOperation,
  })  : _benchmarkSelectedAlgorithms = benchmarkSelectedAlgorithms,
        _cancelRoutingOperation = cancelRoutingOperation;

  final BenchmarkSelectedAlgorithms _benchmarkSelectedAlgorithms;
  final CancelRoutingOperation _cancelRoutingOperation;

  final Rx<RoutingViewState> state = const RoutingViewState.idle().obs;

  Future<void> runBenchmark(BenchmarkInput input) async { /* ... */ }

  Future<void> cancel() async { /* ... */ }

  void selectAlgorithm(RoutingAlgorithmType algorithm) { /* ... */ }

  void changeSort(RoutingSortMode mode) { /* ... */ }
}
```

### 11.4. View state

```dart
enum AsyncStatus { idle, loading, success, failure }

@immutable
final class RoutingViewState {
  const RoutingViewState({
    required this.status,
    required this.selectedAlgorithms,
    required this.costMode,
    required this.report,
    required this.failure,
    required this.progress,
    required this.currentAlgorithm,
  });

  const RoutingViewState.idle()
      : status = AsyncStatus.idle,
        selectedAlgorithms = const {
          RoutingAlgorithmType.dijkstra,
          RoutingAlgorithmType.aStar,
          RoutingAlgorithmType.bidirectionalDijkstra,
          RoutingAlgorithmType.bidirectionalAStar,
        },
        costMode = RoutingCostMode.trafficTravelTime,
        report = null,
        failure = null,
        progress = 0,
        currentAlgorithm = null;

  final AsyncStatus status;
  final Set<RoutingAlgorithmType> selectedAlgorithms;
  final RoutingCostMode costMode;
  final BenchmarkReport? report;
  final Failure? failure;
  final double progress;
  final RoutingAlgorithmType? currentAlgorithm;

  RoutingViewState copyWith({/* ... */}) => throw UnimplementedError();
}
```

### 11.5. Binding theo feature

```dart
final class RoutingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RoutingRepository>(
      () => RoutingRepositoryImpl(Get.find<RoutingWorkerClient>()),
    );

    Get.lazyPut(
      () => BenchmarkSelectedAlgorithms(
        Get.find<RoutingRepository>(),
        Get.find<BenchmarkRepository>(),
      ),
    );

    Get.lazyPut(
      () => RoutingController(
        benchmarkSelectedAlgorithms: Get.find(),
        cancelRoutingOperation: Get.find(),
      ),
    );
  }
}
```

Không `Get.put()` controller mới trong `build()`.

---

## 12. DỮ LIỆU OSM VÀ REGION PACK

### 12.1. Nguyên tắc

OpenStreetMap cung cấp dữ liệu đường, không cung cấp traffic thời gian thực. Dữ liệu OSM dùng để tạo graph directed trên máy tính trước khi app sử dụng.

### 12.2. Pipeline preprocess

```text
.osm.pbf
  ↓ Parse nodes/ways/relations cần thiết
  ↓ Lọc đường phù hợp ô tô
  ↓ Chuẩn hóa oneway/access/maxspeed
  ↓ Tạo directed edges
  ↓ Tính length và default speed
  ↓ Tạo CSR adjacency
  ↓ Tạo reverse CSR
  ↓ Tạo spatial grid index
  ↓ Tùy chọn landmark preprocessing
  ↓ Serialize .rtgraph
  ↓ Sinh manifest + SHA-256
```

### 12.3. Highway whitelist ban đầu

Bao gồm có điều kiện:

- motorway.
- motorway_link.
- trunk.
- trunk_link.
- primary.
- primary_link.
- secondary.
- secondary_link.
- tertiary.
- tertiary_link.
- unclassified.
- residential.
- living_street.
- service nếu access hợp lệ.

Loại mặc định:

- footway.
- pedestrian.
- path.
- cycleway.
- steps.
- bridleway.
- construction.
- proposed.
- abandoned.
- platform.

### 12.4. Access rules

- `access=no/private` → loại, trừ khi có `motor_vehicle=yes` hoặc rule rõ hơn.
- `motor_vehicle=no/private` → loại.
- `vehicle=no/private` → loại.
- `service=parking_aisle` có thể giữ nhưng speed thấp và configurable.
- Ferry loại ở MVP.

### 12.5. Oneway

- `oneway=yes/1/true` → cạnh theo chiều way.
- `oneway=-1` → cạnh ngược chiều way.
- `junction=roundabout` → one-way mặc định nếu không có override.
- Nếu không one-way → tạo hai directed edge.

### 12.6. Speed profile mặc định

Chỉ dùng khi OSM không có `maxspeed` hợp lệ.

| Highway | Default speed km/h |
|---|---:|
| motorway | 80 |
| motorway_link | 40 |
| trunk | 60 |
| trunk_link | 35 |
| primary | 50 |
| primary_link | 30 |
| secondary | 40 |
| secondary_link | 25 |
| tertiary | 35 |
| tertiary_link | 25 |
| unclassified | 30 |
| residential | 25 |
| living_street | 10 |
| service | 15 |

Các giá trị này là cấu hình nghiên cứu, không phải giới hạn pháp lý. Nếu có `maxspeed`, parser phải hỗ trợ ít nhất:

- Số km/h.
- `xx mph` chuyển đổi.
- Các giá trị không parse được → fallback profile.

### 12.7. Node strategy

MVP giữ các OSM way node liên tiếp làm graph node. Lợi ích:

- Polyline route đúng hình dạng hơn mà không cần geometry section riêng.
- Map matching đơn giản hơn.
- Đổi lại graph có nhiều node hơn.

Khi cần tối ưu sâu, có thể contract shape nodes nhưng phải lưu edge geometry riêng.

### 12.8. Turn restrictions

Phase 1 có thể chưa hỗ trợ đầy đủ relation `type=restriction`, nhưng tài liệu và UI phải ghi rõ giới hạn. Phase 2 cần hỗ trợ:

- `no_left_turn`.
- `no_right_turn`.
- `no_u_turn`.
- `no_straight_on`.
- `only_left_turn`.
- `only_right_turn`.
- `only_straight_on`.

Để hỗ trợ turn restriction chính xác, state routing có thể phải chuyển từ node-based sang edge-based. Không giả vờ đã hỗ trợ nếu engine vẫn node-based.

---

## 13. ĐỊNH DẠNG GRAPH NHỊ PHÂN `.rtgraph`

### 13.1. Mục tiêu

- Load nhanh.
- Ít object allocation.
- Typed arrays thân thiện CPU cache.
- Có version và checksum.
- Có thể đọc bằng Dart isolate.

### 13.2. Endianness

- Little-endian.
- Tất cả số nguyên không dấu trừ lat/lon E7.
- Float chỉ dùng khi thật cần; ưu tiên integer fixed-point.

### 13.3. Header đề xuất

```text
Offset  Size  Field
0       4     Magic ASCII "RTG1"
4       2     Format version uint16
6       2     Flags uint16
8       4     Node count uint32
12      4     Edge count uint32
16      4     Grid cell count uint32
20      4     Landmark count uint32
24      4     Min latitude E7 int32
28      4     Min longitude E7 int32
32      4     Max latitude E7 int32
36      4     Max longitude E7 int32
40      8     Build timestamp epoch ms int64
48      4     Section count uint32
52      12    Reserved
64      ...   Section table
```

### 13.4. Section table

Mỗi entry:

```text
sectionType uint16
compression uint8
reserved uint8
offset uint64
byteLength uint64
itemCount uint32
itemStride uint32
```

Section types:

```dart
enum GraphSectionType {
  nodeLatitudesE7,
  nodeLongitudesE7,
  edgeOffsets,
  edgeTargets,
  edgeLengthsDecimeters,
  edgeFreeFlowSpeedsKph,
  edgeFlags,
  reverseEdgeOffsets,
  reverseEdgeTargets,
  reverseOriginalEdgeIds,
  gridCellKeys,
  gridCellOffsets,
  gridNodeIds,
  landmarkDistancesForward,
  landmarkDistancesBackward,
}
```

### 13.5. CSR arrays

```dart
final class CsrRoutingGraph implements RoutingGraph {
  CsrRoutingGraph({
    required this.nodeLatitudesE7,
    required this.nodeLongitudesE7,
    required this.edgeOffsets,
    required this.edgeTargets,
    required this.edgeLengthsDecimeters,
    required this.edgeFreeFlowSpeedsKph,
    required this.edgeFlags,
    required this.reverseEdgeOffsets,
    required this.reverseEdgeTargets,
    required this.reverseOriginalEdgeIds,
    required this.spatialIndex,
  });

  final Int32List nodeLatitudesE7;
  final Int32List nodeLongitudesE7;
  final Uint32List edgeOffsets;
  final Uint32List edgeTargets;
  final Uint32List edgeLengthsDecimeters;
  final Uint16List edgeFreeFlowSpeedsKph;
  final Uint16List edgeFlags;
  final Uint32List reverseEdgeOffsets;
  final Uint32List reverseEdgeTargets;
  final Uint32List reverseOriginalEdgeIds;
  final SpatialGridIndex spatialIndex;
}
```

### 13.6. Edge flags

```text
bit 0: toll
bit 1: tunnel
bit 2: bridge
bit 3: roundabout
bit 4: service road
bit 5: restricted
bit 6: reserved
...
```

Không dùng flag để suy ra oneway vì mỗi edge đã có hướng.

### 13.7. Length

- Lưu decimeter uint32.
- Runtime: `meters = decimeters / 10.0`.
- Preprocessor tính bằng haversine hoặc geodesic đủ chính xác giữa hai node liên tiếp.

### 13.8. Spatial grid index

Dùng grid cố định, ví dụ 150 m hoặc cấu hình theo region.

```text
gridCellKeys: sorted uint64 cell key
gridCellOffsets: uint32 length cellCount + 1
gridNodeIds: flattened uint32
```

Cell key có thể pack `x` và `y`:

```dart
int packCellKey(int x, int y) => (x << 32) | (y & 0xFFFFFFFF);
```

Snap point:

1. Tính cell hiện tại.
2. Tìm node ở cell và vòng lân cận.
3. Tính khoảng cách chính xác.
4. Nếu chưa có node trong max distance, mở rộng ring có giới hạn.
5. Trả nearest node và snap distance.

Phase sau nên snap vào edge thay vì chỉ node để UX chính xác hơn.

### 13.9. Manifest

```json
{
  "regionId": "hanoi-inner",
  "displayName": "Nội thành Hà Nội",
  "graphFile": "hanoi-inner-2026-07.rtgraph",
  "graphFormatVersion": 1,
  "graphVersion": "hanoi-inner-2026.07.01",
  "source": "OpenStreetMap",
  "sourceTimestamp": "2026-07-01T00:00:00Z",
  "buildTimestamp": "2026-07-25T12:00:00Z",
  "sha256": "...",
  "downloadBytes": 0,
  "installedBytes": 0,
  "nodeCount": 0,
  "edgeCount": 0,
  "bounds": {
    "minLat": 0,
    "minLon": 0,
    "maxLat": 0,
    "maxLon": 0
  },
  "features": {
    "reverseGraph": true,
    "landmarks": false,
    "turnRestrictions": false
  }
}
```

### 13.10. Load graph

- Verify magic.
- Verify supported format version.
- Verify section offset không vượt file size.
- Verify counts hợp lý.
- Verify SHA-256 trước load lần đầu hoặc sau update.
- Không tạo `RoadNode` object cho mọi node.
- Tạo typed view từ bytes khi có thể.
- Với graph lớn, future optimization là native mmap qua FFI; không cần ở MVP.

---

## 14. ROUTING WORKER ISOLATE

### 14.1. Lý do

Graph parsing và thuật toán tìm đường là CPU-heavy. Chúng phải chạy trong một isolate sống lâu dài để:

- Không block animation/map gesture.
- Chỉ load graph một lần.
- Tránh overhead spawn cho mỗi request.
- Giữ các typed array trong worker.
- Đảm bảo benchmark đo trong cùng execution context.

### 14.2. Kiến trúc

```text
Main isolate
├── UI
├── GetX controller
├── Repository implementation
└── RoutingWorkerClient
          │ SendPort / ReceivePort
          ▼
Routing worker isolate
├── Loaded graph
├── Traffic speed overlay arrays
├── Algorithms
├── Benchmark runner
└── Cancellation registry
```

### 14.3. Protocol

```dart
enum RoutingWorkerCommand {
  initialize,
  loadGraph,
  unloadGraph,
  snapPoint,
  applyTraffic,
  calculateRoute,
  benchmark,
  cancel,
  dispose,
}

final class RoutingWorkerMessage {
  const RoutingWorkerMessage({
    required this.requestId,
    required this.command,
    required this.payload,
  });

  final String requestId;
  final RoutingWorkerCommand command;
  final Object? payload;
}
```

Response:

```dart
final class RoutingWorkerResponse {
  const RoutingWorkerResponse({
    required this.requestId,
    required this.status,
    this.payload,
    this.errorCode,
    this.errorMessage,
  });

  final String requestId;
  final WorkerResponseStatus status;
  final Object? payload;
  final String? errorCode;
  final String? errorMessage;
}
```

### 14.4. Typed transfer

- Traffic arrays và route node IDs dùng `TransferableTypedData` khi đủ lớn.
- Không serialize hàng trăm nghìn object Map/List JSON giữa isolate.
- Worker trả route dưới dạng:
  - `Uint32List nodeIds`.
  - `Int32List coordinatesE7` xen kẽ lat/lon hoặc hai arrays.
  - Metrics primitive.

### 14.5. Lifecycle

1. Spawn worker.
2. Worker gửi `readyPort`.
3. Main gửi loadGraph(filePath).
4. Worker load và trả GraphInfo.
5. Worker xử lý nhiều request.
6. Khi đổi region, cancel operation, unload graph, load graph mới.
7. Dispose khi app bị terminate hoặc worker lỗi không phục hồi.

### 14.6. Worker crash recovery

- Client phát hiện port đóng.
- Mark engine unavailable.
- Không tự respawn vô hạn.
- Cho phép tối đa 1–2 lần restart có backoff.
- Nếu graph corrupted, không restart; yêu cầu tải lại graph.

### 14.7. Cancellation

Dart isolate xử lý message theo event loop; một vòng lặp sync dài không tự nhận cancel message giữa chừng. Có hai hướng:

1. Chia algorithm thành chunk và yield định kỳ.
2. Dùng shared/native atomic flag ở phase FFI.

MVP Dart nên dùng chunked search:

```dart
while (!heap.isEmpty) {
  for (var i = 0; i < 2048 && !heap.isEmpty; i++) {
    processOneNode();
  }

  if (operation.isCancelled) {
    throw const RoutingCancelledException();
  }

  await Future<void>.delayed(Duration.zero);
}
```

Benchmark mode có thể tắt yield để đo raw CPU time, nhưng lúc đó cancel chỉ có hiệu lực giữa các run. UI phải ghi rõ.

---

## 15. ROUTING GRAPH INTERFACE

```dart
abstract interface class RoutingGraph {
  int get nodeCount;
  int get edgeCount;

  int firstOutgoingEdge(int nodeId);
  int outgoingEdgeEnd(int nodeId);
  int edgeTarget(int edgeId);

  int firstIncomingEdge(int nodeId);
  int incomingEdgeEnd(int nodeId);
  int incomingSourceNode(int reverseEdgeId);
  int originalEdgeIdFromReverse(int reverseEdgeId);

  double nodeLatitude(int nodeId);
  double nodeLongitude(int nodeId);
  double edgeLengthMeters(int edgeId);
  double edgeFreeFlowSpeedKph(int edgeId);
  int edgeFlags(int edgeId);
}
```

Không expose list object adjacency.

---

## 16. EDGE WEIGHT

### 16.1. Distance

```text
weight = edgeLengthMeters
```

### 16.2. Free-flow travel time

```text
weightSeconds = edgeLengthMeters / (freeFlowSpeedKph / 3.6)
```

### 16.3. Traffic travel time

```text
speed = currentSpeed if available and valid
otherwise freeFlowSpeed
weightSeconds = edgeLengthMeters / (speed / 3.6)
```

### 16.4. Confidence blending

Không cần bắt buộc ở MVP. Khi bật:

```text
effectiveSpeed = confidence × currentSpeed
               + (1 - confidence) × freeFlowSpeed
```

Clamp:

- confidence vào `[0, 1]`.
- speed tối thiểu configurable, ví dụ 3 km/h, trừ closed.
- speed tối đa không vượt giá trị hợp lý so với free-flow, ví dụ `max(currentSpeed, freeFlow)` phải được policy quyết định.

### 16.5. Closed road

```text
weight = infinity
```

Không đưa edge closed vào relax.

### 16.6. Interface

```dart
abstract interface class EdgeWeightProvider {
  double cost(int edgeId);
  double travelTimeSeconds(int edgeId);
  double distanceMeters(int edgeId);
}
```

Implementation nhận graph và traffic overlay typed arrays.

### 16.7. Traffic overlay arrays

Không ghi đè free-flow graph.

```dart
final class TrafficEdgeOverlay {
  TrafficEdgeOverlay({
    required this.speedDeciKph,
    required this.confidenceByte,
    required this.flags,
    required this.snapshotId,
  });

  // 0 nghĩa là không có traffic.
  final Uint16List speedDeciKph;
  // 0..255.
  final Uint8List confidenceByte;
  // bit 0 closed, bit 1 matched, ...
  final Uint8List flags;
  final String snapshotId;
}
```

Overlay có `edgeCount` đúng bằng graph edge count.

---

## 17. PRIORITY QUEUE

Không dùng `List.sort()` mỗi vòng lặp.

```dart
final class HeapEntry {
  const HeapEntry({required this.nodeId, required this.priority});
  final int nodeId;
  final double priority;
}
```

Min heap phải hỗ trợ:

- `push`.
- `popMin`.
- `isEmpty`.
- `clear`.

MVP có thể cho phép duplicate entry thay vì decrease-key:

- Khi pop, bỏ entry nếu priority lớn hơn distance hiện tại.
- Đơn giản và thường hiệu quả.

Metrics phải đếm `queuePushCount`, `queuePopCount`.

---

## 18. DIJKSTRA

### 18.1. Điều kiện

- Trọng số cạnh không âm.
- Tìm đường tối ưu theo cost mode.

### 18.2. Pseudocode

```text
dist[*] = INF
parentNode[*] = -1
parentEdge[*] = -1
dist[source] = 0
heap.push(source, 0)

while heap not empty:
    current = heap.popMin()
    if current.priority != dist[current.node]: continue
    visited++

    if current.node == target: break

    for each outgoing edge e of current.node:
        if edge closed: continue
        next = target(e)
        alt = dist[current] + weight(e)
        relaxedEdges++

        if alt < dist[next]:
            dist[next] = alt
            parentNode[next] = current.node
            parentEdge[next] = e
            heap.push(next, alt)
```

### 18.3. Memory reuse

Không fill hàng triệu phần tử về infinity cho mỗi query nếu không cần. Có thể dùng generation arrays:

```dart
final Float64List distances;
final Int32List parents;
final Uint32List visitedGeneration;
int currentGeneration = 1;
```

Node chưa chạm ở generation hiện tại được coi là infinity.

### 18.4. Reconstruct path

- Bắt đầu target.
- Theo parent về source.
- Nếu parent missing và source != target → not found.
- Reverse node IDs.
- Tính distance/ETA từ parent edge hoặc traverse path.

---

## 19. A*

### 19.1. Priority

```text
f(n) = g(n) + h(n)
```

### 19.2. Heuristic distance mode

```text
h(n) = haversine(n, target)
```

Khoảng cách đường thực không nhỏ hơn khoảng cách thẳng, nên admissible.

### 19.3. Heuristic time mode

```text
h(n) = haversine(n, target) / maxPossibleSpeed
```

`maxPossibleSpeed` phải là upper bound toàn graph hoặc profile, ví dụ max speed metadata của graph. Không dùng tốc độ nhỏ hơn tốc độ cạnh có thể có vì sẽ overestimate và mất đảm bảo tối ưu.

Traffic time vẫn dùng upper speed bound, không dùng current traffic speed trung bình.

### 19.4. Consistency

Heuristic haversine/time upper-bound thường consistent với edge travel time nếu length và speed bound đúng. Test phải xác minh route cost A* bằng Dijkstra trong nhiều cặp điểm.

### 19.5. Pseudocode

Tương tự Dijkstra nhưng heap priority là `newG + heuristic(next, target)`; distance lưu `g`.

---

## 20. BIDIRECTIONAL DIJKSTRA

### 20.1. Yêu cầu graph

Cần reverse adjacency để tìm từ target ngược về source.

### 20.2. State

- `distForward`.
- `distBackward`.
- `parentForward`.
- `parentBackward`.
- Hai heap.
- `bestPathCost = INF`.
- `meetingNode = -1`.

### 20.3. Điều kiện dừng chuẩn

```text
minForward + minBackward >= bestPathCost
```

Không dừng ngay lần đầu hai frontier chạm nhau nếu chưa chứng minh tối ưu.

### 20.4. Update best

Khi settle hoặc relax node đã được chạm từ hướng kia:

```text
candidate = distForward[node] + distBackward[node]
if candidate < bestPathCost:
    update meetingNode
```

### 20.5. Reconstruct

- source → meeting theo forward parents.
- meeting → target theo backward parents, chuyển đúng hướng.
- Không duplicate meeting node.

### 20.6. Reverse edge weight

Backward search trên reverse adjacency phải dùng weight của original directed edge, không dùng edge ngược giả định.

---

## 21. BIDIRECTIONAL A*

Bidirectional A* dễ triển khai sai. Chỉ đưa vào benchmark production khi test equality với Dijkstra trên fixture và random graph pass.

### 21.1. Yêu cầu

- Potential function phù hợp hai hướng.
- Điều kiện dừng đúng.
- Không đơn giản chạy hai A* độc lập rồi dừng lúc gặp.

### 21.2. Phương án baseline

Dùng balanced potential:

```text
p(v) = [h(v, target) - h(source, v)] / 2
```

Reduced costs phải không âm. Nếu triển khai chưa chứng minh, để algorithm ở experimental và không gắn nhãn optimal.

### 21.3. Test bắt buộc

- Cost bằng Dijkstra trên ít nhất hàng nghìn cặp node random trong graph fixture.
- Test directed graph.
- Test disconnected graph.
- Test traffic weights.
- Test edge closed.

---

## 22. ALT

### 22.1. Khái niệm

ALT = A* + Landmarks + Triangle inequality.

### 22.2. Preprocessing

Chọn landmark ngoài mobile hoặc khi build region pack. Với directed graph, lưu khoảng cách:

- Landmark → node.
- Node → landmark.

### 22.3. Heuristic directed

Dùng max các lower bound hợp lệ từ triangle inequality. Data có thể lớn; chỉ bật với số landmark hợp lý, ví dụ 8–16 cho city graph.

### 22.4. Scope

- Không cần MVP đầu.
- Architecture phải có section format và interface để thêm.
- Preprocessing time không tính vào per-route runtime nhưng phải báo riêng trong nghiên cứu.

---

## 23. BENCHMARK METHODOLOGY

### 23.1. Fairness

Mọi algorithm trong report phải dùng:

- Cùng graph instance/version.
- Cùng source node.
- Cùng target node.
- Cùng traffic overlay snapshot.
- Cùng cost mode.
- Cùng device session.
- Chạy tuần tự.

### 23.2. Warm-up

- Default 1 warm-up run mỗi algorithm.
- Warm-up không ghi sample.
- Có thể warm up heap/arrays trước benchmark.

### 23.3. Measured runs

- Default 7.
- Minimum 3.
- UI cho 3/5/7/10.
- Không dùng mean làm số chính; dùng median và p95.

### 23.4. Algorithm order bias

Để giảm bias nhiệt/cache:

- Research mode có thể xoay vòng thứ tự algorithm giữa các benchmark.
- Trong một report đơn, ghi order thực tế.
- Hoặc chạy theo round-robin:

```text
Round 1: Dijkstra, A*, BiDijkstra, BiA*
Round 2: A*, BiDijkstra, BiA*, Dijkstra
...
```

MVP có thể chạy block từng algorithm nhưng phải ghi method trong report.

### 23.5. Timing boundary

Timer bắt đầu ngay trước algorithm search và kết thúc sau khi reconstruct node path nếu mục tiêu đo end-to-end routing core.

Không tính:

- Network traffic fetch.
- Map rendering.
- SQLite save.
- Isolate message transport, trừ khi có metric riêng `requestRoundTripTime`.

Nên lưu hai metric:

- `algorithmCoreMicroseconds`.
- `workerRoundTripMicroseconds`.

### 23.6. Statistics

```dart
int median(List<int> sorted) { /* ... */ }
int percentile95(List<int> sorted) { /* nearest-rank hoặc interpolation, ghi rõ */ }
```

Phải sort copy, không làm biến đổi samples gốc nếu thứ tự có ý nghĩa.

### 23.7. Correctness

Dijkstra là baseline oracle cho non-negative weights.

- A* cost phải gần bằng Dijkstra trong epsilon.
- Bidirectional cost phải bằng Dijkstra.
- Nếu lệch, mark report invalid và log fixture.
- Với distance integer fixed-point, có thể so exact.
- Với double time cost, dùng epsilon nhỏ, ví dụ `1e-6 × max(1, cost)`.

### 23.8. Thermal caveat

UI có thể cảnh báo khi benchmark dài. Không tuyên bố kết quả giữa hai thiết bị là trực tiếp tương đương nếu hardware khác.

---

## 24. TRAFFIC ARCHITECTURE

### 24.1. Provider abstraction

```dart
abstract interface class TrafficProvider {
  String get providerId;

  Future<Result<List<TrafficSegment>>> getSegments({
    required GeoBounds bounds,
    required int zoom,
    required TrafficRequestOptions options,
  });

  Future<Result<TrafficSegment?>> getNearestSegment(GeoPoint point);
}
```

Implementations:

- `TomTomTrafficProvider`.
- `SimulatedTrafficProvider`.
- Future provider không ảnh hưởng domain/use case.

### 24.2. TomTom modes

#### Flow Segment Data

Phù hợp:

- Debug.
- Lấy thông tin gần một tọa độ.
- Xác minh map matching.
- Demo khu vực rất nhỏ.

Không dùng để gọi cho từng edge của toàn graph vì quota và latency.

Dữ liệu chính:

- Current speed.
- Free-flow speed.
- Current travel time.
- Free-flow travel time.
- Confidence.
- Road closure.
- Geometry gần đường.

#### Vector Flow Tiles

Phù hợp final design:

- Lấy traffic theo vùng/tile.
- Có geometry road segments.
- Có traffic level, road type, coverage và closure.
- Decode binary MVT/protobuf trên mobile.

### 24.3. Tile selection

1. Tạo search bounds từ source và destination.
2. Padding theo khoảng cách, ví dụ 2–5 km tùy trip.
3. Clamp vào active region bounds.
4. Chọn zoom cấu hình, khởi đầu 14 hoặc 15.
5. Dùng slippy map formulas để lấy `(x, y)` tile range.
6. Loại tile đã có cache còn valid.
7. Giới hạn số tile; nếu vượt, giảm zoom hoặc chia request.

```dart
final class TileCoordinate {
  const TileCoordinate({required this.zoom, required this.x, required this.y});
  final int zoom;
  final int x;
  final int y;
}
```

### 24.4. Cache key

```text
provider/trafficVersion/style/zoom/x/y/tags
```

Cache metadata:

- fetchedAt.
- expiresAt.
- ETag nếu provider hỗ trợ.
- byte length.
- SHA/checksum optional.

### 24.5. Refresh policy

```dart
enum TrafficRefreshPolicy {
  networkOnly,
  cacheFirst,
  cacheThenNetwork,
  cacheOnly,
}
```

Default:

- Người dùng chuẩn bị benchmark: cacheThenNetwork.
- Offline: cacheOnly.
- Pull-to-refresh: networkOnly.

Không refresh liên tục theo map pan nếu người dùng chỉ benchmark một route. Debounce viewport request tối thiểu 500–800 ms và cancel request cũ.

### 24.6. Snapshot consistency

Sau khi tải và match traffic:

1. Tạo immutable traffic overlay arrays.
2. Gán UUID snapshot.
3. Gửi toàn bộ overlay vào worker.
4. Worker acknowledge snapshot active.
5. Chạy tất cả algorithm với snapshot ID đó.
6. Không mutate overlay giữa benchmark.

Traffic update mới tạo snapshot mới, không sửa snapshot đang chạy.

### 24.7. Offline fallback

Priority:

1. Snapshot network mới, còn valid.
2. Cache mới nhất trong max age.
3. Free-flow graph.
4. Không dùng random traffic trừ khi user chọn simulation mode.

UI luôn ghi rõ nguồn:

- “Traffic trực tiếp”.
- “Traffic cache lúc 08:10”.
- “Tốc độ mặc định”.
- “Traffic mô phỏng”.

---

## 25. TRAFFIC VECTOR TILE DECODING

### 25.1. Adapter boundary

Không để package `vector_tile` xuất hiện ngoài data/provider layer.

```dart
abstract interface class TrafficTileDecoder {
  Result<List<TrafficSegmentDto>> decode({
    required Uint8List bytes,
    required TileCoordinate tile,
    required String style,
  });
}
```

### 25.2. Coordinate conversion

Traffic tile geometry ở local extent, thường 0–4095. Decoder phải:

1. Đọc extent thực tế của layer.
2. Convert local coordinate sang normalized tile coordinate.
3. Convert tile x/y/z sang Web Mercator lon/lat.
4. Giữ thứ tự line geometry.

Không hardcode extent nếu payload cung cấp extent khác.

### 25.3. Tags cần đọc

Tùy provider/version:

- `traffic_level`.
- `road_type`.
- `road_category` khi request.
- `traffic_road_coverage`.
- `road_closure`.
- Direction/left-hand metadata nếu có.

Parser phải bỏ qua tag lạ để tương thích forward.

### 25.4. Validate

- Geometry phải có ít nhất 2 điểm.
- Speed không âm.
- Relative level clamp `[0,1]`.
- Absolute speed dùng km/h.
- Closed segment có thể speed 0 nhưng closure là source of truth.

---

## 26. TRAFFIC ↔ OSM MAP MATCHING

Đây là phần khó nhất của hệ thống và phải được tách thành module độc lập có test.

### 26.1. Input

- Traffic segment geometry.
- Road category.
- Direction nếu có.
- Current/free-flow speed.
- OSM routing graph.
- Spatial grid index.

### 26.2. Candidate generation

Với mỗi pair điểm liên tiếp trong traffic polyline:

1. Lấy midpoint hoặc sample đều theo khoảng cách 20–50 m.
2. Query graph node/edge candidates ở cell hiện tại và lân cận.
3. Tạo candidate directed edges có khoảng cách dưới threshold, ví dụ 25 m ở đô thị.
4. Nếu đường rộng/lệch map có thể mở rộng tối đa 40 m nhưng giảm score.

Tốt hơn node-only: spatial index edge segment. MVP có thể build edge cell index từ node pair khi worker load graph.

### 26.3. Direction score

```text
angleDiff = smallestAngleDifference(trafficBearing, edgeBearing)
directionScore = max(0, 1 - angleDiff / maxAllowedAngle)
```

- Max angle khởi đầu 45°.
- Hai chiều đường gần nhau phải chọn directed edge có bearing phù hợp.
- Với geometry coverage full/two-way, có thể match cả hai chiều theo policy.

### 26.4. Distance score

```text
distanceScore = max(0, 1 - perpendicularDistance / maxDistance)
```

Dùng point-to-segment distance trong local metric projection, không dùng degree Euclidean trực tiếp ở khoảng lớn.

### 26.5. Road category score

Map OSM highway category sang provider category. Ví dụ:

```text
motorway ↔ motorway
trunk ↔ trunk/major road
primary ↔ primary/major road
secondary ↔ secondary
tertiary ↔ tertiary/major local
residential/service ↔ street/local
```

Không reject tuyệt đối chỉ vì category thiếu; dùng score nhỏ hơn.

### 26.6. Combined score

Baseline:

```text
score = 0.55 × distanceScore
      + 0.35 × directionScore
      + 0.10 × categoryScore
```

Chấp nhận khi `score >= 0.65`, có thể tune bằng dataset thực.

### 26.7. Segment continuity

Không match từng sample độc lập hoàn toàn. Ưu tiên candidate nối tiếp edge trước đó:

- Same edge.
- Adjacent edge.
- Same way corridor.
- Geometry progression đúng hướng.

Phase nâng cao có thể dùng Viterbi/HMM map matching. MVP dùng greedy + continuity bonus.

### 26.8. Gán traffic vào edge

Nhiều traffic segment có thể match một edge. Chọn theo:

1. Snapshot mới hơn.
2. Score cao hơn.
3. Confidence cao hơn.
4. Nếu vẫn bằng, dùng speed thấp hơn để bảo thủ hoặc policy cấu hình.

Lưu match diagnostics trong debug mode:

```dart
final class TrafficMatchDiagnostic {
  const TrafficMatchDiagnostic({
    required this.providerSegmentId,
    required this.edgeId,
    required this.distanceMeters,
    required this.angleDifferenceDegrees,
    required this.score,
    required this.accepted,
  });
}
```

### 26.9. Quality metrics

Snapshot report:

- Segment count downloaded.
- Segment count decoded.
- Segment count matched.
- Edge count updated.
- Match rate.
- Mean/median score.
- Average confidence.
- Closed edges.

Nếu match rate quá thấp, UI cảnh báo traffic quality thấp.

### 26.10. Testing map matching

Fixture phải có:

- Hai đường song song ngược chiều.
- Cầu/đường dưới cầu gần tọa độ.
- Roundabout.
- Curved road.
- Traffic polyline chỉ phủ một phần edge.
- Geometry reverse order.
- Category mismatch.

---

## 27. SIMULATED TRAFFIC

Mục tiêu: phát triển thuật toán trước khi phụ thuộc API thật.

### 27.1. Modes

- Free flow.
- Uniform multiplier.
- Random deterministic by seed.
- Corridor congestion.
- Incident/closure.

### 27.2. Deterministic

Random simulation phải nhận seed để mọi algorithm dùng cùng overlay và test tái lập.

```dart
final class SimulatedTrafficConfig {
  const SimulatedTrafficConfig({
    required this.seed,
    required this.minimumSpeedRatio,
    required this.maximumSpeedRatio,
    required this.closedEdgeRatio,
  });

  final int seed;
  final double minimumSpeedRatio;
  final double maximumSpeedRatio;
  final double closedEdgeRatio;
}
```

### 27.3. Không trộn mode

Report phải ghi rõ `trafficSource = simulated`; không trình bày như traffic thật.

---

## 28. MAPLIBRE INTEGRATION

### 28.1. Package isolation

Tạo `RouteLabMapView` và adapter/controller riêng. Feature controller không giữ trực tiếp MapLibre controller nếu có thể; presentation map adapter quản lý lifecycle.

### 28.2. Configuration

```dart
final class MapConfiguration {
  const MapConfiguration({
    required this.styleUrl,
    required this.initialCenter,
    required this.initialZoom,
    required this.minZoom,
    required this.maxZoom,
    required this.attributionText,
  });

  final String styleUrl;
  final GeoPoint initialCenter;
  final double initialZoom;
  final double minZoom;
  final double maxZoom;
  final String attributionText;
}
```

Không hardcode style URL trong Widget.

### 28.3. Sources/layers

Tối thiểu:

- Start marker source/layer.
- Destination marker source/layer.
- Active route source/layers.
- Inactive routes source/layers.
- Optional traffic display source/layer.
- Optional snap line source/layer.

### 28.4. Route source update

Không remove/add source liên tục nếu có API update GeoJSON source. Debounce route selection nếu cần.

### 28.5. Route line styling

Mỗi route có hai layers:

1. Casing line tương phản.
2. Inner line màu algorithm.

Closed road overlay dùng dashed line hoặc icon, không chỉ đổi màu.

### 28.6. Traffic overlay display

Có hai lựa chọn:

- Hiển thị provider raster/vector tile trực tiếp chỉ để visualization.
- Hiển thị geometry đã decode/matched từ app.

Để debug matching, cần mode hiển thị cả:

- Provider traffic geometry.
- Matched OSM edge geometry.

Debug mode không bật trong release mặc định.

### 28.7. Offline map

Offline map tiles và offline route graph là hai dữ liệu khác nhau.

- Graph offline không đảm bảo basemap offline.
- UI phải hiển thị rõ map tile offline status.
- Region pack có thể mở rộng chứa PMTiles/MBTiles nếu provider/license cho phép.
- Không gộp tile vào graph file.

### 28.8. Map state restore

Lưu:

- Camera center/zoom.
- Active region.
- Traffic overlay toggle.
- Không cần lưu selected route nếu app bị kill, trừ khi UX yêu cầu.

---

## 29. LOCATION VÀ PERMISSION

### 29.1. Permission flow

1. Kiểm tra location service enabled.
2. Kiểm tra permission.
3. Nếu denied → request khi user bấm dùng vị trí, không request ngay startup.
4. Nếu denied forever → giải thích và mở app settings.
5. Nếu success → lấy last known để phản hồi nhanh, sau đó current location.

### 29.2. Accuracy

- Chọn điểm route không cần continuous highest accuracy.
- Dùng balanced/high tùy platform.
- Không bật stream GPS liên tục khi app không navigation.

### 29.3. Privacy

- Không gửi vị trí lên backend dự án.
- Traffic provider request có thể chứa bbox/tile, phải mô tả trong privacy notice nếu phát hành.
- Không log chính xác lịch sử vị trí người dùng ngoài benchmark mà họ chủ động lưu.

---

## 30. LOCAL STORAGE

### 30.1. File layout

```text
appSupport/
├── regions/
│   ├── hanoi-inner/
│   │   ├── manifest.json
│   │   └── graph.rtgraph
│   └── ...
├── traffic_cache/
│   └── provider/version/z/x/y.pbf
├── exports/
│   ├── benchmark-....csv
│   └── benchmark-....json
└── temp/
    └── downloads/*.part
```

### 30.2. SQLite tables

#### `benchmark_reports`

```sql
CREATE TABLE benchmark_reports (
  id TEXT PRIMARY KEY,
  created_at_ms INTEGER NOT NULL,
  region_id TEXT NOT NULL,
  graph_version TEXT NOT NULL,
  source_lat REAL NOT NULL,
  source_lon REAL NOT NULL,
  source_node_id INTEGER NOT NULL,
  destination_lat REAL NOT NULL,
  destination_lon REAL NOT NULL,
  destination_node_id INTEGER NOT NULL,
  cost_mode TEXT NOT NULL,
  traffic_snapshot_id TEXT,
  traffic_source TEXT NOT NULL,
  traffic_created_at_ms INTEGER,
  warmup_runs INTEGER NOT NULL,
  measured_runs INTEGER NOT NULL,
  algorithm_order_json TEXT NOT NULL,
  app_version TEXT NOT NULL,
  device_summary_json TEXT
);
```

#### `algorithm_results`

```sql
CREATE TABLE algorithm_results (
  id TEXT PRIMARY KEY,
  benchmark_report_id TEXT NOT NULL,
  algorithm TEXT NOT NULL,
  median_us INTEGER NOT NULL,
  p95_us INTEGER NOT NULL,
  representative_distance_m REAL NOT NULL,
  representative_eta_s REAL NOT NULL,
  representative_cost REAL NOT NULL,
  visited_nodes INTEGER NOT NULL,
  relaxed_edges INTEGER NOT NULL,
  queue_pushes INTEGER NOT NULL,
  queue_pops INTEGER NOT NULL,
  path_node_count INTEGER NOT NULL,
  path_blob BLOB,
  samples_json TEXT NOT NULL,
  FOREIGN KEY (benchmark_report_id)
    REFERENCES benchmark_reports(id)
    ON DELETE CASCADE
);
```

#### `traffic_snapshots`

Chỉ lưu metadata, không bắt buộc lưu overlay toàn graph lâu dài.

```sql
CREATE TABLE traffic_snapshots (
  id TEXT PRIMARY KEY,
  provider TEXT NOT NULL,
  graph_version TEXT NOT NULL,
  created_at_ms INTEGER NOT NULL,
  valid_until_ms INTEGER NOT NULL,
  edge_count INTEGER NOT NULL,
  average_confidence REAL NOT NULL,
  match_rate REAL NOT NULL,
  is_fallback INTEGER NOT NULL
);
```

#### `installed_regions`

```sql
CREATE TABLE installed_regions (
  region_id TEXT PRIMARY KEY,
  display_name TEXT NOT NULL,
  graph_version TEXT NOT NULL,
  graph_format_version INTEGER NOT NULL,
  manifest_json TEXT NOT NULL,
  file_path TEXT NOT NULL,
  installed_at_ms INTEGER NOT NULL,
  is_active INTEGER NOT NULL,
  checksum_verified INTEGER NOT NULL
);
```

### 30.3. Database migrations

- Version schema rõ.
- Migration có test.
- Không dùng destructive migration cho benchmark của người dùng nếu không cần.

### 30.4. Preferences keys

Tập trung trong enum/constants:

```text
theme_mode
active_region_id
default_cost_mode
default_algorithms
benchmark_run_count
traffic_provider
traffic_enabled
traffic_cache_max_age_minutes
last_map_lat
last_map_lon
last_map_zoom
```

---

## 31. CONFIGURATION VÀ API KEY

### 31.1. Build-time config

Dùng `--dart-define` hoặc file local không commit:

```bash
flutter run \
  --dart-define=APP_ENV=dev \
  --dart-define=MAP_STYLE_URL=... \
  --dart-define=TOMTOM_API_KEY=...
```

```dart
final class AppEnvironment {
  static const name = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const mapStyleUrl = String.fromEnvironment('MAP_STYLE_URL');
  static const tomTomApiKey = String.fromEnvironment('TOMTOM_API_KEY');
}
```

### 31.2. Cảnh báo bảo mật

API key nằm trong mobile app không thể giữ bí mật tuyệt đối. Obfuscation chỉ tăng độ khó, không bảo đảm bí mật.

Biện pháp:

- Key Android và iOS riêng.
- Chỉ enable API cần thiết.
- Set quota/rate limit.
- Theo dõi usage.
- Rotate key khi lộ.
- Không log URL đầy đủ có query key.
- Không commit `.env`, `local.properties`, xcconfig secret.
- Release commercial nên cân nhắc một key proxy/token broker nhỏ, nhưng routing vẫn on-device. Proxy này ngoài phạm vi “không routing backend”.

### 31.3. Config validation

Startup phải validate:

- Style URL không rỗng.
- Traffic key khi traffic provider thật được chọn.
- Refresh interval hợp lệ.
- Active region file tồn tại.

Dev mode có screen diagnostic; release không hiển thị key.

---

## 32. NETWORK LAYER

### 32.1. DioFactory

```dart
abstract final class DioFactory {
  static Dio create(AppConfig config) {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 10),
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.addAll([
      RequestIdInterceptor(),
      SafeLoggingInterceptor(),
      RetryPolicyInterceptor(),
    ]);

    return dio;
  }
}
```

Vector tile request dùng `ResponseType.bytes` per request.

### 32.2. Retry

Chỉ retry lỗi transient:

- Timeout.
- 502/503/504.
- Network temporarily unavailable.

Không retry tự động:

- 400.
- 401/403.
- 404.
- 429 nếu không tôn trọng Retry-After.

Max 2 retry, exponential backoff có jitter.

### 32.3. Cancellation

- Pan map mới → cancel viewport traffic request cũ.
- Người dùng hủy download → Dio CancelToken.
- Worker routing cancellation là cơ chế riêng.

### 32.4. Logging

Log:

- Method.
- Host/path đã bỏ key.
- Status.
- Duration.
- Response size.

Không log:

- API key.
- Full precise location trong release.
- Raw binary tile.

---

## 33. PERFORMANCE BUDGET

Các con số là mục tiêu engineering, phải đo trên thiết bị mục tiêu.

### 33.1. UI

- Không jank rõ khi pan/zoom map.
- Main isolate không làm tác vụ sync > 16 ms trong interaction thông thường.
- `Obx` rebuild phạm vi nhỏ.
- Không rebuild MapLibre widget do timer/progress.

### 33.2. Bootstrap

- UI đầu tiên hiện trong khoảng 1 giây trên máy tầm trung.
- Graph loading có thể lâu hơn nhưng diễn ra worker và có progress/status.
- Region city graph mục tiêu load < 3 giây sau khi file đã có; đo thực tế.

### 33.3. Routing

Mục tiêu tham khảo cho city graph, route nội đô:

- A* median < 200 ms trên thiết bị tầm trung.
- Bidirectional variants < 150 ms khi implementation đúng và graph phù hợp.
- Dijkstra có thể chậm hơn, nhưng UI vẫn responsive.
- Cancel phản hồi giữa runs hoặc < 500 ms ở interactive chunked mode.

Không coi các con số là acceptance tuyệt đối trước khi xác định graph/device.

### 33.4. Memory

- Không tạo object per edge/node.
- Graph typed arrays giữ ổn định.
- Route result chỉ giữ node IDs/coordinates cần thiết.
- LRU traffic tile cache có giới hạn.
- Target peak RAM cho graph một thành phố nên dưới 250 MB trên thiết bị test; mục tiêu tốt hơn là < 150 MB.

### 33.5. Battery

- Không refresh traffic nền liên tục.
- Không giữ GPS stream nếu không cần.
- Không chạy benchmark tự động lặp vô hạn.
- Không animate traffic layer liên tục.

---

## 34. TEST STRATEGY

## 34.1. Unit tests — core geo

- Haversine known values.
- Bearing.
- Angle difference wrap 0/360.
- Point-to-segment distance.
- Tile x/y conversion.
- Bounds contains/intersects.

## 34.2. Graph reader tests

- Valid header.
- Wrong magic.
- Unsupported version.
- Section out of range.
- Count mismatch.
- Truncated file.
- SHA mismatch.
- Empty graph.

## 34.3. Min heap tests

- Pop ascending.
- Duplicate priorities.
- Duplicate nodes.
- Empty behavior.
- Random values so với sorted list oracle.

## 34.4. Routing fixture graph

Tạo graph nhỏ có hướng:

```text
A --1--> B --1--> D
|         |        ^
4         1        |
v         v        1
C --1--> E --------+
```

Test:

- Shortest path.
- No path.
- Source == target.
- Closed edge.
- Directed edge.
- Zero edge graph.
- Multiple equal paths.

## 34.5. Algorithm equivalence

- Dijkstra vs A*.
- Dijkstra vs Bidirectional Dijkstra.
- Dijkstra vs Bidirectional A*.
- Dijkstra vs ALT.
- Random graph có trọng số không âm.
- Random source-target pairs trên real graph subset.

## 34.6. Heuristic tests

- `h(target) == 0`.
- `h(n) <= actual shortest path` trên fixture.
- Time heuristic không overestimate khi max speed đúng.

## 34.7. Benchmark statistics tests

- Median odd/even.
- P95 method.
- Warm-up exclusion.
- Samples preserved.
- Sequential order recorded.

## 34.8. Traffic decoder tests

- Valid vector tile fixture.
- Unknown layer/tag.
- Missing traffic_level.
- Closure.
- Relative/absolute style.
- Geometry conversion.
- Corrupt PBF.

## 34.9. Map matching tests

Theo danh sách tại mục 26.10. Kiểm tra cả match diagnostics và edge overlay.

## 34.10. Repository tests

Dùng fake/mock data source:

- Network success/cache save.
- Network failure/cache fallback.
- Expired cache.
- Graph version mismatch.
- Database error mapping.

## 34.11. Controller tests

- Initial state.
- Select endpoints.
- Loading/success/failure.
- Cancel.
- Stale response không overwrite request mới.
- Controller disposed không cập nhật state.

## 34.12. Widget tests

- Material 3 theme applied.
- Point selector states.
- Algorithm chips.
- Result cards.
- Error/empty/loading view.
- 200% text scale.
- Light/dark golden nếu team dùng golden tests.

## 34.13. Integration tests

Flow chính:

1. Mở app.
2. Load demo graph.
3. Chọn A/B bằng fixture map action hoặc test hook.
4. Chọn algorithms.
5. Chạy benchmark simulated traffic.
6. Xem result.
7. Save.
8. Mở history.
9. Export.

## 34.14. Performance tests

- Graph load duration.
- Routing durations 100 route pairs.
- Peak memory bằng DevTools/profile.
- UI frame timing khi benchmark.
- Traffic decode/match time.

---

## 35. DATABASE VÀ DATA MIGRATION TEST

- Tạo DB version 1 fixture.
- Migrate lên version mới.
- Dữ liệu benchmark còn nguyên.
- Foreign key cascade hoạt động.
- Export sau migration vẫn đúng.

---

## 36. OBSERVABILITY VÀ DEBUG TOOLS

### 36.1. Structured logs

```dart
final class LogEvent {
  const LogEvent({
    required this.name,
    required this.level,
    required this.timestamp,
    required this.attributes,
  });

  final String name;
  final LogLevel level;
  final DateTime timestamp;
  final Map<String, Object?> attributes;
}
```

Event names:

- `graph_load_started`.
- `graph_load_completed`.
- `traffic_fetch_started`.
- `traffic_tile_decoded`.
- `traffic_snapshot_applied`.
- `route_started`.
- `route_completed`.
- `benchmark_completed`.
- `worker_crashed`.

### 36.2. Developer diagnostics screen

Chỉ dev/debug:

- App/Flutter/package versions.
- Active graph info.
- Worker status.
- Graph memory estimate.
- Traffic snapshot metrics.
- Cache stats.
- API endpoint host, không key.
- Last failures.
- Toggle matching visualization.

---

## 37. CODING STANDARDS

### 37.1. Dart

- Bật strict analysis hợp lý.
- Dùng `final` mặc định.
- Dùng `const` khi có thể.
- Tránh `dynamic`.
- Không dùng `late` nếu constructor có thể cung cấp.
- Public API có doc comment khi hành vi không hiển nhiên.
- Method nên ngắn và một mức abstraction.
- Không tạo `CommonUtils`, `HelperUtils` chứa mọi hàm.

### 37.2. Immutability

- Domain model immutable.
- UI state immutable.
- Typed graph arrays chỉ worker sở hữu; không sửa trừ traffic overlay riêng.

### 37.3. Nullability

- Nullable chỉ khi domain thực sự cho phép thiếu.
- Không dùng `!` để bỏ qua lỗi lifecycle trừ trường hợp đã được assert rõ.

### 37.4. Async

- Không `unawaited` trừ khi có lý do và error handler.
- Repository trả `Future<Result<T>>`.
- Không bắt exception chung mà mất stack trace.

### 37.5. Presentation

- Widget file nên dưới khoảng 250–300 dòng; tách component có ý nghĩa.
- Không tách mọi `Padding` thành widget riêng.
- Không truy cập repository từ widget.
- Không hiển thị raw enum name; dùng mapper/localization.

### 37.6. Tests

- Arrange/Act/Assert rõ.
- Tên test mô tả behavior.
- Không phụ thuộc network thật trong unit test.
- Fixture binary nhỏ commit trong `test/fixtures`.

---

## 38. LOCALIZATION

Không hardcode chuỗi UI trong widget. Dùng ARB hoặc GetX translations; ưu tiên Flutter localization chuẩn kết hợp GetX navigation/state.

Keys ví dụ:

```text
appName
mapTab
resultsTab
regionsTab
settingsTab
selectStartPoint
selectDestination
compareAlgorithms
trafficLive
trafficCached
trafficFallback
routeNotFound
regionOutOfBounds
```

Format:

- Khoảng cách < 1 km → mét.
- >= 1 km → km với 1 chữ số thập phân.
- ETA → giờ/phút.
- Computation < 1 ms → µs; còn lại ms.
- Dùng locale cho number/date.

---

## 39. CSV/JSON EXPORT

### 39.1. CSV columns

```text
report_id
created_at
region_id
graph_version
source_lat
source_lon
destination_lat
destination_lon
cost_mode
traffic_source
traffic_snapshot_at
algorithm
sample_index
core_duration_us
round_trip_duration_us
visited_nodes
relaxed_edges
queue_pushes
queue_pops
distance_m
eta_s
total_cost
path_node_count
was_found
```

- UTF-8.
- Có header.
- Escape quote/comma/newline đúng RFC CSV thông thường.

### 39.2. JSON

Bao gồm:

- App version.
- Device summary tùy privacy.
- Graph metadata.
- Traffic metadata.
- Config.
- Samples.
- Representative path tùy setting.

Không export API key hoặc full log.

---

## 40. APP CONFIG EXAMPLE

```json
{
  "appName": "RouteLab",
  "defaultLocale": "vi",
  "map": {
    "styleUrl": "${MAP_STYLE_URL}",
    "initialLatitude": 21.0285,
    "initialLongitude": 105.8542,
    "initialZoom": 12.0,
    "minZoom": 5.0,
    "maxZoom": 20.0
  },
  "routing": {
    "defaultCostMode": "trafficTravelTime",
    "defaultAlgorithms": [
      "dijkstra",
      "aStar",
      "bidirectionalDijkstra",
      "bidirectionalAStar"
    ],
    "warmupRuns": 1,
    "measuredRuns": 7,
    "snapMaxDistanceMeters": 100,
    "trafficCorridorPaddingMeters": 3000
  },
  "traffic": {
    "provider": "tomtom",
    "enabled": true,
    "vectorTileZoom": 14,
    "cacheMaxAgeMinutes": 5,
    "minimumMatchScore": 0.65,
    "maximumMatchDistanceMeters": 30
  }
}
```

Config loader phải hỗ trợ override bằng build-time values, không nội suy secret trực tiếp từ asset JSON release.

---

## 41. IMPLEMENTATION ROADMAP CHO LLM

LLM phải thực hiện đúng thứ tự để luôn có app chạy được.

### Milestone 0 — Project foundation

Deliverables:

- Flutter project build Android.
- `GetMaterialApp`.
- App routes/bindings.
- Material 3 light/dark theme.
- Design tokens.
- Responsive shell với 4 destinations.
- Localization skeleton.
- Core Result/Failure.

Acceptance:

- `flutter analyze` không có lỗi.
- Theme không gradient.
- Chuyển light/dark hoạt động.
- NavigationBar/NavigationRail đúng breakpoint.
- Không có business logic trong Widget.

### Milestone 1 — Map foundation

Deliverables:

- MapLibre render từ style URL config.
- Map controls Material 3.
- Attribution.
- Point selector card.
- Long press tạo marker A/B chưa snap graph.
- Location permission flow.

Acceptance:

- Map pan/zoom mượt.
- Marker A/B hiển thị và kéo được.
- Không hardcode style URL trong page.
- Map controller state không mất khi đổi tab.

### Milestone 2 — Demo graph + worker

Deliverables:

- Định dạng `.rtgraph` v1.
- Fixture graph nhỏ.
- GraphBinaryReader.
- CsrRoutingGraph.
- SpatialGridIndex.
- RoutingWorkerClient/Worker.
- Load graph trong isolate.
- Snap A/B vào node.

Acceptance:

- Main isolate không parse graph.
- Graph invalid trả typed failure.
- Snap result có distance.
- Worker restart/error state xử lý được.

### Milestone 3 — Dijkstra

Deliverables:

- MinHeap.
- EdgeWeightProvider distance/free-flow.
- Dijkstra.
- Path reconstruction.
- Route drawing.
- Unit tests.

Acceptance:

- Fixture shortest path đúng.
- Directed/no path/source=target pass.
- UI responsive khi routing.
- Metrics đầy đủ.

### Milestone 4 — A* và benchmark

Deliverables:

- Haversine heuristic.
- A*.
- Benchmark runner warm-up/measured runs.
- Median/p95.
- Result cards và chart.
- Save history SQLite.

Acceptance:

- A* cost bằng Dijkstra.
- Benchmark sequential.
- Cùng graph/source/target/traffic snapshot.
- History mở lại được.

### Milestone 5 — Bidirectional Dijkstra

Deliverables:

- Reverse CSR.
- Bidirectional Dijkstra.
- Correct stop condition.
- Equivalence tests.

Acceptance:

- Cost bằng Dijkstra trên fixture/random pairs.
- Reconstruct path đúng hướng.

### Milestone 6 — Simulated traffic

Deliverables:

- Traffic overlay typed arrays.
- Deterministic simulation.
- Distance/free-flow/traffic cost modes.
- Traffic legend.
- Closure simulation.

Acceptance:

- Cùng seed → cùng overlay.
- Route thay đổi khi congestion/closure phù hợp.
- Report ghi “simulated”.

### Milestone 7 — Traffic Flow Segment debug integration

Deliverables:

- TomTom provider config.
- Dio safe logging.
- Flow Segment API model/mapper.
- Query nearest point for debug.
- Traffic detail bottom sheet.

Acceptance:

- Key không log.
- Error 401/403/429 map đúng.
- Response parse có test fixture.

### Milestone 8 — Vector traffic tiles

Deliverables:

- Tile math.
- TrafficTileDecoder.
- Tile cache.
- Bbox → tile requests.
- Geometry conversion.

Acceptance:

- Decode fixture đúng.
- Cache policy đúng.
- Cancel stale request.
- Không request quá giới hạn cấu hình.

### Milestone 9 — Traffic map matching

Deliverables:

- Edge spatial candidate index.
- Distance/direction/category score.
- Continuity bonus.
- Snapshot quality metrics.
- Apply overlay to worker.
- Debug visualization.

Acceptance:

- Parallel opposite roads fixture match đúng hướng.
- Match diagnostics.
- Snapshot immutable khi benchmark.

### Milestone 10 — Bidirectional A* / ALT

Deliverables:

- Algorithm experimental.
- Proof/test methodology.
- Landmark sections nếu ALT.
- UI label experimental khi chưa đủ confidence.

Acceptance:

- Equality với Dijkstra trên test corpus.
- Không gắn optimal nếu chưa pass.

### Milestone 11 — Region download/update

Deliverables:

- Region manifest.
- Download progress.
- `.part` file.
- SHA-256.
- Atomic activation.
- Data page.

Acceptance:

- Interrupted download không phá graph active.
- Wrong checksum bị reject.
- Đổi region reload worker an toàn.

### Milestone 12 — Polish/release

Deliverables:

- Accessibility.
- Localization đầy đủ.
- Export CSV/JSON.
- Dev diagnostics.
- Performance profile.
- Privacy/about/licenses.

Acceptance:

- Analyze/test/build pass.
- Không gradient.
- Material 3 audit pass.
- API key không nằm trong repository.
- OSM/provider attribution luôn có.

---

## 42. DEFINITION OF DONE TOÀN DỰ ÁN

Một phiên bản được coi là hoàn thành khi:

### Functionality

- Người dùng chọn A/B.
- App snap A/B vào graph active.
- App chạy ít nhất 4 algorithm on-device.
- App hiển thị route và metrics.
- App benchmark nhiều run tuần tự.
- App lưu và export report.
- App dùng simulated traffic và có adapter traffic thật.
- App fallback khi offline.

### Architecture

- Domain không import Flutter/GetX/Dio/SQLite/MapLibre.
- Routing engine không phụ thuộc UI.
- Worker isolate load graph một lần.
- Controller không chứa algorithm.
- Repository/DataSource boundary rõ.
- Feature binding không tạo dependency vòng.

### UI/UX

- Material 3.
- Không gradient.
- Light/dark.
- Responsive.
- Touch target ≥ 48.
- Text scale 200% dùng được.
- Loading/error/empty states đầy đủ.
- Traffic/algorithm không chỉ phân biệt bằng màu.

### Correctness

- A*/bidirectional results bằng Dijkstra theo cost.
- Traffic snapshot consistency.
- Closed edge không được route qua.
- Directed graph đúng.
- Graph checksum/version verify.

### Performance

- UI không freeze khi load/route.
- Không object-per-edge.
- Không benchmark parallel.
- Có metrics core và round trip.
- Memory/profile được ghi lại trên thiết bị test.

### Security/compliance

- Secret không commit.
- Safe log.
- Attribution.
- Open-source licenses.
- Không phụ thuộc public OSM tile server production trái policy.

---

## 43. CHECKLIST REVIEW PULL REQUEST

### Architecture

- [ ] File nằm đúng feature/layer.
- [ ] Domain không phụ thuộc framework.
- [ ] Dependency được inject qua constructor.
- [ ] Không dùng `Get.find()` trong domain/data core logic.
- [ ] Không thêm service global không cần thiết.

### State

- [ ] Controller chỉ điều phối use case.
- [ ] Async stale response được xử lý.
- [ ] Loading/failure/success rõ.
- [ ] `Obx` không bọc phạm vi quá lớn.

### UI

- [ ] Dùng Material 3 component.
- [ ] Không gradient.
- [ ] Không hardcode màu ngoài design system.
- [ ] Spacing/radius theo token.
- [ ] Tooltip/semantics cho icon button.
- [ ] Light/dark đều kiểm tra.

### Routing

- [ ] Không chạy main isolate.
- [ ] Cùng snapshot cho benchmark.
- [ ] Metrics đúng boundary.
- [ ] Test equivalence với Dijkstra.
- [ ] Directed/reverse edge đúng.

### Traffic

- [ ] Không log key.
- [ ] Cache/TTL đúng.
- [ ] Match score có test.
- [ ] Fallback được ghi rõ.
- [ ] Quota/rate limit được tôn trọng.

### Data

- [ ] File checksum/version.
- [ ] SQLite migration.
- [ ] Không destructive update.
- [ ] Export không chứa secret.

### Quality

- [ ] `flutter analyze` pass.
- [ ] Unit/widget tests pass.
- [ ] Build Android debug pass.
- [ ] Không TODO ở core path.

---

## 44. CÁC QUYẾT ĐỊNH KIẾN TRÚC QUAN TRỌNG

### ADR-001 — Routing on-device

**Decision:** Mọi route query và benchmark chạy trong mobile routing isolate.  
**Reason:** Đúng mục tiêu nghiên cứu, không phụ thuộc backend, đo trực tiếp hiệu năng thiết bị.  
**Consequence:** Phải tối ưu graph representation và quản lý region packs.

### ADR-002 — Preprocessed OSM graph

**Decision:** Preprocess OSM ngoài runtime mobile.  
**Reason:** `.osm.pbf` quá phức tạp và chứa nhiều dữ liệu không cần routing; parse startup gây tốn RAM/CPU.  
**Consequence:** Cần tool build graph và versioned binary format.

### ADR-003 — CSR typed arrays

**Decision:** Graph dùng CSR và typed arrays.  
**Reason:** Giảm object allocation, tăng locality, dễ serialize.  
**Consequence:** Code ít hướng đối tượng hơn nhưng phù hợp performance.

### ADR-004 — GetX chỉ presentation/composition

**Decision:** GetX quản lý UI state, route, DI; không đi vào domain/engine.  
**Reason:** Giữ testability và tránh framework coupling.  
**Consequence:** Cần binding/mapper rõ.

### ADR-005 — MapLibre adapter

**Decision:** Dùng `maplibre_gl`, bọc sau adapter.  
**Reason:** Hiển thị bản đồ mở và tránh phụ thuộc Google Maps Platform.  
**Consequence:** Tile/style provider và attribution phải tự cấu hình.

### ADR-006 — Immutable traffic snapshot

**Decision:** Traffic overlay immutable trong một benchmark report.  
**Reason:** So sánh công bằng.  
**Consequence:** Update traffic tạo snapshot mới.

### ADR-007 — Dijkstra làm correctness oracle

**Decision:** Dijkstra là baseline cho trọng số không âm.  
**Reason:** Dễ kiểm chứng và bảo đảm optimal.  
**Consequence:** Algorithm khác bị đánh dấu invalid nếu cost lệch.

---

## 45. RISKS VÀ PHƯƠNG ÁN GIẢM THIỂU

| Risk | Tác động | Giảm thiểu |
|---|---|---|
| Graph quá lớn | OOM, load chậm | Chia region, CSR, bỏ metadata thừa |
| UI freeze | UX xấu | Worker isolate sống lâu dài |
| Traffic không map đúng OSM | Route sai | Direction/distance/category scoring, diagnostics |
| API quota hết | Không có live traffic | Cache, vector tiles, free-flow fallback |
| API key bị trích xuất | Lạm dụng quota | Restrict, quota, rotate, optional proxy |
| Algorithm benchmark không công bằng | Kết luận sai | Same snapshot, sequential, warm-up, median/p95 |
| A* heuristic overestimate | Mất optimal | Max speed upper bound, equivalence tests |
| Bidirectional stop sai | Route suboptimal | Correct condition, random corpus tests |
| Public tile server block | Mất nền bản đồ | Provider có SLA hoặc self-host; policy compliance |
| OSM data thiếu/sai | Route bất hợp lý | Region version, diagnostics, update pipeline |
| Turn restriction chưa có | Route rẽ sai | Ghi giới hạn, edge-based phase 2 |
| Mobile thermal throttling | Timing dao động | Multiple runs, report device/order, cooldown guidance |

---

## 46. GỢI Ý GIAO DIỆN CHI TIẾT CHO LLM

### 46.1. Map point selector

```dart
class RoutePointSelectorCard extends StatelessWidget {
  const RoutePointSelectorCard({
    required this.start,
    required this.destination,
    required this.onStartTap,
    required this.onDestinationTap,
    required this.onSwap,
    required this.onClear,
    super.key,
  });

  final RouteEndpointUi? start;
  final RouteEndpointUi? destination;
  final VoidCallback onStartTap;
  final VoidCallback onDestinationTap;
  final VoidCallback onSwap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  RouteEndpointRow(/* A */),
                  Divider(color: scheme.outlineVariant),
                  RouteEndpointRow(/* B */),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  tooltip: 'Đổi điểm',
                  onPressed: onSwap,
                  icon: const Icon(Icons.swap_vert),
                ),
                IconButton(
                  tooltip: 'Xóa điểm',
                  onPressed: onClear,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

Code thực tế phải xử lý disabled/semantics, đoạn trên chỉ là skeleton.

### 46.2. Algorithm chip mapper

```dart
extension RoutingAlgorithmUiX on RoutingAlgorithmType {
  String label() => switch (this) {
        RoutingAlgorithmType.dijkstra => 'Dijkstra',
        RoutingAlgorithmType.aStar => 'A*',
        RoutingAlgorithmType.bidirectionalDijkstra => 'Dijkstra hai chiều',
        RoutingAlgorithmType.bidirectionalAStar => 'A* hai chiều',
        RoutingAlgorithmType.alt => 'ALT',
      };

  IconData icon() => switch (this) {
        RoutingAlgorithmType.dijkstra => Icons.hub_outlined,
        RoutingAlgorithmType.aStar => Icons.auto_awesome_outlined,
        RoutingAlgorithmType.bidirectionalDijkstra => Icons.sync_alt,
        RoutingAlgorithmType.bidirectionalAStar => Icons.compare_arrows,
        RoutingAlgorithmType.alt => Icons.landscape_outlined,
      };
}
```

UI mapper nằm presentation, không đặt `IconData` trong domain enum.

### 46.3. Result formatting

```dart
String formatComputationTime(int microseconds) {
  if (microseconds < 1000) return '$microseconds µs';
  final milliseconds = microseconds / 1000;
  if (milliseconds < 1000) return '${milliseconds.toStringAsFixed(1)} ms';
  return '${(milliseconds / 1000).toStringAsFixed(2)} s';
}
```

Formatter nên được test và localization-aware.

---

## 47. SOURCE DATA BUILD TOOL

`tools/osm_graph_builder` không chạy trong app nhưng là phần của hệ thống.

### 47.1. Input

- OSM `.pbf`.
- Region polygon/bbox.
- Vehicle profile config.
- Graph format version.
- Landmark config optional.

### 47.2. Output

- `.rtgraph`.
- `manifest.json`.
- Build report:
  - input timestamp.
  - node/way counts.
  - included/excluded ways.
  - graph node/edge counts.
  - invalid tags count.
  - isolated component stats.
  - output size/checksum.

### 47.3. Connectivity cleanup

- Có thể giữ largest connected component cho car routing hoặc đánh dấu components.
- Không tự xóa island hợp lệ như khu vực qua phà nếu profile sau này hỗ trợ.
- MVP city graph có thể chọn largest drivable component và ghi rõ.

### 47.4. Deterministic build

Cùng input/config phải tạo output logically identical và checksum ổn định nếu serialization deterministic.

### 47.5. Builder tests

- Oneway.
- Reverse oneway.
- Roundabout.
- Access overrides.
- Maxspeed mph.
- Parallel ways.
- Invalid tags.

---

## 48. NGUYÊN TẮC NGHIÊN CỨU VÀ DIỄN GIẢI KẾT QUẢ

- “Nhanh nhất” chỉ áp dụng cho dataset, graph, traffic snapshot và thiết bị được đo.
- Không kết luận A* luôn nhanh hơn bidirectional A* hoặc ngược lại.
- Computation time không đồng nghĩa route tốt hơn.
- Route optimal theo cost mode có thể dài hơn về distance nhưng nhanh hơn về ETA.
- Preprocessing-based algorithm như ALT phải báo preprocessing/storage cost riêng.
- Traffic data có confidence và map matching error; report phải chứa quality metadata.
- Khi không có turn restrictions, phải ghi limitation trong báo cáo.
- Benchmark debug mode không đại diện release performance; chạy profile/release build cho số liệu chính.

---

## 49. OFFICIAL REFERENCES VÀ LICENSE NOTES

LLM nên ưu tiên tài liệu chính thức sau khi API/version thay đổi:

- Flutter Material design: https://docs.flutter.dev/ui/design/material
- Flutter themes: https://docs.flutter.dev/cookbook/design/themes
- Flutter isolates/performance: https://docs.flutter.dev/perf/isolates
- GetX package: https://pub.dev/packages/get
- MapLibre project: https://maplibre.org/
- `maplibre_gl`: https://pub.dev/packages/maplibre_gl
- TomTom Traffic Flow Segment Data: https://developer.tomtom.com/traffic-api/documentation/tomtom-maps/v1/traffic-flow/flow-segment-data
- TomTom Vector Flow Tiles: https://developer.tomtom.com/traffic-api/documentation/tomtom-maps/v1/traffic-flow/vector-flow-tiles
- TomTom terms/attribution: https://developer.tomtom.com/terms-and-conditions
- OpenStreetMap copyright/attribution: https://www.openstreetmap.org/copyright
- OSM tile usage policy: https://operations.osmfoundation.org/policies/tiles/
- OSM data extracts: https://download.geofabrik.de/asia/vietnam.html

### License requirements

- OSM-derived data phải có attribution theo ODbL/OSMF guidance.
- Basemap tile provider có thể có attribution bổ sung.
- Traffic provider có thể yêu cầu copyright/logo attribution riêng.
- Không suy diễn rằng “free tier” đồng nghĩa được phép cache, redistribute hoặc dùng không giới hạn.
- Trước khi phát hành production, review terms tại thời điểm phát hành.

---

## 50. FINAL INSTRUCTION TO CODING AGENT

Khi được yêu cầu “triển khai RouteLab”, coding agent phải:

1. Đọc tài liệu này.
2. Kiểm tra repository hiện tại và milestone đã hoàn thành.
3. Chỉ triển khai milestone tiếp theo hoặc scope được yêu cầu.
4. Không đổi GetX, MapLibre, Material 3 hoặc routing-on-device.
5. Không đưa routing lên backend.
6. Không parse OSM PBF trong runtime mobile.
7. Không viết thuật toán trong controller/widget.
8. Không dùng gradient.
9. Không dùng màu ngoài design system.
10. Chạy analyze/test/build và báo rõ phần chưa hoàn thành.
11. Khi cần giả lập dependency chưa có, dùng interface/fake rõ ràng, không hardcode data vào production path.
12. Khi phát hiện điểm không chắc chắn về API package, đọc API của version đã lock trước khi code.
13. Với algorithm correctness, ưu tiên đúng trước nhanh; chỉ tối ưu sau khi tests pass.
14. Với benchmark, ưu tiên công bằng và tái lập trước số liệu đẹp.
15. Mọi thay đổi format graph phải tăng version và cập nhật migration/compatibility logic.

---

# PHỤ LỤC A — LUỒNG NGHIỆP VỤ CHÍNH

```text
User mở app
  ↓
Bootstrap load active graph trong routing worker
  ↓
User chọn điểm A và B
  ↓
App snap A/B vào graph
  ↓
User chọn cost mode và algorithms
  ↓
Nếu traffic mode:
  ├── Tải/cached traffic tiles
  ├── Decode segments
  ├── Match segments sang OSM directed edges
  └── Tạo immutable traffic snapshot
  ↓
Gửi snapshot vào worker
  ↓
Warm-up và benchmark algorithms tuần tự
  ↓
Kiểm tra route cost consistency
  ↓
Trả report về main isolate
  ↓
Vẽ route + hiển thị result cards/chart
  ↓
Tùy chọn lưu SQLite / xuất CSV-JSON
```

# PHỤ LỤC B — TRẠNG THÁI ROUTING UI

```text
Idle
  ├── thiếu A/B → SelectingPoints
  └── đủ A/B → Ready

Ready
  ├── refresh traffic → PreparingTraffic
  └── run free-flow → Benchmarking

PreparingTraffic
  ├── success → ApplyingSnapshot
  ├── failure + fallback → BenchmarkingFallback
  └── failure no fallback → Failure

ApplyingSnapshot
  ├── success → Benchmarking
  └── failure → Failure

Benchmarking
  ├── progress
  ├── cancel → Cancelled
  ├── failure → Failure
  └── success → Success

Success
  ├── select route
  ├── sort
  ├── save/export
  └── run again
```

# PHỤ LỤC C — TÓM TẮT DESIGN TOKENS

```text
Brand seed: #00A66D
Primary light: #006C4C
Primary dark: #6FDBAA
Surface light: #F7FBF7
Surface dark: #101512
Error: #BA1A1A

Spacing: 4, 8, 12, 16, 20, 24, 32, 40, 48
Radius: 8, 12, 16, 24, full
Motion: 120ms, 200ms, 300ms, map 500ms
Minimum touch target: 48dp
No gradients
Material 3 only
```

# PHỤ LỤC D — RELEASE READINESS

```text
[ ] Release build benchmarked on target Android device
[ ] All routing equivalence tests pass
[ ] Traffic attribution visible
[ ] OSM attribution visible
[ ] API keys restricted and not in Git
[ ] Region graph checksum verified
[ ] Privacy/about/licenses complete
[ ] Light/dark and 200% text scale checked
[ ] No deprecated Material 2 components
[ ] No gradients
[ ] No routing work on main isolate
[ ] CSV/JSON export validated
[ ] Offline fallback verified
[ ] 429/quota error UX verified
[ ] Worker crash recovery verified
[ ] Database migration tests pass
```


# PHỤ LỤC E — CÁC MODEL HỖ TRỢ CÒN LẠI

Các kiểu dưới đây hoàn thiện contract để coding agent không phải tự đoán shape dữ liệu.

## E.1. GraphInfo

```dart
final class GraphInfo {
  const GraphInfo({
    required this.regionId,
    required this.graphVersion,
    required this.graphFormatVersion,
    required this.nodeCount,
    required this.edgeCount,
    required this.bounds,
    required this.loadedBytes,
    required this.maxSpeedKph,
    required this.hasReverseGraph,
    required this.hasLandmarks,
    required this.hasTurnRestrictions,
    required this.loadedAt,
  });

  final String regionId;
  final String graphVersion;
  final int graphFormatVersion;
  final int nodeCount;
  final int edgeCount;
  final GeoBounds bounds;
  final int loadedBytes;
  final double maxSpeedKph;
  final bool hasReverseGraph;
  final bool hasLandmarks;
  final bool hasTurnRestrictions;
  final DateTime loadedAt;
}
```

## E.2. TrafficSnapshotData

Đây là payload kỹ thuật giữa traffic repository và routing worker, không phải UI entity.

```dart
final class TrafficSnapshotData {
  const TrafficSnapshotData({
    required this.metadata,
    required this.speedDeciKph,
    required this.confidenceByte,
    required this.flags,
  });

  final TrafficSnapshot metadata;
  final Uint16List speedDeciKph;
  final Uint8List confidenceByte;
  final Uint8List flags;

  int get edgeCount => speedDeciKph.length;
}
```

Validation trước khi gửi worker:

- Ba arrays có cùng length.
- Length bằng graph edge count.
- Graph version của snapshot bằng graph đang active.
- Closed flag có precedence so với speed.

## E.3. BenchmarkReport

```dart
final class BenchmarkReport {
  const BenchmarkReport({
    required this.id,
    required this.createdAt,
    required this.regionId,
    required this.graphInfo,
    required this.source,
    required this.destination,
    required this.configuration,
    required this.trafficSnapshot,
    required this.results,
    required this.algorithmExecutionOrder,
    required this.isValid,
    required this.validationMessages,
  });

  final String id;
  final DateTime createdAt;
  final String regionId;
  final GraphInfo graphInfo;
  final RouteEndpoint source;
  final RouteEndpoint destination;
  final BenchmarkConfiguration configuration;
  final TrafficSnapshot? trafficSnapshot;
  final List<AlgorithmBenchmarkResult> results;
  final List<RoutingAlgorithmType> algorithmExecutionOrder;
  final bool isValid;
  final List<String> validationMessages;
}
```

## E.4. BenchmarkSummary và Filter

```dart
final class BenchmarkSummary {
  const BenchmarkSummary({
    required this.id,
    required this.createdAt,
    required this.regionId,
    required this.costMode,
    required this.trafficSource,
    required this.algorithmCount,
    required this.fastestAlgorithm,
    required this.fastestMedianMicroseconds,
  });

  final String id;
  final DateTime createdAt;
  final String regionId;
  final RoutingCostMode costMode;
  final String trafficSource;
  final int algorithmCount;
  final RoutingAlgorithmType fastestAlgorithm;
  final int fastestMedianMicroseconds;
}

final class BenchmarkFilter {
  const BenchmarkFilter({
    this.regionId,
    this.algorithm,
    this.costMode,
    this.from,
    this.to,
    this.limit = 50,
    this.offset = 0,
  });

  final String? regionId;
  final RoutingAlgorithmType? algorithm;
  final RoutingCostMode? costMode;
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final int offset;
}
```

## E.5. RegionPack

```dart
enum RegionInstallStatus {
  notInstalled,
  downloading,
  installed,
  updateAvailable,
  corrupted,
}

final class RegionPack {
  const RegionPack({
    required this.regionId,
    required this.displayName,
    required this.graphVersion,
    required this.graphFormatVersion,
    required this.bounds,
    required this.downloadBytes,
    required this.installedBytes,
    required this.status,
    required this.isActive,
    required this.sourceTimestamp,
    this.localFilePath,
  });

  final String regionId;
  final String displayName;
  final String graphVersion;
  final int graphFormatVersion;
  final GeoBounds bounds;
  final int downloadBytes;
  final int installedBytes;
  final RegionInstallStatus status;
  final bool isActive;
  final DateTime sourceTimestamp;
  final String? localFilePath;
}
```

## E.6. Routing worker status

```dart
sealed class RoutingWorkerStatus {
  const RoutingWorkerStatus();
}

final class WorkerStarting extends RoutingWorkerStatus {
  const WorkerStarting();
}

final class WorkerLoadingGraph extends RoutingWorkerStatus {
  const WorkerLoadingGraph({required this.regionId, this.progress});
  final String regionId;
  final double? progress;
}

final class WorkerReady extends RoutingWorkerStatus {
  const WorkerReady(this.graphInfo);
  final GraphInfo graphInfo;
}

final class WorkerBusy extends RoutingWorkerStatus {
  const WorkerBusy({required this.operationId, required this.operationName});
  final String operationId;
  final String operationName;
}

final class WorkerFailed extends RoutingWorkerStatus {
  const WorkerFailed(this.failure);
  final Failure failure;
}
```

## E.7. Device summary cho nghiên cứu

Không thu thập identifier cá nhân. Chỉ lưu thông tin kỹ thuật cần giải thích benchmark:

```dart
final class BenchmarkDeviceSummary {
  const BenchmarkDeviceSummary({
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.logicalProcessorCount,
    required this.appBuildMode,
    required this.appVersion,
  });

  final String platform;
  final String osVersion;
  final String deviceModel;
  final int logicalProcessorCount;
  final String appBuildMode;
  final String appVersion;
}
```

Không lưu serial, advertising ID, IMEI hoặc account identity.

---

**Kết thúc tài liệu.**
