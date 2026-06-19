// Web 平台实现，初始化 sqflite_ffi_web
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite/sqflite.dart';

void initWebDatabase() {
  databaseFactory = databaseFactoryFfiWeb;
}
