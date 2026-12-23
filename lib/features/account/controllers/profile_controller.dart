import 'package:flutter/foundation.dart';

import '../../auth/controllers/session_controller.dart';
import '../services/account_service.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this.service, this.session);
  final AccountService service;
  final SessionController session;

  void clear() {}
}
