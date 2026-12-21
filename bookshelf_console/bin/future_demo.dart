import 'dart:async';

Future<String> slowTask(String name, int seconds) async {
  await Future.delayed(Duration(seconds: seconds));
  return 'Задача $name завершена';
}

Future<void> main() async {
  print(' Последовательно');
  final sw1 = Stopwatch()..start();
  print(await slowTask('A', 2));
  print(await slowTask('B', 2));
  print(await slowTask('C', 2));
  sw1.stop();
  print('Последовательно: ${sw1.elapsedMilliseconds} мс');

  print('\n Параллельно (Future.wait)');
  final sw2 = Stopwatch()..start();
  final results = await Future.wait([
    slowTask('A', 2),
    slowTask('B', 2),
    slowTask('C', 2),
  ]);
  print(results.join('\n'));
  sw2.stop();
  print('Параллельно: ${sw2.elapsedMilliseconds} мс');

  print('\n Future.any');
  final anyResult = await Future.any([
    slowTask('Быстрая', 1),
    slowTask('Медленная', 3),
  ]);
  print(anyResult);

  print('\n timeout');
  try {
    await slowTask('Долгая', 5).timeout(const Duration(seconds: 2));
  } on TimeoutException {
    print('Тайм-аут!');
  }

  print('\n Забытый await ');
  final sw3 = Stopwatch()..start();
  slowTask('Без await', 2);
  print('Прошло: ${sw3.elapsedMilliseconds} мс (ожидание не сработало)');
  await Future.delayed(const Duration(seconds: 3));
}
