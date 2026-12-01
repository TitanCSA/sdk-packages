import 'package:interceptor_keyboard_mouse_read/interceptor_keyboard_mouse_read.dart';

void main(List<String> arguments) {
  if (arguments.length != 1) {
    throw ArgumentError('Supply the absolute path to InterceptorReadC.dll.');
  }

  final read = Client.open(arguments.single);
  try {
    print('Observed endpoints: ${read.listDevices().length}');
  } finally {
    read.close();
  }
}
