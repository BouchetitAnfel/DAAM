import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../services/order_service.dart';
import 'auth_provider.dart';

///
final ordersProvider = FutureProvider<List<Order>>((ref) {
  ref.watch(authProvider); 
  return OrderService.getMine();
});
