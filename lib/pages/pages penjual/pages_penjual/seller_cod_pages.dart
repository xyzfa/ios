import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../config/api_config.dart';
import '../../../services/pesanan_service.dart';
import '../../../services/session.dart';
import '../../../services/camera_service.dart';
import '../../../theme/reloop_theme.dart';
import '../../cod_map_picker_page.dart';

import 'dart:math' as math;

import 'dart:convert';

import 'package:http/http.dart' as http;

class CodAppointment {
  const CodAppointment({
    required this.date,
    required this.time,
    required this.location,
    this.note = '',
    this.latitude = 0,
    this.longitude = 0,
  });

  final DateTime date;
  final TimeOfDay time;
  final String location;
  final String note;
  final double latitude;
  final double longitude;

  String get tanggalApi =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String get waktuApi =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  String get formattedDate =>
      '${date.day} ${_monthName(date.month)} ${date.year}';
  String get formattedTime =>
      '${time.hour.toString().padLeft(2, '0')}.${time.minute.toString().padLeft(2, '0')} WIB';

  static String _monthName(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];
}

class CodSchedulePage extends StatefulWidget {
  const CodSchedulePage({
    super.key,
    required this.orderId,
    required this.productName,
    this.initialLatitude,
    this.initialLongitude,
  });

  final String orderId;
  final String productName;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  State<CodSchedulePage> createState() => _CodSchedulePageState();
}

class _CodSchedulePageState extends State<CodSchedulePage> {
  final _formKey = GlobalKey<FormState>();
  final _location = TextEditingController();
  final _note = TextEditingController();
  DateTime? _date;
  TimeOfDay? _time;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _latitude = widget.initialLatitude;
    _longitude = widget.initialLongitude;
  }

  @override
  void dispose() {
    _location.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      helpText: 'Pilih tanggal COD',
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      helpText: 'Pilih waktu COD',
    );
    if (time != null) setState(() => _time = time);
  }

  Future<void> _pickMapPoint() async {
    final point = await Navigator.push<CodMapPoint>(
      context,
      MaterialPageRoute<CodMapPoint>(
        builder: (_) => CodMapPickerPage(
          initialLatitude: _latitude,
          initialLongitude: _longitude,
        ),
      ),
    );
    if (point != null && mounted) {
      setState(() {
        _latitude = point.latitude;
        _longitude = point.longitude;
        if (point.placeName != null && point.placeName!.isNotEmpty) {
          _location.text = point.placeName!;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    if (_date == null || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal dan waktu pertemuan.')),
      );
      return;
    }
    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih titik lokasi COD pada peta.')),
      );
      return;
    }
    final appointment = CodAppointment(
      date: _date!,
      time: _time!,
      location: _location.text.trim(),
      note: _note.text.trim(),
      latitude: _latitude!,
      longitude: _longitude!,
    );

    final orderId = int.tryParse(widget.orderId);
    if (orderId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nomor pesanan tidak valid.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await PesananService.simpanJadwalCod(
        pesananId: orderId,
        tanggal: appointment.tanggalApi,
        waktu: appointment.waktuApi,
        namaTitik: appointment.location,
        latitude: appointment.latitude,
        longitude: appointment.longitude,
        catatan: appointment.note,
      );
      if (mounted) Navigator.pop(context, appointment);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text(
        'Jadwalkan COD',
        style: TextStyle(fontFamily: 'Poppins'),
      ),
    ),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          _infoCard(
            Icons.receipt_long_outlined,
            'Pesanan ${widget.orderId}',
            widget.productName,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE7F5EF),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.handshake_outlined, color: reloopGreen),
                SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Tentukan waktu dan titik temu yang sudah disepakati dengan pembeli. Setelah jadwal disimpan, pembeli akan menerima notifikasi.',
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Detail pertemuan',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: darkGreen,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E9E7)),
            ),
            child: Column(
              children: [
                _pickerTile(
                  Icons.calendar_month_outlined,
                  'Tanggal',
                  _date == null
                      ? 'Pilih tanggal pertemuan'
                      : CodAppointment(
                          date: _date!,
                          time: const TimeOfDay(hour: 0, minute: 0),
                          location: '',
                        ).formattedDate,
                  _pickDate,
                ),
                const SizedBox(height: 8),
                _pickerTile(
                  Icons.schedule_outlined,
                  'Waktu',
                  _time?.format(context) ?? 'Pilih waktu pertemuan',
                  _pickTime,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _location,
                  minLines: 2,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Lokasi COD',
                    hintText: 'Contoh: Gerbang Utama Polines',
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    filled: true,
                    fillColor: const Color(0xFFF7F8F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Lokasi pertemuan wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _pickMapPoint,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: reloopGreen,
                      side: const BorderSide(color: reloopGreen),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      textStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined),
                    label: Text(
                      _latitude == null
                          ? 'Pilih titik COD di peta'
                          : 'Ubah titik COD di peta',
                    ),
                  ),
                ),
                if (_latitude != null && _longitude != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.my_location_outlined,
                        size: 15,
                        color: reloopGreen,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Koordinat: ${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Catatan untuk pembeli',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: darkGreen,
                        ),
                      ),
                    ),
                    Text(
                      'Opsional',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _note,
                  minLines: 2,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Titik temu atau informasi tambahan',
                    hintStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Colors.grey.shade500,
                    ),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 26),
                      child: Icon(Icons.notes_outlined),
                    ),
                    alignLabelWithHint: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF7F8F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _infoCard(
            Icons.map_outlined,
            'Pilih titik di peta',
            'Geser peta, atur zoom, lalu pilih penanda di tengah. Alamat dan koordinat akan disimpan bersama jadwal.',
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: reloopGreen,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                _isSaving ? 'Menyimpan jadwal...' : 'Simpan Jadwal COD',
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class CodOrderDetailPage extends StatelessWidget {
  const CodOrderDetailPage({
    super.key,
    required this.orderId,
    required this.productName,
    required this.price,
    required this.appointment,
    this.imageUrl,
    this.quantity = 1,
    this.isSeller = false,
    this.paymentMethod = 'tunai',
    this.alreadyConfirmed = false,
    this.hasPaymentProof = false,
  });

  final String orderId;
  final String productName;
  final String price;
  final CodAppointment appointment;
  final String? imageUrl;
  final int quantity;
  final bool isSeller;
  final String paymentMethod;
  final bool alreadyConfirmed;
  final bool hasPaymentProof;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: codAppBar(context, 'Siap COD'),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Persiapkan pertemuanmu',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: darkGreen,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6D6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF2D27A), width: 1),
              ),
              child: const Text(
                'Lanjut ke Siap COD',
                style: TextStyle(
                  color: reloopGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _productSummary(),
        const SizedBox(height: 16),
        _appointmentCard(),
        const SizedBox(height: 16),
        _locationPermissionCard(context),
        const SizedBox(height: 16),
        const Text(
          'Tanpa izin lokasi, informasi janji temu tetap bisa dilihat, tetapi posisi tidak dibagikan.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.45),
        ),
      ],
    ),
  );

  Widget _productSummary() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 72,
            height: 72,
            child: imageUrl == null || imageUrl!.isEmpty
                ? Container(
                    color: const Color(0xFFE8F5F0),
                    child: const Icon(Icons.shopping_bag_outlined),
                  )
                : Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    headers: ApiConfig.imageRequestHeaders(imageUrl!),
                    errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                productName,
                style: const TextStyle(fontSize: 15, color: darkGreen),
              ),
              const SizedBox(height: 4),
              Text(
                price,
                style: const TextStyle(
                  color: reloopGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$quantity barang · COD',
                style: const TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _appointmentCard() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE6E9E7)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Janji temu COD',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 14),
        _appointmentLine(Icons.location_on_outlined, appointment.location),
        const SizedBox(height: 12),
        _appointmentLine(
          Icons.calendar_month_outlined,
          '${appointment.formattedDate}\nPukul ${appointment.formattedTime}',
        ),
        const SizedBox(height: 14),
        _catatanCod(),
      ],
    ),
  );

  Widget _catatanCod() {
    final catatan = appointment.note.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE4F5EF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        catatan.isEmpty
            ? 'Bertemu di titik COD yang telah disepakati.'
            : catatan,
        style: const TextStyle(fontSize: 13, height: 1.4, color: darkGreen),
      ),
    );
  }

  Widget _appointmentLine(IconData icon, String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: reloopGreen),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(fontSize: 13, height: 1.4, color: darkGreen),
        ),
      ),
    ],
  );

  Widget _locationPermissionCard(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE6E9E7)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
            color: Color(0xFFE3F6F0),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.location_on_outlined,
            color: reloopGreen,
            size: 30,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Aktifkan lokasi untuk COD',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Bagikan posisi kamu kepada pembeli agar kalian lebih mudah bertemu di titik COD.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.45),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE4F5EF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check_circle_outline, size: 22, color: reloopGreen),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hanya selama COD berlangsung',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: darkGreen,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Lokasi dibagikan selama sesi COD dan berhenti setelah pesanan selesai. Izinkan akses lokasi saat aplikasi digunakan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => _aktifkanLokasi(context),
            child: const Text(
              'Aktifkan Lokasi',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _aktifkanLokasi(BuildContext context) async {
    final completed = await bukaPelacakanCod(
      context,
      orderId: orderId,
      destination: appointment.location,
      productName: productName,
      price: price,
      appointment: appointment,
      isSeller: isSeller,
      paymentMethod: paymentMethod,
      alreadyConfirmed: alreadyConfirmed,
      hasPaymentProof: hasPaymentProof,
      imageUrl: imageUrl,
    );
    if (context.mounted) Navigator.pop(context, completed == true);
  }
}

Future<bool?> bukaPelacakanCod(
  BuildContext context, {
  required String orderId,
  required String destination,
  required String productName,
  required String price,
  required CodAppointment appointment,
  required bool isSeller,
  required String paymentMethod,
  required bool alreadyConfirmed,
  required bool hasPaymentProof,
  bool isReady = true,
  String? imageUrl,
}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Aktifkan layanan lokasi perangkat terlebih dahulu.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Izin lokasi diperlukan untuk Pelacakan COD.');
    }
    if (!context.mounted) return null;

    return await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => CodTrackingPage(
          orderId: orderId,
          destination: destination,
          productName: productName,
          price: price,
          appointment: appointment,
          isReady: isReady,
          isSeller: isSeller,
          paymentMethod: paymentMethod,
          alreadyConfirmed: alreadyConfirmed,
          hasPaymentProof: hasPaymentProof,
          autoStartSharing: isReady,
          imageUrl: imageUrl,
        ),
      ),
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
    return null;
  }
}

class CodTrackingPage extends StatefulWidget {
  const CodTrackingPage({
    super.key,
    required this.orderId,
    required this.destination,
    required this.productName,
    required this.price,
    required this.appointment,
    this.isReady = false,
    this.isSeller = false,
    this.paymentMethod = 'tunai',
    this.alreadyConfirmed = false,
    this.hasPaymentProof = false,
    this.autoStartSharing = false,
    this.imageUrl,
  });

  final String orderId;
  final String destination;
  final String productName;
  final String price;
  final CodAppointment appointment;
  final bool isReady;
  final bool isSeller;
  final String paymentMethod;
  final bool alreadyConfirmed;
  final bool hasPaymentProof;
  final bool autoStartSharing;
  final String? imageUrl;

  @override
  State<CodTrackingPage> createState() => _CodTrackingPageState();
}

class _CodTrackingPageState extends State<CodTrackingPage> {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _mapFitted = false;
  final Map<String, List<LatLng>> _rutePengguna = {};
  final Set<String> _ruteSedangDimuat = {};
  StreamSubscription<Position>? _positionSubscription;
  Map<String, dynamic>? _latestLocation;
  bool _loadingLocation = true;
  bool _fetchingTrackingData = false;
  bool _sharingLocation = false;
  bool _completingOrder = false;
  String? _locationError;
  Timer? _trackingRefresh;
  String? _orderStatus;
  bool _cancelledOrderHandled = false;

  String get orderId => widget.orderId;
  String get destination => widget.destination;
  String get productName => widget.productName;
  String get price => widget.price;
  CodAppointment get appointment => widget.appointment;
  static const bool _tampilkanTombolLain = false;

  // cache nama lokasi per koordinat, agar tidak mencari ulang setiap 5 detik
  final Map<String, String> _namaLokasiCache = {};
  final Map<String, DateTime> _gagalSejak = {};
  final Set<String> _sedangDicari = {};

  String _kunciKoordinat(double lat, double lng) =>
      '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}';

  Future<void> _muatRute(Map<String, dynamic> lokasi, String role) async {
    final lat = _lat(lokasi);
    final lng = _lng(lokasi);
    if (lat == null || lng == null || !_adaTitikCod) return;
    final key =
        '$role:${_kunciKoordinat(lat, lng)}:${_kunciKoordinat(appointment.latitude, appointment.longitude)}';
    if (_rutePengguna.containsKey(key) || !_ruteSedangDimuat.add(key)) return;
    try {
      final uri = Uri.https(
        'router.project-osrm.org',
        '/route/v1/driving/$lng,$lat;${appointment.longitude},${appointment.latitude}',
        {'overview': 'full', 'geometries': 'geojson', 'steps': 'false'},
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = payload['routes'] as List?;
      if (response.statusCode != 200 || routes == null || routes.isEmpty)
        return;
      final coordinates =
          (routes.first as Map)['geometry']['coordinates'] as List;
      final points = coordinates
          .whereType<List>()
          .where((point) => point.length >= 2)
          .map(
            (point) => LatLng(
              (point[1] as num).toDouble(),
              (point[0] as num).toDouble(),
            ),
          )
          .toList();
      if (mounted && points.length > 1) {
        setState(() => _rutePengguna[key] = points);
      }
    } catch (_) {
      // Garis lurus tetap ditampilkan jika layanan rute tidak tersedia.
    } finally {
      _ruteSedangDimuat.remove(key);
    }
  }

  // nama lokasi untuk satu pengguna, atau teks cadangan jika belum ada
  String _namaUntuk(Map<String, dynamic>? l, String cadangan) {
    if (l == null) return cadangan;
    final lat = _lat(l);
    final lng = _lng(l);
    if (lat == null || lng == null) return cadangan;
    return _namaLokasiCache[_kunciKoordinat(lat, lng)] ?? cadangan;
  }

  Future<void> _cariNamaLokasi() async {
    for (final l in _locations) {
      final isMe = _isMe(l);
      unawaited(_muatRute(l, isMe ? 'kamu' : 'lawan'));
      final lat = _lat(l);
      final lng = _lng(l);
      if (lat == null || lng == null) continue;

      final key = _kunciKoordinat(lat, lng);
      if (_namaLokasiCache.containsKey(key) || _sedangDicari.contains(key)) {
        continue;
      }
      final gagal = _gagalSejak[key];
      if (gagal != null &&
          DateTime.now().difference(gagal) < const Duration(seconds: 30)) {
        continue;
      }

      _sedangDicari.add(key);
      final nama = await _reverseNominatim(lat, lng);
      _sedangDicari.remove(key);

      if (!mounted) return;
      setState(() {
        if (nama != null) {
          _namaLokasiCache[key] = nama;
          _gagalSejak.remove(key);
        } else {
          _gagalSejak[key] = DateTime.now();
        }
      });
    }
  }

  // reverse geocoding lewat Nominatim (OpenStreetMap), tidak butuh plugin
  Future<String?> _reverseNominatim(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      });

      final res = await http
          .get(
            uri,
            headers: {
              'User-Agent': 'com.reloop.mobile/1.0',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) return null;

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final addr = (body['address'] as Map?)?.cast<String, dynamic>() ?? {};

      final bagian = [
        addr['road'],
        addr['neighbourhood'] ?? addr['suburb'],
        addr['village'] ?? addr['city_district'],
        addr['city'] ?? addr['town'] ?? addr['county'],
      ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();

      if (bagian.isNotEmpty) return bagian.take(3).join(', ');

      final display = body['display_name'];
      if (display is String && display.isNotEmpty) {
        return display.split(',').take(3).join(',').trim();
      }
      return null;
    } catch (e) {
      debugPrint('Gagal mencari nama lokasi: $e');
      return null;
    }
  }

  String? get _myIdText =>
      (Session.user['id'] ?? Session.user['user_id'])?.toString();

  String get _labelLawan => widget.isSeller ? 'Pembeli' : 'Penjual';

  bool get _adaTitikCod =>
      appointment.latitude != 0 || appointment.longitude != 0;

  @override
  void initState() {
    super.initState();
    _loadLatestLocation();
    _trackingRefresh = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _loadLatestLocation(),
    );
    if (widget.autoStartSharing) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _startSharingLocation(),
      );
    }
  }

  @override
  void dispose() {
    _trackingRefresh?.cancel();
    _positionSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLatestLocation() async {
    if (_fetchingTrackingData) return;
    _fetchingTrackingData = true;
    try {
      final data = await PesananService.fetchPelacakan(int.parse(orderId));
      if (mounted && data != null) {
        setState(() {
          _latestLocation = data;
          _orderStatus = data['status_pesanan']?.toString() ?? _orderStatus;
        });
        if (widget.isSeller &&
            data['status_pesanan'] == 'dibatalkan' &&
            !_cancelledOrderHandled) {
          _cancelledOrderHandled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).pop(false);
          });
        }
        _cariNamaLokasi();
        _fitMapToLocations();
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _locationError = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      _fetchingTrackingData = false;
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  void _fitMapToLocations() {
    if (_mapFitted || !_mapReady || !_adaTitikCod) return;
    final points = <LatLng>[
      LatLng(appointment.latitude, appointment.longitude),
      for (final location in _locations)
        if (_lat(location) != null && _lng(location) != null)
          LatLng(_lat(location)!, _lng(location)!),
    ];
    if (points.length < 2) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(52),
          maxZoom: 16,
        ),
      );
      _mapFitted = true;
    });
  }

  List<Map<String, dynamic>> get _locations {
    final values = _latestLocation?['locations'];
    if (values is List) {
      return values
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    // compatibilitas dengan respons lama yang hanya berisi satu lokasi
    if (_latestLocation?['latitude'] != null ||
        _latestLocation?['lat'] != null) {
      return [_latestLocation!];
    }
    return const [];
  }

  bool _isMe(Map<String, dynamic> location) =>
      location['user_id']?.toString() == _myIdText;

  Map<String, dynamic>? _lokasi({required bool saya}) {
    for (final location in _locations) {
      if (_isMe(location) == saya) return location;
    }
    return null;
  }

  double? _lat(Map<String, dynamic> l) =>
      double.tryParse((l['latitude'] ?? l['lat'] ?? '').toString());

  double? _lng(Map<String, dynamic> l) => double.tryParse(
    (l['longitude'] ?? l['lng'] ?? l['lon'] ?? '').toString(),
  );

  // estimasi jalan kaki sekitar 80 meter per menit
  String _menitKe(Map<String, dynamic>? l) {
    if (l == null || !_adaTitikCod) return '-';
    final lat = _lat(l);
    final lng = _lng(l);
    if (lat == null || lng == null) return '-';
    final meter = Geolocator.distanceBetween(
      lat,
      lng,
      appointment.latitude,
      appointment.longitude,
    );
    var menit = (meter / 80).ceil();
    if (menit < 1) menit = 1;
    return '$menit menit';
  }

  String _jarakKe(Map<String, dynamic>? l) {
    if (l == null || !_adaTitikCod) return '- • Jalan kaki';
    final lat = _lat(l);
    final lng = _lng(l);
    if (lat == null || lng == null) return '- • Jalan kaki';
    final meter = Geolocator.distanceBetween(
      lat,
      lng,
      appointment.latitude,
      appointment.longitude,
    );
    return '${meter.round()} m • Jalan kaki';
  }

  Future<void> _startSharingLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Aktifkan layanan lokasi perangkat terlebih dahulu.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi diperlukan untuk membagikan posisi COD.');
      }

      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      await _sendLocation(current);
      if (!mounted) return;

      await _positionSubscription?.cancel();
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
          ).listen(
            (position) {
              _sendLocation(position);
            },
            onError: (Object error) {
              if (mounted) {
                setState(() => _locationError = 'Gagal membaca lokasi: $error');
              }
            },
          );
      setState(() {
        _sharingLocation = true;
        _locationError = null;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _sharingLocation = false;
          _locationError = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Future<void> _sendLocation(Position position) async {
    final location = <String, dynamic>{
      'latitude': position.latitude,
      'longitude': position.longitude,
      'user_id': Session.user['id'] ?? Session.user['user_id'],
      'user': {'nama': Session.nama},
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (mounted) {
      final locations = [
        ..._locations.where(
          (item) =>
              item['user_id']?.toString() != location['user_id']?.toString(),
        ),
        location,
      ];
      setState(() => _latestLocation = {'locations': locations});
    }
    try {
      await PesananService.kirimLokasi(
        pesananId: int.parse(orderId),
        latitude: position.latitude,
        longitude: position.longitude,
      );
      if (mounted) setState(() => _locationError = null);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _locationError = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }

  Future<void> _stopSharingLocation() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    if (mounted) setState(() => _sharingLocation = false);
  }

  Widget _chipLokasi() {
    final aktif = _sharingLocation;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: aktif
            ? reloopGreen.withValues(alpha: 0.10)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: aktif
              ? reloopGreen.withValues(alpha: 0.45)
              : Colors.grey.shade300,
        ),
      ),
      child: Text(
        aktif ? 'Lokasi aktif' : 'Lokasi belum aktif',
        style: TextStyle(
          color: aktif ? reloopGreen : Colors.black54,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // koordinat GPS dikonversi ke meter relatif terhadap titik temu (x: timur, y: utara)
  Offset? _offsetMeter(Map<String, dynamic>? l) {
    if (l == null || !_adaTitikCod) return null;
    final lat = _lat(l);
    final lng = _lng(l);
    if (lat == null || lng == null) return null;
    final dx =
        (lng - appointment.longitude) *
        111320 *
        math.cos(appointment.latitude * math.pi / 180);
    final dy = (lat - appointment.latitude) * 110540;
    return Offset(dx, dy);
  }

  // skala piksel per meter agar pembeli dan penjual selalu terlihat di peta
  double _skala(Offset? a, Offset? b, double w, double h) {
    var maks = 0.0;
    for (final o in [a, b]) {
      if (o != null) maks = math.max(maks, o.distance);
    }
    return math.min(w, h) * 0.32 / math.max(maks, 50);
  }

  Widget _peta() {
    final lokSaya = _lokasi(saya: true);
    final lokLawan = _lokasi(saya: false);
    final namaTitik = appointment.location.trim().isEmpty
        ? 'Titik temu'
        : appointment.location.trim();
    final rute = <Polyline>[];
    for (final entry in <(Map<String, dynamic>?, bool)>[
      (lokSaya, true),
      (lokLawan, false),
    ]) {
      final lokasi = entry.$1;
      if (lokasi == null || _lat(lokasi) == null || _lng(lokasi) == null)
        continue;
      final routeKey =
          '${entry.$2 ? 'kamu' : 'lawan'}:${_kunciKoordinat(_lat(lokasi)!, _lng(lokasi)!)}:${_kunciKoordinat(appointment.latitude, appointment.longitude)}';
      final routePoints = _rutePengguna[routeKey];
      if (routePoints == null || routePoints.length < 2) continue;
      rute.add(
        Polyline(
          points: routePoints,
          color: (entry.$2 ? reloopGreen : Colors.blue).withValues(alpha: 0.88),
          strokeWidth: 5,
          borderColor: Colors.white,
          borderStrokeWidth: 2,
        ),
      );
    }

    final markers = <Marker>[
      Marker(
        point: LatLng(appointment.latitude, appointment.longitude),
        width: 44,
        height: 48,
        alignment: Alignment.bottomCenter,
        child: const Icon(Icons.location_on, color: Colors.black87, size: 42),
      ),
      for (final entry in <(Map<String, dynamic>?, bool)>[
        (lokSaya, true),
        (lokLawan, false),
      ])
        if (entry.$1 != null &&
            _lat(entry.$1!) != null &&
            _lng(entry.$1!) != null)
          Marker(
            point: LatLng(_lat(entry.$1!)!, _lng(entry.$1!)!),
            width: 28,
            height: 28,
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: entry.$2 ? reloopGreen : Colors.blue,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 4),
                ],
              ),
            ),
          ),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD8E1D8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 260,
        child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: LatLng(appointment.latitude, appointment.longitude),
            initialZoom: 15,
            minZoom: 3,
            maxZoom: 19,
            onMapReady: () {
              _mapReady = true;
              _fitMapToLocations();
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'reloop_mobile',
              maxNativeZoom: 19,
            ),
            PolylineLayer(polylines: rute),
            MarkerLayer(markers: markers),
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                margin: const EdgeInsets.all(5),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 8, color: Colors.black54),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoLokasi(String label, String alamat, Color warna) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 9,
          height: 9,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                height: 1.35,
                color: darkGreen,
              ),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: alamat),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _infoLokasiCard(
    Map<String, dynamic>? saya,
    Map<String, dynamic>? lawan,
  ) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE6E9E7)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoLokasi(
          'Kamu',
          _namaUntuk(saya, 'Lokasi belum tersedia'),
          reloopGreen,
        ),
        _infoLokasi(
          '$_labelLawan',
          _namaUntuk(lawan, 'Menunggu lokasi dibagikan'),
          Colors.blue,
        ),
        _infoLokasi(
          'Titik COD',
          appointment.location.trim().isEmpty
              ? 'Titik temu COD'
              : appointment.location.trim(),
          Colors.black87,
        ),
      ],
    ),
  );

  Widget _titikLegenda(Color warna, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 13, color: darkGreen)),
    ],
  );

  Widget _kartuEta(
    String judul,
    Map<String, dynamic>? l, {
    Color warnaAngka = reloopGreen,
  }) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E9E7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 6),
          Text(
            _menitKe(l),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: warnaAngka,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _jarakKe(l),
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    ),
  );

  Widget _janjiCard() {
    final catatan = appointment.note.trim();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6E9E7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Janji temu COD',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: darkGreen,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 22,
                color: reloopGreen,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  destination,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: darkGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 22,
                color: reloopGreen,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${appointment.formattedDate}\nPukul ${appointment.formattedTime}',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: darkGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE4F5EF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              catatan.isEmpty
                  ? 'Bertemu di titik COD yang telah disepakati.'
                  : catatan,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: darkGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saya = _lokasi(saya: true);
    final lawan = _lokasi(saya: false);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: reloopGreen,
        foregroundColor: Colors.white,
        surfaceTintColor: reloopGreen,
        scrolledUnderElevation: 0,
        title: const Text(
          'Pelacakan COD',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
        children: [
          Row(
            children: [
              _chipLokasi(),
              const Spacer(),
              Text(
                _latestLocation == null
                    ? 'Menunggu lokasi'
                    : 'Diperbarui baru saja',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _peta(),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _titikLegenda(reloopGreen, 'Kamu'),
              _titikLegenda(Colors.blue, _labelLawan),
              _titikLegenda(Colors.black87, 'Titik COD'),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _kartuEta('Kamu ke titik temu', saya),
              const SizedBox(width: 12),
              _kartuEta(
                '$_labelLawan ke titik temu',
                lawan,
                warnaAngka: Colors.black87,
              ),
            ],
          ),
          _infoLokasiCard(saya, lawan),
          const SizedBox(height: 14),
          _janjiCard(),
          const SizedBox(height: 10),
          if (_locationError != null) ...[
            Text(
              _locationError!,
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ],
          if (_loadingLocation)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: CircularProgressIndicator(color: reloopGreen),
              ),
            ),
          Text(
            _orderStatus == 'bertemu'
                ? 'Kedua pihak sudah sampai di titik COD.'
                : (_locations.any((item) => item['status_lokasi'] == 'di_titik')
                      ? 'Salah satu pihak sudah sampai. Menunggu pihak lainnya.'
                      : 'Estimasi dapat berubah. Lokasi berhenti dibagikan setelah pesanan selesai.'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 16),
          if (widget.isReady &&
              !widget.alreadyConfirmed &&
              _orderStatus != 'dibatalkan') ...[
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: reloopGreen,
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _completingOrder
                    ? null
                    : () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Lanjut ke konfirmasi selesai?'),
                            content: const Text(
                              'Pastikan barang sudah diserahkan dan transaksi COD '
                              'sudah selesai.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: const Text('Lanjutkan'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true || !context.mounted) return;

                        if (widget.isSeller) {
                          if (!widget.hasPaymentProof) {
                            await showDialog<void>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text(
                                  'Bukti pembayaran belum tersedia',
                                ),
                                content: const Text(
                                  'Pembeli harus mengambil foto bukti pembayaran, lalu menekan “Simpan Bukti & Lanjut” sebelum pesanan dapat dikonfirmasi selesai.',
                                ),
                                actions: [
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext),
                                    child: const Text('Mengerti'),
                                  ),
                                ],
                              ),
                            );
                            return;
                          }

                          setState(() => _completingOrder = true);
                          try {
                            await PesananService.konfirmasiSelesai(
                              int.parse(orderId),
                            );
                            if (context.mounted) Navigator.pop(context, true);
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.toString().replaceFirst(
                                      'Exception: ',
                                      '',
                                    ),
                                  ),
                                ),
                              );
                            }
                          } finally {
                            if (mounted) {
                              setState(() => _completingOrder = false);
                            }
                          }
                          return;
                        }

                        final completed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute<bool>(
                            builder: (_) => CodPaymentProofPage(
                              orderId: orderId,
                              productName: productName,
                              price: price,
                              appointment: appointment,
                              isSeller: widget.isSeller,
                              paymentMethod: widget.paymentMethod,
                              imageUrl: widget.imageUrl,
                            ),
                          ),
                        );
                        if (context.mounted && completed == true) {
                          Navigator.pop(context, true);
                        }
                      },
                child: Text(
                  _completingOrder
                      ? 'Menyelesaikan pesanan...'
                      : 'Konfirmasi Pesanan Selesai',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (widget.isReady && widget.alreadyConfirmed) ...[
            const Text(
              'Konfirmasi kamu sudah tersimpan. Menunggu pihak lain menyelesaikan transaksi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: darkGreen),
            ),
            const SizedBox(height: 10),
          ],
          if (_tampilkanTombolLain) ...[
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: reloopGreen,
                  side: const BorderSide(color: reloopGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _sharingLocation
                    ? _stopSharingLocation
                    : _startSharingLocation,
                icon: Icon(
                  _sharingLocation
                      ? Icons.stop_circle_outlined
                      : Icons.share_location_outlined,
                ),
                label: Text(
                  _sharingLocation
                      ? 'Berhenti membagikan lokasi'
                      : 'Aktifkan lokasi untuk tracking',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: reloopGreen,
                  side: const BorderSide(color: reloopGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text(
                  'Kembali Ke Detail Pesanan',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

PreferredSizeWidget codAppBar(BuildContext context, String title) => AppBar(
  backgroundColor: reloopGreen,
  foregroundColor: Colors.white,
  surfaceTintColor: reloopGreen,
  scrolledUnderElevation: 0,
  elevation: 0,
  automaticallyImplyLeading: false,
  titleSpacing: 16,
  title: Row(
    children: [
      IconButton(
        onPressed: () => Navigator.pop(context),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        icon: const Icon(Icons.arrow_back, color: Colors.white, size: 21),
      ),
      const SizedBox(width: 12),
      Text(
        title,
        style: const TextStyle(
          fontFamily: 'Poppins',
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 16,
          letterSpacing: 0.5,
        ),
      ),
    ],
  ),
);

class _PetaPainter extends CustomPainter {
  _PetaPainter({
    required this.cod,
    required this.kamu,
    required this.lawan,
    required this.warnaLawan,
  });

  final Offset cod;
  final Offset kamu;
  final Offset lawan;
  final Color warnaLawan;

  @override
  void paint(Canvas canvas, Size size) {
    Rect r(double x, double y, double w, double h) => Rect.fromLTWH(
      x * size.width,
      y * size.height,
      w * size.width,
      h * size.height,
    );

    // latar peta
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF1F0EA),
    );

    // taman
    final taman = Paint()..color = const Color(0xFFD3E8D3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        r(0.60, 0.04, 0.36, 0.26),
        const Radius.circular(18),
      ),
      taman,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        r(0.02, 0.66, 0.20, 0.32),
        const Radius.circular(18),
      ),
      taman,
    );

    // blok bangunan
    final blok = Paint()..color = const Color(0xFFE2E1DA);
    for (final b in [
      r(0.04, 0.06, 0.18, 0.22),
      r(0.27, 0.06, 0.15, 0.22),
      r(0.04, 0.36, 0.18, 0.18),
      r(0.27, 0.36, 0.15, 0.18),
      r(0.60, 0.36, 0.34, 0.18),
      r(0.60, 0.74, 0.14, 0.22),
      r(0.27, 0.74, 0.15, 0.22),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(b, const Radius.circular(4)),
        blok,
      );
    }

    // jalan
    final jalan = Paint()..color = Colors.white;
    canvas.drawRect(r(0, 0.60, 1, 0.08), jalan);
    canvas.drawRect(r(0.46, 0, 0.07, 1), jalan);

    // rute putus-putus dengan pola L
    _garisPutus(canvas, kamu, Offset(cod.dx, kamu.dy), reloopGreen);
    _garisPutus(canvas, Offset(cod.dx, kamu.dy), cod, reloopGreen);
    _garisPutus(canvas, cod, Offset(cod.dx, lawan.dy), warnaLawan);
    _garisPutus(canvas, Offset(cod.dx, lawan.dy), lawan, warnaLawan);
  }

  // menggambar garis putus-putus sederhana dari a ke b
  void _garisPutus(Canvas canvas, Offset a, Offset b, Color warna) {
    final paint = Paint()
      ..color = warna
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final jarak = (b - a).distance;
    if (jarak == 0) return;
    final arah = (b - a) / jarak;

    var d = 0.0;
    var nyala = true;
    while (d < jarak) {
      final panjang = nyala ? 7.0 : 5.0;
      final akhir = math.min(d + panjang, jarak);
      if (nyala) {
        canvas.drawLine(a + arah * d, a + arah * akhir, paint);
      }
      d += panjang;
      nyala = !nyala;
    }
  }

  @override
  bool shouldRepaint(covariant _PetaPainter old) =>
      old.cod != cod || old.kamu != kamu || old.lawan != lawan;
}

class CodProofCameraPage extends StatefulWidget {
  const CodProofCameraPage({super.key});

  @override
  State<CodProofCameraPage> createState() => _CodProofCameraPageState();
}

class _CodProofCameraPageState extends State<CodProofCameraPage> {
  CameraController? _controller;
  String? _error;
  bool _initializing = true;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    final oldController = _controller;
    _controller = null;
    if (mounted) {
      setState(() {
        _initializing = true;
        _error = null;
      });
    }
    await releaseCameraController(oldController);

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      CameraDescription? selectedCamera;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.back) {
          selectedCamera = camera;
          break;
        }
      }
      if (selectedCamera == null && kIsWeb && cameras.isNotEmpty) {
        // Laptop umumnya melaporkan webcam sebagai kamera eksternal/depan.
        // camera_web membalik hasil tangkapan agar foto akhirnya tidak mirror.
        selectedCamera = cameras.first;
      }
      if (selectedCamera == null) {
        throw Exception('Kamera belakang tidak tersedia di perangkat ini.');
      }

      controller = await initializeCameraWithFallback(
        selectedCamera,
        presets: const [ResolutionPreset.medium, ResolutionPreset.low],
        enableAudio: false,
      );
      if (!mounted) {
        await releaseCameraController(controller);
        return;
      }
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (error) {
      await releaseCameraController(controller);
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _initializing = false;
      });
    }
  }

  Future<void> _retryCamera() async {
    if (_initializing || _capturing) return;
    await _initializeCamera();
  }

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final image = await controller.takePicture();
      if (mounted) Navigator.pop(context, image);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $error')));
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) unawaited(releaseCameraController(controller));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: codAppBar(context, 'FOTO BUKTI PEMBAYARAN'),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: _initializing
                  ? const CircularProgressIndicator(color: reloopGreen)
                  : _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _retryCamera,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    )
                  : CameraPreview(_controller!),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: _controller == null || _capturing
                    ? null
                    : _takePhoto,
                style: FilledButton.styleFrom(
                  backgroundColor: reloopGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _capturing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt_outlined),
                label: Text(_capturing ? 'Menyimpan foto...' : 'Ambil Foto'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class CodPaymentProofPage extends StatefulWidget {
  const CodPaymentProofPage({
    super.key,
    required this.orderId,
    required this.productName,
    required this.price,
    required this.appointment,
    required this.isSeller,
    required this.paymentMethod,
    this.imageUrl,
  });

  final String orderId;
  final String productName;
  final String price;
  final CodAppointment appointment;
  final bool isSeller;
  final String paymentMethod;
  final String? imageUrl;

  @override
  State<CodPaymentProofPage> createState() => _CodPaymentProofPageState();
}

class _CodPaymentProofPageState extends State<CodPaymentProofPage> {
  XFile? _proofImage;
  Uint8List? _proofImageBytes;
  bool _submitting = false;
  bool _proofUploaded = false;

  Future<void> _openCamera() async {
    try {
      final image = await Navigator.push<XFile>(
        context,
        MaterialPageRoute<XFile>(builder: (_) => const CodProofCameraPage()),
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (mounted) {
          setState(() {
            _proofImage = image;
            _proofImageBytes = bytes;
            _proofUploaded = false;
          });
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _uploadProof() async {
    final image = _proofImage;
    if (image == null || _submitting) return;
    setState(() => _submitting = true);
    try {
      // Let Flutter paint the progress state before reading or compressing a
      // potentially large camera image.
      await WidgetsBinding.instance.endOfFrame;
      if (!_proofUploaded) {
        await PesananService.uploadBuktiPembayaran(
          int.parse(widget.orderId),
          image,
        );
        _proofUploaded = true;
      }
      if (!mounted) return;
      final verified = await Navigator.push<bool>(
        context,
        MaterialPageRoute<bool>(
          builder: (_) => CodCompletionPage(
            orderId: widget.orderId,
            productName: widget.productName,
            price: widget.price,
            appointment: widget.appointment,
            isSeller: widget.isSeller,
            paymentMethod: widget.paymentMethod,
            imageUrl: widget.imageUrl,
          ),
        ),
      );
      if (!mounted) return;
      if (verified == true) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Status belum terverifikasi. Periksa foto bukti lalu coba lagi.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _cancelOrder() async {
    if (_submitting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Color(0xFFD32F2F)),
        title: const Text(
          'Batalkan pesanan?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: Color(0xFFD32F2F),
          ),
        ),
        content: const Text(
          'Pesanan akan berstatus dibatalkan dan tidak dapat dilanjutkan. Yakin ingin membatalkan pesanan ini?',
          style: TextStyle(fontFamily: 'Poppins'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Tidak',
              style: TextStyle(fontFamily: 'Poppins', color: Colors.black54),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Ya, Batalkan',
              style: TextStyle(fontFamily: 'Poppins'),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await PesananService.batalkanPesanan(int.parse(widget.orderId));
      if (!mounted) return;

      final navigator = Navigator.of(context);
      navigator.pop(false);
      navigator.pop(false);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: pageBg,
    appBar: AppBar(
      backgroundColor: reloopGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: reloopGreen,
      scrolledUnderElevation: 0,
      title: const Text(
        'Foto Bukti Pembayaran',
        style: TextStyle(fontFamily: 'Poppins'),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          widget.productName,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: darkGreen,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Total ${widget.price} · ${widget.paymentMethod == 'tunai' ? 'Tunai saat COD' : 'QRIS'}',
          style: const TextStyle(fontFamily: 'Poppins', color: Colors.black54),
        ),
        const SizedBox(height: 18),
        Container(
          height: 300,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE6E9E7)),
          ),
          child: _proofImage == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 64,
                      color: reloopGreen,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Foto bukti',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: darkGreen,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Ambil foto bukti pembayaran dengan kamera',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                )
              : Image.memory(_proofImageBytes!, fit: BoxFit.contain),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _submitting ? null : _openCamera,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Ambil Foto dengan Kamera'),
            style: OutlinedButton.styleFrom(
              foregroundColor: reloopGreen,
              side: const BorderSide(color: reloopGreen),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Kamera belakang digunakan untuk mengambil bukti pembayaran. Foto tersimpan sebagai bukti transaksi dan dapat dilihat admin.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, height: 1.4, color: Colors.black54),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: reloopGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _proofImage == null || _submitting ? null : _uploadProof,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.cloud_upload_outlined),
            label: Text(
              _submitting
                  ? (_proofUploaded
                        ? 'Memeriksa transaksi...'
                        : 'Mengunggah bukti...')
                  : (_proofUploaded
                        ? 'Coba Konfirmasi Lagi'
                        : 'Simpan Bukti & Lanjut'),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _submitting ? null : _cancelOrder,
            icon: const Icon(Icons.cancel_outlined),
            label: const Text(
              'Batalkan Pesanan',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: Color(0xFFD32F2F),
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFD32F2F),
              side: const BorderSide(color: Color(0xFFD32F2F)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class CodCompletionPage extends StatelessWidget {
  const CodCompletionPage({
    super.key,
    required this.orderId,
    required this.productName,
    required this.price,
    required this.appointment,
    required this.isSeller,
    required this.paymentMethod,
    this.imageUrl,
  });

  final String orderId;
  final String productName;
  final String price;
  final CodAppointment appointment;
  final bool isSeller;
  final String paymentMethod;
  final String? imageUrl;

  Future<bool> _konfirmasi() async {
    try {
      await PesananService.konfirmasiSelesai(int.parse(orderId));
    } catch (_) {
      // Still read the persisted order; the POST may have committed even if
      // its response was interrupted.
    }

    try {
      final latestOrder = await PesananService.fetchDetail(int.parse(orderId));
      final currentUserConfirmed = isSeller
          ? latestOrder.penjualSudahKonfirmasiSelesai
          : latestOrder.pembeliSudahKonfirmasiSelesai;
      return latestOrder.status == 'selesai' &&
          latestOrder.buktiPembayaranPath?.isNotEmpty == true &&
          currentUserConfirmed;
    } catch (_) {
      return false;
    }
  }

  Widget _gambarProduk() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 72,
        height: 72,
        child: imageUrl == null || imageUrl!.isEmpty
            ? Container(
                color: const Color(0xFFE8F5F0),
                child: const Icon(Icons.shopping_bag_outlined),
              )
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                headers: ApiConfig.imageRequestHeaders(imageUrl!),
                errorBuilder: (_, _, _) => const Icon(Icons.image_outlined),
              ),
      ),
    );
  }

  Widget _barisRingkasan(String label, String value, {bool tebal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: tebal ? darkGreen : Colors.black54,
                fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: tebal ? 16 : 13,
              color: tebal ? reloopGreen : darkGreen,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    var checking = false;
    var verified = false;
    final metode = paymentMethod == 'qris' ? 'QRIS saat COD' : 'Tunai saat COD';

    return Scaffold(
      backgroundColor: pageBg,
      appBar: codAppBar(context, 'Konfirmasi Selesai'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: const BoxDecoration(
                color: Color(0xFFE3F6F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.handshake_outlined,
                color: reloopGreen,
                size: 46,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'COD sudah berhasil?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: darkGreen,
            ),
          ),
          if (isSeller) ...[
            const SizedBox(height: 8),
            const Text(
              'Pastikan barang sudah diserahkan kepada pembeli dan pembayaran sudah diterima.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 20),
          ],

          // kartu produk
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E9E7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _gambarProduk(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            productName,
                            style: const TextStyle(
                              fontSize: 15,
                              color: darkGreen,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            price,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: reloopGreen,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '1 barang • COD',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${appointment.formattedDate} • ${appointment.formattedTime}\n${appointment.location}',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: darkGreen,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ringkasan transaksi
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE6E9E7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ringkasan transaksi',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: darkGreen,
                  ),
                ),
                const SizedBox(height: 6),
                _barisRingkasan('Pembayaran', metode),
                const Divider(height: 1, color: Color(0xFFEDE8F0)),
                _barisRingkasan('Total pembayaran', price, tebal: true),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (!isSeller) ...[
            // peringatan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE4F5EF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, color: reloopGreen, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Peringatan sebelum Konfirmasi!',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: darkGreen,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Pastikan Kamu sudah menerima barang dari penjual dan sudah menyelesaikan transaksi.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
          ],

          // tombol
          SizedBox(
            height: 50,
            child: StatefulBuilder(
              builder: (context, setButtonState) => FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: verified
                      ? const Color(0xFFE3F6F0)
                      : reloopGreen,
                  foregroundColor: verified ? darkGreen : Colors.white,
                  disabledBackgroundColor: verified
                      ? const Color(0xFFE3F6F0)
                      : reloopGreen,
                  disabledForegroundColor: verified ? darkGreen : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: checking || verified
                    ? null
                    : () async {
                        setButtonState(() => checking = true);
                        final success = await _konfirmasi();
                        if (!context.mounted) return;
                        if (!success) {
                          Navigator.pop(context, false);
                          return;
                        }
                        setButtonState(() {
                          checking = false;
                          verified = true;
                        });
                        await Future<void>.delayed(
                          const Duration(milliseconds: 1200),
                        );
                        if (context.mounted) Navigator.pop(context, true);
                      },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (checking) ...[
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (verified) ...[
                      const Icon(
                        Icons.check_circle,
                        color: reloopGreen,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      checking ? 'Mengecek Bukti...' : 'Konfirmasi Selesai',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: verified ? darkGreen : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

Widget _infoCard(IconData icon, String title, String body) => Container(
  padding: const EdgeInsets.all(15),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: const Color(0xFFE7EBE8)),
  ),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: reloopGreen),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: const TextStyle(color: Colors.black54, height: 1.4),
            ),
          ],
        ),
      ),
    ],
  ),
);

Widget _pickerTile(
  IconData icon,
  String title,
  String value,
  VoidCallback onTap,
) => Card(
  child: ListTile(
    leading: Icon(icon, color: reloopGreen),
    title: Text(title),
    subtitle: Text(value),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  ),
);
