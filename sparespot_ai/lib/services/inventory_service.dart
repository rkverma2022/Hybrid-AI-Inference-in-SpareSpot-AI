import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/spare_part.dart';
import '../models/rack_location.dart';
import 'firestore_sync_service.dart';
import 'local_inventory_db.dart';

class BulkImportResult {
  final int importedCount;
  final int skippedCount;
  final List<String> errors;

  const BulkImportResult({
    required this.importedCount,
    required this.skippedCount,
    required this.errors,
  });
}

class InventoryService extends ChangeNotifier {
  static final InventoryService _instance = InventoryService._internal();
  factory InventoryService() => _instance;
  InventoryService._internal();

  final LocalInventoryDb _db = LocalInventoryDb();
  final FirestoreSyncService _firestoreSync = FirestoreSyncService();
  static const Uuid _uuid = Uuid();

  List<SparePart> _parts = [];
  List<RackLocation> _racks = [];
  bool _isInitialized = false;
  bool _usingSqlite = false;

  List<SparePart> get parts => List.unmodifiable(_parts);
  List<RackLocation> get racks => List.unmodifiable(_racks);
  bool get isInitialized => _isInitialized;
  bool get isUsingSqlite => _usingSqlite;
  bool get isCloudSynced => _firestoreSync.isCloudSynced;

  int get totalStockItems => _parts.fold(0, (sum, p) => sum + p.quantity);
  int get lowStockCount => _parts.where((p) => p.quantity <= 3).length;

  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    _usingSqlite = await _db.initialize();

    if (_usingSqlite) {
      final dbParts = await _db.loadAllParts();
      final dbRacks = await _db.loadAllRacks();
      if (dbParts.isNotEmpty && dbRacks.isNotEmpty) {
        _parts = dbParts;
        _racks = dbRacks;
        _isInitialized = true;
        notifyListeners();
        unawaited(_startCloudSync());
        return;
      }
    }

    // Migrate from SharedPreferences if present, otherwise seed defaults
    final partsJson = prefs.getString('sparespot_parts');
    final racksJson = prefs.getString('sparespot_racks');

    if (partsJson != null && racksJson != null) {
      try {
        final List<dynamic> pList = jsonDecode(partsJson);
        final List<dynamic> rList = jsonDecode(racksJson);
        _parts = pList.map((e) => SparePart.fromJson(e)).toList();
        _racks = rList.map((e) => RackLocation.fromJson(e)).toList();
      } catch (e) {
        _loadDefaultData();
      }
    } else {
      _loadDefaultData();
    }

    await _saveToPrefs();
    _isInitialized = true;
    notifyListeners();
    unawaited(_startCloudSync());
  }

  Future<void> _startCloudSync() async {
    await _firestoreSync.startRealtimeSync(
      localParts: _parts,
      localRacks: _racks,
      onPartsFromCloud: (cloudParts) async {
        _parts = cloudParts;
        if (_usingSqlite) {
          await _db.replaceAllParts(_parts);
        }
        await _savePrefsPartsOnly();
        notifyListeners();
      },
      onRacksFromCloud: (cloudRacks) async {
        _racks = cloudRacks;
        if (_usingSqlite) {
          await _db.replaceAllRacks(_racks);
        }
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'sparespot_racks',
          jsonEncode(_racks.map((r) => r.toJson()).toList()),
        );
        notifyListeners();
      },
    );
  }

  Future<void> _saveToPrefs() async {
    if (_usingSqlite) {
      await _db.replaceAllParts(_parts);
      await _db.replaceAllRacks(_racks);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'sparespot_parts', jsonEncode(_parts.map((p) => p.toJson()).toList()));
    await prefs.setString(
        'sparespot_racks', jsonEncode(_racks.map((r) => r.toJson()).toList()));
  }

  void _loadDefaultData() {
    _racks = [
      RackLocation(
        rackId: 'RACK-A',
        name: 'Rack A - Engine & Filters',
        colorHex: '#EF4444',
        shelfCount: 3,
        boxes: [
          RackBox(boxId: 'BOX-A01', name: 'Spark Plugs (NGK/Bosch)', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-A/BOX-A01'),
          RackBox(boxId: 'BOX-A02', name: 'Oil Filters & O-Rings', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-A/BOX-A02'),
          RackBox(boxId: 'BOX-A03', name: 'Air Filters (Foam & Paper)', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-A/BOX-A03'),
          RackBox(boxId: 'BOX-A04', name: 'Carburetor Jets & Floats', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-A/BOX-A04'),
          RackBox(boxId: 'BOX-A05', name: 'Engine Valves & Rocker Arms', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-A/BOX-A05'),
          RackBox(boxId: 'BOX-A06', name: 'Piston Rings & Gaskets', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-A/BOX-A06'),
        ],
      ),
      RackLocation(
        rackId: 'RACK-B',
        name: 'Rack B - Brakes & Transmission',
        colorHex: '#3B82F6',
        shelfCount: 3,
        boxes: [
          RackBox(boxId: 'BOX-B01', name: 'Front Disc Pads (Nissin/KBX)', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-B/BOX-B01'),
          RackBox(boxId: 'BOX-B02', name: 'Rear Brake Shoes', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-B/BOX-B02'),
          RackBox(boxId: 'BOX-B03', name: 'Clutch Plates & Friction Discs', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-B/BOX-B03'),
          RackBox(boxId: 'BOX-B04', name: 'Clutch Springs & Pressure Plates', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-B/BOX-B04'),
          RackBox(boxId: 'BOX-B05', name: 'Chain Sprocket Kits (Brass/Steel)', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-B/BOX-B05'),
          RackBox(boxId: 'BOX-B06', name: 'Drive Chains & Master Links', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-B/BOX-B06'),
        ],
      ),
      RackLocation(
        rackId: 'RACK-C',
        name: 'Rack C - Cables & Electricals',
        colorHex: '#10B981',
        shelfCount: 3,
        boxes: [
          RackBox(boxId: 'BOX-C01', name: 'Clutch Cables (Steel Wire)', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-C/BOX-C01'),
          RackBox(boxId: 'BOX-C02', name: 'Accelerator & Choke Cables', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-C/BOX-C02'),
          RackBox(boxId: 'BOX-C03', name: 'Front Brake & Speedometer Cables', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-C/BOX-C03'),
          RackBox(boxId: 'BOX-C04', name: 'Headlight Bulbs & Halogens', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-C/BOX-C04'),
          RackBox(boxId: 'BOX-C05', name: 'Horn, Relays & Flasher Units', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-C/BOX-C05'),
          RackBox(boxId: 'BOX-C06', name: 'CDI Units & Ignition Coils', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-C/BOX-C06'),
        ],
      ),
      RackLocation(
        rackId: 'RACK-D',
        name: 'Rack D - Bearings & Fasteners',
        colorHex: '#F59E0B',
        shelfCount: 3,
        boxes: [
          RackBox(boxId: 'BOX-D01', name: 'Wheel Bearings (6201, 6203)', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-D/BOX-D01'),
          RackBox(boxId: 'BOX-D02', name: 'Crankshaft Bearings (6304, 63/28)', shelfNumber: 1, qrCodeData: 'SPAREDOC://RACK-D/BOX-D02'),
          RackBox(boxId: 'BOX-D03', name: 'Front Fork Oil Seals', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-D/BOX-D03'),
          RackBox(boxId: 'BOX-D04', name: 'Engine Oil Seals & O-Rings', shelfNumber: 2, qrCodeData: 'SPAREDOC://RACK-D/BOX-D04'),
          RackBox(boxId: 'BOX-D05', name: 'High Tensile Chassis Bolts', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-D/BOX-D05'),
          RackBox(boxId: 'BOX-D06', name: 'Fairing Screws & Washers', shelfNumber: 3, qrCodeData: 'SPAREDOC://RACK-D/BOX-D06'),
        ],
      ),
    ];

    _parts = [
      // Rack A - Engine & Filters
      SparePart(
        id: 'P-101',
        name: 'Spark Plug CPR8EA-9 (Nickel)',
        partNumber: 'NGK-CPR8EA-9',
        category: 'Engine',
        compatibleVehicles: ['Hero Splendor', 'Hero Passion Pro', 'Honda Shine', 'Honda Activa 6G'],
        rackId: 'RACK-A',
        shelfNumber: 1,
        boxNumber: 'BOX-A01',
        quantity: 28,
        price: 135.0,
        description: 'Standard OEM nickel alloy spark plug for 100cc-125cc commuter bikes.',
        keywords: ['spark plug', 'ngk', 'cpr8ea', 'hero splendor', 'activa', 'shine', 'plug'],
      ),
      SparePart(
        id: 'P-102',
        name: 'Iridium Spark Plug CR9EIX',
        partNumber: 'NGK-CR9EIX',
        category: 'Engine',
        compatibleVehicles: ['Bajaj Pulsar 220F', 'KTM Duke 200', 'Yamaha R15 V3'],
        rackId: 'RACK-A',
        shelfNumber: 1,
        boxNumber: 'BOX-A01',
        quantity: 6,
        price: 680.0,
        description: 'High-performance laser iridium spark plug with 0.6mm center electrode.',
        keywords: ['iridium', 'spark plug', 'pulsar 220', 'duke 200', 'r15', 'performance'],
      ),
      SparePart(
        id: 'P-103',
        name: 'Spin-on Engine Oil Filter',
        partNumber: 'BAJ-OF-501',
        category: 'Engine',
        compatibleVehicles: ['Bajaj Pulsar 150', 'Bajaj Pulsar 180', 'Bajaj Avenger 220'],
        rackId: 'RACK-A',
        shelfNumber: 1,
        boxNumber: 'BOX-A02',
        quantity: 19,
        price: 85.0,
        description: 'OEM paper element engine oil filter with rubber sealing gasket.',
        keywords: ['oil filter', 'pulsar oil filter', 'filter', 'avenger', 'engine oil'],
      ),
      SparePart(
        id: 'P-104',
        name: 'Foam Air Filter Element',
        partNumber: 'HERO-AF-100',
        category: 'Engine',
        compatibleVehicles: ['Hero Splendor Plus', 'Hero HF Deluxe', 'Hero Passion'],
        rackId: 'RACK-A',
        shelfNumber: 2,
        boxNumber: 'BOX-A03',
        quantity: 22,
        price: 95.0,
        description: 'Dual-density washable polyurethane foam air cleaner element.',
        keywords: ['air filter', 'foam filter', 'splendor air filter', 'hf deluxe', 'sponge'],
      ),
      SparePart(
        id: 'P-105',
        name: 'Viscous Paper Air Filter Cartridge',
        partNumber: 'RE-AF-350',
        category: 'Engine',
        compatibleVehicles: ['Royal Enfield Classic 350', 'Royal Enfield Bullet 350', 'Meteor 350'],
        rackId: 'RACK-A',
        shelfNumber: 2,
        boxNumber: 'BOX-A03',
        quantity: 8,
        price: 340.0,
        description: 'Heavy duty resin impregnated air filter for UCE and J-series Royal Enfield engines.',
        keywords: ['royal enfield air filter', 'bullet air filter', 'classic 350', 'meteor'],
      ),
      SparePart(
        id: 'P-106',
        name: 'Main Jet & Pilot Jet Repair Kit',
        partNumber: 'KEIHIN-RK-110',
        category: 'Engine',
        compatibleVehicles: ['Honda Shine', 'Bajaj Discover 125', 'Hero Glamour'],
        rackId: 'RACK-A',
        shelfNumber: 2,
        boxNumber: 'BOX-A04',
        quantity: 4,
        price: 210.0,
        description: 'Brass jet needle, main jet #108, pilot jet #38 with float pin for CV carburetors.',
        keywords: ['carburetor jet', 'main jet', 'pilot jet', 'float pin', 'keihin', 'shine'],
      ),

      // Rack B - Brakes & Transmission
      SparePart(
        id: 'P-201',
        name: 'Front Ceramic Disc Brake Pads',
        partNumber: 'BYBRE-DP-01',
        category: 'Brakes',
        compatibleVehicles: ['Bajaj Pulsar 150', 'Bajaj Pulsar 180', 'Bajaj Pulsar NS200'],
        rackId: 'RACK-B',
        shelfNumber: 1,
        boxNumber: 'BOX-B01',
        quantity: 14,
        price: 320.0,
        description: 'High friction ceramic brake pad set for Bybre twin-pot front caliper.',
        keywords: ['front brake pad', 'disc pad', 'pulsar brake pad', 'bybre', 'ns200', 'brake'],
      ),
      SparePart(
        id: 'P-202',
        name: 'Front Disc Pads (Brembo Gold)',
        partNumber: 'RE-FDP-350',
        category: 'Brakes',
        compatibleVehicles: ['Royal Enfield Classic 350 (Dual Channel ABS)', 'Hunter 350', 'Himalayan 411'],
        rackId: 'RACK-B',
        shelfNumber: 1,
        boxNumber: 'BOX-B01',
        quantity: 5,
        price: 550.0,
        description: 'Sintered metal compound front disc pad for heavy touring bikes.',
        keywords: ['classic 350 brake pad', 'royal enfield disc pad', 'hunter 350', 'himalayan'],
      ),
      SparePart(
        id: 'P-203',
        name: 'Rear Brake Shoe with Springs',
        partNumber: 'ASK-BS-110',
        category: 'Brakes',
        compatibleVehicles: ['Honda Activa (3G/4G/5G/6G)', 'Honda Dio', 'Aviator'],
        rackId: 'RACK-B',
        shelfNumber: 1,
        boxNumber: 'BOX-B02',
        quantity: 32,
        price: 180.0,
        description: 'Asbestos-free cast aluminum brake shoe set with tension return springs.',
        keywords: ['brake shoe', 'activa rear brake', 'dio brake shoe', 'drum brake', 'scooter brake'],
      ),
      SparePart(
        id: 'P-204',
        name: 'Rear Brake Shoe Set (Splendor)',
        partNumber: 'HERO-BS-100',
        category: 'Brakes',
        compatibleVehicles: ['Hero Splendor', 'Hero Passion', 'Hero CD Dawn'],
        rackId: 'RACK-B',
        shelfNumber: 1,
        boxNumber: 'BOX-B02',
        quantity: 26,
        price: 160.0,
        description: 'Standard 130mm drum brake shoes for Hero 100cc motorcycles.',
        keywords: ['splendor brake shoe', 'rear brake', 'drum shoe', 'hero brake'],
      ),
      SparePart(
        id: 'P-205',
        name: 'Clutch Friction Plate Set (4-Piece)',
        partNumber: 'FKB-CP-100',
        category: 'Transmission',
        compatibleVehicles: ['Hero Splendor', 'Hero Passion Pro', 'Hero HF Deluxe'],
        rackId: 'RACK-B',
        shelfNumber: 2,
        boxNumber: 'BOX-B03',
        quantity: 11,
        price: 380.0,
        description: 'Cork and paper based high endurance friction clutch plates for 100cc engines.',
        keywords: ['clutch plate', 'splendor clutch plate', 'friction plate', 'clutch kit'],
      ),
      SparePart(
        id: 'P-206',
        name: 'Clutch Friction Plate Set (5-Piece)',
        partNumber: 'FCC-CP-150',
        category: 'Transmission',
        compatibleVehicles: ['Bajaj Pulsar 150 DTS-i', 'Bajaj Pulsar 180'],
        rackId: 'RACK-B',
        shelfNumber: 2,
        boxNumber: 'BOX-B03',
        quantity: 7,
        price: 520.0,
        description: 'Heavy duty Japanese FCC compound clutch discs for Pulsar 150/180 DTS-i.',
        keywords: ['pulsar clutch plate', 'clutch plate 150', 'pulsar 150 clutch', 'fcc'],
      ),
      SparePart(
        id: 'P-207',
        name: 'Chain & Sprocket Kit (Rolon 428-112L)',
        partNumber: 'ROLON-CSK-SPL',
        category: 'Transmission',
        compatibleVehicles: ['Hero Splendor Plus', 'Hero Passion Pro'],
        rackId: 'RACK-B',
        shelfNumber: 3,
        boxNumber: 'BOX-B05',
        quantity: 8,
        price: 840.0,
        description: 'Complete drive kit: 14T front engine sprocket, 43T rear wheel sprocket, 112L heavy chain.',
        keywords: ['chain sprocket', 'rolon chain kit', 'splendor chain', 'sprocket set'],
      ),
      SparePart(
        id: 'P-208',
        name: 'O-Ring Sealed Chain Sprocket Kit',
        partNumber: 'DIAMOND-ORK-PUL',
        category: 'Transmission',
        compatibleVehicles: ['Bajaj Pulsar 220F', 'Bajaj Pulsar NS200'],
        rackId: 'RACK-B',
        shelfNumber: 3,
        boxNumber: 'BOX-B05',
        quantity: 3,
        price: 1850.0,
        description: 'Teflon sealed O-ring drive chain kit with induction hardened 420 steel sprockets.',
        keywords: ['pulsar 220 chain', 'ns200 chain sprocket', 'o-ring chain', 'diamond chain'],
      ),

      // Rack C - Cables & Electricals
      SparePart(
        id: 'P-301',
        name: 'Clutch Cable Wire Assembly',
        partNumber: 'SUP-CC-SPL',
        category: 'Cables',
        compatibleVehicles: ['Hero Splendor Plus', 'Hero HF Deluxe', 'Hero Passion'],
        rackId: 'RACK-C',
        shelfNumber: 1,
        boxNumber: 'BOX-C01',
        quantity: 24,
        price: 90.0,
        description: 'Stainless steel inner wire with PTFE lubricated outer sleeve for smooth lever pull.',
        keywords: ['clutch cable', 'clutch wire', 'splendor clutch wire', 'cable'],
      ),
      SparePart(
        id: 'P-302',
        name: 'Clutch Cable Wire Assembly (Pulsar)',
        partNumber: 'SUP-CC-PUL150',
        category: 'Cables',
        compatibleVehicles: ['Bajaj Pulsar 150', 'Bajaj Pulsar 180'],
        rackId: 'RACK-C',
        shelfNumber: 1,
        boxNumber: 'BOX-C01',
        quantity: 18,
        price: 115.0,
        description: 'Extra flex friction-free clutch cable with protective dust boot.',
        keywords: ['pulsar clutch wire', 'pulsar clutch cable', 'clutch cable 150'],
      ),
      SparePart(
        id: 'P-303',
        name: 'Clutch Cable (Royal Enfield)',
        partNumber: 'RE-CC-350',
        category: 'Cables',
        compatibleVehicles: ['Royal Enfield Classic 350', 'Royal Enfield Standard 350'],
        rackId: 'RACK-C',
        shelfNumber: 1,
        boxNumber: 'BOX-C01',
        quantity: 9,
        price: 170.0,
        description: 'Heavy gauge steel clutch cable built for high resistance Royal Enfield clutch levers.',
        keywords: ['bullet clutch wire', 'classic 350 clutch cable', 're clutch cable'],
      ),
      SparePart(
        id: 'P-304',
        name: 'Accelerator Cable / Throttle Wire',
        partNumber: 'SUP-AC-SPL',
        category: 'Cables',
        compatibleVehicles: ['Hero Splendor Plus', 'Hero HF Deluxe'],
        rackId: 'RACK-C',
        shelfNumber: 1,
        boxNumber: 'BOX-C02',
        quantity: 16,
        price: 85.0,
        description: 'Dual lead throttle cable ensuring instant engine response.',
        keywords: ['accelerator cable', 'throttle wire', 'race wire', 'splendor throttle'],
      ),
      SparePart(
        id: 'P-305',
        name: 'Halogen Headlight Bulb HS1 12V 35/35W',
        partNumber: 'OSRAM-HS1-35W',
        category: 'Electrical',
        compatibleVehicles: ['Hero Splendor', 'Honda Activa', 'Bajaj Pulsar 150', 'TVS Apache RTR'],
        rackId: 'RACK-C',
        shelfNumber: 2,
        boxNumber: 'BOX-C04',
        quantity: 35,
        price: 110.0,
        description: 'German engineered quartz glass vibration resistant HS1 motorcycle bulb.',
        keywords: ['headlight bulb', 'bulb 35w', 'osram bulb', 'hs1 bulb', 'light bulb'],
      ),
      SparePart(
        id: 'P-306',
        name: 'Universal 12V 2-Pin Flasher Relay',
        partNumber: 'MIN-FL-12V',
        category: 'Electrical',
        compatibleVehicles: ['Universal (Hero, Bajaj, Honda, TVS, Yamaha)'],
        rackId: 'RACK-C',
        shelfNumber: 3,
        boxNumber: 'BOX-C05',
        quantity: 20,
        price: 65.0,
        description: 'Electronic audible buzzer turn signal flasher for LED and halogen indicators.',
        keywords: ['flasher', 'indicator relay', 'buzzer relay', 'turn relay', 'blinker'],
      ),

      // Rack D - Bearings & Fasteners
      SparePart(
        id: 'P-401',
        name: 'Deep Groove Wheel Ball Bearing #6201-2RS',
        partNumber: 'SKF-6201-2RS',
        category: 'Bearings',
        compatibleVehicles: ['Hero Splendor Front Wheel', 'Honda Activa Front', 'Bajaj Platina'],
        rackId: 'RACK-D',
        shelfNumber: 1,
        boxNumber: 'BOX-D01',
        quantity: 30,
        price: 120.0,
        description: 'Dual rubber sealed precision ball bearing (12x32x10mm) for wheel hub.',
        keywords: ['bearing 6201', '6201', 'wheel bearing', 'skf bearing', 'front bearing'],
      ),
      SparePart(
        id: 'P-402',
        name: 'Deep Groove Wheel Ball Bearing #6203-2RS',
        partNumber: 'SKF-6203-2RS',
        category: 'Bearings',
        compatibleVehicles: ['Bajaj Pulsar Rear Wheel', 'TVS Apache Rear', 'Yamaha FZ Rear'],
        rackId: 'RACK-D',
        shelfNumber: 1,
        boxNumber: 'BOX-D01',
        quantity: 24,
        price: 145.0,
        description: 'High load capacity sealed bearing (17x40x12mm) for sprocket drum & rear wheel.',
        keywords: ['bearing 6203', '6203', 'rear wheel bearing', 'sprocket bearing'],
      ),
      SparePart(
        id: 'P-403',
        name: 'Front Fork Telescopic Oil Seal Set (31mm)',
        partNumber: 'ARB-FOS-31MM',
        category: 'Suspension',
        compatibleVehicles: ['Hero Splendor', 'Hero Passion', 'Honda Shine 125'],
        rackId: 'RACK-D',
        shelfNumber: 2,
        boxNumber: 'BOX-D03',
        quantity: 14,
        price: 130.0,
        description: 'NBR double lip oil seals with garter spring (31x43x10.5mm) for shock absorbers.',
        keywords: ['fork oil seal', 'shock seal', '31mm oil seal', 'suspension seal', 'leak'],
      ),
      SparePart(
        id: 'P-404',
        name: 'Front Fork Heavy Duty Oil Seal Set (37mm)',
        partNumber: 'ARB-FOS-37MM',
        category: 'Suspension',
        compatibleVehicles: ['Bajaj Pulsar 220F', 'Bajaj Pulsar NS200', 'TVS Apache RTR 200'],
        rackId: 'RACK-D',
        shelfNumber: 2,
        boxNumber: 'BOX-D03',
        quantity: 5,
        price: 190.0,
        description: 'High-pressure anti-blowout fork seals for 37mm fat telescopic forks.',
        keywords: ['pulsar 220 fork seal', '37mm seal', 'ns200 fork seal', 'fork leakage'],
      ),
      SparePart(
        id: 'P-405',
        name: 'M8x25 Flanged Zinc Plated Engine Bolt (Pack of 10)',
        partNumber: 'BOLT-M8-25',
        category: 'Fasteners',
        compatibleVehicles: ['Universal All Bikes'],
        rackId: 'RACK-D',
        shelfNumber: 3,
        boxNumber: 'BOX-D05',
        quantity: 45,
        price: 70.0,
        description: 'Grade 8.8 tensile steel hex flange bolts for crankcase and cylinder head.',
        keywords: ['m8 bolt', 'engine bolt', 'flange screw', 'crankcase bolt', 'nut bolt'],
      ),
    ];
  }

  // Inventory Mutations
  Future<void> updateQuantity(String partId, int delta) async {
    final index = _parts.indexWhere((p) => p.id == partId);
    if (index != -1) {
      final part = _parts[index];
      final newQty = (part.quantity + delta).clamp(0, 9999);
      final updated = part.copyWith(quantity: newQty);
      _parts[index] = updated;
      if (_usingSqlite) {
        await _db.upsertPart(updated);
      }
      await _savePrefsPartsOnly();
      unawaited(_firestoreSync.upsertPart(updated));
      notifyListeners();
    }
  }

  Future<void> addPart(SparePart part) async {
    // Insert at index 0 so newly added parts appear immediately at top of inventory
    _parts.removeWhere((p) => p.id == part.id);
    _parts.insert(0, part);
    if (_usingSqlite) {
      await _db.upsertPart(part);
    }
    await _savePrefsPartsOnly();
    unawaited(_firestoreSync.upsertPart(part));
    notifyListeners();
  }

  Future<void> updatePart(SparePart part) async {
    final index = _parts.indexWhere((p) => p.id == part.id);
    if (index != -1) {
      _parts[index] = part;
      if (_usingSqlite) {
        await _db.upsertPart(part);
      }
      await _savePrefsPartsOnly();
      unawaited(_firestoreSync.upsertPart(part));
      notifyListeners();
    }
  }

  Future<void> deletePart(String partId) async {
    _parts.removeWhere((p) => p.id == partId);
    if (_usingSqlite) {
      await _db.deletePart(partId);
    }
    await _savePrefsPartsOnly();
    unawaited(_firestoreSync.deletePart(partId));
    notifyListeners();
  }

  Future<void> _savePrefsPartsOnly() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'sparespot_parts', jsonEncode(_parts.map((p) => p.toJson()).toList()));
  }

  /// Inserts or updates multiple parts in one SQLite transaction.
  Future<void> addPartsBulk(List<SparePart> newParts) async {
    if (newParts.isEmpty) return;
    final incomingIds = newParts.map((p) => p.id).toSet();
    _parts.removeWhere((p) => incomingIds.contains(p.id));
    _parts.insertAll(0, newParts);
    if (_usingSqlite) {
      await _db.upsertPartsBulk(newParts);
    }
    await _savePrefsPartsOnly();
    unawaited(_firestoreSync.upsertPartsBulk(newParts));
    notifyListeners();
  }

  /// Parses a JSON string (either a JSON array `[...]` or `{ "parts": [...] }`)
  /// and bulk-imports valid spare parts into the local SQLite database.
  Future<BulkImportResult> importPartsFromJson(
    String rawJson, {
    bool replaceExisting = false,
  }) async {
    final trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      return const BulkImportResult(
        importedCount: 0,
        skippedCount: 0,
        errors: ['JSON input is empty.'],
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (e) {
      return BulkImportResult(
        importedCount: 0,
        skippedCount: 0,
        errors: ['Invalid JSON syntax: $e'],
      );
    }

    List<dynamic> rawList;
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map<String, dynamic> && decoded['parts'] is List) {
      rawList = decoded['parts'] as List<dynamic>;
    } else if (decoded is Map<String, dynamic>) {
      rawList = [decoded];
    } else {
      return const BulkImportResult(
        importedCount: 0,
        skippedCount: 0,
        errors: ['Expected a JSON array `[...]` or `{"parts": [...]}` object.'],
      );
    }

    final validCategories = {
      'Engine',
      'Brakes',
      'Transmission',
      'Cables',
      'Electrical',
      'Bearings',
      'Suspension',
      'Fasteners',
    };
    final defaultRack = _racks.isNotEmpty ? _racks.first : null;
    final parsedParts = <SparePart>[];
    final errors = <String>[];
    int skipped = 0;

    for (int i = 0; i < rawList.length; i++) {
      final item = rawList[i];
      if (item is! Map) {
        skipped++;
        errors.add('Item #${i + 1}: not a JSON object.');
        continue;
      }
      final map = Map<String, dynamic>.from(item);
      final name = (map['name'] ?? map['partName'] ?? '').toString().trim();
      if (name.isEmpty) {
        skipped++;
        errors.add('Item #${i + 1}: missing "name".');
        continue;
      }

      final rawCat = (map['category'] ?? 'Engine').toString().trim();
      final category = validCategories.firstWhere(
        (c) => c.toLowerCase() == rawCat.toLowerCase(),
        orElse: () => 'Engine',
      );

      final reqRackId = (map['rackId'] ?? defaultRack?.rackId ?? 'RACK-A')
          .toString()
          .trim()
          .toUpperCase();
      final rack = _racks.firstWhere(
        (r) => r.rackId.toUpperCase() == reqRackId,
        orElse: () => defaultRack ??
            RackLocation(
              rackId: 'RACK-A',
              name: 'Default Rack',
              colorHex: '#3B82F6',
              shelfCount: 3,
              boxes: [
                RackBox(
                  boxId: 'BOX-A01',
                  name: 'General',
                  shelfNumber: 1,
                  qrCodeData: 'SPAREDOC://RACK-A/BOX-A01',
                ),
              ],
            ),
      );

      final reqBox = (map['boxNumber'] ?? '').toString().trim().toUpperCase();
      final reqShelf = (map['shelfNumber'] as num?)?.toInt() ?? 1;
      final box = rack.boxes.firstWhere(
        (b) => b.boxId.toUpperCase() == reqBox,
        orElse: () => rack.boxes.firstWhere(
          (b) => b.shelfNumber == reqShelf,
          orElse: () => rack.boxes.first,
        ),
      );

      List<String> parseStringList(dynamic val, List<String> fallback) {
        if (val is List) {
          final items = val.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
          return items.isNotEmpty ? items : fallback;
        }
        if (val is String && val.trim().isNotEmpty) {
          final items = val.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          return items.isNotEmpty ? items : fallback;
        }
        return fallback;
      }

      final vehicles = parseStringList(
        map['compatibleVehicles'] ?? map['vehicles'],
        ['Universal'],
      );
      final keywords = parseStringList(
        map['keywords'],
        [
          ...name.toLowerCase().split(RegExp(r'\s+')),
          category.toLowerCase(),
          ...vehicles.map((v) => v.toLowerCase()),
        ],
      );

      final partNumber = (map['partNumber'] ?? map['sku'] ?? '').toString().trim();
      final id = (map['id'] ?? '').toString().trim();

      parsedParts.add(SparePart(
        id: id.isNotEmpty ? id : _uuid.v4(),
        name: name,
        partNumber: partNumber.isNotEmpty
            ? partNumber
            : '${category.substring(0, 3).toUpperCase()}-${100 + i}',
        category: category,
        compatibleVehicles: vehicles,
        rackId: rack.rackId,
        shelfNumber: box.shelfNumber,
        boxNumber: box.boxId,
        quantity: ((map['quantity'] as num?)?.toInt() ?? 10).clamp(0, 9999),
        price: ((map['price'] as num?)?.toDouble() ?? 150.0).clamp(0.0, 999999.0),
        description: (map['description'] ?? '$category OEM spare part.').toString().trim(),
        imagePath: map['imagePath']?.toString(),
        keywords: keywords.toSet().toList(),
      ));
    }

    if (parsedParts.isEmpty) {
      return BulkImportResult(
        importedCount: 0,
        skippedCount: skipped,
        errors: errors.isNotEmpty ? errors : ['No valid parts found in JSON.'],
      );
    }

    if (replaceExisting) {
      _parts = parsedParts;
      await _saveToPrefs();
      unawaited(_firestoreSync.replaceAllParts(_parts));
      notifyListeners();
    } else {
      await addPartsBulk(parsedParts);
    }

    return BulkImportResult(
      importedCount: parsedParts.length,
      skippedCount: skipped,
      errors: errors,
    );
  }

  /// Exports current inventory as formatted JSON for backup or editing.
  String exportPartsToJson() {
    return const JsonEncoder.withIndent('  ')
        .convert(_parts.map((p) => p.toJson()).toList());
  }

  List<SparePart> getPartsInBox(String boxNumber) {
    return _parts.where((p) => p.boxNumber == boxNumber).toList();
  }

  List<SparePart> getPartsInRack(String rackId) {
    return _parts.where((p) => p.rackId == rackId).toList();
  }

  RackLocation? getRack(String rackId) {
    try {
      return _racks.firstWhere((r) => r.rackId == rackId);
    } catch (_) {
      return null;
    }
  }

  // ─── Rack & Box CRUD with Referential Integrity ──────────────────────────
  /// Adds a new rack. Returns null on success, or an error message if ID exists.
  Future<String?> addRack(RackLocation rack) async {
    final cleanId = rack.rackId.trim().toUpperCase();
    if (cleanId.isEmpty) return 'Rack ID cannot be empty.';
    if (_racks.any((r) => r.rackId.toUpperCase() == cleanId)) {
      return 'Rack ID "$cleanId" already exists.';
    }
    final newRack = RackLocation(
      rackId: cleanId,
      name: rack.name.trim(),
      colorHex: rack.colorHex,
      shelfCount: rack.shelfCount.clamp(1, 10),
      boxes: rack.boxes,
    );
    _racks.add(newRack);
    await _saveToPrefs();
    unawaited(_firestoreSync.upsertRack(newRack));
    notifyListeners();
    return null;
  }

  /// Updates an existing rack and cascades any Rack ID / QR changes to boxes & parts.
  Future<String?> updateRack(
    String oldRackId, {
    required String newRackId,
    required String name,
    required int shelfCount,
  }) async {
    final idx = _racks.indexWhere((r) => r.rackId == oldRackId);
    if (idx == -1) return 'Rack "$oldRackId" not found.';

    final cleanNewId = newRackId.trim().toUpperCase();
    if (cleanNewId.isEmpty) return 'Rack ID cannot be empty.';
    if (cleanNewId != oldRackId &&
        _racks.any((r) => r.rackId.toUpperCase() == cleanNewId)) {
      return 'Rack ID "$cleanNewId" already exists.';
    }

    final existing = _racks[idx];
    final clampedShelves = shelfCount.clamp(1, 10);

    // Update box QR codes & clamp shelf numbers if shelfCount decreased
    final updatedBoxes = existing.boxes.map((b) {
      final safeShelf = b.shelfNumber.clamp(1, clampedShelves);
      return RackBox(
        boxId: b.boxId,
        name: b.name,
        shelfNumber: safeShelf,
        qrCodeData: 'SPAREDOC://$cleanNewId/${b.boxId}',
      );
    }).toList();

    _racks[idx] = RackLocation(
      rackId: cleanNewId,
      name: name.trim(),
      colorHex: existing.colorHex,
      shelfCount: clampedShelves,
      boxes: updatedBoxes,
    );

    // Cascade rackId & shelf clamp to all parts inside this rack
    for (int i = 0; i < _parts.length; i++) {
      if (_parts[i].rackId == oldRackId) {
        _parts[i] = _parts[i].copyWith(
          rackId: cleanNewId,
          shelfNumber: _parts[i].shelfNumber.clamp(1, clampedShelves),
        );
      }
    }

    await _saveToPrefs();
    if (cleanNewId != oldRackId) {
      unawaited(_firestoreSync.deleteRack(oldRackId));
    }
    unawaited(_firestoreSync.upsertRack(_racks[idx]));
    final updatedParts = _parts.where((p) => p.rackId == cleanNewId).toList();
    if (updatedParts.isNotEmpty) {
      unawaited(_firestoreSync.upsertPartsBulk(updatedParts));
    }
    notifyListeners();
    return null;
  }

  /// Deletes a rack. If parts exist, requires a valid reassignment box or returns an error.
  Future<String?> deleteRack(
    String rackId, {
    String? reassignToRackId,
    String? reassignToBoxId,
    int? reassignToShelf,
  }) async {
    final partsInRack = getPartsInRack(rackId);
    if (partsInRack.isNotEmpty) {
      if (reassignToRackId == null ||
          reassignToBoxId == null ||
          reassignToShelf == null ||
          reassignToRackId == rackId) {
        return 'Cannot delete "$rackId" because ${partsInRack.length} part(s) are assigned to it. Reassign them first.';
      }
      for (int i = 0; i < _parts.length; i++) {
        if (_parts[i].rackId == rackId) {
          _parts[i] = _parts[i].copyWith(
            rackId: reassignToRackId,
            boxNumber: reassignToBoxId,
            shelfNumber: reassignToShelf,
          );
        }
      }
    }

    _racks.removeWhere((r) => r.rackId == rackId);
    await _saveToPrefs();
    unawaited(_firestoreSync.deleteRack(rackId));
    if (partsInRack.isNotEmpty && reassignToRackId != null) {
      final reassigned =
          _parts.where((p) => p.rackId == reassignToRackId).toList();
      unawaited(_firestoreSync.upsertPartsBulk(reassigned));
    }
    notifyListeners();
    return null;
  }

  /// Adds a box to a rack, enforcing global Box ID uniqueness.
  Future<String?> addBox(String rackId, RackBox box) async {
    final rackIdx = _racks.indexWhere((r) => r.rackId == rackId);
    if (rackIdx == -1) return 'Rack "$rackId" not found.';

    final cleanBoxId = box.boxId.trim().toUpperCase();
    if (cleanBoxId.isEmpty) return 'Box ID cannot be empty.';

    final boxExistsGlobally = _racks.any(
      (r) => r.boxes.any((b) => b.boxId.toUpperCase() == cleanBoxId),
    );
    if (boxExistsGlobally) {
      return 'Box ID "$cleanBoxId" already exists in another rack.';
    }

    final rack = _racks[rackIdx];
    final safeShelf = box.shelfNumber.clamp(1, rack.shelfCount);
    final updatedBoxes = List<RackBox>.from(rack.boxes)
      ..add(RackBox(
        boxId: cleanBoxId,
        name: box.name.trim(),
        shelfNumber: safeShelf,
        qrCodeData: 'SPAREDOC://$rackId/$cleanBoxId',
      ));

    _racks[rackIdx] = RackLocation(
      rackId: rack.rackId,
      name: rack.name,
      colorHex: rack.colorHex,
      shelfCount: rack.shelfCount,
      boxes: updatedBoxes,
    );

    await _saveToPrefs();
    unawaited(_firestoreSync.upsertRack(_racks[rackIdx]));
    notifyListeners();
    return null;
  }

  /// Updates a box and cascades boxId / shelfNumber changes to parts inside it.
  Future<String?> updateBox(
    String rackId,
    String oldBoxId, {
    required String newBoxId,
    required String name,
    required int shelfNumber,
  }) async {
    final rackIdx = _racks.indexWhere((r) => r.rackId == rackId);
    if (rackIdx == -1) return 'Rack "$rackId" not found.';

    final cleanNewId = newBoxId.trim().toUpperCase();
    if (cleanNewId.isEmpty) return 'Box ID cannot be empty.';

    if (cleanNewId != oldBoxId) {
      final exists = _racks.any(
        (r) => r.boxes.any((b) => b.boxId.toUpperCase() == cleanNewId),
      );
      if (exists) return 'Box ID "$cleanNewId" already exists.';
    }

    final rack = _racks[rackIdx];
    final safeShelf = shelfNumber.clamp(1, rack.shelfCount);
    final updatedBoxes = rack.boxes.map((b) {
      if (b.boxId == oldBoxId) {
        return RackBox(
          boxId: cleanNewId,
          name: name.trim(),
          shelfNumber: safeShelf,
          qrCodeData: 'SPAREDOC://$rackId/$cleanNewId',
        );
      }
      return b;
    }).toList();

    _racks[rackIdx] = RackLocation(
      rackId: rack.rackId,
      name: rack.name,
      colorHex: rack.colorHex,
      shelfCount: rack.shelfCount,
      boxes: updatedBoxes,
    );

    // Cascade boxNumber & shelfNumber to all parts in this box
    for (int i = 0; i < _parts.length; i++) {
      if (_parts[i].boxNumber == oldBoxId) {
        _parts[i] = _parts[i].copyWith(
          boxNumber: cleanNewId,
          shelfNumber: safeShelf,
        );
      }
    }

    await _saveToPrefs();
    unawaited(_firestoreSync.upsertRack(_racks[rackIdx]));
    final cascadedParts = _parts.where((p) => p.boxNumber == cleanNewId).toList();
    if (cascadedParts.isNotEmpty) {
      unawaited(_firestoreSync.upsertPartsBulk(cascadedParts));
    }
    notifyListeners();
    return null;
  }

  /// Deletes a box. If parts exist inside, requires a reassignment target box.
  Future<String?> deleteBox(
    String rackId,
    String boxId, {
    String? reassignToRackId,
    String? reassignToBoxId,
    int? reassignToShelf,
  }) async {
    final partsInBox = getPartsInBox(boxId);
    if (partsInBox.isNotEmpty) {
      if (reassignToRackId == null ||
          reassignToBoxId == null ||
          reassignToShelf == null ||
          reassignToBoxId == boxId) {
        return 'Cannot delete "$boxId" because ${partsInBox.length} part(s) are inside. Reassign them first.';
      }
      for (int i = 0; i < _parts.length; i++) {
        if (_parts[i].boxNumber == boxId) {
          _parts[i] = _parts[i].copyWith(
            rackId: reassignToRackId,
            boxNumber: reassignToBoxId,
            shelfNumber: reassignToShelf,
          );
        }
      }
    }

    final rackIdx = _racks.indexWhere((r) => r.rackId == rackId);
    if (rackIdx != -1) {
      final rack = _racks[rackIdx];
      _racks[rackIdx] = RackLocation(
        rackId: rack.rackId,
        name: rack.name,
        colorHex: rack.colorHex,
        shelfCount: rack.shelfCount,
        boxes: rack.boxes.where((b) => b.boxId != boxId).toList(),
      );
      await _saveToPrefs();
      unawaited(_firestoreSync.upsertRack(_racks[rackIdx]));
      if (partsInBox.isNotEmpty && reassignToBoxId != null) {
        final reassigned =
            _parts.where((p) => p.boxNumber == reassignToBoxId).toList();
        unawaited(_firestoreSync.upsertPartsBulk(reassigned));
      }
      notifyListeners();
    }
    return null;
  }
}
