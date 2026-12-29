import 'package:app/core/errors/failure.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:app/features/home/domain/entities/record_pdf_model.dart';

abstract class RecordExporter {
  Future<Result<void, Failure>> share({
    required RecordPdfDocument document,
    required String Function(int page, int pages) pageLabel,
    required String filename,
  });
}
