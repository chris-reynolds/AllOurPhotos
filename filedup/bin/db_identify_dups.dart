import 'dart:core';
import 'dart:io';

import 'package:mysql1/mysql1.dart';

const String CURSOR_UP = '\u001b[1A';
const int EXACT_MATCH = 100;
const int NO_MATCH = 0;

MySqlConnection dbConn2;

class MEntry {
  int id;
  DateTime fDate;
  int fSize;
  String fName;
  String fDirectory;
  DateTime fTaken;
  int isDup;
  int toDelete;
  String work;

  MEntry(Row row) {
    id = row['id'];
    fDate = row['fdate'];
    fSize = row['fsize'];
    fName = row['fname'];
    fDirectory = row['fdirectory'];
    fTaken = row['ftaken'];
    isDup = row['isdup'];
    toDelete = row['todelete'];
    work = row['work'];
  } // of constructor

  int matchWith(MEntry anotherRow) {
    if (fName == anotherRow.fName &&
        fSize == anotherRow.fSize &&
        fDate.difference(anotherRow.fDate).inDays < 7) return anotherRow.id;
    return NO_MATCH;
  }
}

Future<void> processList(List<MEntry> entries) async {
  if (entries.isEmpty || entries.length < 2) return;
  for (var entryIx = 1; entryIx < entries.length; entryIx++) {
    int matchLevel = entries[entryIx].matchWith(entries[0]);
    if (matchLevel != NO_MATCH) {
      entries[entryIx].isDup = matchLevel;
    }
  }
  for (var entry in entries) {
    if (entry.isDup != 0) {
      await dbConn2
          .query('update fred set isdup=? where id=?', [entry.isDup, entry.id]);
    }
  }

  return;
} // processAndClearList

void main(List<String> arguments) async {
  int todo;
  String currentFilename = '';
  List<MEntry> entries = [];
  try {
    print('Start of identify dups');
    await dbConnect();
    var result = await dbConn2.query(
        'select * from fred where isdup=0 order by fname asc, fdate desc,length(fdirectory),id');
    todo = result.length;
    print('$todo items to process');
    print('xxxxxxxxxx');
    for (var row in result) {
      if (row['fname'] != currentFilename) {
        await processList(entries);
        entries.clear();
        currentFilename = row['fname'];
      }
      entries.add(MEntry(row));
      if (--todo % 1000 == 0) {
        print('$CURSOR_UP$todo');
      }
    }
    await processList(entries);
    print('Completed: ${result.length}');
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


// select concat('delete ',a.fdirectory,'/',a.fname) from fred as a where a.isdup>0; 
// update fred set fdirectory=concat('./really_really_long_',substring(fdirectory,3)) where fdirectory like './backup%' 
// select fdirectory, concat('./really_really_long ',substring(fdirectory,3)) from fred where fdirectory like './backup%' limit 10