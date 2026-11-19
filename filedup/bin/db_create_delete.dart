import 'dart:core';
import 'dart:io';

import 'package:mysql1/mysql1.dart';

MySqlConnection dbConn2;

void main(List<String> arguments) async {
  try {
    //print('Start of identify dups');
    await dbConnect();
    var result = await dbConn2.query(
        'select concat("rm \'",a.fdirectory,"/",a.fname,"\'") as delr from fred as a where a.isdup>0;');
    for (var row in result) {
      print(row['delr']);
    }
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
