/// Rules for the plan document attached in the guided import (S01-8).
library;

import 'package:intl/intl.dart';

/// The file types a plan document can be: PDF and DOCX.
const planDocumentExtensions = ['pdf', 'docx'];

/// The MIME type stored for each allowed extension.
const planDocumentMimeTypes = {
  'pdf': 'application/pdf',
  'docx':
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
};

/// The lowercase extension of [fileName] when it is a PDF or DOCX ("Plan
/// 2024.PDF" gives "pdf"), or null for any other file or a name with no
/// extension.
String? planDocumentExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot <= 0 || dot == fileName.length - 1) return null;
  final extension = fileName.substring(dot + 1).toLowerCase();
  return planDocumentExtensions.contains(extension) ? extension : null;
}

/// The MIME type for an allowed [extension] (see [planDocumentExtension]).
String planDocumentMimeType(String extension) =>
    planDocumentMimeTypes[extension] ??
    (throw ArgumentError.value(extension, 'extension', 'not PDF or DOCX'));

final _megabytes = NumberFormat('#,##0.0', 'en_US');

/// A file size in megabytes with one decimal: 2,400,000 bytes is "2.4 MB";
/// anything under 0.1 MB is "<0.1 MB".
String formatFileSize(int bytes) {
  if (bytes < 100000) return '<0.1 MB';
  return '${_megabytes.format(bytes / 1000000)} MB';
}
