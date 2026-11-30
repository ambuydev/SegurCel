import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/localization_service.dart';
import '../services/purchase_service.dart';
import '../services/vault_service.dart';
import '../utils/file_helper.dart';
import '../utils/promo_code_helper.dart';
import 'pin_screen.dart';

class PaywallScreen extends StatefulWidget {
  final VaultService vaultService;
  final UserProfile? userProfile;
  final bool isEmergency;

  const PaywallScreen({
    super.key,
    required this.vaultService,
    this.userProfile,
    this.isEmergency = false,
  });

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final _authService = AuthService();
  final _loc = LocalizationService();
  final _promoCodeController = TextEditingController();
  Timer? _countdownTimer;
  int _remainingMillis = 0;
  String _selectedPlan = 'yearly';
  bool _isLoading = false;
  bool _isRedeemingPromo = false;

  List<ProductDetails> _products = [];

  @override
  void initState() {
    super.initState();
    if (widget.isEmergency) {
      _selectedPlan = 'emergency_6m';
    }
    _startCountdown();
    _loadProducts();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _promoCodeController.dispose();
    super.dispose();
  }

  Future<void> _redeemPromoCode() async {
    final code = _promoCodeController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    final user = _authService.currentUser;
    if (user == null) return;

    setState(() => _isRedeemingPromo = true);

    try {
      // 1. Barrera 1: Validación Matemática Módulo 10 (Estilo Cédula Uruguaya)
      if (!PromoCodeHelper.isValidPromoCodeFormat(code)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ El código ingresado es matemáticamente inválido.'),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      // 2. Barrera 2: Verificación de Autorización y Único Uso en Firestore
      final promoDocRef = FirebaseFirestore.instance.collection('promo_codes').doc(code);
      final promoSnapshot = await promoDocRef.get();

      if (!promoSnapshot.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Este código promocional no existe o no ha sido emitido por el Administrador.'),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final promoData = promoSnapshot.data();
      final isUsed = promoData?['used'] as bool? ?? false;

      if (isUsed) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('⚠️ Este código promocional ya fue utilizado por otro usuario.'),
              backgroundColor: Colors.orangeAccent,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      // 3. Marcar código como Usado en Firestore y activar Premium en el perfil
      await promoDocRef.set({
        'used': true,
        'usedByUid': user.uid,
        'usedByEmail': user.email ?? '',
        'usedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final isFamilyCode = promoData?['isFamilyCode'] as bool? ?? false;
      final ownerUid = promoData?['ownerUid'] as String?;

      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await userRef.set({
        'isPremium': true,
        'subscriptionType': isFamilyCode ? 'family_member' : 'promo_gift',
        'familyOwnerUid': isFamilyCode ? ownerUid : null,
        'promoCodeUsed': code,
        'selfDestructedAt': null,
        'gracePeriodExpiresAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        _promoCodeController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 ¡Código Módulo 10 Canjeado con Éxito! Ahora eres Premium.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        await widget.vaultService.checkVaultExists();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => PinScreen(vaultService: widget.vaultService),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al canjear código: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isRedeemingPromo = false);
    }
  }

  void _startCountdown() {
    if (widget.userProfile?.gracePeriodExpiresAt != null) {
      _updateRemainingTime();
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        _updateRemainingTime();
      });
    }
  }

  void _updateRemainingTime() {
    final expires = widget.userProfile?.gracePeriodExpiresAt ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final diff = expires - now;

    if (mounted) {
      setState(() {
        _remainingMillis = diff > 0 ? diff : 0;
      });
    }
  }



  Future<void> _loadProducts() async {
    try {
      final products = await PurchaseService.fetchProducts();
      if (mounted) {
        setState(() => _products = products);
      }
    } catch (_) {}
  }

  String _formatCountdown(int millis) {
    if (millis <= 0) return '00h : 00m : 00s';
    final duration = Duration(milliseconds: millis);
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '${hours}h : ${minutes}m : ${seconds}s';
  }

  Future<void> _activateSubscription() async {
    final user = _authService.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      if (_products.isNotEmpty) {
        String targetProductID = PurchaseService.yearlyID;
        if (_selectedPlan == 'monthly') targetProductID = PurchaseService.monthlyID;
        if (_selectedPlan == 'family_yearly') targetProductID = PurchaseService.familyYearlyID;
        if (_selectedPlan == 'family_monthly') targetProductID = PurchaseService.familyMonthlyID;

        final matchingProduct = _products.firstWhere(
          (p) => p.id == targetProductID,
          orElse: () => _products.first,
        );

        await PurchaseService.buyProduct(matchingProduct);
        return;
      }

      final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await userRef.set({
        'isPremium': true,
        'subscriptionType': _selectedPlan,
        'selfDestructedAt': null,
        'gracePeriodExpiresAt': null,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_loc.text('activate_pro')),
            backgroundColor: Colors.green,
          ),
        );

        await widget.vaultService.checkVaultExists();
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => PinScreen(vaultService: widget.vaultService),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scaffoldBg = isDark ? const Color(0xFF10141D) : const Color(0xFFF0F4F8);
    final cardBg = isDark ? const Color(0xFF1E2538) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF10141D);
    final textSubColor = isDark ? Colors.white70 : const Color(0xFF4A5568);
    final inputFillColor = isDark ? const Color(0xFF10141D) : const Color(0xFFF0F4F8);
    final accentAmber = isDark ? Colors.amberAccent : const Color(0xFFD97706);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: textColor,
        elevation: 0,
        title: Text(widget.isEmergency ? _loc.text('emergency_title') : _loc.text('pro_subscription'), style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isEmergency) ...[
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.red.withAlpha(38) : const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.redAccent, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 60, color: Colors.redAccent),
                      const SizedBox(height: 12),
                      Text(
                        _loc.text('emergency_title'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _loc.text('emergency_subtitle'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: textSubColor, fontSize: 13),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: accentAmber),
                        ),
                        child: Text(
                          _formatCountdown(_remainingMillis),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: accentAmber,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ] else ...[
                Center(
                  child: Image.asset(
                    'assets/icon/suscripcion.png',
                    height: 80,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.stars_outlined, size: 80, color: Color(0xFF6C63FF)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _loc.text('pro_subscription'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 8),
                Text(
                  _loc.text('login_subtitle'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: textSubColor, fontSize: 14),
                ),
                const SizedBox(height: 24),

                _buildBenefitRow(Icons.cloud_done_outlined, _loc.text('pro_benefits_1'), textSubColor),
                _buildBenefitRow(Icons.security, _loc.text('pro_benefits_2'), textSubColor),
                _buildBenefitRow(Icons.history, _loc.text('pro_benefits_3'), textSubColor),
                _buildBenefitRow(Icons.language, _loc.text('pro_benefits_4'), textSubColor),
                const SizedBox(height: 24),
              ],

              Text(
                _loc.text('select_plan'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
              ),
              const SizedBox(height: 12),

              if (widget.isEmergency)
                _buildPlanTile(
                  id: 'emergency_6m',
                  title: _loc.text('plan_emergency'),
                  price: '\$8.99 USD',
                  subtitle: _loc.text('emergency_title'),
                  badge: 'RESCUE',
                  badgeColor: Colors.amber,
                  cardBg: cardBg,
                  textColor: textColor,
                  textSubColor: textSubColor,
                  accentAmber: accentAmber,
                  isDark: isDark,
                )
              else ...[
                _buildPlanTile(
                  id: 'yearly',
                  title: _loc.text('plan_yearly'),
                  price: '\$10.99 USD ${_loc.text('per_year')}',
                  subtitle: '\$0.91 USD ${_loc.text('per_month')}',
                  badge: _loc.text('most_popular'),
                  badgeColor: accentAmber,
                  cardBg: cardBg,
                  textColor: textColor,
                  textSubColor: textSubColor,
                  accentAmber: accentAmber,
                  isDark: isDark,
                ),
                const SizedBox(height: 10),
                _buildPlanTile(
                  id: 'monthly',
                  title: _loc.text('plan_monthly'),
                  price: '\$1.99 USD ${_loc.text('per_month')}',
                  subtitle: '',
                  cardBg: cardBg,
                  textColor: textColor,
                  textSubColor: textSubColor,
                  accentAmber: accentAmber,
                  isDark: isDark,
                ),
                const SizedBox(height: 12),
                _buildPlanTile(
                  id: 'family_yearly',
                  title: _loc.text('plan_family_yearly'),
                  price: '\$24.99 USD ${_loc.text('per_year')}',
                  subtitle: '\$2.08 USD ${_loc.text('per_month')}',
                  badge: _loc.text('most_popular'),
                  badgeColor: accentAmber,
                  cardBg: cardBg,
                  textColor: textColor,
                  textSubColor: textSubColor,
                  accentAmber: accentAmber,
                  isDark: isDark,
                ),
                const SizedBox(height: 10),
                _buildPlanTile(
                  id: 'family_monthly',
                  title: _loc.text('plan_family_monthly'),
                  price: '\$3.99 USD ${_loc.text('per_month')}',
                  subtitle: '',
                  cardBg: cardBg,
                  textColor: textColor,
                  textSubColor: textSubColor,
                  accentAmber: accentAmber,
                  isDark: isDark,
                ),
              ],

              if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) ...[
                const SizedBox(height: 24),

                // Sección Canje de Código Promocional / Regalo
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accentAmber.withAlpha(120)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.card_giftcard, color: accentAmber, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _loc.text('has_gift_code'),
                              style: TextStyle(color: accentAmber, fontWeight: FontWeight.bold, fontSize: 13),
                              softWrap: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _promoCodeController,
                              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                hintText: _loc.text('enter_code_hint'),
                                hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 12),
                                filled: true,
                                fillColor: inputFillColor,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accentAmber,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _isRedeemingPromo ? null : _redeemPromoCode,
                            child: _isRedeemingPromo
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_loc.text('redeem'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isLoading ? null : _activateSubscription,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        _loc.text('activate_pro'),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
              ),

              const SizedBox(height: 16),

              // Enlaces requeridos por Apple (EULA & Política de Privacidad)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => FileHelper.openUrl('https://www.apple.com/legal/internet-services/itunes/dev/stdeula/'),
                    child: Text(
                      _loc.text('terms_of_use'),
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  Text(
                    '  •  ',
                    style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 12),
                  ),
                  GestureDetector(
                    onTap: () => FileHelper.openUrl('https://segurcel.app/privacy'),
                    child: Text(
                      _loc.text('privacy_policy'),
                      style: TextStyle(
                        color: isDark ? Colors.white60 : Colors.black54,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBenefitRow(IconData icon, String text, Color textSubColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF6C63FF), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: textSubColor, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanTile({
    required String id,
    required String title,
    required String price,
    required String subtitle,
    String? badge,
    Color? badgeColor,
    required Color cardBg,
    required Color textColor,
    required Color textSubColor,
    required Color accentAmber,
    required bool isDark,
  }) {
    final isSelected = _selectedPlan == id;

    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = id),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF6C63FF) : (isDark ? Colors.white12 : Colors.black12),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? const Color(0xFF6C63FF) : (isDark ? Colors.white38 : Colors.black38),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14),
                    softWrap: true,
                  ),
                  const SizedBox(height: 4),
                  Text(price, style: TextStyle(color: accentAmber, fontWeight: FontWeight.bold, fontSize: 14)),
                  if (subtitle.isNotEmpty || badge != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (subtitle.isNotEmpty)
                          Text(subtitle, style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12)),
                        if (badge != null) ...[
                          if (subtitle.isNotEmpty) const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (badgeColor ?? const Color(0xFF6C63FF)).withAlpha(51),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: badgeColor ?? const Color(0xFF6C63FF)),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(color: badgeColor ?? const Color(0xFF6C63FF), fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
