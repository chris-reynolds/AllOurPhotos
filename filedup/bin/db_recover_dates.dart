import 'dart:core';
import 'dart:io';
//import 'package:filedup/filedup.dart' as filedup;
//import 'package:path/path.dart' as pt;
import 'package:mysql1/mysql1.dart';

//import 'filedup.dart';

MySqlConnection dbConn2;

void main(List<String> arguments) async {
  int todo;
  try {
    print('Start of recover modified dates');
    await dbConnect();
    Results result = await dbConn2?.query(
        'select id,fname,fdirectory,fdate from fred where lcase(fname) like "%.jpg" and ftaken = fdate');
    todo = result?.length ?? 0;
    for (var row in result) {
      int rowId = row['id'];
      DateTime takenDate = row['fdate'];
      String fname =
          '/media/chris/archive4T/${row["fdirectory"]}/${row["fname"]}';
      try {
        var lastModified = File(fname).lastModifiedSync().toUtc();
        int diff = lastModified.difference(takenDate).inSeconds.abs();
        if (diff > 2) {
          await dbConn2.query(
              'update fred set fdate=? where id=?', [lastModified, rowId]);
        }
      } catch (e) {
        stderr.writeln('$rowId\t$fname\t$e');
      }
      if (--todo % 100 == 0) {
        print('$todo');
      }
    }
    print('Completed: ${result.length}');
  } catch (e, s) {
    print('Exception $e\n$s');
  }
}

Future<void> dbConnect() async {
  var settings = ConnectionSettings(
      host: 'localhost',
      port: 3306,
      user: 'photos',
      password: String.fromEnvironment('mysql_photos'),
      db: 'allourphotos_dev');
  dbConn2 = await MySqlConnection.connect(settings);
  await dbConn2?.query('select count(*) from fred');
  //print('No of rows at start = ${qry}');
} // of dbConnect



