import 'package:app/core/errors/failure.dart';
import 'package:app/core/network/repository_guard.dart';
import 'package:app/features/circles/domain/entities/card_picture.dart';
import 'package:app/features/circles/domain/repositories/emergency_card_exporter.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart';
import 'package:printing/printing.dart';

class EmergencyCardPdfExporter
    with RepositoryGuard
    implements EmergencyCardExporter {
  const EmergencyCardPdfExporter();

  static const double _margin = 12;

  @override
  Future<Result<void, Failure>> share(CardPicture picture, String title) =>
      guard(() async {
        final Document document = Document(title: title);
        final MemoryImage image = MemoryImage(picture.png);
        document.addPage(
          Page(
            pageFormat: PdfPageFormat(
              picture.width + _margin * 2,
              picture.height + _margin * 2,
              marginAll: _margin,
            ),
            build: (Context context) => Image(image),
          ),
        );
        await Printing.sharePdf(
          bytes: await document.save(),
          filename: 'tafaqod-emergency-card.pdf',
        );
      });
}
