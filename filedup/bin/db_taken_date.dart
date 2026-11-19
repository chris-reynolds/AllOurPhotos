import 'dart:core';
import 'dart:io';
//import 'package:filedup/filedup.dart' as filedup;
//import 'package:path/path.dart' as pt;
import 'package:mysql1/mysql1.dart';
import 'package:exif/exif.dart';

//import 'filedup.dart';

MySqlConnection dbConn2;

void main(List<String> arguments) async {
  int todo;
  try {
    print('Start of get taken dates');
    await dbConnect();
    var result = await dbConn2.query(
        'select id,fname,fdirectory from fred where lcase(fname) like "%.jpg" and ftaken is null');
    todo = result.length;
    for (var row in result) {
      int rowId = row['id'];
      String fname =
          '/media/chris/archive4T/' + row['fdirectory'] + '/' + row['fname'];
      try {
        DateTime takenDate = await loadTakenDate(fname);
        if (takenDate != null) {
          await dbConn2
              .query('update fred set ftaken=? where id=?', [takenDate, rowId]);
          //print('result = $result');
        }
      } catch (e) {
        stderr.writeln('$rowId\t$fname\t$e');
      }
      if (--todo % 100 == 0) print('$todo');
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
  await dbConn2.query('select count(*) from fred');
  //print('No of rows at start = ${qry}');
} // of dbConnect

Future<DateTime> loadTakenDate(String path) async {
  final fileBytes = File(path).readAsBytesSync();
  final exif = await readExifFromBytes(fileBytes);

  if (exif.isEmpty) {
//    print("No EXIF information found");
    return null;
  }
  String strDate =
      (exif['Image DateTimeOriginal'] ?? exif['Image DateTime']).toString();
  if (strDate == "null")
    return null;
  else
    return dateFromExifDate(strDate); // DateTime.now();
} // of takenDate

DateTime dateFromExifDate(String ed) {
  try {
    String temp =
        ed.substring(0, 4) + '-' + ed.substring(5, 7) + '-' + ed.substring(8);
    var res = DateTime.parse(temp).toUtc();
    return res;
  } catch (e) {
    throw 'Failed to parse <$ed> $e';
  }
}
