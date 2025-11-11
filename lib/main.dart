import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Praktikum Geolocator (Dasar)', // Ini judul dari aplikasinya
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      debugShowCheckedModeBanner: false, // Untuk menyembunyikan tulisan "debug" di pojok kanan atas
      home: MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget { // Widget stateful karena data lokasi akan berubah secara realtime
  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  Position? _currentPosition; // Menyimpan posisi lokasi terkini
  String? _errorMessage; // Menyimpan pesan error jika gagal mengambil lokasi
  StreamSubscription<Position>? _positionStream;
  String? _currentAddress; // Menyimpan alamat hasil konversi dari koordinat 
  String? _distanceToPNB; // Menambahkan variabel untuk menyimpan jarak ke PNB

  // Titik tetap (koordinat PNB)
  final double pnbLatitude = -8.792140;
  final double pnbLongitude = 115.176857;

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<Position> _getPermissionAndLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled(); // Cek apakah layanan lokasi (GPS) di perangkat aktif
    if (!serviceEnabled) {
      return Future.error('Layanan lokasi tidak aktif. Harap aktifkan GPS.'); // Jika tidak aktif kirim pesan error
    }

    permission = await Geolocator.checkPermission(); // Cek izin lokasi dari aplikasi
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission(); // Jika ditolak akan ada pesan meminta izin
      if (permission == LocationPermission.denied) {
        return Future.error('Izin lokasi ditolak.'); // Jika tetap ditolak maka disini kita kirim error
      }
    }

    if (permission == LocationPermission.deniedForever) { // Jika ditolak permanen nantinya meampilkan pesan error
      return Future.error(
        'Izin lokasi ditolak permanen. Harap ubah di pengaturan aplikasi.',
      );
    }

    return await Geolocator.getCurrentPosition( // Jika izin sudah diberikan maka akan mengambil posisi pengguna
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  // --- FUNGSI AKSI (TOMBOL) ---

  /**
   * Aksi untuk tombol 'Dapatkan Lokasi Sekarang'.
   * Mengambil lokasi satu kali saja.
   */
  void _handleGetLocation() async {
    try {
      Position position = await _getPermissionAndLocation(); // Mendapatkan lokasi setelah izin disetujui
      setState(() {
        _currentPosition = position; // Menyimpan posisi saat ini
        _errorMessage = null;
      });

      _getAddressFromLatLng(position); // Mendapatkan alamat dari koordinat
      _calculateDistanceToPNB(position);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  void _handleStartTracking() {
    _positionStream?.cancel();

    final LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );

    try {
      _positionStream =
          Geolocator.getPositionStream(
            locationSettings: locationSettings,
          ).listen((Position position) {
            setState(() {
              _currentPosition = position;
              _errorMessage = null;
            });
            _getAddressFromLatLng(position);
            _calculateDistanceToPNB(position);
          }, onError: (e) {
            setState(() {
              _errorMessage = e.toString();
          });
        });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    }
  }

  void _handleStopTracking() {
    _positionStream?.cancel();
    setState(() {
      _errorMessage = "Pelacakan dihentikan.";
    });
  }

  void _getAddressFromLatLng(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      Placemark place = placemarks[0];
      setState(() {
        _currentAddress =
            "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
      });
    } catch (e) {
      setState(() {
        _errorMessage = "Gagal mendapatkan alamat: ${e.toString()}";
      });
    }
  }

  // Fungsinya untuk menghitung jarak ke PNB
  void _calculateDistanceToPNB(Position position) {
    double distanceInMeters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      pnbLatitude,
      pnbLongitude,
    );

    // ubah ke format km dengan 2 desimal
    double distanceInKm = distanceInMeters / 1000;

    setState(() {
      _distanceToPNB = "${distanceInKm.toStringAsFixed(2)} km";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Praktikum Geolocator (Dasar)")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on, size: 50, color: Colors.blue),
                SizedBox(height: 16),

                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 150),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_errorMessage != null)
                        Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),

                      SizedBox(height: 16),

                      if (_currentPosition != null)
                        Text(
                          "Lat: ${_currentPosition!.latitude}\nLng: ${_currentPosition!.longitude}",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      if (_currentAddress != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            "Alamat: $_currentAddress",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                            ),
                          ),
                        ),
                      if (_distanceToPNB != null) // Menampilkan jarak ke PNB secara real time
                        Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Text(
                            "Jarak ke PNB: $_distanceToPNB",
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                SizedBox(height: 32),

                ElevatedButton.icon(
                  icon: Icon(Icons.location_searching),
                  label: Text('Dapatkan Lokasi Sekarang'),
                  onPressed: _handleGetLocation,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 40),
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: Icon(Icons.play_arrow),
                      label: Text('Mulai Lacak'),
                      onPressed: _handleStartTracking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: Icon(Icons.stop),
                      label: Text('Henti Lacak'),
                      onPressed: _handleStopTracking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}