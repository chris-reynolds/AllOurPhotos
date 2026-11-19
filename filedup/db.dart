import 'package:mysql1/mysql1.dart';

MySqlConnection dbConn;

Future<void> dbConnect() async {
  var settings = ConnectionSettings(
      host: 'localhost',
      port: 3306,
      user: 'photos',
      password: String.fromEnvironment('mysql_photos'),
      db: 'allourphotos_dev');
  dbConn = await MySqlConnection.connect(settings);
} // of dbConnect