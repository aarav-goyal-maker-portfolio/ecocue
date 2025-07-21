import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class ConnectivityProvider extends ChangeNotifier {
  // Remove singleton pattern - let Provider manage instances
  // static final _instance = ConnectivityProvider._internal();
  // factory ConnectivityProvider() => _instance;
  // ConnectivityProvider._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _isConnected = true;
  bool _hasInitialized = false;
  bool _isDisposed = false; // Add disposal tracking

  bool get isConnected => _isConnected;
  bool get hasInitialized => _hasInitialized;

  void initialize() {
    if (_hasInitialized || _isDisposed) return;
    
    _hasInitialized = true;
    _checkInitialConnection();
    _subscription = _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  Future<void> _checkInitialConnection() async {
    if (_isDisposed) return;
    
    try {
      final results = await _connectivity.checkConnectivity();
      if (!_isDisposed) {
        _updateConnectionStatus(results);
      }
    } catch (e) {
      // Handle potential errors during connectivity check
      print('Error checking initial connection: $e');
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    if (_isDisposed) return;
    
    final wasConnected = _isConnected;
    _isConnected = !results.contains(ConnectivityResult.none);
    
    if (wasConnected != _isConnected && !_isDisposed) {
      notifyListeners();
    }
  }

  Future<bool> checkConnection() async {
    if (_isDisposed) return _isConnected;
    
    try {
      final results = await _connectivity.checkConnectivity();
      if (!_isDisposed) {
        _updateConnectionStatus(results);
      }
      return _isConnected;
    } catch (e) {
      print('Error checking connection: $e');
      return _isConnected;
    }
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    _subscription = null;
    super.dispose();
  }

  // Optional: Method to reset state for testing
  void reset() {
    if (_isDisposed) return;
    
    _subscription?.cancel();
    _subscription = null;
    _hasInitialized = false;
    _isConnected = true;
  }
}