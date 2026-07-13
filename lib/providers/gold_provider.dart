import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:bookkeeper/models/gold_asset.dart';
import 'package:bookkeeper/core/database/dao/gold_asset_dao.dart';

// ==================== 金价数据 ====================

class GoldPricePoint {
  final DateTime date;
  final int price; // 每克金价（分）

  const GoldPricePoint({required this.date, required this.price});
}

class GoldPriceState {
  final int currentPrice;
  final int yesterdayClose;
  final bool isLoading;
  final bool isRefreshing;
  final String? error;
  final List<GoldPricePoint> priceHistory;
  final String selectedPeriod; // '30d' | '1y' | '5y'

  const GoldPriceState({
    this.currentPrice = 0,
    this.yesterdayClose = 0,
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
    this.priceHistory = const [],
    this.selectedPeriod = '30d',
  });

  int get change => currentPrice - yesterdayClose;

  double get changePercent =>
      yesterdayClose == 0 ? 0 : change / yesterdayClose * 100;

  bool get isUp => change > 0;
  bool get isDown => change < 0;
}

final goldPriceProvider =
    NotifierProvider<GoldPriceNotifier, GoldPriceState>(
  GoldPriceNotifier.new,
);

class GoldPriceNotifier extends Notifier<GoldPriceState> {
  Timer? _pollTimer;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 6);

  @override
  GoldPriceState build() {
    ref.onDispose(() {
      _pollTimer?.cancel();
      _client.close();
    });
    _init();
    return const GoldPriceState(isLoading: true);
  }

  Future<void> _init() async {
    await Future.wait([
      fetchCurrentPrice(),
      _fetchHistory(),
    ]);
    _startPolling();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => fetchCurrentPrice(isSilent: true),
    );
  }

  Future<void> fetchCurrentPrice({bool isSilent = false}) async {
    if (!isSilent) {
      state = GoldPriceState(
        currentPrice: state.currentPrice,
        yesterdayClose: state.yesterdayClose,
        isRefreshing: state.currentPrice > 0,
        isLoading: state.currentPrice == 0,
        priceHistory: state.priceHistory,
        selectedPeriod: state.selectedPeriod,
      );
    }

    try {
      final uri = Uri.parse('https://hq.sinajs.cn/list=au9999');
      final request = await _client.getUrl(uri);
      request.headers.set('Referer', 'https://finance.sina.com.cn/');
      request.headers.set('User-Agent',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      final match = RegExp(r'"([^"]*)"').firstMatch(body);
      if (match != null) {
        final parts = match.group(1)!.split(',');
        if (parts.length >= 4) {
          final yesterdayClose =
              (double.parse(parts[1]) * 100).round();
          final currentPrice =
              (double.parse(parts[3]) * 100).round();

          state = GoldPriceState(
            currentPrice: currentPrice,
            yesterdayClose: yesterdayClose,
            isLoading: false,
            isRefreshing: false,
            priceHistory: state.priceHistory,
            selectedPeriod: state.selectedPeriod,
          );
          return;
        }
      }
      state = GoldPriceState(
        isLoading: false,
        isRefreshing: false,
        error: '金价数据解析失败',
        priceHistory: state.priceHistory,
        selectedPeriod: state.selectedPeriod,
      );
    } catch (e) {
      if (!isSilent) {
        state = GoldPriceState(
          currentPrice: state.currentPrice,
          yesterdayClose: state.yesterdayClose,
          isLoading: false,
          isRefreshing: false,
          error: '网络异常，下拉刷新重试',
          priceHistory: state.priceHistory,
          selectedPeriod: state.selectedPeriod,
        );
      }
    }
  }

  Future<void> _fetchHistory() async {
    try {
      final uri = Uri.parse(
        'https://stock2.finance.sina.com.cn/futures/api/jsonp.php/'
        'InnerFuturesNewService.getDailyKLine?symbol=AU9999',
      );
      final request = await _client.getUrl(uri);
      request.headers.set('Referer', 'https://finance.sina.com.cn/');
      request.headers.set('User-Agent',
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      final jsonMatch = RegExp(r'\[\[.*\]\]', dotAll: true).firstMatch(body);
      if (jsonMatch != null) {
        final raw = jsonMatch.group(0)!;
        final list = json.decode(raw) as List;
        final points = list.map((item) {
          final arr = item as List;
          return GoldPricePoint(
            date: DateTime.parse(arr[0] as String),
            price: (double.parse(arr[4] as String) * 100).round(),
          );
        }).toList();
        state = GoldPriceState(
          currentPrice: state.currentPrice,
          yesterdayClose: state.yesterdayClose,
          isLoading: state.isLoading,
          isRefreshing: state.isRefreshing,
          priceHistory: points,
          selectedPeriod: state.selectedPeriod,
        );
      }
    } catch (_) {
      // 历史数据获取失败不影响实时价格展示
    }
  }

  void setPeriod(String period) {
    state = GoldPriceState(
      currentPrice: state.currentPrice,
      yesterdayClose: state.yesterdayClose,
      isLoading: state.isLoading,
      isRefreshing: state.isRefreshing,
      priceHistory: state.priceHistory,
      selectedPeriod: period,
    );
  }

  List<GoldPricePoint> filteredHistory() {
    final now = DateTime.now();
    switch (state.selectedPeriod) {
      case '30d':
        final cutoff = now.subtract(const Duration(days: 35));
        return state.priceHistory
            .where((p) => p.date.isAfter(cutoff))
            .toList();
      case '1y':
        final cutoff = now.subtract(const Duration(days: 400));
        return state.priceHistory
            .where((p) => p.date.isAfter(cutoff))
            .toList();
      case '5y':
        return state.priceHistory;
      default:
        return state.priceHistory;
    }
  }
}

// ==================== 黄金资产 CRUD ====================

class GoldAssetsState {
  final List<GoldAsset> assets;

  const GoldAssetsState({this.assets = const []});

  GoldAssetsState copyWith({List<GoldAsset>? assets}) {
    return GoldAssetsState(assets: assets ?? this.assets);
  }
}

final goldAssetsProvider =
    AsyncNotifierProvider<GoldAssetsNotifier, GoldAssetsState>(
  GoldAssetsNotifier.new,
);

class GoldAssetsNotifier extends AsyncNotifier<GoldAssetsState> {
  final GoldAssetDao _dao = GoldAssetDao();

  @override
  Future<GoldAssetsState> build() async {
    final assets = await _dao.getAll();
    return GoldAssetsState(assets: assets);
  }

  Future<void> addAsset(GoldAsset asset) async {
    await _dao.insert(asset);
    ref.invalidateSelf();
  }

  Future<void> deleteAsset(int id) async {
    await _dao.delete(id);
    ref.invalidateSelf();
  }

  Future<void> updateAsset(GoldAsset asset) async {
    await _dao.update(asset);
    ref.invalidateSelf();
  }
}
