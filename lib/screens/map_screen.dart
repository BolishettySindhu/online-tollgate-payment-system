import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  Position? currentPosition;
  final MapController _mapController = MapController();

  List<Map<String, dynamic>> tollList = [];
  StreamSubscription<Position>? positionStream;

  final AudioPlayer _player = AudioPlayer();
  final TextEditingController searchController = TextEditingController();

  Set<String> paidTolls = {};
  Set<String> favoriteTolls = {};

  @override
  void initState() {
    super.initState();
    fetchTolls();
    loadFavorites();
    startLiveTracking();
  }

  @override
  void dispose() {
    positionStream?.cancel();
    _player.dispose();
    searchController.dispose();
    super.dispose();
  }

  // 🔥 FETCH TOLLS
  Future<void> fetchTolls() async {
    final snapshot =
        await FirebaseFirestore.instance.collection('tolls').get();

    tollList = snapshot.docs.map((doc) => doc.data()).toList();

    if (!mounted) return;
    setState(() {});
  }

  // ❤️ LOAD FAVORITES
  Future<void> loadFavorites() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snap = await FirebaseFirestore.instance
        .collection("favorites")
        .where("uid", isEqualTo: user.uid)
        .get();

    favoriteTolls =
        snap.docs.map((e) => e['tollName'].toString()).toSet();

    setState(() {});
  }

  // 📍 LOCATION TRACKING
  Future<void> startLiveTracking() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.requestPermission();

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    Position initialPosition = await Geolocator.getCurrentPosition(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.high),
    );

    if (!mounted) return;

    setState(() => currentPosition = initialPosition);

    positionStream = Geolocator.getPositionStream(
      locationSettings:
          const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((position) {
      if (!mounted) return;

      setState(() => currentPosition = position);

      _mapController.move(
        LatLng(position.latitude, position.longitude),
        15,
      );

      checkNearestToll(position);
    });
  }

  // 🔥 DISTANCE LOGIC (100 METERS)
  void checkNearestToll(Position position) {
    for (var toll in tollList) {
      final lat = (toll['latitude'] as num).toDouble();
      final lng = (toll['longitude'] as num).toDouble();

      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );

      if (distance <= 100 && !paidTolls.contains(toll['name'])) {
        paidTolls.add(toll['name']);

        saveNearbyToll(toll); // 📍 SAVE NEARBY
        autoPayToll(toll, distance / 1000);
      }
    }
  }

  // 📍 SAVE NEARBY TOLL
  Future<void> saveNearbyToll(Map toll) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection("nearby_tolls").add({
      "uid": user.uid,
      "tollName": toll['name'],
      "time": Timestamp.now(),
    });
  }

  // 💳 AUTO PAYMENT
  Future<void> autoPayToll(Map toll, double distanceKm) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;

    final userRef =
        FirebaseFirestore.instance.collection("users").doc(uid);

    final userDoc = await userRef.get();
    if (!userDoc.exists) return;

    final data = userDoc.data()!;
    int wallet = (data['wallet'] ?? 0).toInt();

    int amount = (distanceKm * 25).round();
    if (amount <= 0) amount = 80;

    if (wallet < amount) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Not enough balance")),
      );
      return;
    }

    // 💰 Deduct
    await userRef.update({
      "wallet": FieldValue.increment(-amount),
    });

    // 🧾 SAVE TRANSACTION (RECEIPT)
    await FirebaseFirestore.instance.collection("transactions").add({
      "uid": uid,
      "tollName": toll['name'],
      "amount": amount,
      "distance": distanceKm,
      "vehicleNumber": data['vehicleNumber'],
      "date": Timestamp.now(),
    });

    // 🔊 SOUND FIXED
    await _player.play(AssetSource('assets/sounds/beep.wav'));

    // 📢 MESSAGE
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("✅ Paid ₹$amount at ${toll['name']}")),
    );
  }

  // ❤️ TOGGLE FAVORITE
  Future<void> toggleFavorite(Map toll) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final name = toll['name'];

    if (favoriteTolls.contains(name)) {
      final snap = await FirebaseFirestore.instance
          .collection("favorites")
          .where("uid", isEqualTo: user.uid)
          .where("tollName", isEqualTo: name)
          .get();

      for (var d in snap.docs) {
        await d.reference.delete();
      }

      favoriteTolls.remove(name);
    } else {
      await FirebaseFirestore.instance.collection("favorites").add({
        "uid": user.uid,
        "tollName": name,
      });

      favoriteTolls.add(name);
    }

    setState(() {});
  }

  // 🔍 SEARCH
  Future<void> searchPlace(String query) async {
    final url =
        "https://nominatim.openstreetmap.org/search?q=$query&format=json";

    final res = await http.get(Uri.parse(url));

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      if (data.isNotEmpty) {
        _mapController.move(
          LatLng(
            double.parse(data[0]['lat']),
            double.parse(data[0]['lon']),
          ),
          15,
        );
      }
    }
  }

  // 📍 MARKERS
  List<Marker> buildMarkers() {
    List<Marker> markers = [];

    for (var toll in tollList) {
      final isFav = favoriteTolls.contains(toll['name']);

      markers.add(
        Marker(
          point: LatLng(
            (toll['latitude'] as num).toDouble(),
            (toll['longitude'] as num).toDouble(),
          ),
          width: 80,
          height: 80,
          child: Column(
            children: [
              GestureDetector(
                onTap: () => toggleFavorite(toll),
                child: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: Colors.pink,
                ),
              ),
              const Icon(Icons.location_on, color: Colors.red),
            ],
          ),
        ),
      );
    }

    if (currentPosition != null) {
      markers.add(
        Marker(
          point: LatLng(
              currentPosition!.latitude, currentPosition!.longitude),
          width: 40,
          height: 40,
          child: const Icon(Icons.my_location, color: Colors.blue),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Live Toll Detection"),
        backgroundColor: Colors.orange,
      ),
      body: currentPosition == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: TextField(
                    controller: searchController,
                    onSubmitted: searchPlace,
                    decoration: InputDecoration(
                      hintText: "Search place...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: LatLng(
                        currentPosition!.latitude,
                        currentPosition!.longitude,
                      ),
                      initialZoom: 15,
                    ),
                    children: [
                      TileLayer(
                        tileProvider:  NetworkTileProvider(),
                        urlTemplate:
                            "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                      ),
                      MarkerLayer(markers: buildMarkers()),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}