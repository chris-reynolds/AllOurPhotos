import 'dart:core';
import 'dart:io';
import 'package:path/path.dart' as pt;
import 'package:mysql1/mysql1.dart';

MySqlConnection dbConn;
const int CACHE_SIZE = 1000;

List<List<Object>> cache = [];
String ymd(DateTime dt) => dt.toString();
void xmain(List<String> arguments) async {
  await dbConnect();
  if (arguments.isEmpty) {
    await mydir('.');
  } else {
    await mydir(arguments[0]);
  }
  print('Completed: ');
}

Future<void> mydir(String path) async {
  Directory dir = Directory(path);
  int sofar = 0;
  cache = [];
  await for (var fse in dir.list(recursive: true)) {
    try {
      if (FileSystemEntity.isFileSync(fse.path)) {
        var st = fse.statSync();
        sofar++;
        List<Object> newItem = [
          st.size,
          st.modified.toUtc(),
          pt.basename(fse.path),
          pt.dirname(fse.path)
        ];
        cache.add(newItem);
        if (sofar % CACHE_SIZE == 0) await writeCache(sofar);
      }
    } catch (e) {
      stderr.writeln('${fse.path}\t$e');
    }
  }
  if (cache.isNotEmpty) await writeCache(sofar);
  print('done ${dir.absolute} with filedup');
} // of my dir

void dbClose() {
  dbConn?.close();
} // of dbConnect

Future<void> dbConnect() async {
  var settings = ConnectionSettings(
      host: 'localhost',
      port: 3306,
      user: 'photos',
      password: String.fromEnvironment('mysql_photos'),
      db: 'allourphotos_dev');
  dbConn = await MySqlConnection.connect(settings);
  var qry = await dbConn.query('select count(*) from fred');
  print('No of rows at start = $qry');
} // of dbConnect

Future<void> writeCache(int sofar) async {
  print(sofar);
  await dbConn?.queryMulti(
      'insert into fred(fsize,fdate,fname,fdirectory) values(?,?,?,?);', cache);
  // });
  cache = [];
}
