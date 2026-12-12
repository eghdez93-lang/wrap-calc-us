import 'package:flutter_test/flutter_test.dart';
import 'package:wrap_calc_us/data/services/csv_vehicle_service.dart';
import 'package:wrap_calc_us/domain/models/body_style.dart';

void main() {
  const service = CsvVehicleService();

  test('parses imperial CSV rows including quoted fields', () {
    const csv = '''
make,model,year_start,year_end,trim,body_style,length_in,width_in,height_in,wheelbase_in,notes
Ford,F-150 Raptor,2024,2026,"SuperCrew, 5.5ft Bed",full_size_pickup,232.6,86.6,79.8,145.4,"Widebody, flared fenders"
''';

    final result = service.parseCsv(csv);
    expect(result.errors, isEmpty);
    expect(result.vehicles, hasLength(1));

    final v = result.vehicles.first;
    expect(v.make, 'Ford');
    expect(v.model, 'F-150 Raptor');
    expect(v.trim, 'SuperCrew, 5.5ft Bed');
    expect(v.bodyStyle, BodyStyle.fullSizePickup);
    expect(v.lengthIn, 232.6);
    expect(v.notes, 'Widebody, flared fenders');
  });

  test('parses metric (_mm) CSV rows and converts to canonical inches', () {
    const csv = '''
make,model,year_start,year_end,body_style,length_mm,width_mm,height_mm
BMW,M2,2023,2026,coupe,4580,1887,1403
''';

    final result = service.parseCsv(csv);
    expect(result.errors, isEmpty);
    expect(result.vehicles, hasLength(1));
    expect(result.vehicles.first.lengthIn, closeTo(180.31, 0.1));
    expect(result.vehicles.first.widthIn, closeTo(74.29, 0.1));
  });

  test('reports errors for invalid rows while keeping valid rows', () {
    const csv = '''
make,model,year_start,year_end,body_style,length_in,width_in,height_in
Toyota,Supra,2020,2026,coupe,172.5,73.0,50.9
BadCar,,2024,2024,sedan,180,70,55
Honda,BrokenDims,2024,2024,sedan,-10,70,55
''';

    final result = service.parseCsv(csv);
    expect(result.vehicles, hasLength(1));
    expect(result.errors, hasLength(2));
  });

  test('round-trips export -> parse preserving vehicle dimensions', () {
    final parsed = service.parseCsv(CsvVehicleService.sampleTemplate);
    final exported = service.exportCsv(parsed.vehicles);
    final reparsed = service.parseCsv(exported);

    expect(reparsed.errors, isEmpty);
    expect(reparsed.vehicles, hasLength(parsed.vehicles.length));
    expect(reparsed.vehicles.first.make, parsed.vehicles.first.make);
    expect(reparsed.vehicles.first.lengthIn, parsed.vehicles.first.lengthIn);
  });
}
