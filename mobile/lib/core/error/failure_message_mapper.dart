import 'failure.dart';

final class FailureMessage {
  const FailureMessage({required this.title, required this.message});

  final String title;
  final String message;
}

abstract final class FailureMessageMapper {
  static FailureMessage map(Failure failure) {
    return switch (failure) {
      GraphNotLoadedFailure() => const FailureMessage(
        title: 'Dữ liệu đường chưa sẵn sàng',
        message: 'Vui lòng chờ graph được tải xong rồi thử lại.',
      ),
      PointOutsideRegionFailure() => const FailureMessage(
        title: 'Điểm nằm ngoài dữ liệu đường',
        message:
            'Hãy chọn một điểm trong vùng OSM trung tâm Hà Nội đã preload.',
      ),
      RouteNotFoundFailure() => const FailureMessage(
        title: 'Không tìm thấy tuyến',
        message: 'Graph OSM hiện tại không có đường nối hai điểm đã chọn.',
      ),
      WorkerFailure() => const FailureMessage(
        title: 'Routing worker gặp lỗi',
        message: 'Không thể hoàn tất phép đo trong isolate.',
      ),
      UnknownFailure() => const FailureMessage(
        title: 'Có lỗi xảy ra',
        message: 'RouteLab chưa thể hoàn tất thao tác này.',
      ),
    };
  }
}
