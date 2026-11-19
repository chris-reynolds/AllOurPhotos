import 'dart:core';
import 'dart:io';
import 'package:exif/exif.dart';
import 'package:filedup/ui.dart';
import 'package:mysql1/mysql1.dart';
import 'package:intl/intl.dart';

const String CURSOR_UP = '\u001b[1A';
const int EXACT_MATCH = 100;
const int NO_MATCH = 0;
const int SECONDS_MATCH = 60 * 60 + 1; // over one hour
final DateTime nullDate = DateTime(1900, 12, 25);
final DateFormat dateFormatter = DateFormat('yyyy-MM-dd H:m:s');
MySqlConnection dbConn2;

class FileItem {
  String path;
  DateTime takenDate;
  bool isFound = false;
  FileItem(this.path, this.takenDate);
  String get filename => path.split('/').last;
} // FileItem

List<FileItem> _items = [];
int _todo = 0;
List<String> actions = [];

Future<bool> isFoundInAOP(String filename, DateTime takenDate) async {
  String nospaceName = filename.replaceAll(' ', '_');
  String noparenName = filename.replaceAll('(', '_').replaceAll(')', '');
  String sql =
      'select count(*) from aopsnaps where (file_name=? or file_name=? or file_name=?) and taken_date between ? and ?';
  var startInterval =
      dateFormatter.format(takenDate.add(Duration(seconds: -SECONDS_MATCH)));
  var endInterval =
      dateFormatter.format(takenDate.add(Duration(seconds: SECONDS_MATCH)));
  var result = await dbConn2.query(
      sql, [filename, nospaceName, noparenName, startInterval, endInterval]);
  return (result.first[0] > 0);
}

buildList(String rootDir) async {
  if (!Directory(rootDir).existsSync()) throw '$rootDir does not exist';
  _items = [];
  var fseList = Directory(rootDir).listSync(recursive: true);
  for (var fse in fseList) {
    if (fse is File &&
        (fse.path.endsWith('.jpg') || fse.path.endsWith('.JPG'))) {
//      print('loading ${fse.path}');
      if (!fse.path.contains('shrink_') && !fse.path.endsWith('-001.JPG')) {
        var takenDate = await loadTakenDate(fse.path);
        if (takenDate == nullDate) takenDate = fse.statSync().modified;
        _items.add(FileItem(fse.path, takenDate));
//        print('loaded ${fse.path} with $takenDate');
        if (_items.length % (100) == 0) {
          Terminal.showCount(_items.length);
        }
      }
    }
  }
} // of buildList

processList(List<FileItem> entries) async {
  if (entries.isEmpty) return;
  for (FileItem entry in entries) {
    entry.isFound = await isFoundInAOP(entry.filename, entry.takenDate);
    if (entry.isFound) {
      _todo++;
      actions.add('rm ${entry.path}');
    } else
      print('Not found ${entry.path} at ${entry.takenDate}');
  }
  print('Found Total is $_todo');
  return;
} // processAndClearList

void main(List<String> arguments) async {
  _items = [];
  try {
    print('Start of  file taken dates');
    await dbConnect();
    await buildList(arguments.isNotEmpty ? arguments[0] : '.');
    print('${_items.length} items to process');
    await processList(_items);
    File('dedup_on_taken_date.sh').writeAsStringSync(actions.join('\n'));
    exit(0);
  } catch (e, s) {
    print('Exception $e\n$s');
    exit(16);
  }
} // of main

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
  Map<String, IfdTag> exif;
  try {
    // details=true cause Olympus maker notes to fail
    exif = await readExifFromBytes(fileBytes, strict: true, details: false);
  } catch (e, s) {
    exif = {};
    print('Bad exif : $e \n $s \n');
  }
  if (exif.isEmpty) {
    return nullDate;
  }
  String strDate =
      (exif['EXIF DateTimeOriginal'] ?? exif['EXIF DateTime']).toString();
  if (strDate == 'null' || strDate.trim() == '')
    return nullDate;
  else
    return dateFromExifDate(strDate); // DateTime.now();
} // of takenDate

DateTime dateFromExifDate(String ed) {
  try {
    String temp =
        ed.substring(0, 4) + '-' + ed.substring(5, 7) + '-' + ed.substring(8);
    var res = DateTime.parse(temp); //.toUtc();
    return res;
  } catch (e) {
    throw 'Failed to parse <$ed> $e';
  }
}
