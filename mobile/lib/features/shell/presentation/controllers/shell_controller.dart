import 'package:get/get.dart';

final class ShellController extends GetxController {
  final selectedIndex = 0.obs;

  void selectDestination(int index) {
    selectedIndex.value = index;
  }
}
