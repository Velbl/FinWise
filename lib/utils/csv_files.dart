import 'package:file_selector/file_selector.dart';

const csvFiles = XTypeGroup(
  label: 'CSV',
  extensions: ['csv'],
  // Android file providers disagree on the type of a .csv file.
  mimeTypes: [
    'text/csv',
    'text/comma-separated-values',
    'text/plain',
    'application/csv',
    'application/vnd.ms-excel',
    'application/octet-stream',
  ],
  uniformTypeIdentifiers: ['public.comma-separated-values-text'],
);
