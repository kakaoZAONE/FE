import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'picked_image.dart';

Future<List<PickedImage>> pickImages({bool multiple = true}) async {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/jpeg,image/png'
    ..multiple = multiple;

  final completer = Completer<List<PickedImage>>();
  input.onchange = ((web.Event _) {
    final files = input.files;
    if (files == null) {
      completer.complete(const []);
      return;
    }
    _read(files).then(completer.complete, onError: completer.completeError);
  }).toJS;
  input.click();
  return completer.future;
}

/// 화면에 파일을 끌어다 놓으면 [onDrop]을 부른다. 돌려받은 함수로 해제한다.
void Function() listenImageDrops(void Function(List<PickedImage>) onDrop) {
  final over = ((web.Event e) {
    e.preventDefault();
  }).toJS;
  final drop = ((web.DragEvent e) {
    e.preventDefault();
    final files = e.dataTransfer?.files;
    if (files != null) _read(files).then(onDrop);
  }).toJS;
  web.document.addEventListener('dragover', over);
  web.document.addEventListener('drop', drop);
  return () {
    web.document.removeEventListener('dragover', over);
    web.document.removeEventListener('drop', drop);
  };
}

Future<List<PickedImage>> _read(web.FileList files) async {
  final result = <PickedImage>[];
  for (var i = 0; i < files.length; i++) {
    final file = files.item(i);
    if (file == null) continue;
    final buffer = await file.arrayBuffer().toDart;
    result.add(
      PickedImage(
        name: file.name,
        bytes: buffer.toDart.asUint8List(),
        mimeType: file.type,
      ),
    );
  }
  return result;
}
